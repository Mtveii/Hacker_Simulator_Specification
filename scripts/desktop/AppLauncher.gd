class_name AppLauncher
extends Control

@onready var window_manager: DesktopWindowManager = get_node("/root/DesktopWindowManager")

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
	_build_menu()

func _build_menu() -> void:
	var menu: VBoxContainer = %Menu
	for child in menu.get_children():
		if child is Button:
			child.queue_free()
	for app in app_list:
		var btn: Button = Button.new()
		btn.text = app["title"]
		var icon_path: String = "res://assets/icons/%s.svg" % [app["id"]]
		if ResourceLoader.exists(icon_path):
			btn.icon = load(icon_path)
		btn.custom_minimum_size = Vector2(180, 36)
		btn.pressed.connect(func(app_id: String = app["id"], scene: String = app["scene"]): _open_app(app_id, scene))
		menu.add_child(btn)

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
		var first_btn: Button = %Menu.get_child(0)
		if first_btn != null:
			first_btn.grab_focus()

func _on_btn_close_pressed() -> void:
	hide()
