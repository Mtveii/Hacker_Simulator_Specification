class_name Boot
extends Node

const SCENE_FIRST_RUN: String = "res://scenes/first_run/FirstRunSetup.tscn"
const SCENE_DESKTOP: String = "res://scenes/desktop/Desktop.tscn"

@onready var save_service: SaveService = get_node("/root/SaveService")
@onready var mission_repository: MissionRepository = get_node("/root/MissionRepository")
@onready var mission_runtime: MissionRuntime = get_node("/root/MissionRuntime")

func _ready() -> void:
	var visual_service: VisualThemeService = get_node("/root/VisualThemeService")
	visual_service.apply(save_service.terminal_profile, str(save_service.settings.get("wallpaper_variant", "default")))
	if not is_instance_valid(save_service):
		push_error("Boot: SaveService autoload not found. Register it in Project > Project Settings > Autoloads.")
		return

	# Загружаем существующее сохранение, если есть
	if save_service.has_save():
		var data: Dictionary = save_service.load()
		if data.size() > 0:
			_save_service_from_dict(data)
			_restore_active_mission()
		_change_scene(SCENE_DESKTOP)
	else:
		_change_scene(SCENE_FIRST_RUN)

# Применяет загруженные данные к свойствам SaveService.
func _save_service_from_dict(data: Dictionary) -> void:
	if data.has("terminal_profile"):
		save_service.terminal_profile = data["terminal_profile"]
	if data.has("completed_missions"):
		save_service.completed_missions = data["completed_missions"].duplicate()
	if data.has("next_order"):
		save_service.next_order = data["next_order"]
	if data.has("active_mission_id"):
		save_service.active_mission_id = data["active_mission_id"]
	if data.has("active_step_index"):
		save_service.active_step_index = data["active_step_index"]
	if data.has("settings"):
		save_service.settings = data["settings"].duplicate()
	if data.has("mission_variables"):
		save_service.mission_variables = data["mission_variables"].duplicate()
	if data.has("mission_completed_steps"):
		save_service.mission_completed_steps = data["mission_completed_steps"].duplicate()

# Восстанавливает активную миссию с начала текущего шага.
# Поведение: при перезапуске во время заказа игра начинает с active_step_index
# (с начала текущего шага), а не с начала миссии или с первого шага.
func _restore_active_mission() -> void:
	if save_service.active_mission_id == "":
		return

	var mission: Dictionary = mission_repository.get_mission(save_service.active_mission_id)
	if mission.is_empty():
		push_warning("Boot: active mission '%s' not found, clearing" % [save_service.active_mission_id])
		save_service.active_mission_id = ""
		save_service.active_step_index = 0
		return

	var saved_index: int = save_service.active_step_index
	var saved_variables: Dictionary = save_service.mission_variables.duplicate()
	var saved_steps: Array = save_service.mission_completed_steps.duplicate()
	var profile_id: String = save_service.terminal_profile
	var profiles: Dictionary = mission.get("profiles", {})
	if not profiles.has(profile_id):
		push_warning("Boot: active mission '%s' does not support profile '%s', clearing" % [save_service.active_mission_id, profile_id])
		save_service.active_mission_id = ""
		save_service.active_step_index = 0
		return

	# Запускаем миссию в runtime, начиная с текущего шага (не с начала)
	var ok: bool = mission_runtime.start_mission(save_service.active_mission_id, profile_id, mission_repository)
	if not ok:
		push_warning("Boot: failed to start active mission '%s'" % [save_service.active_mission_id])
		return

	# Восстанавливаем прогресс: переходим к active_step_index (с начала этого шага)
	var profile_data: Dictionary = profiles[profile_id]
	var steps: Array = profile_data.get("steps", [])
	if saved_index < 0 or saved_index >= steps.size():
		push_warning("Boot: active_step_index %d out of range, resetting to 0" % [saved_index])
		saved_index = 0

	mission_runtime.current_step_index = saved_index
	mission_runtime.completed_step_ids = saved_steps.duplicate()
	mission_runtime.variables = saved_variables.duplicate()

	var total_steps: int = steps.size()
	mission_runtime.is_completed = saved_index >= total_steps

func _change_scene(path: String) -> void:
	get_tree().change_scene_to_file.call_deferred(path)
