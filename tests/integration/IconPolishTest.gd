class_name IconPolishTest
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

	var transforms: Array = []
	var all_solid: bool = true
	for os_id in ["linux", "windows", "macos"]:
		for app in ["terminal", "freelance", "browser", "mail", "files", "settings"]:
			var path: String = "res://assets/icons/os/%s/%s.svg" % [os_id, app]
			var f: FileAccess = FileAccess.open(path, FileAccess.READ)
			if f == null:
				all_solid = false
				continue
			var s: String = f.get_as_text()
			f.close()
			if s.contains("<rect") or not s.contains("<path") or s.contains("stroke="):
				all_solid = false
			var rx: RegEx = RegEx.new()
			rx.compile("transform=\"([^\"]+)\"")
			var m: RegExMatch = rx.search(s)
			transforms.append(m.get_string(1) if m != null else "NONE")
	_check("POL-01: all OS app icons are solid filled glyphs with transparent background", all_solid)
	var unique_transforms: Array = []
	for t in transforms:
		if not t in unique_transforms:
			unique_transforms.append(t)
	_check("POL-02: uniform icon scale/inset across all OS icons", unique_transforms.size() == 1)

	visual.apply("linux")
	await get_tree().process_frame
	desktop.get_node("AppLauncher").visible = true
	await get_tree().process_frame
	var first_app_btn: Button = desktop.get_node("AppLauncher/%Menu").get_child(0) as Button
	_check("POL-03: Linux menu app icons left-aligned", first_app_btn.icon_alignment == 0)
	desktop.get_node("AppLauncher").visible = false

	for os_id in ["linux", "windows", "macos"]:
		visual.apply(os_id)
		await get_tree().process_frame
		var start: Button = desktop.get_node("Taskbar/TaskbarRow/BtnAppLauncher") as Button
		var settings_btn: Button = desktop.get_node("Taskbar/TaskbarRow/BtnSettings") as Button
		_check("POL-04 [%s]: no text on taskbar buttons" % [os_id], start.text == "" and settings_btn.text == "")
		_check("POL-05 [%s]: tooltip still describes button" % [os_id], start.tooltip_text != "" and settings_btn.tooltip_text != "")

	visual.apply("macos")
	await get_tree().process_frame
	wm.open_window("terminal", "res://scenes/apps/terminal/TerminalApp.tscn", "Терминал")
	wm.open_window("files", "res://scenes/apps/files/FilesApp.tscn", "Файлы")
	await get_tree().process_frame
	var dock: Control = desktop.get_node("Dock")
	var dock_h: float = dock.size.y
	_check("POL-06: macOS Dock compact (56 < h < 90)", dock_h > 56.0 and dock_h < 90.0)
	var row: HBoxContainer = desktop.get_node("Dock/DockRow")
	(row.get_child(1) as Button).emit_signal("mouse_entered")
	await get_tree().create_timer(0.22).timeout
	_check("POL-07: hovered icon may exceed Dock height", (row.get_child(1) as Button).custom_minimum_size.y > dock_h)
	_check("POL-08: Dock panel height unchanged on hover", absf(dock.size.y - dock_h) < 2.0)

	wm.close_window("terminal")
	wm.close_window("files")
	get_tree().root.remove_child(desktop)
	desktop.free()
	visual.apply("linux")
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
	print("IconPolishTest: %d passed, %d failed" % [passed, failed])
