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
	if mission == {}:
		print("FAIL: could not load mission for QA tests")
		repository.free()
		runtime.free()
		return

	_run_all()
	_print_summary()
	repository.free()
	runtime.free()

func _run_all() -> void:
	# QA-01: Неверная команда не продвигает шаг
	var ok: bool = runtime.start_mission("repo_clone_basics", "linux", repository)
	_check("QA-01: mission starts", ok)
	var step_before: Dictionary = runtime.get_current_step()
	var r1 := evaluator.evaluate("git status", tokenizer, matcher, runtime, true)
	_check("QA-01: wrong command not accepted", not r1.get("accepted", false))
	_check("QA-01: step not advanced", runtime.get_current_step().get("id", "") == step_before.get("id", ""))

	# QA-02: Успешная команда не засчитывается дважды
	var r2 := evaluator.evaluate("git clone https://git.local/northstar/demo-app.git", tokenizer, matcher, runtime, true)
	_check("QA-02: first command accepted", r2.get("accepted", false))
	_check("QA-02: advances", r2.get("advance_step", false))
	var r3 := evaluator.evaluate("git clone https://git.local/northstar/demo-app.git", tokenizer, matcher, runtime, true)
	_check("QA-02: repeat command not accepted again", not r3.get("accepted", false))

	# QA-03: Команда будущего шага не принимается заранее
	var r4 := evaluator.evaluate("git status", tokenizer, matcher, runtime, true)
	_check("QA-03: future step rejected", not r4.get("accepted", false))

	# QA-04: Все три профиля поддерживают миссию 1
	for pid in ["linux", "windows", "macos"]:
		var rt: MissionRuntime = MissionRuntime.new()
		var ok_p: bool = rt.start_mission("repo_clone_basics", pid, repository)
		_check("QA-04: profile %s supports mission 1" % [pid], ok_p)
		rt.free()

	# QA-05: Миссия 2 поддерживает все профили
	for pid in ["linux", "windows", "macos"]:
		var rt: MissionRuntime = MissionRuntime.new()
		var ok_p: bool = rt.start_mission("repo_rollback", pid, repository)
		_check("QA-05: profile %s supports mission 2" % [pid], ok_p)
		rt.free()

	# QA-06: Миссия 3 поддерживает все профили
	for pid in ["linux", "windows", "macos"]:
		var rt: MissionRuntime = MissionRuntime.new()
		var ok_p: bool = rt.start_mission("deploy_staging", pid, repository)
		_check("QA-06: profile %s supports mission 3" % [pid], ok_p)
		rt.free()

	# QA-07: Длинный ввод не крашит
	var long_input: String = "aaaaaaaaaa"
	var r5 := evaluator.evaluate(long_input, tokenizer, matcher, runtime, true)
	_check("QA-07: long input handled", r5.get("exit_code", 0) == 1 or r5.get("accepted", false) == false)

	# QA-08: Все миссии поддерживают все три профиля
	var all_ok: bool = true
	for m in repository.get_all_missions():
		for pid in ["linux", "windows", "macos"]:
			if not m.get("profiles", {}).has(pid):
				all_ok = false
	_check("QA-08: all missions support all 3 profiles", all_ok and repository.get_all_missions().size() >= 3)

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("QAChecklistTest: %d passed, %d failed" % [passed, failed])
