class_name MissionRepository
extends Node

const MISSIONS_DIR: String = "res://data/missions/"
const SCHEMA_VERSION: int = 1

var missions: Dictionary = {}

func _init() -> void:
	load_all_missions()

func _ready() -> void:
	pass

func load_all_missions() -> void:
	missions = {}
	var dir: DirAccess = DirAccess.open(MISSIONS_DIR)
	if dir == null:
		push_warning("MissionRepository: missions dir not found: %s" % [MISSIONS_DIR])
		return
	var files: Array = dir.get_files()
	for path in files:
		if not path.ends_with(".json"):
			continue
		var full_path: String = MISSIONS_DIR + path
		var mission: Dictionary = load_mission(full_path)
		if mission != null:
			missions[mission.get("id", "")] = mission

func load_mission(path: String) -> Dictionary:
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("MissionRepository: cannot open %s" % [path])
		return {}
	var text: String = f.get_as_text()
	f.close()

	var parsed: Variant = JSON.parse_string(text)
	if parsed == null or not (parsed is Dictionary):
		push_error("MissionRepository: invalid JSON in %s" % [path])
		return {}

	var mission: Dictionary = parsed
	if not _validate(mission):
		push_error("MissionRepository: validation failed for %s" % [path])
		return {}

	return mission

func get_mission(mission_id: String) -> Dictionary:
	return missions.get(mission_id, {})

func get_all_missions() -> Array:
	return missions.values().duplicate()

func get_missions_for_profile(profile_id: String) -> Array:
	var result: Array = []
	for m in missions.values():
		var profiles: Dictionary = m.get("profiles", {})
		if profiles.has(profile_id):
			result.append(m)
	return result

func _validate(m: Dictionary) -> bool:
	var required: Array = ["schema_version", "id", "order", "title", "category", "difficulty", "brief", "client", "reward", "context", "materials", "profiles", "completion"]
	for field in required:
		if not m.has(field):
			push_error("MissionRepository: missing field '%s' in mission '%s'" % [field, m.get("id", "unknown")])
			return false

	if m.get("schema_version", 0) != SCHEMA_VERSION:
		push_error("MissionRepository: unsupported schema_version %s" % [str(m.get("schema_version", 0))])
		return false

	var difficulty: int = m.get("difficulty", 0)
	if difficulty < 1 or difficulty > 3:
		push_error("MissionRepository: difficulty out of range 1-3: %s" % [str(difficulty)])
		return false

	var profiles: Dictionary = m.get("profiles", {})
	var valid_profiles: Array = ["linux", "windows", "macos"]
	for pid in profiles.keys():
		if pid not in valid_profiles:
			push_error("MissionRepository: unknown profile '%s'" % [pid])
			return false

	for pid in profiles.keys():
		var profile: Dictionary = profiles.get(pid, {})
		if not profile.has("steps"):
			push_error("MissionRepository: profile '%s' missing steps" % [pid])
			return false
		var steps: Array = profile.get("steps", [])
		if steps.size() == 0:
			push_error("MissionRepository: profile '%s' has no steps" % [pid])
			return false
		var step_ids: Array = []
		for step in steps:
			if not _validate_step(step):
				return false
			if step.get("id", "") in step_ids:
				push_error("MissionRepository: duplicate step id '%s'" % [step.get("id", "")])
				return false
			step_ids.append(step.get("id", ""))

	for pid in profiles.keys():
		var steps: Array = profiles.get(pid, {}).get("steps", [])
		var step_map: Dictionary = {}
		for step in steps:
			step_map[step.get("id", "")] = step
		for step in steps:
			var next: Variant = step.get("next_step", null)
			if next != null and next != "":
				if not step_map.has(next):
					push_error("MissionRepository: step '%s' references unknown next_step '%s'" % [step.get("id", ""), str(next)])
					return false
				if _has_cycle(step.get("id", ""), step_map):
					push_error("MissionRepository: cycle detected at step '%s'" % [step.get("id", "")])
					return false
			if not _validate_tokens(step.get("accepted_patterns", []), m.get("context", {}).get("variables", {})):
				return false

	var materials: Dictionary = m.get("materials", {})
	for mail_id in materials.get("mail_ids", []):
		if not FileAccess.file_exists("res://data/mail/%s.json" % [str(mail_id)]):
			push_error("MissionRepository: missing mail material '%s'" % [str(mail_id)])
			return false
	for page_id in materials.get("browser_pages", []):
		if not FileAccess.file_exists("res://data/browser/%s.json" % [str(page_id)]):
			push_error("MissionRepository: missing browser page '%s'" % [str(page_id)])
			return false

	return true

func _has_cycle(start_id: String, step_map: Dictionary) -> bool:
	var visited: Dictionary = {}
	var current: String = start_id
	while current != "" and step_map.has(current):
		if visited.has(current):
			return true
		visited[current] = true
		var next: Variant = step_map[current].get("next_step", null)
		current = str(next) if next != null else ""
	return false

func _validate_tokens(patterns: Array, variables: Dictionary) -> bool:
	for p in patterns:
		for tok in p.get("tokens", []):
			if tok is Dictionary and tok.has("state_value"):
				if not variables.has(str(tok["state_value"])):
					push_error("MissionRepository: unknown state_value '%s'" % [str(tok["state_value"])])
					return false
	return true

func _validate_step(s: Dictionary) -> bool:
	var required: Array = ["id", "goal", "accepted_patterns", "success", "fallback_error", "next_step"]
	for field in required:
		if not s.has(field):
			push_error("MissionRepository: step missing field '%s'" % [field])
			return false

	var patterns: Array = s.get("accepted_patterns", [])
	if patterns.size() == 0:
		push_error("MissionRepository: step '%s' has no accepted_patterns" % [s.get("id", "")])
		return false

	for p in patterns:
		if not p.has("tokens"):
			push_error("MissionRepository: pattern missing 'tokens'")
			return false
		var tokens: Array = p.get("tokens", [])
		if tokens.size() == 0:
			push_error("MissionRepository: pattern has empty tokens")
			return false

	var success: Dictionary = s.get("success", {})
	if not success.has("stdout") or not success.has("exit_code"):
		push_error("MissionRepository: step '%s' success missing stdout/exit_code" % [s.get("id", "")])
		return false

	var fallback: Dictionary = s.get("fallback_error", {})
	if not fallback.has("stdout") or not fallback.has("stderr") or not fallback.has("exit_code"):
		push_error("MissionRepository: step '%s' fallback_error missing fields" % [s.get("id", "")])
		return false

	return true
