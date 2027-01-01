class_name DockMagnifyTest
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
	save.save({"save_version": 1, "terminal_profile": "macos"})
	visual.apply("macos")
	var desktop: Node = load("res://scenes/desktop/Desktop.tscn").instantiate()
	get_tree().root.add_child(desktop)
	await get_tree().process_frame

	for app in ["terminal", "freelance", "browser", "mail", "files", "settings"]:
		var path: String = "res://assets/icons/os/macos/%s.svg" % [app]
		var f: FileAccess = FileAccess.open(path, FileAccess.READ)
		if f == null:
			_check("DMG-01 [%s]: icon exists" % [app], false)
			continue
		var s: String = f.get_as_text()
		f.close()
		_check("DMG-01 [%s]: macOS app icon is a valid rounded tile" % [app], s.contains('width="64" height="64" viewBox="0 0 64 64"') and s.contains('<rect x="4" y="4" width="56" height="56"') and s.contains('<g id="glyph-'))

	for app in ["terminal", "freelance", "browser"]:
		wm.open_window(app, "res://scenes/apps/%s/%sApp.tscn" % [app, app.capitalize()], app)
	await get_tree().process_frame
	var dock_row: HBoxContainer = desktop.get_node("Dock/DockRow")
	_check("DMG-02: dock has buttons", dock_row.get_child_count() >= 3)
	var base_size: Vector2 = dock_row.get_child(0).custom_minimum_size
	_check("DMG-03: base dock icon size", base_size.x >= 48)

	var hovered: Button = dock_row.get_child(1) as Button
	var neighbor: Button = dock_row.get_child(2) as Button
	var far: Button = dock_row.get_child(0) as Button
	hovered.emit_signal("mouse_entered")
	await get_tree().create_timer(0.22).timeout
	var h_w: float = hovered.custom_minimum_size.x
	var n_w: float = neighbor.custom_minimum_size.x
	var f_w: float = far.custom_minimum_size.x
	_check("DMG-04: hovered icon grows ~30px wide", h_w - base_size.x >= 24 and h_w - base_size.x <= 40)
	_check("DMG-05: hovered icon grows ~30px tall", hovered.custom_minimum_size.y - base_size.y >= 24)
	_check("DMG-06: neighbor grows less than hovered", n_w > base_size.x and n_w < h_w)
	_check("DMG-07: distance-2 neighbor grows less or equal", f_w <= n_w)
	hovered.emit_signal("mouse_exited")
	await get_tree().create_timer(0.22).timeout
	_check("DMG-08: size restores on exit", absf(hovered.custom_minimum_size.x - base_size.x) < 1.0)

	for app in ["terminal", "freelance", "browser"]:
		wm.close_window(app)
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
	print("DockMagnifyTest: %d passed, %d failed" % [passed, failed])
