class_name TerminalOsErrorTest
extends Node

var passed: int = 0
var failed: int = 0
var finished: bool = false

func is_test_finished() -> bool:
	return finished

func _ready() -> void:
	_run_all()

func _run_all() -> void:
	var terminal: TerminalApp = load("res://scenes/apps/terminal/TerminalApp.tscn").instantiate()
	get_tree().root.add_child(terminal)
	await get_tree().process_frame
	for case in [
		["linux", "bash: ghostcmd: command not found"],
		["windows", "ghostcmd : The term 'ghostcmd' is not recognized as the name of a cmdlet"],
		["macos", "zsh: command not found: ghostcmd"],
	]:
		var os_id: String = str(case[0])
		var expected: String = str(case[1])
		terminal.set_profile(os_id)
		terminal._on_input_text_entered("clear")
		terminal._on_input_text_entered("ghostcmd")
		_check("TOE [%s]: realistic shell error" % [os_id], expected in terminal.get_output_buffer())
	get_tree().root.remove_child(terminal)
	terminal.free()
	_print_summary()
	finished = true

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("TerminalOsErrorTest: %d passed, %d failed" % [passed, failed])
