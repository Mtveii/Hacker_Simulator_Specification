class_name WindowVisualStateTest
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
	var backup: String = _read_save()
	save.clear_save()
	save.save({"save_version": 1, "terminal_profile": "linux", "settings": {"animations": true}})
	var desktop: Node = load("res://scenes/desktop/Desktop.tscn").instantiate()
	get_tree().root.add_child(desktop)
	await get_tree().process_frame

	wm.open_window("terminal", "res://scenes/apps/terminal/TerminalApp.tscn", "Терминал")
	var window: AppWindow = wm.get_app_window("terminal")
	wm.minimize_window("terminal")
	await get_tree().process_frame
	await get_tree().process_frame
	wm.focus_window("terminal")
	await get_tree().process_frame
	await get_tree().process_frame
	_check("WVS-01: restored window is fully opaque", is_equal_approx(window.modulate.a, 1.0))
	_check("WVS-02: restored window has normal scale", window.scale.is_equal_approx(Vector2.ONE))
	_check("WVS-03: restored window is visible", window.visible)

	visual.apply("macos")
	await get_tree().process_frame
	visual.apply("linux")
	await get_tree().process_frame
	visual.apply("macos")
	await get_tree().process_frame
	var dock_row: HBoxContainer = desktop.get_node("Dock/DockRow")
	var max_connections: int = 0
	for child in dock_row.get_children():
		if child is Button:
			max_connections = maxi(max_connections, (child as Button).get_signal_connection_list("mouse_entered").size())
	_check("WVS-04: dock magnification wired once across profile switches (%d buttons, max %d)" % [dock_row.get_child_count(), max_connections], max_connections == 1)

	wm.minimize_window("terminal")
	await get_tree().process_frame
	await get_tree().process_frame
	wm.focus_window("terminal")
	await get_tree().process_frame
	await get_tree().process_frame
	_check("WVS-05: macOS scale animation resets on restore", window.scale.is_equal_approx(Vector2.ONE) and is_equal_approx(window.modulate.a, 1.0))

	visual.apply("linux")
	await get_tree().process_frame
	for app_id in wm.get_open_windows():
		wm.close_window(app_id)
	get_tree().root.remove_child(desktop)
	desktop.free()
	_restore_save(backup)
	_print_summary()
	finished = true

func _read_save() -> String:
	var f: FileAccess = FileAccess.open("user://save.json", FileAccess.READ)
	if f == null:
		return ""
	var text: String = f.get_as_text()
	f.close()
	return text

func _restore_save(backup: String) -> void:
	var f: FileAccess = FileAccess.open("user://save.json", FileAccess.WRITE)
	if f != null:
		f.store_string(backup)
		f.close()

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("WindowVisualStateTest: %d passed, %d failed" % [passed, failed])
