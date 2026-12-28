class_name TaskbarControlsTest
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
	var save: SaveService = get_node("/root/SaveService")
	var wm: DesktopWindowManager = get_node("/root/DesktopWindowManager")
	save.clear_save()
	save.save({"save_version": 1, "terminal_profile": "linux"})
	var desktop: Node = load("res://scenes/desktop/Desktop.tscn").instantiate()
	get_tree().root.add_child(desktop)
	var dock: HBoxContainer = desktop.get_node_or_null("Dock/DockRow")
	_check("TC-01: macOS Dock exists", dock != null)

	for os_id in ["linux", "windows", "macos"]:
		visual.apply(os_id)
		await get_tree().process_frame
		wm.open_window("terminal", "res://scenes/apps/terminal/TerminalApp.tscn", "Терминал")
		wm.open_window("freelance", "res://scenes/apps/freelance/FreelanceApp.tscn", "Заказы")
		await get_tree().process_frame
		var t_btn: Button = desktop.taskbar_buttons.get("terminal")
		var f_btn: Button = desktop.taskbar_buttons.get("freelance")
		_check("TC-02 [%s]: taskbar buttons have app icons" % [os_id], t_btn != null and t_btn.icon != null and f_btn != null and f_btn.icon != null)
		var bar_idx: int = t_btn.get_index()
		var spacer_idx: int = desktop.get_node("Taskbar/TaskbarRow/Spacer").get_index()
		_check("TC-03 [%s]: taskbar buttons placed before spacer / in dock" % [os_id],
			(os_id == "macos" and dock.get_child_count() >= 2) or (os_id != "macos" and bar_idx < spacer_idx))
		_check("TC-04 [%s]: active button uses OS accent" % [os_id], _active_style(os_id, desktop, t_btn, f_btn))

		var win: AppWindow = wm.get_app_window("terminal")
		var btn_close: Button = win.get_node("WindowFrame/FrameBox/Titlebar/BtnClose")
		_check("TC-05 [%s]: window controls match OS side" % [os_id],
			(os_id == "macos" and btn_close.get_index() == 0) or (os_id != "macos" and btn_close.get_index() >= 3))
		_check("TC-06 [%s]: window close icon matches OS" % [os_id], btn_close.icon != null and _icon_matches(os_id, btn_close.icon.resource_path))
		wm.maximize_window("terminal")
		await get_tree().process_frame
		_check("TC-07 [%s]: maximize button switches to restore icon" % [os_id], "restore" in win.btn_maximize.icon.resource_path)
		wm.restore_window("terminal")
		wm.close_window("terminal")
		wm.close_window("freelance")
		await get_tree().process_frame

	get_tree().root.remove_child(desktop)
	desktop.free()
	visual.apply("linux")
	save.clear_save()
	_print_summary()
	finished = true

func _active_style(os_id: String, desktop: Node, t_btn: Button, f_btn: Button) -> bool:
	var p: OsVisualProfile = OsVisualProfile.get_profile(os_id)
	for btn in [t_btn, f_btn]:
		var sb: StyleBox = btn.get_theme_stylebox("normal")
		if sb is StyleBoxFlat and Color((sb as StyleBoxFlat).bg_color.r, (sb as StyleBoxFlat).bg_color.g, (sb as StyleBoxFlat).bg_color.b) == p.accent and (sb as StyleBoxFlat).bg_color.a > 0:
			return true
	return false

func _icon_matches(os_id: String, path: String) -> bool:
	if os_id == "macos":
		return path.contains("mac_close")
	if os_id == "windows":
		return path.contains("win_close") or path.contains("close.svg")
	return path.contains("close.svg")

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("TaskbarControlsTest: %d passed, %d failed" % [passed, failed])
