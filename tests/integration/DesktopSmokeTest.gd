class_name DesktopSmokeTest
extends Node

var passed: int = 0
var failed: int = 0

func _ready() -> void:
	_run_all()
	_print_summary()

func _run_all() -> void:
	var scene_paths: Array[String] = _find_scenes("res://scenes/")
	_check("SMOKE-01: scenes discovered", scene_paths.size() >= 11)
	for path in scene_paths:
		var scene: PackedScene = load(path)
		if scene == null:
			_check("SMOKE-02: load %s" % [path], false)
			continue
		var instance: Node = scene.instantiate()
		_check("SMOKE-02: instantiate %s" % [path], instance != null)
		if instance != null:
			instance.free()

	var desktop_scene: PackedScene = load("res://scenes/desktop/Desktop.tscn")
	var desktop: Node = desktop_scene.instantiate()
	get_tree().root.add_child(desktop)
	var wm: DesktopWindowManager = get_node("/root/DesktopWindowManager")
	var apps: Array = [
		["terminal", "res://scenes/apps/terminal/TerminalApp.tscn"],
		["freelance", "res://scenes/apps/freelance/FreelanceApp.tscn"],
		["browser", "res://scenes/apps/browser/BrowserApp.tscn"],
		["mail", "res://scenes/apps/mail/MailApp.tscn"],
		["files", "res://scenes/apps/files/FilesApp.tscn"],
		["settings", "res://scenes/apps/settings/SettingsApp.tscn"],
	]
	for app in apps:
		wm.open_window(app[0], app[1], app[0], Vector2(500, 360))
		var content: Node = wm.get_app_content(app[0])
		_check("SMOKE-03: %s content attached" % [app[0]], content != null)
		var window: AppWindow = wm.get_app_window(app[0])
		_check("SMOKE-04: %s icon set" % [app[0]], window != null and window.title_icon.texture != null)
	wm.minimize_window("terminal")
	_check("SMOKE-05: minimized window can be restored via focus", not wm.get_app_window("terminal").visible and not wm.is_focused("terminal"))
	wm.focus_window("terminal")
	_check("SMOKE-06: restore brings window back", wm.get_app_window("terminal").visible)
	for app in apps:
		wm.close_window(app[0])
	get_tree().root.remove_child(desktop)
	desktop.free()

func _find_scenes(path: String) -> Array[String]:
	var result: Array[String] = []
	var stack: Array[String] = [path]
	while not stack.is_empty():
		var dir_path: String = stack.pop_back()
		var dir: DirAccess = DirAccess.open(dir_path)
		if dir == null:
			continue
		for sub_dir in dir.get_directories():
			if sub_dir != "." and sub_dir != "..":
				stack.append(dir_path.path_join(sub_dir))
		for f in dir.get_files():
			if f.ends_with(".tscn"):
				result.append(dir_path.path_join(f))
	result.sort()
	return result

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("DesktopSmokeTest: %d passed, %d failed" % [passed, failed])
