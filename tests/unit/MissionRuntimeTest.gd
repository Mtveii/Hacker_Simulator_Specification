class_name MissionRuntimeTest
extends Node

var repository: MissionRepository
var runtime: MissionRuntime
var tokenizer: CommandTokenizer
var matcher: CommandMatcher
var evaluator: CommandEvaluator
var passed: int = 0
var failed: int = 0

func _ready() -> void:
	repository = MissionRepository.new()
	runtime = MissionRuntime.new()
	tokenizer = CommandTokenizer.new()
	matcher = CommandMatcher.new()
	evaluator = CommandEvaluator.new()

	# Загружаем тестовую миссию
	var mission: Dictionary = repository.load_mission("res://data/missions/repo_clone_basics.json")
	if mission == {}:
		print("FAIL: could not load mission")
		_free_nodes()
		return

	_run_all()
	_print_summary()
	_free_nodes()

func _free_nodes() -> void:
	repository.free()
	runtime.free()

func _run_all() -> void:
	# Запускаем миссию для профиля linux
	var ok: bool = runtime.start_mission("repo_clone_basics", "linux", repository)
	_check("start mission linux", ok)

	# Текущий шаг должен быть clone_repository
	var step: Dictionary = runtime.get_current_step()
	_check("first step is clone_repository", step.get("id", "") == "clone_repository")

	# MRT-01: правильная команда первого шага
	var r1 := evaluator.evaluate("git clone https://git.local/northstar/demo-app.git", tokenizer, matcher, runtime, true)
	_check("MRT-01: correct first command accepted", r1.get("accepted", false))
	_check("MRT-01: advances step", r1.get("advance_step", false))

	# Теперь текущий шаг должен быть enter_project_directory
	step = runtime.get_current_step()
	_check("MRT-01: step advanced to enter_project_directory", step.get("id", "") == "enter_project_directory")

	# MRT-02: неверный аргумент не засчитывается
	var r2 := evaluator.evaluate("cd other-dir", tokenizer, matcher, runtime, false)
	_check("MRT-02: wrong arg not accepted", not r2.get("accepted", false))
	_check("MRT-02: no advance", not r2.get("advance_step", false))
	_check("MRT-02: step unchanged", runtime.get_current_step().get("id", "") == "enter_project_directory")

	# MRT-05: команда будущего шага не принимается заранее
	var r5 := evaluator.evaluate("git status", tokenizer, matcher, runtime, true)
	_check("MRT-05: future step command not accepted early", not r5.get("accepted", false))

	# MRT-03: правильная команда второго шага
	var r3 := evaluator.evaluate("cd demo-app", tokenizer, matcher, runtime, false)
	_check("MRT-03: cd demo-app accepted", r3.get("accepted", false))
	_check("MRT-03: advances to check_status", runtime.get_current_step().get("id", "") == "check_status")

	# MRT-04: повтор уже выполненной команды не продвигает дальше
	var r4 := evaluator.evaluate("git clone https://git.local/northstar/demo-app.git", tokenizer, matcher, runtime, true)
	_check("MRT-04: repeat old command not accepted", not r4.get("accepted", false))

	# Завершаем миссию
	var r6 := evaluator.evaluate("git status", tokenizer, matcher, runtime, true)
	_check("MRT-06: final command accepted", r6.get("accepted", false))
	_check("MRT-06: mission completed", runtime.is_completed)

	# MRT-07: после завершения команды не принимаются
	var r7 := evaluator.evaluate("git status", tokenizer, matcher, runtime, true)
	_check("MRT-07: after completion not accepted", not r7.get("accepted", false))

	# --- Миссия 2: repo_rollback ---
	var ok2: bool = runtime.start_mission("repo_rollback", "linux", repository)
	_check("MRT-08: start mission repo_rollback", ok2)

	var step2: Dictionary = runtime.get_current_step()
	_check("MRT-08: first step is view_history", step2.get("id", "") == "view_history")

	# git log --oneline -5
	var r8 := evaluator.evaluate("git log --oneline -5", tokenizer, matcher, runtime, true)
	_check("MRT-09: git log accepted", r8.get("accepted", false))
	_check("MRT-09: advances to rollback_commit", runtime.get_current_step().get("id", "") == "rollback_commit")

	# git reset --hard a1b2c3d (stable_commit resolved from variables)
	var r9 := evaluator.evaluate("git reset --hard a1b2c3d", tokenizer, matcher, runtime, true)
	_check("MRT-10: git reset --hard accepted", r9.get("accepted", false))
	_check("MRT-10: advances to verify_status", runtime.get_current_step().get("id", "") == "verify_status")
	_check("MRT-10: state variable set", runtime.variables.has("repository_rolled_back"))

	# git status
	var r10 := evaluator.evaluate("git status", tokenizer, matcher, runtime, true)
	_check("MRT-11: git status accepted", r10.get("accepted", false))
	_check("MRT-11: mission completed", runtime.is_completed)

	# Неправильный коммит при rollback не принимается (error_cases)
	# Перезапускаем миссию для проверки error_cases
	runtime.start_mission("repo_rollback", "linux", repository)
	evaluator.evaluate("git log --oneline -5", tokenizer, matcher, runtime, true)
	var r11 := evaluator.evaluate("git reset --hard d4e5f6a", tokenizer, matcher, runtime, true)
	_check("MRT-12: broken commit rejected", not r11.get("accepted", false))
	_check("MRT-12: error case stderr", "broken commit" in r11.get("stderr", ""))

	# Неправильный порядок: git status до git log
	runtime.start_mission("repo_rollback", "linux", repository)
	var r12 := evaluator.evaluate("git status", tokenizer, matcher, runtime, true)
	_check("MRT-13: out of order command rejected", not r12.get("accepted", false))

	# --- MRT-14: Перезапуск во время активного заказа (восстановление с текущего шага) ---
	# Начинаем миссию, делаем первый шаг
	runtime.start_mission("repo_clone_basics", "linux", repository)
	var r13 := evaluator.evaluate("git clone https://git.local/northstar/demo-app.git", tokenizer, matcher, runtime, true)
	_check("MRT-14: first step accepted", r13.get("accepted", false))
	_check("MRT-14: current step is enter_project_directory", runtime.get_current_step().get("id", "") == "enter_project_directory")

	# Сохраняем состояние (имитация перезапуска)
	var saved_variables: Dictionary = runtime.variables.duplicate()
	var saved_steps: Array = runtime.completed_step_ids.duplicate()
	var saved_index: int = runtime.current_step_index

	# Создаём новый экземпляр runtime (имитация перезапуска игры)
	var runtime2: MissionRuntime = MissionRuntime.new()
	var ok_restart: bool = runtime2.start_mission("repo_clone_basics", "linux", repository)
	_check("MRT-14: restart starts mission", ok_restart)
	# Восстанавливаем с начала текущего шага (не с начала миссии)
	runtime2.current_step_index = saved_index
	runtime2.completed_step_ids = saved_steps.duplicate()
	runtime2.variables = saved_variables.duplicate()
	runtime2.is_completed = false

	# Проверяем, что после восстановления мы на том же шаге
	var step_restored: Dictionary = runtime2.get_current_step()
	_check("MRT-14: restored to same step", step_restored.get("id", "") == "enter_project_directory")
	_check("MRT-14: restored variables match", runtime2.variables.has("repository_cloned"))

	# Продолжаем выполнение после восстановления
	var r14 := evaluator.evaluate("cd demo-app", tokenizer, matcher, runtime2, false)
	_check("MRT-14: continue after restore", r14.get("accepted", false))
	_check("MRT-14: advanced after restore", runtime2.get_current_step().get("id", "") == "check_status")

	# --- MRT-15: Команда будущего шага не принимается сразу после восстановления ---
	runtime2.start_mission("repo_clone_basics", "linux", repository)
	runtime2.current_step_index = saved_index
	runtime2.completed_step_ids = saved_steps.duplicate()
	runtime2.variables = saved_variables.duplicate()
	var r15 := evaluator.evaluate("git status", tokenizer, matcher, runtime2, true)
	_check("MRT-15: future step rejected after restore", not r15.get("accepted", false))
	runtime2.free()

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("MissionRuntimeTest: %d passed, %d failed" % [passed, failed])
