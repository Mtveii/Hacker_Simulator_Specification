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
var completed_step_ids: Array = []
var variables: Dictionary = {}
var is_completed: bool = false
var attempts_by_step: Dictionary = {}

var _current_profile_data: Dictionary = {}
var _evaluator: CommandEvaluator = CommandEvaluator.new()

func _ready() -> void:
	pass

func start_mission(p_mission_id: String, p_profile_id: String, repository: MissionRepository) -> bool:
	var mission: Dictionary = repository.get_mission(p_mission_id)
	if mission.is_empty():
		push_error("MissionRuntime: mission not found: %s" % [p_mission_id])
		return false

	var profiles: Dictionary = mission.get("profiles", {})
	if not profiles.has(p_profile_id):
		push_error("MissionRuntime: profile '%s' not supported by mission '%s'" % [p_profile_id, p_mission_id])
		return false

	mission_id = p_mission_id
	mission_data = mission
	profile_id = p_profile_id
	current_step_index = 0
	completed_step_ids = []
	variables = {}
	is_completed = false
	attempts_by_step = {}
	_current_profile_data = profiles.get(p_profile_id, {})

	var context: Dictionary = mission.get("context", {})
	var initial_vars: Dictionary = context.get("variables", {})
	for key in initial_vars:
		variables[key] = initial_vars[key]

	emit_step_changed()
	return true

func clear_mission() -> void:
	mission_id = ""
	mission_data = {}
	current_step_index = 0
	completed_step_ids = []
	variables = {}
	is_completed = false
	attempts_by_step = {}
	_current_profile_data = {}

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
		if step.get("id", "") == step_id:
			return step
	return {}

func get_hint(level: int) -> String:
	var step: Dictionary = get_current_step()
	if step.is_empty():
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

func evaluate_command(input: String, tokenizer: Object, matcher: Object, case_sensitive: bool) -> Dictionary:
	return _evaluator.evaluate(input, tokenizer, matcher, self, case_sensitive)

func record_attempt(step_id: String) -> void:
	attempts_by_step[step_id] = int(attempts_by_step.get(step_id, 0)) + 1

func apply_state_changes(changes: Dictionary, vars_dict: Dictionary = variables) -> void:
	for key in changes:
		var raw_value: Variant = changes[key]
		var value: Variant = raw_value
		if raw_value is Dictionary and raw_value.has("state_value"):
			value = vars_dict.get(str(raw_value["state_value"]), raw_value)
		variables[key] = value
		state_changed.emit(key, value)

func advance_to_step(next_step_id: String) -> void:
	var steps: Array = _current_profile_data.get("steps", [])
	if current_step_index >= 0 and current_step_index < steps.size():
		completed_step_ids.append(steps[current_step_index].get("id", ""))
	for i in range(steps.size()):
		if steps[i].get("id", "") == next_step_id:
			current_step_index = i
			emit_step_changed()
			return
	push_error("MissionRuntime: unknown next_step '%s'" % [next_step_id])

func complete_mission() -> void:
	var steps: Array = _current_profile_data.get("steps", [])
	if current_step_index >= 0 and current_step_index < steps.size():
		var current_id: String = str(steps[current_step_index].get("id", ""))
		if not current_id in completed_step_ids:
			completed_step_ids.append(current_id)
	is_completed = true
	emit_step_changed()
	mission_completed.emit(mission_id)

func can_attempt_future_step(step_id: String) -> bool:
	var steps: Array = _current_profile_data.get("steps", [])
	for i in range(steps.size()):
		if steps[i].get("id", "") == step_id:
			return i <= current_step_index
	return false

func get_progress() -> Dictionary:
	var steps: Array = _current_profile_data.get("steps", [])
	return {
		"mission_id": mission_id,
		"current_step_index": current_step_index,
		"total_steps": steps.size(),
		"completed_steps": completed_step_ids.duplicate(),
		"is_completed": is_completed,
		"variables": variables.duplicate()
	}

func emit_step_changed() -> void:
	step_changed.emit(get_current_step().get("id", ""), current_step_index)

func notify_step_changed() -> void:
	emit_step_changed()
