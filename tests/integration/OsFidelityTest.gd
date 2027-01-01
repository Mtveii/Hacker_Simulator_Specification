class_name OsFidelityTest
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
	save.clear_save()
	save.save({"save_version": 1, "terminal_profile": "linux"})

	var settings: Control = load("res://scenes/apps/settings/SettingsApp.tscn").instantiate()
	get_tree().root.add_child(settings)
	settings.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	settings.size = Vector2(820, 560)
	await get_tree().process_frame
	await get_tree().process_frame
	_check("FID-01: settings window larger", settings.custom_minimum_size.x >= 720 and settings.custom_minimum_size.y >= 480)
	_check("FID-02: settings has sidebar", settings.get_node_or_null("Shell/Body/Sidebar") != null)
	_check("FID-03: settings has content section", settings.get_node_or_null("Shell/Body/Content") != null)
	_check("FID-04: sidebar labels differ per OS", await _sidebar_varies(settings, visual))
	_check("FID-05: settings title differs per OS", await _title_varies(settings, visual))
	_check("FID-06: settings content has appearance controls", settings.get_node_or_null("Shell/Body/Content/Scroll/Sections/Effects/AnimationCheck") != null)

	var colors: Dictionary = {}
	for os_id in ["linux", "windows", "macos"]:
		var p: OsVisualProfile = OsVisualProfile.get_profile(os_id)
		colors[os_id] = p.accent
		_check("FID-07 [%s]: animation profile defined" % [os_id], p.anim_open_seconds > 0.0 and p.anim_name != "")
	_check("FID-08: accent colors authentic per OS", colors["linux"] != colors["windows"] and colors["windows"] != colors["macos"])

	var desktop: Node = load("res://scenes/desktop/Desktop.tscn").instantiate()
	get_tree().root.add_child(desktop)
	await get_tree().process_frame
	visual.apply("macos")
	await get_tree().process_frame
	_check("FID-09: macOS menu bar has Finder item", "Finder" in (desktop.get_node("Taskbar/TaskbarRow/BtnAppLauncher") as Button).tooltip_text)
	_check("FID-10: macOS Dock uses magnification", desktop.get_node("Dock").has_meta("magnification"))

	get_tree().root.remove_child(settings)
	settings.free()
	get_tree().root.remove_child(desktop)
	desktop.free()
	visual.apply("linux")
	save.clear_save()
	_print_summary()
	finished = true

func _sidebar_varies(settings: Control, visual: VisualThemeService) -> bool:
	var seen: Array = []
	for os_id in ["linux", "windows", "macos"]:
		visual.apply(os_id)
		await get_tree().process_frame
		var labels: Array = []
		for child in settings.get_node("Shell/Body/Sidebar/SidebarBox/Items").get_children():
			if child is Button or child is Label:
				labels.append(child.text)
		seen.append("|".join(labels))
	return seen[0] != seen[1] and seen[1] != seen[2]

func _title_varies(settings: Control, visual: VisualThemeService) -> bool:
	var seen: Array = []
	for os_id in ["linux", "windows", "macos"]:
		visual.apply(os_id)
		await get_tree().process_frame
		seen.append(settings.get_node("Shell/Header/HeaderRow/Title").text)
	return seen[0] != seen[1] and seen[1] != seen[2]

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("OsFidelityTest: %d passed, %d failed" % [passed, failed])
