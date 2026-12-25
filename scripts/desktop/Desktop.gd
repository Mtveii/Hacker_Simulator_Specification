class_name Desktop
extends Control

@onready var save_service: SaveService = get_node("/root/SaveService")
@onready var window_manager: DesktopWindowManager = get_node("/root/DesktopWindowManager")
@onready var app_launcher: AppLauncher = %AppLauncher
@onready var btn_app_launcher: Button = %BtnAppLauncher
@onready var taskbar_row: HBoxContainer = %TaskbarRow

var taskbar_buttons: Dictionary = {} # app_id -> Button

func _ready() -> void:
	btn_app_launcher.pressed.connect(_on_app_launcher_pressed)
	window_manager.connect("window_opened", Callable(self, "_on_window_opened"))
	window_manager.connect("window_closed", Callable(self, "_on_window_closed"))
	window_manager.connect("window_focused", Callable(self, "_on_window_focused"))

func _on_app_launcher_pressed() -> void:
	app_launcher.toggle()

func _on_window_opened(app_id: String, window: Object) -> void:
	var title: String = window.title
	var btn: Button = Button.new()
	btn.text = title
	btn.custom_minimum_size = Vector2(120, 32)
	btn.pressed.connect(func(app_id_captured: String = app_id): _toggle_window(app_id_captured))
	taskbar_row.add_child(btn)
	taskbar_buttons[app_id] = btn
	_update_taskbar_button_style(app_id)

func _on_window_closed(app_id: String) -> void:
	if taskbar_buttons.has(app_id):
		var btn: Button = taskbar_buttons[app_id]
		btn.queue_free()
		taskbar_buttons.erase(app_id)
	# Сохраняем состояние при закрытии окна терминала с активной миссией
	if app_id == "terminal":
		_save_mission_state()

func _on_window_focused(app_id: String) -> void:
	for id in taskbar_buttons.keys():
		_update_taskbar_button_style(id)

func _toggle_window(app_id: String) -> void:
	if not window_manager.is_window_open(app_id):
		return
	if window_manager.is_focused(app_id):
		window_manager.minimize_window(app_id)
	else:
		window_manager.focus_window(app_id)

func _update_taskbar_button_style(app_id: String) -> void:
	if not taskbar_buttons.has(app_id):
		return
	var btn: Button = taskbar_buttons[app_id]
	if window_manager.is_focused(app_id):
		btn.set("theme_overrides/custom_colors/font_color", Color(0.961, 0.620, 0.043, 1))
	else:
		btn.set("theme_overrides/custom_colors/font_color", Color(0.914, 0.918, 0.933, 1))

func _save_mission_state() -> void:
	if save_service.active_mission_id != "":
		var terminal_app: TerminalApp = _get_terminal_app()
		if terminal_app != null and terminal_app.mission_runtime.is_inside_tree():
			var progress: Dictionary = terminal_app.mission_runtime.get_progress()
			save_service.save_mission_state(
				save_service.active_mission_id,
				terminal_app.mission_runtime.current_step_index,
				terminal_app.mission_runtime.variables.duplicate(),
			terminal_app.mission_runtime.completed_step_ids.duplicate()
		)

func _get_terminal_app() -> TerminalApp:
	if window_manager.is_window_open("terminal"):
		var window: AppWindow = window_manager.get_app_window("terminal")
		if window != null:
			var child: Node = window.get_child(0)
			if child is TerminalApp:
				return child as TerminalApp
	return null
