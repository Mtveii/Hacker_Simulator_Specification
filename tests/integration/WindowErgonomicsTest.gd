class_name WindowErgonomicsTest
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
	var wm: DesktopWindowManager = get_node("/root/DesktopWindowManager")
	var desktop: Node = load("res://scenes/desktop/Desktop.tscn").instantiate()
	get_tree().root.add_child(desktop)
	await get_tree().process_frame
	visual.apply("linux")
	await get_tree().process_frame
	var launcher: Control = desktop.get_node("AppLauncher")

	launcher.visible = true
	var esc: InputEventKey = InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	if launcher.has_method("_input"):
		launcher.call("_input", esc)
	_check("ERG-01: Escape closes application menu", not launcher.visible)

	launcher.visible = true
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	if desktop.has_method("_gui_input"):
		desktop.call("_gui_input", click)
	_check("ERG-02: click outside closes application menu", not launcher.visible)

	wm.open_window("terminal", "res://scenes/apps/terminal/TerminalApp.tscn", "Терминал")
	var win: AppWindow = wm.get_app_window("terminal")
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if wm.has_method("snap_window"):
		wm.call("snap_window", "terminal", "left")
	_check("ERG-03: snap left occupies half width above taskbar", is_equal_approx(win.global_position.x, 0.0) and absf(win.size.x - vp.x / 2.0) < 2.0 and absf(win.size.y - (vp.y - 44.0)) < 2.0)
	if wm.has_method("snap_window"):
		wm.call("snap_window", "terminal", "right")
	_check("ERG-04: snap right starts at half width", absf(win.global_position.x - vp.x / 2.0) < 2.0)

	var key: InputEventKey = InputEventKey.new()
	key.keycode = KEY_LEFT
	key.pressed = true
	key.ctrl_pressed = true
	key.alt_pressed = true
	if wm.has_method("_unhandled_input"):
		wm.call("_unhandled_input", key)
	_check("ERG-05: Ctrl+Alt+Left snaps focused window", is_equal_approx(win.global_position.x, 0.0))

	win.global_position = Vector2(120, 80)
	win.size = Vector2(810, 520)
	wm.close_window("terminal")
	wm.open_window("terminal", "res://scenes/apps/terminal/TerminalApp.tscn", "Терминал")
	var reopened: AppWindow = wm.get_app_window("terminal")
	_check("ERG-06: geometry restored on reopen in same session", absf(reopened.global_position.x - 120.0) < 2.0 and absf(reopened.size.x - 810.0) < 2.0 and absf(reopened.size.y - 520.0) < 2.0)

	reopened.size = Vector2(vp.x + 500, vp.y + 500)
	reopened.clamp_to_screen()
	_check("ERG-07: window size capped to usable screen", reopened.size.x <= vp.x and reopened.size.y <= vp.y - 44.0)

	wm.close_window("terminal")
	get_tree().root.remove_child(desktop)
	desktop.free()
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
	print("WindowErgonomicsTest: %d passed, %d failed" % [passed, failed])
