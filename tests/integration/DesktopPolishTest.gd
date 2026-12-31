class_name DesktopPolishTest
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

	var net: TextureRect = desktop.get_node_or_null("Taskbar/TaskbarRow/NetIndicator") as TextureRect
	var volume: TextureRect = desktop.get_node_or_null("Taskbar/TaskbarRow/VolumeIndicator") as TextureRect
	_check("DP-01: system area has network and volume indicators", net != null and volume != null and net.texture != null and volume.texture != null and net.tooltip_text != "" and volume.tooltip_text != "")

	visual.apply("windows")
	await get_tree().process_frame
	var launcher: AppLauncher = desktop.get_node("AppLauncher")
	var all_btn: Button = null
	for child in launcher.get_node("LauncherBox").get_children():
		if child is Button and "Все приложения" in (child as Button).text or (child is Button and "Назад" in (child as Button).text):
			all_btn = child as Button
	if all_btn != null:
		var before_text: String = all_btn.text
		all_btn.pressed.emit()
		await get_tree().process_frame
		var first_app: Button = _first_app_button(launcher)
		_check("DP-02: All apps toggles to detailed view", launcher.get("_show_all_apps") == true and all_btn.text != before_text and first_app != null and first_app.text != "")
		all_btn.pressed.emit()
		await get_tree().process_frame
		var first_tile: Button = _first_app_button(launcher)
		_check("DP-03: All apps returns to pinned tiles", launcher.get("_show_all_apps") == false and first_tile != null and first_tile.text == "")
	else:
		_check("DP-02: All apps toggles to detailed view", false)
		_check("DP-03: All apps returns to pinned tiles", false)

	visual.apply("macos")
	await get_tree().process_frame
	var dock_row: HBoxContainer = desktop.get_node("Dock/DockRow")
	var dock_settings: Button = null
	for child in dock_row.get_children():
		if child is Button and "settings" in (child as Button).icon.resource_path:
			dock_settings = child as Button
	_check("DP-04: macOS Dock shows Settings icon", dock_settings != null and dock_settings.visible and not dock_settings.get_signal_connection_list("pressed").is_empty())
	if dock_settings != null:
		dock_settings.pressed.emit()
		_check("DP-05: Dock Settings opens Settings window", wm.is_window_open("settings"))
		wm.close_window("settings")

	visual.apply("linux")
	await get_tree().process_frame
	var dock_settings_linux: Button = null
	for child in dock_row.get_children():
		if child is Button and "settings" in (child as Button).icon.resource_path:
			dock_settings_linux = child as Button
	_check("DP-06: Dock Settings hidden outside macOS", dock_settings_linux == null or not dock_settings_linux.visible)

	get_tree().root.remove_child(desktop)
	desktop.free()
	_print_summary()
	finished = true

func _first_app_button(root: Node) -> Button:
	for child in root.get_children():
		if child is Button and not (child as Button).is_queued_for_deletion():
			return child as Button
		var found: Button = _first_app_button(child)
		if found != null:
			return found
	return null

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("DesktopPolishTest: %d passed, %d failed" % [passed, failed])
