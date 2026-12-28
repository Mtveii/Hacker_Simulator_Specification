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
var _footer: Label = null

func _ready() -> void:
	visible = false
	visual_service.visual_profile_changed.connect(func(_id: String): _build_menu())
	_build_menu()

func _build_menu() -> void:
	var menu: VBoxContainer = %Menu
	for child in menu.get_children():
		child.queue_free()
	if _search != null and is_instance_valid(_search):
		_search.queue_free()
	if _footer != null and is_instance_valid(_footer):
		_footer.queue_free()
	var os_id: String = visual_service.current_profile_id
	var p: OsVisualProfile = OsVisualProfile.get_profile(os_id)
	match os_id:
		"windows":
			header_label.text = "Пуск"
			close_button.text = "Закрыть"
			custom_minimum_size = Vector2(360, 420)
			size = Vector2(360, 420)
			position = Vector2(780, 0)
		"macos":
			header_label.text = "Приложения"
			close_button.text = "Готово"
			custom_minimum_size = Vector2(380, 360)
			size = Vector2(380, 360)
			position = Vector2(0, 40)
		_:
			header_label.text = "Меню приложений"
			close_button.text = "Закрыть"
			custom_minimum_size = Vector2(300, 400)
			size = Vector2(300, 400)
			position = Vector2(0, 0)
	add_theme_stylebox_override("panel", _menu_box(p))

	_search = LineEdit.new()
	_search.placeholder_text = "Поиск приложений..."
	_search.custom_minimum_size = Vector2(0, 32)
	menu_box.add_child(_search)
	menu_box.move_child(_search, menu.get_index())
	_search.text_changed.connect(func(_t: String): _rebuild_apps())

	var host: Control = menu
	if os_id == "windows" or os_id == "macos":
		var grid: GridContainer = GridContainer.new()
		grid.columns = 2 if os_id == "windows" else 3
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		menu.add_child(grid)
		host = grid
	_rebuild_apps(host)

	_footer = Label.new()
	_footer.text = "player@workstation   ⏻ Завершить сеанс" if os_id != "macos" else "Профиль: player   ⏻ Завершить сеанс"
	_footer.add_theme_font_size_override("font_size", 12)
	menu_box.add_child(_footer)

func _rebuild_apps(host: Control = null) -> void:
	var menu: VBoxContainer = %Menu
	if host == null:
		for child in menu.get_children():
			if child is Button:
				child.queue_free()
		for grid in menu.get_children():
			if grid is GridContainer:
				for b in grid.get_children():
					b.queue_free()
		host = menu
		var grids: Array = menu.get_children().filter(func(c): return c is GridContainer)
		if not grids.is_empty():
			host = grids[0]
	var os_id: String = visual_service.current_profile_id
	var query: String = _search.text.strip_edges().to_lower() if _search != null else ""
	for app in app_list:
		if query != "" and not (query in str(app["title"]).to_lower() or query in str(app["id"]).to_lower()):
			continue
		var btn: Button = Button.new()
		btn.text = app["title"]
		var icon_path: String = "res://assets/icons/%s.svg" % [app["id"]]
		if ResourceLoader.exists(icon_path):
			btn.icon = load(icon_path)
		if os_id == "linux":
			btn.custom_minimum_size = Vector2(220, 38)
		else:
			btn.custom_minimum_size = Vector2(96, 72)
		btn.pressed.connect(func(app_id: String = app["id"], scene: String = app["scene"]): _open_app(app_id, scene))
		host.add_child(btn)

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
	sb.shadow_size = 6
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.content_margin_left = 10.0
	sb.content_margin_top = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_bottom = 10.0
	return sb

func _get_title(app_id: String) -> String:
	for app in app_list:
		if app["id"] == app_id:
			return app["title"]
	return app_id

func _open_app(app_id: String, scene_path: String) -> void:
	var title: String = _get_title(app_id)
	window_manager.open_window(app_id, scene_path, title)
	window_manager.play_sfx("click")
	hide()

func toggle() -> void:
	visible = not visible
	if visible and _search != null:
		_search.grab_focus()

func _on_btn_close_pressed() -> void:
	hide()
