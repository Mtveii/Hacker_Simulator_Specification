class_name TokenizerWhitespaceTest
extends Node

var passed: int = 0
var failed: int = 0

func _ready() -> void:
	_run_all()
	_print_summary()

func _run_all() -> void:
	var matcher: CommandMatcher = CommandMatcher.new()
	var patterns: Array = [{"tokens": ["git", "status"], "case_sensitive": true}]

	var double_space: String = "git  status"
	var r1: Array = matcher.highlight_ranges(double_space, patterns, true)
	_check("TWT-01: two spaces highlight both tokens", _highlighted(double_space, r1) == ["git", "status"])

	var tabbed: String = "git\tstatus"
	var r2: Array = matcher.highlight_ranges(tabbed, patterns, true)
	_check("TWT-02: tab highlights both tokens", _highlighted(tabbed, r2) == ["git", "status"])

	var partial: String = "git   sta"
	var r3: Array = matcher.highlight_ranges(partial, patterns, true)
	_check("TWT-03: partial token after multiple spaces", _highlighted(partial, r3) == ["git", "sta"])

	var handler: TerminalPseudoCommand = TerminalPseudoCommand.new()
	var echo: Dictionary = handler.handle('echo "hello world"')
	_check("TWT-04: quoted argument in pseudo command", echo.get("handled", false) and echo.get("stdout", "") == "hello world\n")

	var grep: Dictionary = handler.handle('grep -n "demo-app" /home/player/projects/demo-app/README.md')
	_check("TWT-05: quoted grep pattern", grep.get("handled", false) and grep.get("stderr", "") == "" and "demo-app" in str(grep.get("stdout", "")))

	var full: String = "git status"
	_check("TWT-06: fully matched command stays highlighted", _highlighted(full, matcher.highlight_ranges(full, patterns, true)) == ["git", "status"])

func _highlighted(input: String, ranges: Array) -> Array:
	var out: Array = []
	for r in ranges:
		out.append(input.substr(int(r["start"]), int(r["end"]) - int(r["start"])))
	return out

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("TokenizerWhitespaceTest: %d passed, %d failed" % [passed, failed])
