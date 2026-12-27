class_name Desktop
extends Control

@onready var save_service: SaveService = get_node("/root/SaveService")
@onready var window_manager: DesktopWindowManager = get_node("/root/DesktopWindowManager")
@onready var visual_service: VisualThemeService = get_node("/root/VisualThemeService")
@onready var app_launcher: AppLauncher = %AppLauncher
@onready var btn_app_launcher: Button = %BtnAppLauncher
@onready var taskbar_row: HBoxContainer = %TaskbarRow
@onready var clock_label: Label = $Taskbar/TaskbarRow/ClockLabel
@onready var btn_settings: Button = $Taskbar/TaskbarRow/BtnSettings

var taskbar_buttons: Dictionary = {}

func _ready() -> void:
	btn_app_launcher.pressed.connect(_on_app_launcher_pressed)
	btn_settings.pressed.connect(_on_settings_pressed)
	window_manager.connect("window_opened", Callable(self, "_on_window_opened"))
	window_manager.connect("window_closed", Callable(self, "_on_window_closed"))
	window_manager.connect("window_focused", Callable(self, "_on_window_focused"))
	window_manager.connect("window_minimized", Callable(self, "_on_window_focused"))
	window_manager.connect("window_restored", Callable(self, "_on_window_focused"))
	_update_clock()
	var timer: Timer = Timer.new()
	timer.wait_time = 30.0
	timer.timeout.connect(_update_clock)
	add_child(timer)
	timer.start()
	window_manager.set_sfx_volume(float(save_service.settings.get("volume", 50.0)))
	visual_service.visual_profile_changed.connect(func(_id: String): _apply_visual())
	_apply_visual()

func _apply_visual() -> void:
	var p: OsVisualProfile = OsVisualProfile.get_profile(visual_service.current_profile_id)
	var bg: TextureRect = $Background as TextureRect
	bg.texture = load(visual_service.get_wallpaper())
	var taskbar: PanelContainer = $Taskbar as PanelContainer
	var row: HBoxContainer = %TaskbarRow
	var launcher: PanelContainer = %AppLauncher
	btn_app_launcher.text = p.menu_label
	btn_app_launcher.icon = load(p.menu_icon)
	btn_settings.text = p.settings_label
	taskbar.add_theme_stylebox_override("panel", _make_bar_style(p.taskbar_bg))
	var btn_h: int = 18 if p.taskbar_position == "top" else 24
	btn_app_launcher.custom_minimum_size = Vector2(90, btn_h)
	btn_settings.custom_minimum_size = Vector2(110, btn_h)
	match p.taskbar_position:
		"top":
			taskbar.custom_minimum_size = Vector2(0, 40)
			taskbar.set_anchors_preset(Control.PRESET_TOP_WIDE)
			taskbar.offset_left = 0.0
			taskbar.offset_top = 0.0
			taskbar.offset_right = 0.0
			taskbar.offset_bottom = 40.0
			row.add_theme_constant_override("separation", 14)
			$Taskbar/TaskbarRow/LeftPad.visible = false
			$Taskbar/TaskbarRow/RightPad.visible = false
			$Taskbar/TaskbarRow/Spacer.visible = true
			launcher.position = Vector2(0, 40)
		"bottom_center":
			taskbar.custom_minimum_size = Vector2(0, 48)
			taskbar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
			taskbar.offset_left = 0.0
			taskbar.offset_top = -48.0
			taskbar.offset_right = 0.0
			taskbar.offset_bottom = 0.0
			$Taskbar/TaskbarRow/LeftPad.visible = true
			$Taskbar/TaskbarRow/RightPad.visible = true
			$Taskbar/TaskbarRow/Spacer.visible = false
			launcher.position = Vector2(0, 0)
		_:
			taskbar.custom_minimum_size = Vector2(0, 44)
			taskbar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
			taskbar.offset_left = 0.0
			taskbar.offset_top = -44.0
			taskbar.offset_right = 0.0
			taskbar.offset_bottom = 0.0
			$Taskbar/TaskbarRow/LeftPad.visible = false
			$Taskbar/TaskbarRow/RightPad.visible = false
			$Taskbar/TaskbarRow/Spacer.visible = true
			launcher.position = Vector2(0, 0)
	window_manager.set_taskbar_height(40 if p.taskbar_position == "top" else (48 if p.taskbar_position == "bottom_center" else 44))

func _make_bar_style(bg: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 1.0
	sb.content_margin_bottom = 1.0
	return sb

func _update_clock() -> void:
	var now: Dictionary = Time.get_datetime_dict_from_system()
	clock_label.text = "%02d:%02d" % [int(now.get("hour", 0)), int(now.get("minute", 0))]

func _on_app_launcher_pressed() -> void:
	window_manager.play_sfx("click")
	app_launcher.toggle()

func _on_settings_pressed() -> void:
	window_manager.play_sfx("click")
	window_manager.open_window("settings", "res://scenes/apps/settings/SettingsApp.tscn", "Настройки", Vector2(420, 360))

func _on_window_opened(app_id: String, window: Object) -> void:
	var btn: Button = Button.new()
	btn.text = str(window.title)
	btn.custom_minimum_size = Vector2(120, 32)
	btn.pressed.connect(func(captured_id: String = app_id): _toggle_window(captured_id))
	taskbar_row.add_child(btn)
	taskbar_buttons[app_id] = btn
	_update_taskbar_button_style(app_id)

func _on_window_closed(app_id: String) -> void:
	if taskbar_buttons.has(app_id):
		var btn: Button = taskbar_buttons[app_id]
		taskbar_buttons.erase(app_id)
		btn.queue_free()
	if app_id == "terminal":
		_save_mission_state()

func _on_window_focused(app_id: String) -> void:
	for id in taskbar_buttons.keys():
		_update_taskbar_button_style(id)

func _toggle_window(app_id: String) -> void:
	if not window_manager.is_window_open(app_id):
		return
	window_manager.play_sfx("click")
	var window: AppWindow = window_manager.get_app_window(app_id)
	if window_manager.is_focused(app_id) and window.visible:
		window_manager.minimize_window(app_id)
	else:
		window_manager.focus_window(app_id)

func _update_taskbar_button_style(app_id: String) -> void:
	if not taskbar_buttons.has(app_id):
		return
	var btn: Button = taskbar_buttons[app_id]
	if window_manager.is_focused(app_id):
		btn.add_theme_color_override("font_color", Color(0.961, 0.62, 0.043, 1))
	else:
		btn.add_theme_color_override("font_color", Color(0.914, 0.918, 0.933, 1))

func _save_mission_state() -> void:
	if save_service.active_mission_id != "":
		var terminal_app: TerminalApp = _get_terminal_app()
		if terminal_app != null and terminal_app.mission_runtime.is_inside_tree():
			save_service.save_mission_state(
				save_service.active_mission_id,
				terminal_app.mission_runtime.current_step_index,
				terminal_app.mission_runtime.variables.duplicate(),
				terminal_app.mission_runtime.completed_step_ids.duplicate()
			)

func _get_terminal_app() -> TerminalApp:
	if window_manager.is_window_open("terminal"):
		var window: AppWindow = window_manager.get_app_window("terminal")
		if window != null and window.content_area != null and window.content_area.get_child_count() > 0:
			return window.content_area.get_child(0) as TerminalApp
	return null
