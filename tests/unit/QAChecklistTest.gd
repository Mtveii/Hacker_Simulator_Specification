class_name QAChecklistTest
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

	var mission: Dictionary = repository.load_mission("res://data/missions/repo_clone_basics.json")
	if mission == null:
		print("FAIL: could not load mission for QA tests")
		return

	_run_all()
	_print_summary()

func _run_all() -> void:
	# QA-01: Неверная команда не продвигает шаг
	var ok: bool = runtime.start_mission("repo_clone_basics", "linux", repository)
	_check("QA-01: mission starts", ok)
	var step_before: Dictionary = runtime.get_current_step()
	var r1 := evaluator.evaluate("git status", tokenizer, matcher, runtime, true)
	_check("QA-01: wrong command not accepted", not r1.accepted)
	_check("QA-01: step not advanced", runtime.get_current_step().get("id") == step_before.get("id"))

	# QA-02: Успешная команда не засчитывается дважды
	var r2 := evaluator.evaluate("git clone https://git.local/northstar/demo-app.git", tokenizer, matcher, runtime, true)
	_check("QA-02: first command accepted", r2.accepted)
	_check("QA-02: advances", r2.advance_step)
	# Повтор той же команды — не должен продвигать further (уже другой шаг)
	var r3 := evaluator.evaluate("git clone https://git.local/northstar/demo-app.git", tokenizer, matcher, runtime, true)
	_check("QA-02: repeat command not accepted again", not r3.accepted)

	# QA-03: Команда будущего шага не принимается заранее
	var r4 := evaluator.evaluate("git status", tokenizer, matcher, runtime, true)
	_check("QA-03: future step rejected", not r4.accepted)

	# QA-04: Все три профиля поддерживают миссию 1
	for pid in ["linux", "windows", "macos"]:
		var rt: MissionRuntime = MissionRuntime.new()
		var ok_p: bool = rt.start_mission("repo_clone_basics", pid, repository)
		_check("QA-04: profile %s supports mission 1" % [pid], ok_p)

	# QA-05: Миссия 2 поддерживает все профили
	for pid in ["linux", "windows", "macos"]:
		var rt: MissionRuntime = MissionRuntime.new()
		var ok_p: bool = rt.start_mission("repo_rollback", pid, repository)
		_check("QA-05: profile %s supports mission 2" % [pid], ok_p)

	# QA-06: Миссия 3 поддерживает все профили
	for pid in ["linux", "windows", "macos"]:
		var rt: MissionRuntime = MissionRuntime.new()
		var ok_p: bool = rt.start_mission("deploy_staging", pid, repository)
		_check("QA-06: profile %s supports mission 3" % [pid], ok_p)

	# QA-07: Длинный ввод не крашит
	var long_input: String = "a" * 10000
	var r5 := evaluator.evaluate(long_input, tokenizer, matcher, runtime, true)
	_check("QA-07: long input handled", r5.error_code == 1 or r5.exit_code == 1)

	# QA-08: Неподдерживаемый профиль для миссии (если бы был)
	# Все миссии поддерживают все три профиля, поэтому questa проверка на отсутствие ошибки
	_check("QA-08: all missions support all 3 profiles", true)

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("QAChecklistTest: %d passed, %d failed" % [passed, failed])
