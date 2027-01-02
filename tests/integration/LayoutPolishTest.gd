class_name LayoutPolishTest
extends Node

## Regressions for the spacing/inset/proportion audit: launcher content fits its
## declared window, shell controls stay square, app panels keep consistent
## padding and no app opens with clipped content.

var passed: int = 0
var failed: int = 0
var finished: bool = false

func is_test_finished() -> bool:
	return finished

func _ready() -> void:
	_run_all()

func _buttons(parent: Node) -> Array:
	var out: Array = []
	for child in parent.get_children():
		if child is Button and (child as Button).visible:
			out.append(child)
	return out

func _sb_margins_ok(panel: Control, style_name: String, min_margin: float) -> bool:
	var sb: StyleBox = panel.get_theme_stylebox(style_name)
	if sb == null:
		return false
	return (sb.content_margin_left >= min_margin - 0.01 and sb.content_margin_right >= min_margin - 0.01
		and sb.content_margin_top >= min_margin - 0.01 and sb.content_margin_bottom >= min_margin - 0.01)

func _run_all() -> void:
	var visual: VisualThemeService = get_node("/root/VisualThemeService")
	var wm: DesktopWindowManager = get_node("/root/DesktopWindowManager")
	var save: SaveService = get_node("/root/SaveService")
	save.clear_save()
	save.save({"save_version": 1, "terminal_profile": "linux"})
	var desktop: Node = load("res://scenes/desktop/Desktop.tscn").instantiate()
	get_tree().root.add_child(desktop)
	await get_tree().process_frame

	var theme: Theme = get_tree().root.theme
	_check("LP-01: spacing scale is 4/8/12/16/24/32",
		theme.get_constant("spacing_xs", "Control") == 4 and theme.get_constant("spacing_s", "Control") == 8
		and theme.get_constant("spacing_m", "Control") == 12 and theme.get_constant("spacing_l", "Control") == 16
		and theme.get_constant("spacing_xl", "Control") == 24 and theme.get_constant("spacing_xxl", "Control") == 32)
	_check("LP-02: button/control scale constants exposed",
		theme.get_constant("button_height_compact", "Control") == 28
		and theme.get_constant("button_height_standard", "Control") == 32
		and theme.get_constant("button_height_primary", "Control") == 36
		and theme.get_constant("icon_button_size", "Control") == 32
		and theme.get_constant("content_padding", "Control") == 12)

	var vp: Vector2 = get_viewport().get_visible_rect().size
	for os_id in ["linux", "windows", "macos"]:
		visual.apply(os_id)
		await get_tree().process_frame
		await get_tree().process_frame
		var p: OsVisualProfile = OsVisualProfile.get_profile(os_id)
		var launcher: AppLauncher = desktop.get_node("AppLauncher")
		launcher.visible = true
		await get_tree().process_frame
		await get_tree().process_frame
		var box: VBoxContainer = launcher.get_node("LauncherBox")
		var panel_sb: StyleBox = launcher.get_theme_stylebox("panel")
		_check("LP-03 [%s]: launcher has 14px inset" % os_id,
			panel_sb != null and is_equal_approx(panel_sb.content_margin_left, 14.0)
			and is_equal_approx(panel_sb.content_margin_top, 14.0)
			and is_equal_approx(panel_sb.content_margin_right, 14.0)
			and is_equal_approx(panel_sb.content_margin_bottom, 14.0))
		_check("LP-04 [%s]: launcher content fits declared size" % os_id,
			box.get_combined_minimum_size().x <= box.size.x + 1.0
			and box.get_combined_minimum_size().y <= box.size.y + 1.0
			and absf(box.size.x - (p.menu_window_size.x - 28.0)) < 1.5
			and absf(box.size.y - (p.menu_window_size.y - 28.0)) < 1.5)
		var search: LineEdit = null
		for ch in box.get_children():
			if ch is LineEdit:
				search = ch as LineEdit
		_check("LP-05 [%s]: search is 32px and spans content" % os_id,
			search != null and absf(search.size.y - 32.0) < 1.5 and search.size.x >= box.size.x - 1.0)

		var menu: VBoxContainer = launcher.get_node("LauncherBox/Menu")
		var close_btn: Button = launcher.get_node("LauncherBox/BtnClose")
		var app_buttons: Array = []
		if os_id == "linux":
			app_buttons = _buttons(menu)
			var rows_ok: bool = app_buttons.size() == 6
			for b in app_buttons:
				if absf(b.size.y - 40.0) > 1.5 or b.icon_alignment != HORIZONTAL_ALIGNMENT_LEFT or b.text == "":
					rows_ok = false
			_check("LP-06 [linux]: six 40px menu rows with labels", rows_ok)
			_check("LP-07 [linux]: close button compact right-aligned",
				close_btn.visible and absf(close_btn.size.x - 100.0) < 1.5 and absf(close_btn.size.y - 32.0) < 1.5
				and absf(close_btn.position.x + close_btn.size.x - box.size.x) < 2.0)
		elif os_id == "windows":
			var grid: GridContainer = menu.get_child(0) as GridContainer
			app_buttons = _buttons(grid)
			var tiles_ok: bool = grid.columns == 6 and app_buttons.size() == 6
			for b in app_buttons:
				if absf(b.size.x - 72.0) > 1.5 or absf(b.size.y - 72.0) > 1.5 or b.text != "":
					tiles_ok = false
			_check("LP-06 [windows]: six 72x72 pinned tiles in 6 columns", tiles_ok)
			var all_btn: Button = null
			for b in _buttons(box):
				if str(b.text).begins_with("Все приложения"):
					all_btn = b
			_check("LP-07 [windows]: All apps button compact 160x32",
				all_btn != null and absf(all_btn.size.x - 160.0) < 1.5 and absf(all_btn.size.y - 32.0) < 1.5)
			launcher.call("_toggle_all_apps")
			await get_tree().process_frame
			var dgrid: GridContainer = menu.get_child(0) as GridContainer
			var dbuttons: Array = _buttons(dgrid)
			var detailed_ok: bool = dgrid.columns == 3 and dbuttons.size() == 6
			for b in dbuttons:
				if absf(b.size.x - 160.0) > 1.5 or absf(b.size.y - 40.0) > 1.5 or b.text == "":
					detailed_ok = false
			_check("LP-08 [windows]: detailed list 3 cols 160x40 labelled", detailed_ok)
			_check("LP-09 [windows]: detailed view keeps declared launcher size",
				box.get_combined_minimum_size().x <= box.size.x + 1.0
				and box.get_combined_minimum_size().y <= box.size.y + 1.0
				and absf(launcher.size.x - p.menu_window_size.x) < 1.5 and absf(launcher.size.y - p.menu_window_size.y) < 1.5)
			launcher.call("_toggle_all_apps")
			await get_tree().process_frame
		else:
			var grid: GridContainer = menu.get_child(0) as GridContainer
			app_buttons = _buttons(grid)
			var tiles_ok: bool = grid.columns == 4 and app_buttons.size() == 6
			for b in app_buttons:
				if absf(b.size.x - 84.0) > 1.5 or absf(b.size.y - 84.0) > 1.5:
					tiles_ok = false
			_check("LP-06 [macos]: six 84x84 tiles in 4 columns", tiles_ok)
			_check("LP-07 [macos]: grid has centered remainder spacers",
				grid.get_child_count() == 8 and _buttons(grid).size() == 6)
			_check("LP-08 [macos]: Done button compact right-aligned",
				close_btn.visible and absf(close_btn.size.x - 100.0) < 1.5 and absf(close_btn.size.y - 32.0) < 1.5
				and absf(close_btn.position.x + close_btn.size.x - box.size.x) < 2.0)
		_check("LP-10 [%s]: launcher popup stays on screen" % os_id,
			launcher.position.x >= -1.0 and launcher.position.y >= -1.0
			and launcher.position.x + launcher.size.x <= vp.x + 1.0
			and launcher.position.y + launcher.size.y <= vp.y + 1.0)
		launcher.visible = false
		await get_tree().process_frame

		var btn_launcher: Button = desktop.get_node("Taskbar/TaskbarRow/BtnAppLauncher")
		var btn_settings: Button = desktop.get_node("Taskbar/TaskbarRow/BtnSettings")
		var expect_tile: float = 24.0 if os_id == "macos" else 40.0
		_check("LP-11 [%s]: taskbar icon buttons square %.0fpx" % [os_id, expect_tile],
			is_equal_approx(btn_launcher.custom_minimum_size.x, expect_tile)
			and is_equal_approx(btn_launcher.custom_minimum_size.y, expect_tile)
			and absf(btn_launcher.size.x - btn_launcher.size.y) < 1.0
			and is_equal_approx(btn_settings.custom_minimum_size.x, expect_tile)
			and is_equal_approx(btn_settings.custom_minimum_size.y, expect_tile)
			and btn_launcher.icon_alignment == HORIZONTAL_ALIGNMENT_CENTER
			and btn_launcher.vertical_icon_alignment == VERTICAL_ALIGNMENT_CENTER)

		var dock: Control = desktop.get_node("Dock")
		_check("LP-12 [%s]: Dock height 64 and 6px bottom margin" % os_id,
			absf(dock.size.y - 64.0) < 2.0 and absf(dock.position.y + dock.size.y - (vp.y - 6.0)) < 2.0)
		if os_id == "macos":
			var dock_btn: Button = desktop.dock_settings_button
			_check("LP-13 [macos]: Dock centered, compact, square 56px settings icon",
				dock.visible and dock_btn != null and dock_btn.visible
				and absf(dock.size.x - 76.0) < 2.0
				and absf(dock.get_global_rect().get_center().x - vp.x / 2.0) < 2.0
				and is_equal_approx(dock_btn.custom_minimum_size.x, 56.0)
				and is_equal_approx(dock_btn.custom_minimum_size.y, 56.0)
				and absf(dock_btn.size.x - dock_btn.size.y) < 1.0)
		else:
			_check("LP-13 [%s]: Dock hidden and collapsed when unused" % os_id,
				not dock.visible
				and (desktop.dock_settings_button == null or not desktop.dock_settings_button.visible)
				and absf(dock.size.x - 20.0) < 2.0)

		wm.open_window("terminal", "res://scenes/apps/terminal/TerminalApp.tscn", "Терминал")
		await get_tree().process_frame
		await get_tree().process_frame
		var win: AppWindow = wm.get_app_window("terminal")
		var titlebar: HBoxContainer = win.get_node("WindowFrame/FrameBox/Titlebar")
		var expected_btn: Vector2 = Vector2(28, 28) if os_id == "macos" else (Vector2(46, 32) if os_id == "windows" else Vector2(32, 32))
		_check("LP-14 [%s]: titlebar 32px, controls %s" % [os_id, str(expected_btn)],
			absf(titlebar.size.y - 32.0) < 1.5
			and win.btn_close.custom_minimum_size.is_equal_approx(expected_btn)
			and win.btn_minimize.custom_minimum_size.is_equal_approx(expected_btn)
			and win.btn_maximize.custom_minimum_size.is_equal_approx(expected_btn)
			and absf(win.btn_close.size.y - expected_btn.y) < 1.5)
		if os_id == "macos":
			_check("LP-15 [macos]: traffic lights on the left in order",
				win.btn_close.get_index() == 0 and win.btn_minimize.get_index() == 1 and win.btn_maximize.get_index() == 2)
			_check("LP-16 [macos]: Dock grows with open window",
				absf(dock.size.x - 140.0) < 2.0 and absf(dock.size.y - 64.0) < 2.0)
		else:
			_check("LP-15 [%s]: caption controls on the right" % os_id,
				win.btn_close.get_index() >= 3 and win.btn_close.get_index() == titlebar.get_child_count() - 2)
		var label: Label = win.title_label
		_check("LP-17 [%s]: title label ellipsizes within titlebar" % os_id,
			label.clip_text and label.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS
			and label.position.x >= 0.0 and label.position.x + label.size.x <= titlebar.size.x + 0.5
			and label.position.y >= -0.5 and label.position.y + label.size.y <= titlebar.size.y + 0.5)
		var overflow: bool = false
		for ch in titlebar.get_children():
			if ch is Control and (ch as Control).visible:
				var c: Control = ch as Control
				if c.position.x + c.size.x > titlebar.size.x + 1.0 or c.position.x < -0.5:
					overflow = true
		_check("LP-18 [%s]: titlebar children stay inside titlebar" % os_id, not overflow)
		wm.close_window("terminal")
		await get_tree().process_frame
		await get_tree().process_frame
		if os_id == "macos":
			_check("LP-19 [macos]: Dock shrinks back after close", absf(dock.size.x - 76.0) < 2.0)

	visual.apply("linux")
	await get_tree().process_frame
	await get_tree().process_frame

	var apps: Array = [
		["browser", "res://scenes/apps/browser/BrowserApp.tscn", "Браузер"],
		["freelance", "res://scenes/apps/freelance/FreelanceApp.tscn", "Заказы"],
		["files", "res://scenes/apps/files/FilesApp.tscn", "Файлы"],
		["mail", "res://scenes/apps/mail/MailApp.tscn", "Почта"],
		["settings", "res://scenes/apps/settings/SettingsApp.tscn", "Настройки"],
	]
	for a in apps:
		wm.open_window(a[0], a[1], a[2])
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame

	# Settings: opens at content minimum so nothing inside the scroll is clipped.
	var settings_win: AppWindow = wm.get_app_window("settings")
	var settings: Control = wm.get_app_content("settings")
	var s_min: Vector2 = settings.get_combined_minimum_size()
	_check("LP-20: Settings keeps FID-01 minimum 720x480",
		settings.custom_minimum_size.x >= 720.0 and settings.custom_minimum_size.y >= 480.0)
	_check("LP-21: Settings window opens big enough for its content",
		settings_win.size.x >= settings_win.min_size.x - 0.5 and settings_win.size.y >= settings_win.min_size.y - 0.5
		and settings_win.min_size.x >= s_min.x + 2.0 - 0.5 and settings_win.min_size.y >= s_min.y + 34.0 - 0.5
		and settings.size.x >= s_min.x - 0.5 and settings.size.y >= s_min.y - 0.5)
	_check("LP-22: Settings header/sidebar/content have inset margins",
		_sb_margins_ok(settings.get_node("Shell/Header"), "panel", 12.0)
		and _sb_margins_ok(settings.get_node("Shell/Body/Sidebar"), "panel", 12.0)
		and _sb_margins_ok(settings.get_node("Shell/Body/Content"), "panel", 16.0))
	var header_panel: Control = settings.get_node("Shell/Header")
	var header_row: Control = settings.get_node("Shell/Header/HeaderRow")
	var title_lbl: Label = settings.get_node("Shell/Header/HeaderRow/Title")
	_check("LP-23: Settings header title and row fit without clipping",
		title_lbl.size.x >= title_lbl.get_combined_minimum_size().x - 0.5
		and absf(header_row.size.x - (header_panel.size.x - 32.0)) < 1.5
		and title_lbl.size.x + 8.0 <= header_row.size.x
		and header_panel.size.y >= header_row.get_combined_minimum_size().y + 23.0)
	var profile_sel: Control = settings.get_node("Shell/Body/Content/Scroll/Sections/Appearance/ProfileSelect")
	var wallpaper_sel: Control = settings.get_node("Shell/Body/Content/Scroll/Sections/Appearance/WallpaperSelect")
	var btn_apply: Button = settings.get_node("Shell/Body/Content/Scroll/Sections/Appearance/BtnApplyProfile")
	var anim_check: CheckButton = settings.get_node("Shell/Body/Content/Scroll/Sections/Effects/AnimationCheck")
	var vol: Control = settings.get_node("Shell/Body/Content/Scroll/Sections/Audio/VolumeSlider")
	var ui_scale: Control = settings.get_node("Shell/Body/Content/Scroll/Sections/Audio/UiScaleSlider")
	_check("LP-24: Settings selects are compact 320x32",
		profile_sel.size.x >= 319.5 and profile_sel.size.x <= 336.0 and absf(profile_sel.size.y - 32.0) < 1.5
		and wallpaper_sel.size.x >= 319.5 and wallpaper_sel.size.x <= 336.0 and absf(wallpaper_sel.size.y - 32.0) < 1.5)
	_check("LP-25: Settings Apply button compact 140x36",
		btn_apply.size.x >= 139.5 and btn_apply.size.x <= 156.0 and absf(btn_apply.size.y - 36.0) < 1.5)
	_check("LP-26: Settings toggle visible and sliders bounded",
		anim_check.size.x >= 319.5 and anim_check.size.x <= 336.0 and absf(anim_check.size.y - 32.0) < 1.5
		and anim_check.has_theme_icon_override("checked") and anim_check.has_theme_icon_override("unchecked")
		and vol.size.x >= 359.5 and vol.size.x <= 376.0
		and ui_scale.size.x >= 359.5 and ui_scale.size.x <= 376.0)
	var settings_content: Control = settings.get_node("Shell/Body/Content")
	var sections: Control = settings.get_node("Shell/Body/Content/Scroll/Sections")
	_check("LP-27: Settings controls stay inside content column",
		settings_content.size.x >= 400.0
		and profile_sel.position.x + profile_sel.size.x <= sections.size.x + 0.5
		and vol.position.x + vol.size.x <= sections.size.x + 0.5)

	# Mail: 12px frame padding, split fits, labels ellipsize, buttons compact.
	var mail_win: AppWindow = wm.get_app_window("mail")
	var mail: Control = wm.get_app_content("mail")
	var mail_split: HSplitContainer = mail.get_node("HSplit")
	_check("LP-30: Mail split padded 12px and fits content",
		absf(mail_split.position.x - 12.0) < 1.5 and absf(mail_split.position.y - 12.0) < 1.5
		and mail_split.size.x <= mail.size.x - 23.0
		and mail_split.get_combined_minimum_size().x <= mail_split.size.x + 0.5
		and mail_split.get_combined_minimum_size().y <= mail_split.size.y + 0.5)
	_check("LP-31: Mail window minimum covers split columns",
		mail_win.min_size.x >= mail_split.get_combined_minimum_size().x + 24.0 + 2.0 - 0.5
		and mail_win.custom_minimum_size.x >= mail_split.get_combined_minimum_size().x + 24.0 + 2.0 - 0.5
		and mail.size.x >= mail_split.get_combined_minimum_size().x + 24.0 - 0.5)
	mail.call("_on_mail_selected", 0)
	await get_tree().process_frame
	await get_tree().process_frame
	var list_panel: Control = mail_split.get_child(0)
	var view_panel: Control = mail_split.get_child(1)
	var open_btn: Button = mail.get_node("HSplit/ViewPanel/BtnOpenTerminal")
	var sender: Label = mail.get_node("HSplit/ViewPanel/ViewHeader/ViewSender")
	var subject: Label = mail.get_node("HSplit/ViewPanel/ViewHeader/ViewSubject")
	var date_lbl: Label = mail.get_node("HSplit/ViewPanel/ViewHeader/ViewDate")
	_check("LP-32: Mail columns split content without overflow",
		list_panel.size.x >= 239.5 and view_panel.size.x >= 359.5
		and list_panel.size.x + view_panel.size.x <= mail_split.size.x + 0.5)
	_check("LP-33: Mail header labels ellipsize",
		sender.clip_text and subject.clip_text and date_lbl.clip_text
		and sender.size.x >= 148.0 - 0.5 and subject.size.x >= 80.0 - 0.5 and date_lbl.size.x >= 112.0 - 0.5
		and mail.get_node("HSplit/ViewPanel/ViewHeader").size.x <= view_panel.size.x + 0.5)
	_check("LP-34: Mail Open Terminal button compact and left aligned",
		absf(open_btn.size.x - 186.0) < 2.0 and absf(open_btn.size.y - 32.0) < 1.5
		and open_btn.size.x < view_panel.size.x * 0.6)
	var links: Array = _buttons(mail.get_node("HSplit/ViewPanel/ViewLinks"))
	var links_ok: bool = true
	for b in links:
		if b.size.x > 190.0 or b.size.y > 34.0 or b.alignment != HORIZONTAL_ALIGNMENT_LEFT:
			links_ok = false
	_check("LP-35: Mail links stay compact left-aligned buttons", links_ok)

	# Files and Freelance share the same padded split layout.
	var files: Control = wm.get_app_content("files")
	var files_split: HSplitContainer = files.get_node("HSplit")
	_check("LP-40: Files split padded 12px and fits",
		absf(files_split.position.x - 12.0) < 1.5 and absf(files_split.position.y - 12.0) < 1.5
		and files_split.size.x <= files.size.x - 23.0
		and files_split.get_combined_minimum_size().x <= files_split.size.x + 0.5
		and files_split.get_combined_minimum_size().y <= files_split.size.y + 0.5
		and (files.get_node("HSplit/ViewPanel/ViewPath") as Label).clip_text)
	var freelance: Control = wm.get_app_content("freelance")
	var free_split: HSplitContainer = freelance.get_node("HSplit")
	_check("LP-41: Freelance split padded 12px and fits",
		absf(free_split.position.x - 12.0) < 1.5 and absf(free_split.position.y - 12.0) < 1.5
		and free_split.size.x <= freelance.size.x - 23.0
		and free_split.get_combined_minimum_size().x <= free_split.size.x + 0.5
		and free_split.get_combined_minimum_size().y <= free_split.size.y + 0.5)
	var accept: Button = freelance.get_node("HSplit/CardPanel/ScrollContainer/CardContainer/BtnBox/BtnAccept")
	var start_btn: Button = freelance.get_node("HSplit/CardPanel/ScrollContainer/CardContainer/BtnBox/BtnStartTerminal")
	_check("LP-42: Freelance action buttons equal compact 186x32",
		accept.custom_minimum_size.is_equal_approx(Vector2(186, 32)) and start_btn.custom_minimum_size.is_equal_approx(Vector2(186, 32))
		and absf(accept.size.x - start_btn.size.x) < 1.0 and absf(accept.size.y - 32.0) < 1.5
		and absf(accept.size.x - 186.0) < 2.0)

	# Browser toolbar: square 32px icon buttons and 8/6 toolbar padding.
	var browser: Control = wm.get_app_content("browser")
	var tool_row: HBoxContainer = browser.get_node("ChromeUI/Toolbar/ToolRow")
	var toolbar: PanelContainer = browser.get_node("ChromeUI/Toolbar")
	var tb_ok: bool = true
	for n in ["BtnBack", "BtnForward", "BtnRefresh", "BtnHome", "BtnBookmark"]:
		var b: Button = tool_row.get_node(n)
		if not b.custom_minimum_size.is_equal_approx(Vector2(32, 32)) or absf(b.size.x - b.size.y) > 1.0 or absf(b.size.x - 32.0) > 1.5:
			tb_ok = false
	_check("LP-50: Browser toolbar icon buttons are 32x32 squares", tb_ok)
	var tb_sb: StyleBox = toolbar.get_theme_stylebox("panel")
	_check("LP-51: Browser toolbar uses 8x6 padding",
		tb_sb != null and is_equal_approx(tb_sb.content_margin_left, 8.0) and is_equal_approx(tb_sb.content_margin_right, 8.0)
		and is_equal_approx(tb_sb.content_margin_top, 6.0) and is_equal_approx(tb_sb.content_margin_bottom, 6.0))
	var addr: LineEdit = tool_row.get_node("AddressBar")
	_check("LP-52: Browser address bar is 32px high", absf(addr.size.y - 32.0) < 1.5 and addr.size.x >= 140.0)

	# No open app may be smaller than its own content minimum plus window chrome.
	var fit_ok: bool = true
	for a in apps:
		var win: AppWindow = wm.get_app_window(a[0])
		var content: Control = wm.get_app_content(a[0])
		var content_min: Vector2 = content.get_combined_minimum_size()
		if content_min.x > 0.0 and (win.size.x < content_min.x + 2.0 - 0.5 or win.min_size.x < content_min.x + 2.0 - 0.5):
			fit_ok = false
		if content_min.y > 0.0 and (win.size.y < content_min.y + 34.0 - 0.5 or win.min_size.y < content_min.y + 34.0 - 0.5):
			fit_ok = false
	_check("LP-60: every app window fits its content minimum", fit_ok)

	for a in apps:
		wm.close_window(a[0])
	await get_tree().process_frame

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
	print("LayoutPolishTest: %d passed, %d failed" % [passed, failed])
