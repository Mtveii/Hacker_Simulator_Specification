class_name VisualConsoleTest
extends Node

var passed: int = 0
var failed: int = 0
var finished: bool = false
var _save: SaveService
var _wm: DesktopWindowManager
var _desktop: Node
var _window: AppWindow
var _terminal: TerminalApp

func is_test_finished() -> bool:
	return finished

func _ready() -> void:
	_run_all()

func _run_all() -> void:
	_save = get_node("/root/SaveService")
	_wm = get_node("/root/DesktopWindowManager")
	_save.clear_save()
	_save.save({"save_version": 1, "terminal_profile": "linux"})
	get_node("/root/MissionRuntime").clear_mission()
	_desktop = load("res://scenes/desktop/Desktop.tscn").instantiate()
	get_tree().root.add_child(_desktop)
	_wm.open_window("terminal", "res://scenes/apps/terminal/TerminalApp.tscn", "Терминал")
	_window = _wm.get_app_window("terminal")
	_terminal = _wm.get_app_content("terminal") as TerminalApp
	await get_tree().process_frame
	await get_tree().process_frame

	var frame_sb: StyleBox = _window.get_node("WindowFrame").get_theme_stylebox("panel")
	_check("VCT-01: window frame uses project theme", frame_sb is StyleBoxFlat and (frame_sb as StyleBoxFlat).bg_color == OsVisualProfile.get_profile("linux").window_surface)
	_check("VCT-02: window has non-zero bounds", _window.size.x >= 400 and _window.size.y >= 300 and _window.content_area.size.x > 0 and _window.content_area.size.y > 0)
	_check("VCT-03: wallpaper texture loaded", (_desktop.get_node("Background") as TextureRect).texture != null)

	_terminal.input_line.text = "pwd"
	_terminal.input_line.emit_signal("text_changed", "pwd")
	_check("VCT-04: typed text shows orange highlight", "[color=#" in _terminal.input_highlight.text)
	_check("VCT-05: highlighted input is non-empty", _terminal.input_highlight.text != "")

	var paras_before: int = _terminal.history.get_paragraph_count()
	_terminal._on_input_text_entered("pwd")
	var paras_after: int = _terminal.history.get_paragraph_count()
	_check("VCT-06: console renders both echo and stdout", paras_after >= paras_before + 2 and "pwd" in _terminal.get_output_buffer() and _terminal.get_output_buffer().contains("/home/player/"))

	_terminal._on_input_text_entered("cd projects")
	_check("VCT-07: prompt shows new directory after cd", "~/projects" in _terminal.prompt_label.text)
	_check("VCT-08: multiple commands accumulate in console", _terminal.get_output_buffer().contains("cd projects"))
	_terminal._on_input_text_entered("cd ~")
	_check("VCT-09: prompt returns home after cd ~", _terminal.prompt_label.text.strip_edges().ends_with("~$"))

	_terminal._on_input_text_entered("nonexistent_command_xyz")
	_check("VCT-10: unknown command shows realistic stderr", "not found" in _terminal.get_output_buffer().to_lower() or "command not found" in _terminal.get_output_buffer().to_lower())

	_wm.close_window("terminal")
	get_tree().root.remove_child(_desktop)
	_desktop.free()
	_save.clear_save()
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
	print("VisualConsoleTest: %d passed, %d failed" % [passed, failed])
