class_name PseudoCommandTest
extends Node

var handler: TerminalPseudoCommand
var passed: int = 0
var failed: int = 0

func _ready() -> void:
	handler = TerminalPseudoCommand.new()
	_run_all()
	_print_summary()

func _run_all() -> void:
	_check("PC-01: pwd handled and shows cwd", _cmd_ok("pwd", true) and _stdout("pwd") == handler.cwd + "\n")
	_check("PC-02: ls lists virtual fs", _cmd_ok("ls") and "projects" in _stdout("ls"))
	_check("PC-03: cd projects changes cwd", _cmd_ok("cd projects") and handler.cwd == "/home/player/projects/")
	_check("PC-03b: ls after cd projects shows demo-app", _cmd_ok("ls") and "demo-app" in _stdout("ls"))
	_check("PC-04: cd .. goes up", _cmd_ok("cd ..") and handler.cwd == "/home/player/")
	_check("PC-05: cd ~ goes home", _cmd_ok("cd ~") and handler.cwd == "/home/player/")
	_check("PC-06: cat README by full path", _cmd_ok("cat /home/player/projects/demo-app/README.md") and "Northstar" in _stdout("cat /home/player/projects/demo-app/README.md"))
	_check("PC-07: cat relative file", _run("cd /home/player/projects/demo-app") and _cmd_ok("cat README.md") and "Northstar" in _stdout("cat README.md"))
	_check("PC-08: whoami", _cmd_ok("whoami") and _stdout("whoami").strip_edges() == "player")
	_check("PC-09: id shows uid", _cmd_ok("id") and "uid=1000(player)" in _stdout("id"))
	_check("PC-10: date returns output", _cmd_ok("date") and _stdout("date") != "")
	_check("PC-11: uname is Linux", _cmd_ok("uname") and _stdout("uname").strip_edges() == "Linux")
	_check("PC-12: hostname", _cmd_ok("hostname") and _stdout("hostname").strip_edges() == "workstation")
	_check("PC-13: uptime returns output", _cmd_ok("uptime") and _stdout("uptime") != "")
	_check("PC-14: help lists commands", _cmd_ok("help") and "pwd" in _stdout("help") and "ls" in _stdout("help"))
	_check("PC-15: git clone simulated realistically", _cmd_ok("git clone https://git.local/northstar/demo-app.git") and "Cloning into" in _stdout("git clone https://git.local/northstar/demo-app.git"))
	_check("PC-16: unknown command not handled", not _cmd_ok("foobarxyz"))
	_check("PC-17: empty input not handled", not _cmd_ok(""))

func _cmd_ok(input: String, expect_handled: bool = true) -> bool:
	var r: Dictionary = handler.handle(input)
	return r.get("handled", false) == expect_handled

func _stdout(input: String) -> String:
	var r: Dictionary = handler.handle(input)
	return r.get("stdout", "") if r.get("handled", false) else ""

func _run(input: String) -> bool:
	var r: Dictionary = handler.handle(input)
	return r.get("handled", false)

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("PseudoCommandTest: %d passed, %d failed" % [passed, failed])
