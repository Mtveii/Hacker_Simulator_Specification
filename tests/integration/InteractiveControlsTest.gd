class_name InteractiveControlsTest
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
	var desktop: Node = load("res://scenes/desktop/Desktop.tscn").instantiate()
	get_tree().root.add_child(desktop)
	var launcher: Control = desktop.get_node("AppLauncher")
	var settings: Control = load("res://scenes/apps/settings/SettingsApp.tscn").instantiate()
	get_tree().root.add_child(settings)
	await get_tree().process_frame

	for os_id in ["linux", "windows", "macos"]:
		visual.apply(os_id)
		await get_tree().process_frame
		_check("ICT-01 [%s]: every launcher button is wired" % [os_id], _all_buttons_wired(launcher))
		_check("ICT-02 [%s]: every settings sidebar button is wired" % [os_id], _all_buttons_wired(settings.get_node("Shell/Body/Sidebar/SidebarBox/Items")))

	get_tree().root.remove_child(settings)
	settings.free()
	get_tree().root.remove_child(desktop)
	desktop.free()
	visual.apply("linux")
	_print_summary()
	finished = true

func _all_buttons_wired(root: Node) -> bool:
	for child in root.get_children():
		if child is Button and (child as Button).get_signal_connection_list("pressed").is_empty():
			return false
		if not _all_buttons_wired(child):
			return false
	return true

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("InteractiveControlsTest: %d passed, %d failed" % [passed, failed])
