class_name CommandEvaluator
extends RefCounted

struct EvalResult:
	accepted: bool
	stdout: String
	stderr: String
	exit_code: int
	advance_step: bool
	mission_completed: bool
	prompt_override: String
	ui_event: String

func _init() -> void:
	pass

func _resolve_state_values(patterns: Array, variables: Dictionary) -> Array:
	var resolved: Array = []
	for p in patterns:
		var new_pattern: Dictionary = p.duplicate()
		var tokens: Array = p.get("tokens", [])
		var new_tokens: Array = []
		for tok in tokens:
			if tok is Dictionary and tok.has("state_value"):
				var key: String = tok["state_value"]
				if variables.has(key):
					new_tokens.append(variables[key])
				else:
					new_tokens.append(tok)
			else:
				new_tokens.append(tok)
		new_pattern["tokens"] = new_tokens
		resolved.append(new_pattern)
	return resolved

func evaluate(input: String, tokenizer: CommandTokenizer, matcher: CommandMatcher, runtime: MissionRuntime, profile_case_sensitive: bool) -> EvalResult:
	var result := EvalResult.new()
	result.accepted = false
	result.stdout = ""
	result.stderr = ""
	result.exit_code = 1
	result.advance_step = false
	result.mission_completed = false
	result.prompt_override = ""
	result.ui_event = ""

	if runtime.is_completed:
		result.stderr = "bash: mission already completed\n"
		result.exit_code = 1
		return result

	var step: Dictionary = runtime.get_current_step()
	if step == {}:
		result.stderr = "bash: no active step\n"
		result.exit_code = 1
		return result

	# Подсчёт попыток
	var attempts: Dictionary = runtime.attempts_by_step
	attempts[step["id"]] = attempts.get(step["id"], 0) + 1

	var token_result := tokenizer.tokenize(input)
	if token_result.error != 0:
		result.stderr = "bash: syntax error: %s\n" % [token_result.error_message]
		result.exit_code = 1
		return result

	var patterns: Array = step.get("accepted_patterns", [])
	var cs: bool = step.get("case_sensitive", profile_case_sensitive)
	# Разрешаем state_value ссылки на переменные runtime
	patterns = _resolve_state_values(patterns, runtime.variables)
	var match_result := matcher.match_tokens(token_result.tokens, patterns, cs)

	if match_result.matched:
		result.accepted = true
		result.advance_step = true
		var success: Dictionary = step.get("success", {})
		result.stdout = success.get("stdout", "")
		result.stderr = success.get("stderr", "")
		result.exit_code = success.get("exit_code", 0)
		result.prompt_override = step.get("prompt_override", "")

		# state_changes применяются только после успеха (в MissionRuntime)
		var state_changes: Dictionary = step.get("state_changes", {})
		if state_changes.size() > 0:
			runtime._apply_state_changes(state_changes)

		var next_step: Variant = step.get("next_step", null)
		if next_step == null or next_step == "":
			runtime.is_completed = true
			result.mission_completed = true
			result.ui_event = "mission_completed"
		else:
			runtime._current_advance_to_step(next_step)
			runtime.notify_step_changed()
	else:
		# Ошибка: error_cases primero, потом fallback
		var error_cases: Array = step.get("error_cases", [])
		var matched_error: Dictionary = {}
		for ec in error_cases:
			var ec_tokens: Array = ec.get("match_tokens", [])
			if _tokens_equal_arrays(token_result.tokens, ec_tokens, cs):
				matched_error = ec
				break

		if matched_error.size() > 0:
			result.stdout = matched_error.get("stdout", "")
			result.stderr = matched_error.get("stderr", "")
			result.exit_code = matched_error.get("exit_code", 1)
		else:
			var fallback: Dictionary = step.get("fallback_error", {})
			result.stdout = fallback.get("stdout", "")
			result.stderr = fallback.get("stderr", "")
			result.exit_code = fallback.get("exit_code", 1)

	return result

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
