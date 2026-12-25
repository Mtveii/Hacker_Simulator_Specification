class_name MissionRuntime
extends Node

signal step_changed(step_id: String, step_index: int)
signal mission_completed(mission_id: String)
signal state_changed(variable: String, value: Variant)
signal hint_available(level: int, text: String)

var mission_id: String = ""
var mission_data: Dictionary = {}
var profile_id: String = "linux"
var current_step_index: int = 0
var completed_step_ids: Array[String] = []
var variables: Dictionary = {}
var is_completed: bool = false
var attempts_by_step: Dictionary = {}

var _current_profile_data: Dictionary = {}

func _ready() -> void:
	pass

func start_mission(mission_id: String, profile_id: String, repository: MissionRepository) -> bool:
	var mission: Dictionary = repository.get_mission(mission_id)
	if mission == null:
		push_error("MissionRuntime: mission not found: %s" % [mission_id])
		return false

	var profiles: Dictionary = mission.get("profiles", {})
	if not profiles.has(profile_id):
		push_error("MissionRuntime: profile '%s' not supported by mission '%s'" % [profile_id, mission_id])
		return false

	self.mission_id = mission_id
	self.mission_data = mission
	self.profile_id = profile_id
	self.current_step_index = 0
	self.completed_step_ids = []
	self.variables = {}
	self.is_completed = false
	self.attempts_by_step = {}
	self._current_profile_data = profiles[profile_id]

	# Инициализируем переменные из context
	var context: Dictionary = mission.get("context", {})
	if context.has("variables"):
		for key in context["variables"]:
			variables[key] = context["variables"][key]

	emit_step_changed()
	return true

func get_current_step() -> Dictionary:
	if is_completed:
		return {}
	var steps: Array = _current_profile_data.get("steps", [])
	if current_step_index < 0 or current_step_index >= steps.size():
		return {}
	return steps[current_step_index]

func get_step_by_id(step_id: String) -> Dictionary:
	var steps: Array = _current_profile_data.get("steps", [])
	for step in steps:
		if step["id"] == step_id:
			return step
	return {}

func get_hint(level: int) -> String:
	var step: Dictionary = get_current_step()
	if step == {}:
		return ""
	match level:
		1:
			return step.get("hint_l1", "")
		2:
			return step.get("hint_l2", "")
		3:
			return step.get("goal", "")
		_:
			return ""

func evaluate_command(input: String, tokenizer: CommandTokenizer, matcher: CommandMatcher, case_sensitive: bool) -> Dictionary:
	var result: Dictionary = {
		"accepted": false,
		"stdout": "",
		"stderr": "",
		"exit_code": 1,
		"advance_step": false,
		"mission_completed": false,
		"prompt_override": null,
		"ui_event": ""
	}

	if is_completed:
		result["stderr"] = "bash: mission already completed\n"
		result["exit_code"] = 1
		return result

	var step: Dictionary = get_current_step()
	if step == {}:
		result["stderr"] = "bash: no active step\n"
		result["exit_code"] = 1
		return result

	# Подсчитываем попытки
	attempts_by_step[step["id"]] = attempts_by_step.get(step["id"], 0) + 1

	var token_result := tokenizer.tokenize(input)
	if token_result.error != 0:
		result["stderr"] = "bash: syntax error: %s\n" % [token_result.error_message]
		result["exit_code"] = 1
		return result

	var patterns: Array = step.get("accepted_patterns", [])
	var cs: bool = step.get("case_sensitive", case_sensitive)
	var match_result := matcher.match_tokens(token_result.tokens, patterns, cs)

	if match_result.matched:
		# Успех
		result["accepted"] = true
		result["advance_step"] = true
		var success: Dictionary = step.get("success", {})
		result["stdout"] = success.get("stdout", "")
		result["stderr"] = success.get("stderr", "")
		result["exit_code"] = success.get("exit_code", 0)

		# Применяем state_changes только после успеха
		var state_changes: Dictionary = step.get("state_changes", {})
		if state_changes.size() > 0:
			_apply_state_changes(state_changes)

		# Продвигаем шаг
		var next_step: Variant = step.get("next_step", null)
		if next_step == null or next_step == "":
			# Финальный шаг
			is_completed = true
			result["mission_completed"] = true
			emit mission_completed.emit(mission_id)
		else:
			_current_advance_to_step(next_step)

		emit step_changed.emit(current_step_index == 0 and completed_step_ids.size() > 0 ? current_step_index : current_step_index, current_step_index)
	else:
		# Ошибка: сначала error_cases, потом fallback
		var error_cases: Array = step.get("error_cases", [])
		var matched_error: Dictionary = {}
		for ec in error_cases:
			var ec_tokens: Array = ec.get("match_tokens", [])
			if _tokens_equal_arrays(token_result.tokens, ec_tokens, cs):
				matched_error = ec
				break

		if matched_error.size() > 0:
			result["stdout"] = matched_error.get("stdout", "")
			result["stderr"] = matched_error.get("stderr", "")
			result["exit_code"] = matched_error.get("exit_code", 1)
		else:
			var fallback: Dictionary = step.get("fallback_error", {})
			result["stdout"] = fallback.get("stdout", "")
			result["stderr"] = fallback.get("stderr", "")
			result["exit_code"] = fallback.get("exit_code", 1)

	return result

func _apply_state_changes(changes: Dictionary) -> void:
	for key in changes:
		var value: Variant = changes[key]
		variables[key] = value
		emit state_changed.emit(key, value)

func _current_advance_to_step(next_step_id: String) -> void:
	completed_step_ids.append(_current_profile_data["steps"][current_step_index]["id"])
	# Ищем индекс следующего шага
	var steps: Array = _current_profile_data.get("steps", [])
	var new_index: int = -1
	for i in range(steps.size()):
		if steps[i]["id"] == next_step_id:
			new_index = i
			break
	if new_index >= 0:
		current_step_index = new_index
		emit step_changed.emit(next_step_id, current_step_index)

func can_attempt_future_step(step_id: String) -> bool:
	# Команда для будущего шага не принимается заранее
	var step: Dictionary = get_step_by_id(step_id)
	if step == {}:
		return false
	var steps: Array = _current_profile_data.get("steps", [])
	var step_index: int = -1
	for i in range(steps.size()):
		if steps[i]["id"] == step_id:
			step_index = i
			break
	return step_index <= current_step_index

func get_progress() -> Dictionary:
	return {
		"mission_id": mission_id,
		"current_step_index": current_step_index,
		"total_steps": _current_profile_data.get("steps", []).size(),
		"completed_steps": completed_step_ids.duplicate(),
		"is_completed": is_completed,
		"variables": variables.duplicate()
	}

func emit_step_changed() -> void:
	emit step_changed.emit(get_current_step().get("id", ""), current_step_index)

func notify_step_changed() -> void:
	emit step_changed.emit(get_current_step().get("id", ""), current_step_index)

func _tokens_equal_arrays(a: Array, b: Array, case_sensitive: bool) -> bool:
	if a.size() != b.size():
		return false
	for i in range(a.size()):
		if not _tokens_equal(a[i], b[i], case_sensitive):
			return false
	return true

func _tokens_equal(a: String, b: String, case_sensitive: bool) -> bool:
	if case_sensitive:
		return a == b
	return a.to_lower() == b.to_lower()
