class_name UiScaleTest
extends Node

var passed: int = 0
var failed: int = 0
var finished: bool = false

func is_test_finished() -> bool:
	return finished

func _ready() -> void:
	_run_all()

func _run_all() -> void:
	var settings: SettingsApp = load("res://scenes/apps/settings/SettingsApp.tscn").instantiate()
	get_tree().root.add_child(settings)
	await get_tree().process_frame
	var root: Window = get_tree().root
	settings.ui_scale_slider.value = 150.0
	_check("UIS-01: 150% enlarges UI", is_equal_approx(root.content_scale_factor, 1.5))
	settings.ui_scale_slider.value = 80.0
	_check("UIS-02: 80% shrinks UI", is_equal_approx(root.content_scale_factor, 0.8))
	settings.ui_scale_slider.value = 100.0
	_check("UIS-03: 100% keeps neutral scale", is_equal_approx(root.content_scale_factor, 1.0))
	get_tree().root.remove_child(settings)
	settings.free()

	var clean: bool = true
	for os_id in OsVisualProfile.get_ids():
		var p: OsVisualProfile = OsVisualProfile.get_profile(os_id)
		if p.menu_label != p.menu_label.strip_edges():
			clean = false
		for item in p.sidebar_items:
			if str(item) != str(item).strip_edges():
				clean = false
	_check("UIS-04: OS profile labels have no stray whitespace", clean)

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
	print("UiScaleTest: %d passed, %d failed" % [passed, failed])
