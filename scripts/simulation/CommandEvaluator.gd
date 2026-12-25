class_name CommandEvaluator
extends RefCounted

func _init() -> void:
	pass

func resolve_patterns(patterns: Array, variables: Dictionary) -> Array:
	var resolved: Array = []
	for p in patterns:
		if not (p is Dictionary):
			continue
		var new_pattern: Dictionary = p.duplicate()
		new_pattern["tokens"] = resolve_tokens(p.get("tokens", []), variables)
		resolved.append(new_pattern)
	return resolved

func resolve_tokens(tokens: Array, variables: Dictionary) -> Array:
	var resolved: Array = []
	for tok in tokens:
		resolved.append(_resolve_token(tok, variables))
	return resolved

func _resolve_token(tok: Variant, variables: Dictionary) -> Variant:
	if tok is Dictionary:
		if tok.has("state_value"):
			var key: String = str(tok["state_value"])
			return variables.get(key, tok)
		if tok.has("one_of"):
			var options: Array = []
			for opt in tok.get("one_of", []):
				options.append(_resolve_token(opt, variables))
			return {"one_of": options}
	return tok

func _error_prefix(profile_id: String) -> String:
	match profile_id:
		"windows":
			return "PS >"
		"macos":
			return "zsh:"
		_:
			return "bash:"

func evaluate(input: String, tokenizer: Object, matcher: Object, runtime: MissionRuntime, profile_case_sensitive: bool) -> Dictionary:
	var result: Dictionary = {
		"accepted": false,
		"stdout": "",
		"stderr": "",
		"exit_code": 1,
		"advance_step": false,
		"mission_completed": false,
		"prompt_override": "",
		"ui_event": ""
	}
	var prefix: String = _error_prefix(runtime.profile_id)

	if runtime.is_completed:
		result["stderr"] = "%s mission already completed\n" % [prefix]
		return result

	var step: Dictionary = runtime.get_current_step()
	if step.is_empty():
		result["stderr"] = "%s no active step\n" % [prefix]
		return result

	runtime.record_attempt(str(step.get("id", "")))

	var token_result: Dictionary = tokenizer.tokenize(input)
	if token_result.get("error", 0) != 0:
		result["stderr"] = "%s syntax error: %s\n" % [prefix, token_result.get("error_message", "")]
		return result

	var variables: Dictionary = runtime.variables
	var tokens: Array = token_result.get("tokens", [])
	var patterns: Array = resolve_patterns(step.get("accepted_patterns", []), variables)
	var cs: bool = step.get("case_sensitive", profile_case_sensitive)
	var match_result: Dictionary = matcher.match_tokens(tokens, patterns, cs)

	if match_result.get("matched", false):
		var success: Dictionary = step.get("success", {})
		result["accepted"] = true
		result["advance_step"] = true
		result["stdout"] = success.get("stdout", "")
		result["stderr"] = success.get("stderr", "")
		result["exit_code"] = success.get("exit_code", 0)
		result["prompt_override"] = step.get("prompt_override", "")
		result["ui_event"] = step.get("ui_event", "")

		runtime.apply_state_changes(step.get("state_changes", {}), variables)

		var next_step: Variant = step.get("next_step", null)
		if next_step == null or next_step == "":
			runtime.complete_mission()
			result["mission_completed"] = true
			result["ui_event"] = "mission_completed"
		else:
			runtime.advance_to_step(str(next_step))
		return result

	var matched_error: Dictionary = {}
	var error_patterns: Array = []
	for ec in step.get("error_cases", []):
		error_patterns.append({"tokens": resolve_tokens(ec.get("match_tokens", []), variables)})
	if not error_patterns.is_empty():
		var error_match: Dictionary = matcher.match_tokens(tokens, error_patterns, cs)
		if error_match.get("matched", false):
			matched_error = step["error_cases"][int(error_match.get("pattern_index", -1))]

	if not matched_error.is_empty():
		result["stdout"] = matched_error.get("stdout", "")
		result["stderr"] = matched_error.get("stderr", "")
		result["exit_code"] = matched_error.get("exit_code", 1)
	else:
		var fallback: Dictionary = step.get("fallback_error", {})
		result["stdout"] = fallback.get("stdout", "")
		result["stderr"] = fallback.get("stderr", "")
		result["exit_code"] = fallback.get("exit_code", 1)

	return result
