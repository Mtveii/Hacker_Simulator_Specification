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
	var all_tiles: bool = true
	for os_id in ["linux", "windows", "macos"]:
		for app in ["terminal", "freelance", "browser", "mail", "files", "settings"]:
			var path: String = "res://assets/icons/os/%s/%s.svg" % [os_id, app]
			var f: FileAccess = FileAccess.open(path, FileAccess.READ)
			if f == null:
				all_tiles = false
				continue
			var s: String = f.get_as_text()
			f.close()
			if not s.contains('width="64" height="64" viewBox="0 0 64 64"') or not s.contains('<rect x="4" y="4" width="56" height="56"') or not s.contains('<g id="glyph-') or not s.contains('stroke="#ffffff"'):
				all_tiles = false
			var rx: RegEx = RegEx.new()
			rx.compile("transform=\"([^\"]+)\"")
			var m: RegExMatch = rx.search(s)
			transforms.append(m.get_string(1) if m != null else "NONE")
	_check("POL-01: all OS app icons are 64x64 rounded tiles with a white glyph", all_tiles)
	var unique_transforms: Array = []
	for t in transforms:
		if not t in unique_transforms:
			unique_transforms.append(t)
	_check("POL-02: uniform icon scale/inset across all OS icons", unique_transforms.size() == 1 and unique_transforms[0] == "translate(16 16) scale(1.33334)")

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

	# Window controls must follow the surface they sit on.
	visual.apply("linux")
	await get_tree().process_frame
	var p_linux: OsVisualProfile = OsVisualProfile.get_profile("linux")
	wm.open_window("terminal", "res://scenes/apps/terminal/TerminalApp.tscn", "Терминал")
	await get_tree().process_frame
	var linux_win: AppWindow = wm.get_app_window("terminal")
	_check("POL-09: Linux titlebar controls use dark window_text tint", linux_win.btn_close.get_theme_color("icon_normal_color").is_equal_approx(p_linux.window_text) and linux_win.btn_minimize.get_theme_color("icon_normal_color").is_equal_approx(p_linux.window_text))
	_check("POL-10: Linux close button switches to white glyph on hover", linux_win.btn_close.get_theme_color("icon_hover_color").is_equal_approx(Color.WHITE))
	wm.close_window("terminal")
	await get_tree().process_frame

	# Browser chrome is always light, so its symbolic icons stay dark.
	var browser: BrowserApp = load("res://scenes/apps/browser/BrowserApp.tscn").instantiate()
	get_tree().root.add_child(browser)
	await get_tree().process_frame
	_check("POL-11: browser toolbar icons use dark toolbar tint", browser.btn_back.get_theme_color("icon_normal_color").is_equal_approx(BrowserApp.TOOLBAR_ICON) and browser.security_icon.self_modulate.is_equal_approx(BrowserApp.TOOLBAR_ICON))
	_check("POL-12: browser bookmark icon keeps its accent colors when active", browser.btn_bookmark.get_theme_color("icon_normal_color").is_equal_approx(IconStyle.TILE_TINT))
	get_tree().root.remove_child(browser)
	browser.free()

	visual.apply("windows")
	await get_tree().process_frame
	var p_windows: OsVisualProfile = OsVisualProfile.get_profile("windows")
	wm.open_window("files", "res://scenes/apps/files/FilesApp.tscn", "Файлы")
	await get_tree().process_frame
	var files_app: FilesApp = wm.get_app_content("files") as FilesApp
	var first_item: TreeItem = files_app.tree.get_root().get_first_child() if files_app.tree.get_root() != null else null
	_check("POL-13: Files tree icons tint to window_text on dark theme", first_item != null and first_item.get_icon_modulate(0).is_equal_approx(p_windows.window_text) and files_app.tree.get_theme_constant("icon_max_width") == 18)
	wm.close_window("files")
	await get_tree().process_frame

	# macOS top bar is light: symbolic icons must be dark there, and Dock uses the app tile.
	visual.apply("macos")
	await get_tree().process_frame
	var p_macos: OsVisualProfile = OsVisualProfile.get_profile("macos")
	var mac_start: Button = desktop.get_node("Taskbar/TaskbarRow/BtnAppLauncher") as Button
	var mac_clock: TextureRect = desktop.get_node("Taskbar/TaskbarRow/ClockIcon") as TextureRect
	var mac_vol: TextureRect = desktop.get_node("Taskbar/TaskbarRow/VolumeIndicator") as TextureRect
	_check("POL-14: macOS menu bar icons tinted dark for light bar", mac_start.get_theme_color("icon_normal_color").is_equal_approx(p_macos.taskbar_text) and mac_clock.self_modulate.is_equal_approx(p_macos.taskbar_text) and mac_vol.self_modulate.is_equal_approx(p_macos.taskbar_text))
	_check("POL-15: macOS taskbar settings hidden; Dock uses settings app tile", not desktop.btn_settings.visible and desktop.dock_settings_button != null and desktop.dock_settings_button.icon.resource_path == "res://assets/icons/os/macos/settings.svg")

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
