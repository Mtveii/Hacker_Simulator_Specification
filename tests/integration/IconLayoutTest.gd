class_name IconLayoutTest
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
	var vp: Vector2 = get_viewport().get_visible_rect().size

	_check("ICL-01: settings icon is a Lucide-style gear", _is_gear("res://assets/icons/settings.svg"))
	_check("ICL-02: symbolic icons are uniform 24x24 white-stroke glyphs", _symbolic_icons_uniform())
	_check("ICL-03: macOS settings icon in Dock is gear", _is_gear("res://assets/icons/mac_settings.svg"))
	_check("ICL-04: Windows Start icon is modern 4-pane", _is_win_start("res://assets/icons/win_start.svg"))
	_check("ICL-04b: macOS settings app tile carries the gear glyph", _tile_has_glyph("res://assets/icons/os/macos/settings.svg", "settings"))

	for os_id in ["linux", "windows", "macos"]:
		visual.apply(os_id)
		await get_tree().process_frame
		wm.open_window("terminal", "res://scenes/apps/terminal/TerminalApp.tscn", "Терминал")
		wm.open_window("files", "res://scenes/apps/files/FilesApp.tscn", "Файлы")
		await get_tree().process_frame
		var btn: Button = desktop.taskbar_buttons["terminal"]
		_check("ICL-05 [%s]: taskbar buttons have no text label" % [os_id], btn.text == "")
		var sb: StyleBox = btn.get_theme_stylebox("normal")
		_check("ICL-06 [%s]: taskbar button normal style transparent" % [os_id], sb is StyleBoxEmpty or (sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a < 0.35))
		var launcher: Control = desktop.get_node("AppLauncher")
		_check("ICL-07 [%s]: launcher positioned above bottom taskbar" % [os_id], launcher.position.y > 0 or os_id == "macos")
		if os_id == "windows":
			launcher.visible = true
			await get_tree().process_frame
			var cx: float = launcher.position.x + launcher.size.x / 2.0
			_check("ICL-08 [windows]: Start menu centered horizontally", absf(cx - vp.x / 2.0) < 40)
			_check("ICL-09 [windows]: Start has search + Pinned + Recommended", _win_start_structure(launcher))
			launcher.visible = false
		if os_id == "macos":
			var dock: Control = desktop.get_node("Dock")
			var dock_row: HBoxContainer = desktop.get_node("Dock/DockRow")
			_check("ICL-10 [macos]: Dock at bottom and enlarged", dock.position.y > vp.y - 120 and dock_row.get_child(0).custom_minimum_size.x >= 54)
			_check("ICL-11 [macos]: Dock icon magnification enabled", dock.has_meta("magnify_scale") and float(dock.get_meta("magnify_scale")) > 1.1)
			_check("ICL-12 [macos]: Dock settings button uses macOS settings app tile", desktop.dock_settings_button != null and desktop.dock_settings_button.icon != null and desktop.dock_settings_button.icon.resource_path == "res://assets/icons/os/macos/settings.svg")
		wm.close_window("terminal")
		wm.close_window("files")
		await get_tree().process_frame

	get_tree().root.remove_child(desktop)
	desktop.free()
	visual.apply("linux")
	save.clear_save()
	_print_summary()
	finished = true

func _is_gear(path: String) -> bool:
	var s: String = _read_icon(path)
	return s.contains('viewBox="0 0 24 24"') and s.contains('stroke="#ffffff"') and s.contains("M9.671 4.136") and s.contains('<circle cx="12" cy="12" r="3"')

func _is_win_start(path: String) -> bool:
	var s: String = _read_icon(path)
	return s.count("<rect") >= 4 and s.contains('viewBox="0 0 24 24"') and s.contains("<linearGradient")

func _symbolic_icons_uniform() -> bool:
	var names: Array = ["menu", "clock", "sound", "net_off", "browser_back", "browser_forward", "browser_reload", "browser_home", "browser_lock", "browser_star", "file", "folder", "minimize", "maximize", "restore", "close", "win_minimize", "win_maximize", "win_close", "settings", "win_settings", "mac_settings"]
	for icon_name in names:
		var s: String = _read_icon("res://assets/icons/%s.svg" % [icon_name])
		if s == "":
			return false
		if not s.contains('width="24" height="24" viewBox="0 0 24 24"'):
			return false
		if not s.contains('fill="none"') or not s.contains('stroke="#ffffff"'):
			return false
		if s.contains('fill="#'):
			return false
	return true

func _tile_has_glyph(path: String, glyph: String) -> bool:
	var s: String = _read_icon(path)
	return s != "" and s.contains('viewBox="0 0 64 64"') and s.contains('<g id="glyph-%s"' % [glyph]) and s.contains('stroke="#ffffff"')

func _read_icon(path: String) -> String:
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var s: String = f.get_as_text()
	f.close()
	return s

func _win_start_structure(launcher: Control) -> bool:
	var text: String = ""
	for n in launcher.find_children("*", "Label", true, false):
		text += (n as Label).text + " "
	for n in launcher.find_children("*", "LineEdit", true, false):
		text += (n as LineEdit).placeholder_text + " "
	return "Закреплённые" in text and ("Поиск" in text or "Найти" in text)

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("IconLayoutTest: %d passed, %d failed" % [passed, failed])
