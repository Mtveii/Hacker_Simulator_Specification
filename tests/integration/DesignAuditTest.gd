class_name DesignAuditTest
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

	var apps: Array = [
		["terminal", "res://scenes/apps/terminal/TerminalApp.tscn", "Терминал"],
		["freelance", "res://scenes/apps/freelance/FreelanceApp.tscn", "Заказы"],
		["browser", "res://scenes/apps/browser/BrowserApp.tscn", "Браузер"],
		["mail", "res://scenes/apps/mail/MailApp.tscn", "Почта"],
		["files", "res://scenes/apps/files/FilesApp.tscn", "Файлы"],
		["settings", "res://scenes/apps/settings/SettingsApp.tscn", "Настройки"],
	]
	for os_id in ["linux", "windows", "macos"]:
		visual.apply(os_id)
		await get_tree().process_frame
		var p: OsVisualProfile = OsVisualProfile.get_profile(os_id)
		var launcher: Control = desktop.get_node("AppLauncher")
		_check("DA [%s]: launcher keeps declared size" % [os_id], absf(launcher.size.x - p.menu_window_size.x) < 2 and absf(launcher.size.y - p.menu_window_size.y) < 2)
		_check("DA [%s]: theme text/accent from OS" % [os_id], get_tree().root.theme != null and get_tree().root.theme.get_color("text", "Control") == p.text and get_tree().root.theme.get_color("accent", "Control") == p.accent)
		for a in apps:
			wm.open_window(a[0], a[1], a[2])
		await get_tree().process_frame
		await get_tree().process_frame
		var all_ok: bool = true
		var detail: String = ""
		for a in apps:
			var win: AppWindow = wm.get_app_window(a[0])
			var content: Control = wm.get_app_content(a[0])
			if win.size.x < 400 or win.size.y < 300 or content.size.x <= 0 or content.size.y <= 0:
				all_ok = false
				detail += " " + a[0]
			var titlebar: HBoxContainer = win.get_node("WindowFrame/FrameBox/Titlebar")
			for c in titlebar.get_children():
				if c is Control and (c.size.x > titlebar.size.x + 2 or c.size.y > titlebar.size.y + 2):
					all_ok = false
					detail += " overflow:" + a[0]
		_check("DA [%s]: all 6 windows within geometry %s" % [os_id, detail], all_ok)
		var dock: Control = desktop.get_node("Dock")
		if os_id == "macos":
			_check("DA [macos]: Dock compact and fixed", dock.size.y > 56 and dock.size.y < 90)
		for a in apps:
			wm.close_window(a[0])
		await get_tree().process_frame

	_check("DA-ICON: all app icons exist and non-empty", _icons_ok())
	_check("DA-ICON: 64x64 rounded tiles on a uniform grid", _icons_uniform())
	_check("DA-UI: no neon/matrix colors", _no_neon())

	get_tree().root.remove_child(desktop)
	desktop.free()
	visual.apply("linux")
	save.clear_save()
	_print_summary()
	finished = true

func _icons_ok() -> bool:
	for os_id in ["linux", "windows", "macos"]:
		for app in ["terminal", "freelance", "browser", "mail", "files", "settings"]:
			var f: FileAccess = FileAccess.open("res://assets/icons/os/%s/%s.svg" % [os_id, app], FileAccess.READ)
			if f == null or f.get_as_text().length() < 100:
				return false
			f.close()
	return true

func _icons_uniform() -> bool:
	var transforms: Array = []
	for os_id in ["linux", "windows", "macos"]:
		for app in ["terminal", "freelance", "browser", "mail", "files", "settings"]:
			var f: FileAccess = FileAccess.open("res://assets/icons/os/%s/%s.svg" % [os_id, app], FileAccess.READ)
			if f == null:
				return false
			var s: String = f.get_as_text()
			f.close()
			if not s.contains('width="64" height="64" viewBox="0 0 64 64"') or not s.contains('<rect x="4" y="4" width="56" height="56"') or not s.contains('<g id="glyph-') or not s.contains('stroke="#ffffff"'):
				return false
			var rx: RegEx = RegEx.new()
			rx.compile("transform=\"([^\"]+)\"")
			var m: RegExMatch = rx.search(s)
			transforms.append(m.get_string(1) if m != null else "NONE")
	return transforms.size() == 18 and transforms.all(func(t): return t == transforms[0])

func _no_neon() -> bool:
	var c: Color = get_tree().root.theme.get_color("accent_orange", "Control")
	return not (c.g > 0.9 and c.r < 0.2 and c.b < 0.2)

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("DesignAuditTest: %d passed, %d failed" % [passed, failed])
