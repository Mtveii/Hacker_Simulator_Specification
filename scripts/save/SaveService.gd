class_name SaveService
extends Node

const SAVE_VERSION: int = 1
const SAVE_PATH: String = "user://save.json"

# Состояние профиля
var terminal_profile: String = "linux" # linux | windows | macos
# Прогресс кампании
var completed_missions: Array[String] = []
var next_order: int = 1
# Активная миссия (восстанавливается с начала текущего шага)
var active_mission_id: String = ""
var active_step_index: int = 0
# Настройки
var settings: Dictionary = {}
# Состояние активной миссии
var mission_variables: Dictionary = {}
var mission_completed_steps: Array[String] = []

func _ready() -> void:
	pass

func has_save() -> bool:
	return file_exists(SAVE_PATH)

# Загружает сохранение с валидацией. Возвращает словарь с данными или пустой словарь,
# если файла нет или он повреждён. Никогда не выбрасывает ошибку, которая крашит игру.
func load() -> Dictionary:
	if not file_exists(SAVE_PATH):
		return {}

	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		push_warning("SaveService: cannot open save file for reading")
		return {}

	var text: String = ""
	try:
		text = f.get_as_text()
		f.close()
	catch:
		if f != null:
			f.close()
		push_warning("SaveService: save file is unreadable")
		return {}

	if text == "":
		push_warning("SaveService: save file is empty")
		return {}

	var parsed: Variant = {}
	var parse_err: Error = JSON.parse_string(text, parsed)
	if parse_err != OK:
		push_warning("SaveService: save file contains invalid JSON: %s" % [str(parse_err)])
		return {}

	if not (parsed is Dictionary):
		push_warning("SaveService: save root is not a dictionary")
		return {}

	var data: Dictionary = parsed

	# Проверяем save_version
	var version: int = data.get("save_version", 0)
	if version == 0:
		push_warning("SaveService: missing save_version, treating as incompatible")
		return _migrate_or_reset(data, version)
	if version > SAVE_VERSION:
		push_warning("SaveService: save_version %d is newer than supported %d, resetting" % [version, SAVE_VERSION])
		return _reset_defaults()
	if version < SAVE_VERSION:
		return _migrate(data, version)

	return _normalize(data)

# Миграция сохранения со старой версии на текущую.
# Возвращает нормализованный словарь или сброс к значениям по умолчанию.
func _migrate(data: Dictionary, old_version: int) -> Dictionary:
	push_warning("SaveService: migrating save from version %d to %d" % [old_version, SAVE_VERSION])

	match old_version:
		0:
			# Нет версии — не мигрируем, сбрасываем
			return _reset_defaults()
		_:
			# Будущие миграции добавлять здесь
			pass

	return _normalize(data)

# Сброс к безопасным значениям по умолчанию при несовместимом/повреждённом сохранении.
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

# Нормализует загруженные данные: заполняет отсутствующие поля значениями по умолчанию,
# чтобы отсутствие поля не крашило игру.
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
	return result.duplicate()

# Применяет загруженные данные к свойствам сингルトна.
func save_service_apply(data: Dictionary) -> void:
	terminal_profile = data.get("terminal_profile", "linux")
	completed_missions = data.get("completed_missions", []).duplicate()
	next_order = data.get("next_order", 1)
	active_mission_id = data.get("active_mission_id", "")
	active_step_index = data.get("active_step_index", 0)
	settings = data.get("settings", {}).duplicate()
	mission_variables = data.get("mission_variables", {}).duplicate()
	mission_completed_steps = data.get("mission_completed_steps", []).duplicate()

# Сохраняет текущее состояние в файл.
func save(data: Dictionary = null) -> void:
	if data == null:
		data = _current_data()

	data["save_version"] = SAVE_VERSION

	var text: String = ""
	try:
		text = JSON.stringify(data)
	catch:
		push_error("SaveService: cannot serialize save data")
		return

	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_error("SaveService: cannot open save file for writing")
		return

	try:
		f.store_string(text)
		f.close()
	catch:
		if f != null:
			f.close()
		push_error("SaveService: cannot write save file")

# Возвращает текущее состояние в виде словаря для сохранения.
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

# Сохраняет состояние активной миссии.
func save_mission_state(mission_id: String, step_index: int, variables: Dictionary, completed_steps: Array[String]) -> void:
	active_mission_id = mission_id
	active_step_index = step_index
	mission_variables = variables.duplicate()
	mission_completed_steps = completed_steps.duplicate()
	save(_current_data())

# Полное удаление сохранения.
func clear_save() -> void:
	if file_exists(SAVE_PATH):
		var err: Error = DirAccess.remove(SAVE_PATH)
		if err != OK:
			push_error("SaveService: cannot remove save file")
	terminal_profile = "linux"
	completed_missions = []
	next_order = 1
	active_mission_id = ""
	active_step_index = 0
	settings = {}
	mission_variables = {}
	mission_completed_steps = []

# Проверяет, поддерживается ли миссия в текущем профиле.
func is_mission_available(mission_id: String, repository: Object) -> bool:
	if repository == null:
		return false
	var mission: Dictionary = repository.get_mission(mission_id)
	if mission == null:
		return false
	var profiles: Dictionary = mission.get("profiles", {})
	return profiles.has(terminal_profile)
