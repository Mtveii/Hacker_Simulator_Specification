class_name OsSpecificAuditTest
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
	var pseudo: TerminalPseudoCommand = TerminalPseudoCommand.new()

	for os_id in ["linux", "windows", "macos"]:
		visual.apply(os_id)
		await get_tree().process_frame
		var p: OsVisualProfile = OsVisualProfile.get_profile(os_id)
		_check("OSA-01 [%s]: theme text color follows OS" % [os_id], get_tree().root.theme.get_color("text", "Control") == p.text)
		_check("OSA-02 [%s]: theme accent follows OS" % [os_id], get_tree().root.theme.get_color("accent", "Control") == p.accent)

		# OS-specific terminal commands
		var help_out: String = str(pseudo.handle("help", os_id).get("stdout", ""))
		_check("OSA-03 [%s]: help mentions OS shell" % [os_id], p.short_name.to_lower() in help_out.to_lower() or os_id in help_out.to_lower())
		var cmd: String = ""
		var expected: String = ""
		match os_id:
			"windows":
				cmd = "ipconfig"
				expected = "Windows IP Configuration"
			"macos":
				cmd = "sw_vers"
				expected = "ProductName:"
			_:
				cmd = "ip addr"
				expected = "eth0"
		var r: Dictionary = pseudo.handle(cmd, os_id)
		_check("OSA-04 [%s]: '%s' output realistic (%s)" % [os_id, cmd, expected], r.get("handled", false) and expected in str(r.get("stdout", "")))

	# Desktop / launcher / settings / windows per OS
	var desktop: Node = load("res://scenes/desktop/Desktop.tscn").instantiate()
	get_tree().root.add_child(desktop)
	await get_tree().process_frame
	var launcher: Node = desktop.get_node("AppLauncher")
	var settings: Node = load("res://scenes/apps/settings/SettingsApp.tscn").instantiate()
	get_tree().root.add_child(settings)
	await get_tree().process_frame
	var wm: DesktopWindowManager = get_node("/root/DesktopWindowManager")

	var seen_launcher_headers: Array = []
	var seen_settings_titles: Array = []
	var seen_win_control_sides: Array = []
	var seen_content_colors: Array = []
	for os_id in ["linux", "windows", "macos"]:
		visual.apply(os_id)
		await get_tree().process_frame
		seen_launcher_headers.append(str(launcher.get_node("LauncherBox/Header").text))
		seen_settings_titles.append(str(settings.get_node("Shell/Header/HeaderRow/Title").text))
		var tscn: PackedScene = load("res://scenes/windows/AppWindow.tscn")
		var win: AppWindow = tscn.instantiate()
		get_tree().root.add_child(win)
		await get_tree().process_frame
		seen_win_control_sides.append(win.get_node("WindowFrame/FrameBox/Titlebar/BtnClose").get_index())
		var freelance: Control = load("res://scenes/apps/freelance/FreelanceApp.tscn").instantiate()
		get_tree().root.add_child(freelance)
		freelance.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		freelance.size = Vector2(760, 480)
		await get_tree().process_frame
		await get_tree().process_frame
		seen_content_colors.append(str(freelance.get_node("HSplit/CardPanel/ScrollContainer/CardContainer/CardHint").get_theme_color("font_color")))
		var _layout_ok: bool = _check_layout(freelance)
		_check("OSA-05 [%s]: freelance layout fits" % [os_id], _layout_ok)
		get_tree().root.remove_child(freelance)
		freelance.free()
		get_tree().root.remove_child(win)
		win.free()

	_check("OSA-06: launcher differs per OS", seen_launcher_headers[0] != seen_launcher_headers[1] and seen_launcher_headers[1] != seen_launcher_headers[2])
	_check("OSA-07: settings title differs per OS", seen_settings_titles[0] != seen_settings_titles[1] and seen_settings_titles[1] != seen_settings_titles[2])
	_check("OSA-08: window control sides differ per OS", seen_win_control_sides[2] != seen_win_control_sides[0])
	_check("OSA-09: accent color propagates to app content", seen_content_colors[0] != seen_content_colors[1] and seen_content_colors[1] != seen_content_colors[2])

	get_tree().root.remove_child(settings)
	settings.free()
	get_tree().root.remove_child(desktop)
	desktop.free()
	visual.apply("linux")
	save.clear_save()
	_print_summary()
	finished = true

func _check_layout(node: Control) -> bool:
	node.size = Vector2(760, 480)
	for child in node.find_children("*", "Control", true, false):
		var c: Control = child as Control
		if c.size.x > node.size.x + 2 or c.size.y > node.size.y + 2:
			return false
	return true

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("OsSpecificAuditTest: %d passed, %d failed" % [passed, failed])
