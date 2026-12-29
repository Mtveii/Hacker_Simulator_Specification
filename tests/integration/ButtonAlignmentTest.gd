class_name ButtonAlignmentTest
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
	var save: SaveService = get_node("/root/SaveService")
	save.clear_save()
	save.save({"save_version": 1, "terminal_profile": "linux"})
	var desktop: Node = load("res://scenes/desktop/Desktop.tscn").instantiate()
	get_tree().root.add_child(desktop)
	await get_tree().process_frame

	var all_centered: bool = true
	for os_id in ["linux", "windows", "macos"]:
		visual.apply(os_id)
		await get_tree().process_frame
		wm.open_window("terminal", "res://scenes/apps/terminal/TerminalApp.tscn", "Терминал")
		wm.open_window("files", "res://scenes/apps/files/FilesApp.tscn", "Файлы")
		await get_tree().process_frame
		var win: AppWindow = wm.get_app_window("terminal")
		var titlebar: HBoxContainer = win.get_node("WindowFrame/FrameBox/Titlebar")
		for c in titlebar.get_children():
			if c is Button and c.icon != null:
				if c.icon_alignment != 1 or c.vertical_icon_alignment != 1:
					all_centered = false
		for btn in desktop.taskbar_buttons.values():
			if btn.icon_alignment != 1 or btn.vertical_icon_alignment != 1:
				all_centered = false
		var launcher_btns: Array = desktop.get_node("AppLauncher/%Menu").find_children("*", "Button", true, false)
		for b in launcher_btns:
			if (b as Button).icon != null and ((b as Button).icon_alignment != (0 if os_id == "linux" else 1) or (b as Button).vertical_icon_alignment != 1):
				all_centered = false
		wm.close_window("terminal")
		wm.close_window("files")
		await get_tree().process_frame
	_check("BAL-01: all icon buttons centered horizontally and vertically", all_centered)

	visual.apply("macos")
	await get_tree().process_frame
	wm.open_window("terminal", "res://scenes/apps/terminal/TerminalApp.tscn", "Терминал")
	wm.open_window("files", "res://scenes/apps/files/FilesApp.tscn", "Файлы")
	await get_tree().process_frame
	var dock: Control = desktop.get_node("Dock")
	var base_h: float = dock.size.y
	var dock_row: HBoxContainer = desktop.get_node("Dock/DockRow")
	(dock_row.get_child(1) as Button).emit_signal("mouse_entered")
	await get_tree().create_timer(0.22).timeout
	_check("BAL-02: Dock height stays fixed during magnification", absf(dock.size.y - base_h) < 2.0)
	_check("BAL-03: Dock buttons centered", (dock_row.get_child(0) as Button).icon_alignment == 1)

	wm.close_window("terminal")
	wm.close_window("files")
	visual.apply("linux")
	await get_tree().process_frame
	wm.open_window("terminal", "res://scenes/apps/terminal/TerminalApp.tscn", "Терминал")
	await get_tree().process_frame
	var t: TerminalApp = wm.get_app_content("terminal")
	_check("BAL-04: terminal LineEdit text transparent (no duplicate)", t.input_line.get_theme_color("font_color").a < 0.05)
	_check("BAL-05: terminal highlight uses mono font", "mono.ttf" in t.input_highlight.get_theme_font("normal_font").resource_path)
	_check("BAL-06: terminal highlight vertically aligned", t.input_highlight.offset_top > 0.0)
	wm.close_window("terminal")

	get_tree().root.remove_child(desktop)
	desktop.free()
	save.clear_save()
	_print_summary()
	finished = true

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("ButtonAlignmentTest: %d passed, %d failed" % [passed, failed])
