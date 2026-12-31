class_name ProfileIconRefreshTest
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

	for os_id in ["linux", "windows", "macos"]:
		visual.apply(os_id)
		await get_tree().process_frame
		for app_id in ["terminal", "files"]:
			wm.open_window(app_id, "res://scenes/apps/%s/%sApp.tscn" % [app_id, app_id.capitalize()], app_id)
		await get_tree().process_frame
		for app_id in ["terminal", "files"]:
			var win: AppWindow = wm.get_app_window(app_id)
			var icon_path: String = win.title_icon.texture.resource_path if win.title_icon.texture != null else ""
			var btn: Button = desktop.taskbar_buttons[app_id]
			var btn_path: String = btn.icon.resource_path if btn.icon != null else ""
			_check("PIR [%s/%s]: titlebar icon follows OS" % [os_id, app_id], "os/%s/" % [os_id] in icon_path)
			_check("PIR [%s/%s]: taskbar/dock icon follows OS" % [os_id, app_id], "os/%s/" % [os_id] in btn_path)

	for app_id in wm.get_open_windows():
		wm.close_window(app_id)
	get_tree().root.remove_child(desktop)
	desktop.free()
	visual.apply("linux")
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
	print("ProfileIconRefreshTest: %d passed, %d failed" % [passed, failed])
