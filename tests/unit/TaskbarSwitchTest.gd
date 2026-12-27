class_name TaskbarSwitchTest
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

	wm.open_window("terminal", "res://scenes/apps/terminal/TerminalApp.tscn", "Терминал")
	wm.open_window("freelance", "res://scenes/apps/freelance/FreelanceApp.tscn", "Заказы")
	await get_tree().process_frame

	for os_id in ["macos", "windows", "linux", "macos", "linux", "windows", "macos"]:
		visual.apply(os_id)
		await get_tree().process_frame
		var ok: bool = true
		for app_id in ["terminal", "freelance"]:
			var btn: Button = desktop.taskbar_buttons[app_id]
			var correct_parent: Node = desktop.get_node("Dock/DockRow") if os_id == "macos" else desktop.get_node("Taskbar/TaskbarRow")
			if btn.get_parent() != correct_parent:
				ok = false
		_check("TSW: switch to %s reparents buttons cleanly" % [os_id], ok)

	wm.close_window("terminal")
	wm.close_window("freelance")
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
	print("TaskbarSwitchTest: %d passed, %d failed" % [passed, failed])
