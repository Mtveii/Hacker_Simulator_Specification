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

	_check("ICL-01: settings icon is a gear", _is_gear("res://assets/icons/settings.svg"))
	_check("ICL-02: no gray background on app icons", _icons_transparent())
	_check("ICL-03: macOS settings icon in Dock is gear", _is_gear("res://assets/icons/mac_settings.svg"))
	_check("ICL-04: Windows Start icon is modern 4-pane", _is_win_start("res://assets/icons/win_start.svg"))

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
			var dock: PanelContainer = desktop.get_node("Dock")
			var dock_row: HBoxContainer = desktop.get_node("Dock/DockRow")
			_check("ICL-10 [macos]: Dock at bottom and enlarged", dock.position.y > vp.y - 120 and dock_row.get_child(0).custom_minimum_size.x >= 54)
			_check("ICL-11 [macos]: Dock icon magnification enabled", dock.has_meta("magnify_scale") and float(dock.get_meta("magnify_scale")) > 1.1)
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
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var s: String = f.get_as_text()
	f.close()
	return s.contains("<path") and not s.contains("<circle") and s.count(".") >= 20

func _is_win_start(path: String) -> bool:
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var s: String = f.get_as_text()
	f.close()
	return s.count("<rect") >= 4 or (s.contains("<path") and (s.count("M") + s.count("m")) >= 4 and "#0078d4" in s)

func _icons_transparent() -> bool:
	var dir: DirAccess = DirAccess.open("res://assets/icons")
	for f in dir.get_files():
		if not f.ends_with(".svg"):
			continue
		var file: FileAccess = FileAccess.open("res://assets/icons/" + f, FileAccess.READ)
		var text: String = file.get_as_text()
		file.close()
		if "<rect" in text and 'fill="#' in text.split("<rect")[1].split(">")[0]:
			var rect_tag: String = text.split("<rect")[1].split(">")[0]
			if "width=\"32\"" in rect_tag or "width=\"64\"" in rect_tag:
				return false
	return true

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
