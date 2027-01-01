class_name SaveServiceTest
extends Node

var save_service: SaveService
var passed: int = 0
var failed: int = 0

func _ready() -> void:
	save_service = SaveService.new()
	_run_all()
	_print_summary()
	save_service.free()

func _run_all() -> void:
	# SS-01: Сохранение и загрузка профиля
	save_service.terminal_profile = "windows"
	save_service.save()
	var loaded: Dictionary = save_service.load()
	_check("SS-01: terminal profile saved and loaded", loaded.get("terminal_profile") == "windows")
	save_service.terminal_profile = "linux"

	# SS-02: Сохранение и загрузка завершённых миссий
	save_service.completed_missions = ["repo_clone_basics", "repo_rollback"]
	save_service.save()
	loaded = save_service.load()
	var missions: Array = loaded.get("completed_missions", [])
	_check("SS-02: completed missions saved and loaded", missions.size() == 2 and "repo_rollback" in missions)
	save_service.completed_missions = []

	# SS-03: Сохранение и загрузка next_order
	save_service.next_order = 3
	save_service.save()
	loaded = save_service.load()
	_check("SS-03: next_order saved and loaded", loaded.get("next_order") == 3)
	save_service.next_order = 1

	# SS-04: Сохранение и загрузка активной миссии и шага
	save_service.active_mission_id = "deploy_staging"
	save_service.active_step_index = 2
	save_service.mission_variables = {"code_updated": true}
	save_service.mission_completed_steps = ["ssh_connect", "enter_app_dir"]
	save_service.save()
	loaded = save_service.load()
	_check("SS-04: active mission saved", loaded.get("active_mission_id") == "deploy_staging")
	_check("SS-04: active step saved", loaded.get("active_step_index") == 2)
	_check("SS-04: variables saved", loaded.has("mission_variables") and loaded["mission_variables"].has("code_updated"))
	_check("SS-04: completed steps saved", "enter_app_dir" in loaded["mission_completed_steps"])
	save_service.active_mission_id = ""
	save_service.active_step_index = 0
	save_service.mission_variables = {}
	save_service.mission_completed_steps = []

	# SS-05: save_version присутствует
	_check("SS-05: save_version present", loaded.has("save_version") and loaded["save_version"] == 1)

	var backup: String = ""
	var probe: FileAccess = FileAccess.open("user://save.json", FileAccess.READ)
	if probe != null:
		backup = probe.get_as_text()
		probe.close()

	var f: FileAccess = FileAccess.open("user://save.json", FileAccess.WRITE)
	f.store_string("{ invalid json !!!")
	f.close()
	var bad_result: Dictionary = save_service.load()
	_check("SS-06: bad JSON returns empty dict", bad_result.is_empty())

	f = FileAccess.open("user://save.json", FileAccess.WRITE)
	f.store_string("")
	f.close()
	_check("SS-07: empty file returns empty dict", save_service.load().is_empty())

	f = FileAccess.open("user://save.json", FileAccess.WRITE)
	f.store_string("{\"save_version\": 1, \"terminal_profile\": \"macos\"}")
	f.close()
	var normalized: Dictionary = save_service.load()
	_check("SS-08: missing fields normalized", normalized.get("terminal_profile") == "macos" and normalized.has("completed_missions") and normalized.has("settings"))

	f = FileAccess.open("user://save.json", FileAccess.WRITE)
	f.store_string("{\"save_version\": 99, \"terminal_profile\": \"windows\"}")
	f.close()
	var future: Dictionary = save_service.load()
	_check("SS-09: future save_version resets", future.get("terminal_profile") == "linux" and future.get("save_version") == 1)

	f = FileAccess.open("user://save.json", FileAccess.WRITE)
	f.store_string(backup)
	f.close()

	# SS-10: clear_save очищает всё
	save_service.terminal_profile = "windows"
	save_service.completed_missions = ["repo_clone_basics"]
	save_service.clear_save()
	_check("SS-10: clear_save resets profile", save_service.terminal_profile == "linux")
	_check("SS-10: clear_save resets missions", save_service.completed_missions.size() == 0)

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("SaveServiceTest: %d passed, %d failed" % [passed, failed])
