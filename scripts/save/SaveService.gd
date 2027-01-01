class_name SaveService
extends Node

const SAVE_VERSION: int = 1
const SAVE_PATH: String = "user://save.json"

var terminal_profile: String = "linux"
var completed_missions: Array = []
var next_order: int = 1
var active_mission_id: String = ""
var active_step_index: int = 0
var settings: Dictionary = {}
var mission_variables: Dictionary = {}
var mission_completed_steps: Array = []

func _ready() -> void:
	pass

func has_save() -> bool:
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var has_content: bool = f.get_as_text().strip_edges() != ""
	f.close()
	return has_content

func load() -> Dictionary:
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return {}

	var text: String = ""
	text = f.get_as_text()
	f.close()

	if text == "":
		return {}

	# Corrupted save data is handled as a normal empty-save fallback; silence the parser's engine error.
	var print_errors: bool = Engine.print_error_messages
	Engine.print_error_messages = false
	var parsed: Variant = JSON.parse_string(text)
	Engine.print_error_messages = print_errors
	if parsed == null or not (parsed is Dictionary):
		return {}

	var data: Dictionary = parsed

	var version: int = data.get("save_version", 0)
	if version == 0:
		return _reset_defaults()
	if version > SAVE_VERSION:
		return _reset_defaults()
	if version < SAVE_VERSION:
		return _migrate(data, version)

	return _normalize(data)

func _migrate(data: Dictionary, old_version: int) -> Dictionary:
	push_warning("SaveService: migrating save from version %d to %d" % [old_version, SAVE_VERSION])

	match old_version:
		0:
			return _reset_defaults()
		_:
			pass

	return _normalize(data)

func _reset_defaults() -> Dictionary:
	var data: Dictionary = {
		"save_version": SAVE_VERSION,
		"terminal_profile": "linux",
		"completed_missions": [],
		"next_order": 1,
		"active_mission_id": "",
		"active_step_index": 0,
		"settings": {},
		"mission_variables": {},
		"mission_completed_steps": []
	}
	save_service_apply(data)
	return data.duplicate()

func _normalize(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate()

	if not result.has("save_version") or result["save_version"] != SAVE_VERSION:
		result["save_version"] = SAVE_VERSION
	if not result.has("terminal_profile"):
		result["terminal_profile"] = "linux"
	if not result.has("completed_missions"):
		result["completed_missions"] = []
	if not result.has("next_order"):
		result["next_order"] = 1
	if not result.has("active_mission_id"):
		result["active_mission_id"] = ""
	if not result.has("active_step_index"):
		result["active_step_index"] = 0
	if not result.has("settings"):
		result["settings"] = {}
	if not result.has("mission_variables"):
		result["mission_variables"] = {}
	if not result.has("mission_completed_steps"):
		result["mission_completed_steps"] = []

	save_service_apply(result)
	return _current_data()

func save_service_apply(data: Dictionary) -> void:
	var profile: String = str(data.get("terminal_profile", "linux"))
	terminal_profile = profile if profile in ["linux", "windows", "macos"] else "linux"
	var completed: Variant = data.get("completed_missions", [])
	completed_missions = completed.duplicate() if completed is Array else []
	next_order = max(1, int(data.get("next_order", 1)))
	active_mission_id = str(data.get("active_mission_id", ""))
	active_step_index = max(0, int(data.get("active_step_index", 0)))
	var stored_settings: Variant = data.get("settings", {})
	settings = stored_settings.duplicate() if stored_settings is Dictionary else {}
	var vars_data: Variant = data.get("mission_variables", {})
	mission_variables = vars_data.duplicate() if vars_data is Dictionary else {}
	var steps_data: Variant = data.get("mission_completed_steps", [])
	mission_completed_steps = steps_data.duplicate() if steps_data is Array else []

func save(data: Dictionary = {}) -> void:
	if data.size() == 0:
		data = _current_data()

	data["save_version"] = SAVE_VERSION

	var text: String = ""
	text = JSON.stringify(data)

	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
		f.close()
	else:
		push_error("SaveService: cannot open save file for writing")

func _current_data() -> Dictionary:
	return {
		"save_version": SAVE_VERSION,
		"terminal_profile": terminal_profile,
		"completed_missions": completed_missions.duplicate(),
		"next_order": next_order,
		"active_mission_id": active_mission_id,
		"active_step_index": active_step_index,
		"settings": settings.duplicate(),
		"mission_variables": mission_variables.duplicate(),
		"mission_completed_steps": mission_completed_steps.duplicate()
	}

func save_mission_state(mission_id: String, step_index: int, variables: Dictionary, completed_steps: Array) -> void:
	active_mission_id = mission_id
	active_step_index = step_index
	mission_variables = variables.duplicate()
	mission_completed_steps = completed_steps.duplicate()
	save(_current_data())

func clear_save() -> void:
	var da: DirAccess = DirAccess.open("user://")
	if da != null:
		da.remove("save.json")
	da = null
	terminal_profile = "linux"
	completed_missions = []
	next_order = 1
	active_mission_id = ""
	active_step_index = 0
	settings = {}
	mission_variables = {}
	mission_completed_steps = []

func is_mission_available(mission_id: String, repository: Object) -> bool:
	if repository == null:
		return false
	var mission: Dictionary = repository.get_mission(mission_id)
	if mission == {}:
		return false
	var profiles: Dictionary = mission.get("profiles", {})
	return profiles.has(terminal_profile)
