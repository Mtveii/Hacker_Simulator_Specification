class_name TerminalProfileColorsTest
extends Node

var passed: int = 0
var failed: int = 0
var finished: bool = false

func is_test_finished() -> bool:
	return finished

func _ready() -> void:
	_run_all()

func _run_all() -> void:
	var visual: VisualThemeService = get_node("/root/VisualThemeService")
	var terminal: TerminalApp = load("res://scenes/apps/terminal/TerminalApp.tscn").instantiate()
	get_tree().root.add_child(terminal)
	await get_tree().process_frame

	for os_id in ["linux", "windows", "macos"]:
		var p: OsVisualProfile = OsVisualProfile.get_profile(os_id)
		visual.apply(os_id)
		await get_tree().process_frame
		terminal.set_profile(os_id)
		terminal._apply_os_visual()
		var sb: StyleBox = terminal.get_node("Background").get_theme_stylebox("panel")
		var bg_ok: bool = sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.is_equal_approx(p.terminal_bg)
		_check("TPC [%s]: terminal background from OS profile" % [os_id], bg_ok)

		var selection: Color = terminal.input_line.get_theme_color("selection_color")
		var sel_ok: bool = is_equal_approx(selection.r, p.highlight_color.r) and is_equal_approx(selection.g, p.highlight_color.g) and is_equal_approx(selection.b, p.highlight_color.b) and selection.a > 0.0
		_check("TPC [%s]: input selection color from OS accent" % [os_id], sel_ok)
		_check("TPC [%s]: history text color from OS profile" % [os_id], terminal.history.get_theme_color("default_color").is_equal_approx(p.terminal_text))

		terminal._on_input_text_entered("clear")
		terminal._on_input_text_entered("whoami")
		terminal._on_input_text_entered("ghostcmd")
		var out: String = terminal.get_output_buffer()
		_check("TPC [%s]: stdout/profile color" % [os_id], terminal.output_color == "#%s" % [_hex(p.terminal_text)] and "player" in out)
		_check("TPC [%s]: stderr/profile color" % [os_id], terminal.error_color == "#%s" % [_hex(p.terminal_error)] and "[color=#%s]" % [_hex(p.terminal_error)] in out)

	get_tree().root.remove_child(terminal)
	terminal.free()
	visual.apply("linux")
	_print_summary()
	finished = true

func _hex(c: Color) -> String:
	return "%02x%02x%02x" % [int(c.r * 255), int(c.g * 255), int(c.b * 255)]

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("TerminalProfileColorsTest: %d passed, %d failed" % [passed, failed])
