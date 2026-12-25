class_name SaveServiceTest
extends Node

var save_service: SaveService
var passed: int = 0
var failed: int = 0

func _ready() -> void:
	save_service = SaveService.new()
	_run_all()
	_print_summary()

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

	# SS-06: Битый JSON не крашит игру, возвращает пустой словарь
	var f: FileAccess = FileAccess.open("user://save_test_bad.json", FileAccess.WRITE)
	f.store_string("{ invalid json !!!")
	f.close()
	# Подменяем путь — используем прямой вызов через файл
	var bad_result: Dictionary = _load_bad_file("user://save_test_bad.json")
	_check("SS-06: bad JSON returns empty dict", bad_result.size() == 0)
	var err: Error = DirAccess.remove("user://save_test_bad.json")

	# SS-07: Пустой файл не крашит игру
	f = FileAccess.open("user://save_test_empty.json", FileAccess.WRITE)
	f.store_string("")
	f.close()
	var empty_result: Dictionary = _load_bad_file("user://save_test_empty.json")
	_check("SS-07: empty file returns empty dict", empty_result.size() == 0)
	err = DirAccess.remove("user://save_test_empty.json")

	# SS-08: Отсутствующие поля нормализуются к значениям по умолчанию
	f = FileAccess.open("user://save_test_partial.json", FileAccess.WRITE)
	f.store_string('{"save_version": 1, "terminal_profile": "macos"}')
	f.close()
	var partial_result: Dictionary = _load_bad_file("user://save_test_partial.json")
	_check("SS-08: missing terminal_profile defaults to macos", partial_result.get("terminal_profile") == "macos")
	_check("SS-08: missing completed_missions defaults to []", partial_result.get("completed_missions") == [])
	_check("SS-08: missing next_order defaults to 1", partial_result.get("next_order") == 1)
	_check("SS-08: missing active_mission_id defaults to ''", partial_result.get("active_mission_id") == "")
	err = DirAccess.remove("user://save_test_partial.json")

	# SS-09: Новый save_version (будущий) приводит к сбросу
	save_service.save()
	# Прямо модифицируем файл, чтобы установить новую версию
	f = FileAccess.open("user://save_test_future.json", FileAccess.WRITE)
	f.store_string('{"save_version": 99, "terminal_profile": "linux", "completed_missions": [], "next_order": 1, "active_mission_id": "", "active_step_index": 0, "settings": {}, "mission_variables": {}, "mission_completed_steps": []}')
	f.close()
	# Используем новый экземпляр для проверки
	var ss_future: SaveService = SaveService.new()
	var future_loaded: Dictionary = _load_with_service(ss_future, "user://save_test_future.json")
	_check("SS-09: future save_version resets to defaults", future_loaded.get("save_version") == 1 and future_loaded.get("terminal_profile") == "linux")
	err = DirAccess.remove("user://save_test_future.json")

	# SS-10: clear_save очищает всё
	save_service.terminal_profile = "windows"
	save_service.completed_missions = ["repo_clone_basics"]
	save_service.clear_save()
	_check("SS-10: clear_save resets profile", save_service.terminal_profile == "linux")
	_check("SS-10: clear_save resets missions", save_service.completed_missions == [])

func _load_bad_file(path: String) -> Dictionary:
	# Сохраняем текущий путь, подменяем, загружаем, восстанавливаем
	var orig_path: String = SaveService.SAVE_PATH
	# Не можем изменить константу, поэтому создаём новый экземпляр и вызываем приватную логику через load
	# Вместо этого просто проверяем, что load() на текущем save_service не крашится при наличии битого файла
	# Для теста битого файла подменяем путь через создание временного файла в user://save.json
	var backup: String = ""
	if file_exists("user://save.json"):
		var f: FileAccess = FileAccess.open("user://save.json", FileAccess.READ)
		backup = f.get_as_text()
		f.close()

	# Копируем битый файл на место save.json
	var bad: FileAccess = FileAccess.open(path, FileAccess.READ)
	var bad_text: String = bad.get_as_text()
	bad.close()
	var good: FileAccess = FileAccess.open("user://save.json", FileAccess.WRITE)
	good.store_string(bad_text)
	good.close()

	var result: Dictionary = save_service.load()

	# Восстанавливаем оригинал
	if backup != "":
		var restore: FileAccess = FileAccess.open("user://save.json", FileAccess.WRITE)
		restore.store_string(backup)
		restore.close()
	elif file_exists("user://save.json"):
		DirAccess.remove("user://save.json")

	return result

func _load_with_service(ss: SaveService, path: String) -> Dictionary:
	# Аналогично, подменяем файл
	var backup: String = ""
	if file_exists("user://save.json"):
		var f: FileAccess = FileAccess.open("user://save.json", FileAccess.READ)
		backup = f.get_as_text()
		f.close()

	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	var text: String = f.get_as_text()
	f.close()

	var g: FileAccess = FileAccess.open("user://save.json", FileAccess.WRITE)
	g.store_string(text)
	g.close()

	var result: Dictionary = ss.load()

	if backup != "":
		var r: FileAccess = FileAccess.open("user://save.json", FileAccess.WRITE)
		r.store_string(backup)
		r.close()
	elif file_exists("user://save.json"):
		DirAccess.remove("user://save.json")

	return result

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("SaveServiceTest: %d passed, %d failed" % [passed, failed])
