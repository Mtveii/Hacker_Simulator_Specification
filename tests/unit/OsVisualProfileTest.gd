class_name OsVisualProfileTest
extends Node

var passed: int = 0
var failed: int = 0
var finished: bool = false

func is_test_finished() -> bool:
	return finished

func _ready() -> void:
	_run_all()

func _run_all() -> void:
	_check("OSV-01: three OS profiles defined", OsVisualProfile.get_ids().size() == 3)
	for id in ["linux", "windows", "macos"]:
		var p: OsVisualProfile = OsVisualProfile.get_profile(id)
		_check("OSV-02 [%s]: distinct tokens" % [id],
			p.id == id and p.wallpaper != "" and p.accent != Color(0, 0, 0, 0)
			and p.menu_label != "" and p.taskbar_position != "" and p.window_controls_side != "")

	var linux: OsVisualProfile = OsVisualProfile.get_profile("linux")
	var windows: OsVisualProfile = OsVisualProfile.get_profile("windows")
	var macos: OsVisualProfile = OsVisualProfile.get_profile("macos")
	_check("OSV-03: wallpapers distinct", linux.wallpaper != windows.wallpaper and windows.wallpaper != macos.wallpaper)
	_check("OSV-04: taskbar positions", linux.taskbar_position == "bottom_left" and windows.taskbar_position == "bottom_center" and macos.taskbar_position == "top")
	_check("OSV-05: macOS window controls on left", macos.window_controls_side == "left" and linux.window_controls_side == "right" and windows.window_controls_side == "right")

	var svc: VisualThemeService = get_node("/root/VisualThemeService")
	var save: SaveService = get_node("/root/SaveService")
	save.clear_save()
	svc.apply("windows")
	await get_tree().process_frame
	_check("OSV-06: apply changes live theme", svc.current_profile_id == "windows" and get_tree().root.theme != null)
	var desktop: Node = load("res://scenes/desktop/Desktop.tscn").instantiate()
	get_tree().root.add_child(desktop)
	await get_tree().process_frame
	var bg: TextureRect = desktop.get_node("Background") as TextureRect
	_check("OSV-07: desktop wallpaper follows OS", bg.texture != null and windows.wallpaper in bg.texture.resource_path)
	_check("OSV-08: menu label follows OS", "Пуск" in (desktop.get_node("Taskbar/TaskbarRow/BtnAppLauncher") as Button).text or "Start" in (desktop.get_node("Taskbar/TaskbarRow/BtnAppLauncher") as Button).text)

	svc.apply("macos")
	await get_tree().process_frame
	_check("OSV-09: macOS switches wallpaper and menu bar", macos.wallpaper in (desktop.get_node("Background") as TextureRect).texture.resource_path and (desktop.get_node("Taskbar") as Control).anchor_top == 0.0)

	get_tree().root.remove_child(desktop)
	desktop.free()
	svc.apply("linux")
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
	print("OsVisualProfileTest: %d passed, %d failed" % [passed, failed])
