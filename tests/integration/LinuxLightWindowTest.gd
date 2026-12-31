class_name LinuxLightWindowTest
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
	var linux: OsVisualProfile = OsVisualProfile.get_profile("linux")
	_check("LLW-01: Mint window surface is light and text dark", _luma(linux.window_surface) > 0.8 and _luma(linux.window_text) < 0.3)
	_check("LLW-02: Mint theme surface/text use window tokens", linux.surface.is_equal_approx(linux.window_surface) and linux.text.is_equal_approx(linux.window_text))
	_check("LLW-03: Mint terminal stays dark with light text", _luma(linux.terminal_bg) < 0.3 and _luma(linux.terminal_text) > 0.7)

	var window: AppWindow = load("res://scenes/windows/AppWindow.tscn").instantiate()
	get_tree().root.add_child(window)
	await get_tree().process_frame
	for os_id in ["linux", "windows", "macos"]:
		visual.apply(os_id)
		await get_tree().process_frame
		var p: OsVisualProfile = OsVisualProfile.get_profile(os_id)
		var sb: StyleBox = window.get_node("WindowFrame").get_theme_stylebox("panel")
		var frame_ok: bool = sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.is_equal_approx(p.window_surface)
		var title_color: Color = window.title_label.get_theme_color("font_color")
		_check("LLW-04 [%s]: window frame uses window_surface" % [os_id], frame_ok)
		_check("LLW-05 [%s]: title label uses window_text" % [os_id], title_color.is_equal_approx(p.window_text))
		var line_bg: StyleBox = get_tree().root.theme.get_stylebox("normal", "LineEdit")
		_check("LLW-06 [%s]: input fields use window surface" % [os_id], line_bg is StyleBoxFlat and (line_bg as StyleBoxFlat).bg_color.is_equal_approx(p.window_surface))

	get_tree().root.remove_child(window)
	window.free()
	visual.apply("linux")
	_print_summary()
	finished = true

func _luma(c: Color) -> float:
	return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("LinuxLightWindowTest: %d passed, %d failed" % [passed, failed])
