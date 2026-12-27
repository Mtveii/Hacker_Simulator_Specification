class_name AppLauncher
extends Control

@onready var window_manager: DesktopWindowManager = get_node("/root/DesktopWindowManager")
@onready var visual_service: VisualThemeService = get_node("/root/VisualThemeService")
@onready var header_label: Label = $LauncherBox/Header
@onready var close_button: Button = $LauncherBox/BtnClose

var app_list: Array[Dictionary] = [
	{"id": "terminal", "title": "Терминал", "scene": "res://scenes/apps/terminal/TerminalApp.tscn"},
	{"id": "freelance", "title": "Заказы", "scene": "res://scenes/apps/freelance/FreelanceApp.tscn"},
	{"id": "browser", "title": "Браузер", "scene": "res://scenes/apps/browser/BrowserApp.tscn"},
	{"id": "mail", "title": "Почта", "scene": "res://scenes/apps/mail/MailApp.tscn"},
	{"id": "files", "title": "Файлы", "scene": "res://scenes/apps/files/FilesApp.tscn"},
	{"id": "settings", "title": "Настройки", "scene": "res://scenes/apps/settings/SettingsApp.tscn"},
]

func _ready() -> void:
	visible = false
	visual_service.visual_profile_changed.connect(func(_id: String): _build_menu())
	_build_menu()

func _build_menu() -> void:
	var menu: VBoxContainer = %Menu
	for child in menu.get_children():
		child.queue_free()
	var os_id: String = visual_service.current_profile_id
	var p: OsVisualProfile = OsVisualProfile.get_profile(os_id)
	match os_id:
		"windows":
			header_label.text = "Пуск"
			close_button.text = "Закрыть"
			custom_minimum_size = Vector2(320, 320)
			size = Vector2(320, 320)
			position = Vector2(480, 0)
		"macos":
			header_label.text = "Приложения"
			close_button.text = "Готово"
			custom_minimum_size = Vector2(340, 300)
			size = Vector2(340, 300)
			position = Vector2(0, 40)
		_:
			header_label.text = "Меню приложений"
			close_button.text = "Закрыть"
			custom_minimum_size = Vector2(220, 300)
			size = Vector2(220, 300)
			position = Vector2(0, 0)
	add_theme_stylebox_override("panel", _menu_box(p))
	var host: Control = menu
	if os_id == "windows" or os_id == "macos":
		var grid: GridContainer = GridContainer.new()
		grid.columns = 2 if os_id == "windows" else 3
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		menu.add_child(grid)
		host = grid
	for app in app_list:
		var btn: Button = Button.new()
		btn.text = app["title"]
		var icon_path: String = "res://assets/icons/%s.svg" % [app["id"]]
		if ResourceLoader.exists(icon_path):
			btn.icon = load(icon_path)
		if os_id == "linux":
			btn.custom_minimum_size = Vector2(180, 36)
		else:
			btn.custom_minimum_size = Vector2(88, 68)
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
	if visible:
		var menu: VBoxContainer = %Menu
		var first_btn: Control = menu.get_child(0)
		if first_btn is GridContainer and first_btn.get_child_count() > 0:
			first_btn = first_btn.get_child(0)
		if first_btn != null:
			first_btn.grab_focus()

func _on_btn_close_pressed() -> void:
	hide()
