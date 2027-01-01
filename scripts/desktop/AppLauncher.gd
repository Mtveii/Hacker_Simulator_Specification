class_name AppLauncher
extends Control

@onready var window_manager: DesktopWindowManager = get_node("/root/DesktopWindowManager")
@onready var visual_service: VisualThemeService = get_node("/root/VisualThemeService")
@onready var header_label: Label = $LauncherBox/Header
@onready var close_button: Button = $LauncherBox/BtnClose
@onready var menu_box: VBoxContainer = $LauncherBox

var app_list: Array[Dictionary] = [
	{"id": "terminal", "title": "Терминал", "scene": "res://scenes/apps/terminal/TerminalApp.tscn"},
	{"id": "freelance", "title": "Заказы", "scene": "res://scenes/apps/freelance/FreelanceApp.tscn"},
	{"id": "browser", "title": "Браузер", "scene": "res://scenes/apps/browser/BrowserApp.tscn"},
	{"id": "mail", "title": "Почта", "scene": "res://scenes/apps/mail/MailApp.tscn"},
	{"id": "files", "title": "Файлы", "scene": "res://scenes/apps/files/FilesApp.tscn"},
	{"id": "settings", "title": "Настройки", "scene": "res://scenes/apps/settings/SettingsApp.tscn"},
]

var _search: LineEdit = null
var _apps_host: Control = null
var _footer: HBoxContainer = null
var _all_apps_btn: Button = null
var _show_all_apps: bool = false

func _ready() -> void:
	visible = false
	visual_service.visual_profile_changed.connect(func(_id: String): _build_menu())
	_build_menu()

func _build_menu() -> void:
	for child in menu_box.get_children():
		if child.get_meta("dynamic", false):
			child.queue_free()
	var menu: VBoxContainer = %Menu
	for child in menu.get_children():
		child.queue_free()

	var p: OsVisualProfile = OsVisualProfile.get_profile(visual_service.current_profile_id)
	_show_all_apps = false
	_all_apps_btn = null
	custom_minimum_size = p.menu_window_size
	size = p.menu_window_size
	add_theme_stylebox_override("panel", _menu_box(p))

	_search = LineEdit.new()
	_search.placeholder_text = "Поиск приложений, параметров и документов" if p.id == "windows" else "Поиск приложений..."
	_search.custom_minimum_size = Vector2(0, 36)
	_search.set_meta("dynamic", true)
	menu_box.add_child(_search)
	menu_box.move_child(_search, menu.get_index())
	_search.text_changed.connect(func(_t: String): _rebuild_apps())

	if p.id == "windows":
		header_label.text = "Закреплённые"
		close_button.visible = false
		var all_btn: Button = Button.new()
		all_btn.text = "Все приложения  ›"
		all_btn.flat = true
		all_btn.pressed.connect(_toggle_all_apps)
		all_btn.set_meta("dynamic", true)
		menu_box.add_child(all_btn)
		_all_apps_btn = all_btn
		var rec_label: Label = Label.new()
		rec_label.text = "Рекомендации"
		rec_label.add_theme_font_size_override("font_size", 15)
		rec_label.set_meta("dynamic", true)
		menu_box.add_child(rec_label)
		var grid: GridContainer = GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		menu.add_child(grid)
		_apps_host = grid
		_footer = HBoxContainer.new()
		var user: Button = Button.new()
		user.text = "  player"
		user.flat = true
		user.pressed.connect(func(): _open_app("settings", "res://scenes/apps/settings/SettingsApp.tscn"))
		var spacer: Control = Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_footer.add_child(user)
		_footer.add_child(spacer)
		_footer.set_meta("dynamic", true)
		menu_box.add_child(_footer)
	elif p.id == "macos":
		header_label.text = "Приложения"
		close_button.visible = true
		close_button.text = "Готово"
		var grid: GridContainer = GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 14)
		grid.add_theme_constant_override("v_separation", 14)
		menu.add_child(grid)
		_apps_host = grid
	else:
		header_label.text = "Меню приложений"
		close_button.visible = true
		close_button.text = "Закрыть"
		_apps_host = menu

	_rebuild_apps()

func _app_icon(app_id: String) -> Texture2D:
	var p: OsVisualProfile = OsVisualProfile.get_profile(visual_service.current_profile_id)
	var path: String = p.icon_dir + "/" + app_id + ".svg"
	return load(path) if ResourceLoader.exists(path) else null

func _toggle_all_apps() -> void:
	_show_all_apps = not _show_all_apps
	if _all_apps_btn != null:
		_all_apps_btn.text = "‹ Назад" if _show_all_apps else "Все приложения  ›"
	if _search != null:
		_search.text = ""
	_rebuild_apps()

func _rebuild_apps() -> void:
	if _apps_host == null:
		return
	for child in _apps_host.get_children():
		child.queue_free()
	var p: OsVisualProfile = OsVisualProfile.get_profile(visual_service.current_profile_id)
	var detailed: bool = p.id == "windows" and _show_all_apps
	if _apps_host is GridContainer:
		(_apps_host as GridContainer).columns = 2 if detailed else 3
	var query: String = _search.text.strip_edges().to_lower() if _search != null else ""
	for app in app_list:
		if query != "" and not (query in str(app["title"]).to_lower() or query in str(app["id"]).to_lower()):
			continue
		var btn: Button = Button.new()
		btn.text = str(app["title"]) if detailed else ""
		btn.tooltip_text = str(app["title"])
		btn.icon = _app_icon(str(app["id"]))
		btn.flat = true
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		IconStyle.set_button_colors(btn, IconStyle.TILE_TINT)
		var icon_max: int = 0
		if detailed:
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.custom_minimum_size = Vector2(180, 44)
			icon_max = 24
		elif p.id == "linux":
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.custom_minimum_size = Vector2(56, 48)
			icon_max = 32
		elif p.id == "windows":
			btn.custom_minimum_size = Vector2(76, 72)
			icon_max = 44
		else:
			btn.custom_minimum_size = Vector2(84, 88)
			icon_max = 64
		IconStyle.configure_icon_button(btn, icon_max, IconStyle.TILE_TINT)
		_style_launcher_button(btn, p)
		btn.pressed.connect(func(app_id: String = app["id"], scene: String = app["scene"]): _open_app(app_id, scene))
		_apps_host.add_child(btn)

func _style_launcher_button(btn: Button, p: OsVisualProfile) -> void:
	var normal: StyleBoxFlat = _launcher_button_box(Color(0, 0, 0, 0))
	var hover: StyleBoxFlat = _launcher_button_box(Color(p.accent.r, p.accent.g, p.accent.b, 0.16))
	var pressed: StyleBoxFlat = _launcher_button_box(Color(p.accent.r, p.accent.g, p.accent.b, 0.26))
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

func _launcher_button_box(bg: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	return sb

func _menu_box(p: OsVisualProfile) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = p.surface
	sb.border_color = p.accent if p.id == "windows" else p.border
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.corner_radius_top_left = p.corner_radius
	sb.corner_radius_top_right = p.corner_radius
	sb.corner_radius_bottom_left = p.corner_radius
	sb.corner_radius_bottom_right = p.corner_radius
	sb.shadow_size = 8
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.content_margin_left = 14.0
	sb.content_margin_top = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_bottom = 14.0
	return sb

func _get_title(app_id: String) -> String:
	for app in app_list:
		if app["id"] == app_id:
			return app["title"]
	return app_id

func _open_app(app_id: String, scene_path: String) -> void:
	window_manager.open_window(app_id, scene_path, _get_title(app_id))
	window_manager.play_sfx("click")
	hide()

func toggle() -> void:
	visible = not visible
	if visible and _search != null:
		_search.grab_focus()

func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		hide()
		get_viewport().set_input_as_handled()

func _on_btn_close_pressed() -> void:
	hide()
