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
@onready var dock: Control = $Dock
@onready var dock_row: HBoxContainer = $Dock/DockRow

const DOCK_TILE: float = 56.0
const DOCK_HEIGHT: float = 64.0
const DOCK_MARGIN_BOTTOM: float = 6.0
const DOCK_PADDING_H: float = 10.0
const DOCK_PADDING_V: float = 4.0
const TASKBAR_BUTTON_SIZE: float = 40.0
const MENU_BAR_HEIGHT: float = 28.0

var taskbar_buttons: Dictionary = {}
var dock_settings_button: Button = null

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
	_update_system_area()

func _update_system_area() -> void:
	var net: TextureRect = $Taskbar/TaskbarRow/NetIndicator
	var volume: TextureRect = $Taskbar/TaskbarRow/VolumeIndicator
	if net != null:
		net.tooltip_text = "Внешняя сеть отключена (локальная среда)"
	if volume != null:
		volume.tooltip_text = "Громкость: %d%%" % [int(save_service.settings.get("volume", 50.0))]

func _gui_input(event: InputEvent) -> void:
	if app_launcher.visible and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		app_launcher.hide()

func _apply_visual() -> void:
	var p: OsVisualProfile = OsVisualProfile.get_profile(visual_service.current_profile_id)
	var bg: TextureRect = $Background as TextureRect
	bg.texture = load(visual_service.get_wallpaper())
	var taskbar: PanelContainer = $Taskbar as PanelContainer
	var row: HBoxContainer = %TaskbarRow
	var launcher: Control = %AppLauncher
	btn_app_launcher.text = ""
	btn_app_launcher.icon = load(p.menu_icon)
	btn_settings.text = ""
	btn_settings.icon = load("res://assets/icons/mac_settings.svg" if p.id == "macos" else ("res://assets/icons/win_settings.svg" if p.id == "windows" else "res://assets/icons/settings.svg"))
	btn_settings.tooltip_text = p.settings_label
	btn_app_launcher.tooltip_text = ("Меню приложений" if p.id == "linux" else ("Finder" if p.id == "macos" else "Пуск"))
	var is_top: bool = p.taskbar_position == "top"
	taskbar.add_theme_stylebox_override("panel", _make_bar_style(p.taskbar_bg, 8.0, 0.0 if is_top else 2.0))
	btn_app_launcher.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	btn_settings.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	var hover_bar: StyleBoxFlat = _bar_button_style(Color(1, 1, 1, 0.14) if _is_dark(p.taskbar_bg) else Color(0, 0, 0, 0.08))
	var pressed_bar: StyleBoxFlat = _bar_button_style(Color(1, 1, 1, 0.22) if _is_dark(p.taskbar_bg) else Color(0, 0, 0, 0.14))
	var bar_btn_size: float = 24.0 if is_top else TASKBAR_BUTTON_SIZE
	var bar_icon: int = 16 if is_top else 20
	for b in [btn_app_launcher, btn_settings]:
		b.add_theme_stylebox_override("hover", hover_bar)
		b.add_theme_stylebox_override("pressed", pressed_bar)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2(bar_btn_size, bar_btn_size)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		IconStyle.configure_icon_button(b, bar_icon, p.taskbar_text)
	var clock_icon: TextureRect = $Taskbar/TaskbarRow/ClockIcon
	var net_icon: TextureRect = $Taskbar/TaskbarRow/NetIndicator
	var volume_icon: TextureRect = $Taskbar/TaskbarRow/VolumeIndicator
	IconStyle.set_indicator(clock_icon, p.taskbar_text)
	IconStyle.set_indicator(net_icon, p.taskbar_text)
	IconStyle.set_indicator(volume_icon, p.taskbar_text)
	var indicator_size: float = 16.0 if is_top else 18.0
	clock_icon.custom_minimum_size = Vector2(indicator_size, indicator_size)
	net_icon.custom_minimum_size = Vector2(16, 16)
	volume_icon.custom_minimum_size = Vector2(16, 16)
	for indicator in [clock_icon, net_icon, volume_icon]:
		indicator.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	clock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	clock_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	clock_label.add_theme_font_size_override("font_size", 12 if is_top else 13)
	var vp: Vector2 = get_viewport_rect().size
	var bar_height: float = MENU_BAR_HEIGHT if is_top else (48.0 if p.taskbar_position == "bottom_center" else 44.0)
	var max_h: float = vp.y - bar_height - 32.0
	var menu_size: Vector2 = Vector2(minf(p.menu_window_size.x, vp.x - 24.0), minf(p.menu_window_size.y, max_h))
	launcher.custom_minimum_size = menu_size
	launcher.size = menu_size
	match p.menu_placement:
		"bottom_center":
			launcher.position = Vector2((vp.x - menu_size.x) / 2.0, vp.y - 48.0 - menu_size.y)
		"center":
			launcher.position = Vector2((vp.x - menu_size.x) / 2.0, (vp.y - menu_size.y) / 2.0)
		_:
			launcher.position = Vector2(0, vp.y - 44.0 - menu_size.y)
	match p.taskbar_position:
		"top":
			taskbar.custom_minimum_size = Vector2(0, MENU_BAR_HEIGHT)
			taskbar.set_anchors_preset(Control.PRESET_TOP_WIDE)
			taskbar.offset_left = 0.0
			taskbar.offset_top = 0.0
			taskbar.offset_right = 0.0
			taskbar.offset_bottom = MENU_BAR_HEIGHT
			row.add_theme_constant_override("separation", 8)
			$Taskbar/TaskbarRow/LeftPad.visible = false
			$Taskbar/TaskbarRow/RightPad.visible = false
			$Taskbar/TaskbarRow/Spacer.visible = true
		"bottom_center":
			taskbar.custom_minimum_size = Vector2(0, 48)
			taskbar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
			taskbar.offset_left = 0.0
			taskbar.offset_top = -48.0
			taskbar.offset_right = 0.0
			taskbar.offset_bottom = 0.0
			row.add_theme_constant_override("separation", 8)
			$Taskbar/TaskbarRow/LeftPad.visible = true
			$Taskbar/TaskbarRow/RightPad.visible = true
			$Taskbar/TaskbarRow/Spacer.visible = false
		_:
			taskbar.custom_minimum_size = Vector2(0, 44)
			taskbar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
			taskbar.offset_left = 0.0
			taskbar.offset_top = -44.0
			taskbar.offset_right = 0.0
			taskbar.offset_bottom = 0.0
			row.add_theme_constant_override("separation", 6)
			$Taskbar/TaskbarRow/LeftPad.visible = false
			$Taskbar/TaskbarRow/RightPad.visible = false
			$Taskbar/TaskbarRow/Spacer.visible = true
	window_manager.set_taskbar_height(int(bar_height))
	dock.visible = is_top
	btn_settings.visible = not dock.visible
	dock.set_meta("magnification", p.magnification)
	dock.set_meta("magnify_scale", 1.35 if p.magnification else 1.0)
	if dock.visible:
		var dock_style: StyleBoxFlat = _make_bar_style(Color(0.92, 0.92, 0.94, 0.78), DOCK_PADDING_H, DOCK_PADDING_V)
		dock_style.border_color = Color(1, 1, 1, 0.35)
		dock_style.border_width_left = 1
		dock_style.border_width_top = 1
		dock_style.border_width_right = 1
		dock_style.border_width_bottom = 1
		dock_style.corner_radius_top_left = 18
		dock_style.corner_radius_top_right = 18
		dock_style.corner_radius_bottom_left = 18
		dock_style.corner_radius_bottom_right = 18
		dock.get_node("DockBg").add_theme_stylebox_override("panel", dock_style)
		_ensure_dock_settings_button()
	if dock_settings_button != null:
		dock_settings_button.visible = dock.visible
	_restyle_taskbar_buttons()
	_layout_dock()
	_update_system_area()

func _ensure_dock_settings_button() -> void:
	if dock_settings_button != null:
		return
	var btn: Button = Button.new()
	btn.text = ""
	btn.icon = _icon_for_app("settings")
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	btn.flat = true
	IconStyle.configure_icon_button(btn, 44, IconStyle.TILE_TINT)
	btn.custom_minimum_size = Vector2(DOCK_TILE, DOCK_TILE)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.size_flags_vertical = Control.SIZE_SHRINK_END
	btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	btn.tooltip_text = "Системные настройки"
	btn.pressed.connect(_on_settings_pressed)
	dock_row.add_child(btn)
	_wire_dock_magnification(btn)
	dock_settings_button = btn

func _wire_dock_magnification(btn: Button) -> void:
	if not dock.get_meta("magnification", false) or btn.has_meta("dock_magnification_wired"):
		return
	btn.set_meta("dock_magnification_wired", true)
	btn.mouse_entered.connect(func(): _apply_dock_wave(btn))
	btn.mouse_exited.connect(func(): _apply_dock_wave(null))

func _apply_dock_wave(hovered: Button) -> void:
	var base: Vector2 = Vector2(DOCK_TILE, DOCK_TILE)
	var max_grow: float = 30.0
	for i in range(dock_row.get_child_count()):
		var b: Control = dock_row.get_child(i)
		if not (b is Button) or not b.visible:
			continue
		var growth: float = 0.0
		if hovered != null:
			var dist: int = absi(i - hovered.get_index())
			growth = maxf(0.0, max_grow - dist * 14.0)
		var target: Vector2 = base + Vector2(growth, growth)
		var tw: Tween = b.create_tween()
		tw.tween_property(b, "custom_minimum_size", target, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _layout_dock() -> void:
	var visible_count: int = 0
	for child in dock_row.get_children():
		if child is Control and (child as Control).visible:
			visible_count += 1
	var gap: float = float(dock_row.get_theme_constant("separation"))
	var width: float = maxf(1.0, float(visible_count) * DOCK_TILE + float(maxi(0, visible_count - 1)) * gap + DOCK_PADDING_H * 2.0)
	dock.anchor_left = 0.5
	dock.anchor_right = 0.5
	dock.anchor_top = 1.0
	dock.anchor_bottom = 1.0
	dock.offset_left = -width / 2.0
	dock.offset_right = width / 2.0
	dock.offset_top = -DOCK_MARGIN_BOTTOM - DOCK_HEIGHT
	dock.offset_bottom = -DOCK_MARGIN_BOTTOM
	dock.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dock.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dock_row.anchor_left = 0.0
	dock_row.anchor_right = 1.0
	dock_row.anchor_top = 1.0
	dock_row.anchor_bottom = 1.0
	dock_row.offset_left = DOCK_PADDING_H
	dock_row.offset_right = -DOCK_PADDING_H
	dock_row.offset_top = -(DOCK_TILE + DOCK_PADDING_V)
	dock_row.offset_bottom = -DOCK_PADDING_V
	dock_row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dock_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dock_row.alignment = BoxContainer.ALIGNMENT_CENTER

func _make_bar_style(bg: Color, pad_h: float = 6.0, pad_v: float = 1.0) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb

func _bar_button_style(hover_bg: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = hover_bg
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	sb.content_margin_left = 0.0
	sb.content_margin_right = 0.0
	sb.content_margin_top = 0.0
	sb.content_margin_bottom = 0.0
	return sb

func _is_dark(c: Color) -> bool:
	return (0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b) < 0.5

func _update_clock() -> void:
	var now: Dictionary = Time.get_datetime_dict_from_system()
	clock_label.text = "%02d:%02d" % [int(now.get("hour", 0)), int(now.get("minute", 0))]

func _on_app_launcher_pressed() -> void:
	window_manager.play_sfx("click")
	app_launcher.toggle()

func _on_settings_pressed() -> void:
	window_manager.play_sfx("click")
	window_manager.open_window("settings", "res://scenes/apps/settings/SettingsApp.tscn", "Настройки", Vector2(420, 360))

func _icon_for_app(app_id: String) -> Texture2D:
	return load(window_manager.app_icon_path(app_id))

func _on_window_opened(app_id: String, window: Object) -> void:
	var btn: Button = Button.new()
	btn.text = str(window.title)
	btn.icon = _icon_for_app(app_id)
	btn.custom_minimum_size = Vector2(TASKBAR_BUTTON_SIZE, TASKBAR_BUTTON_SIZE)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(func(captured_id: String = app_id): _toggle_window(captured_id))
	taskbar_buttons[app_id] = btn
	_style_taskbar_button(app_id)
	_place_taskbar_button(app_id, btn)
	_update_taskbar_button_style(app_id)

func _place_taskbar_button(app_id: String, btn: Button) -> void:
	var p: OsVisualProfile = OsVisualProfile.get_profile(visual_service.current_profile_id)
	if btn.get_parent() != null:
		btn.get_parent().remove_child(btn)
	if p.taskbar_position == "top":
		btn.size_flags_vertical = Control.SIZE_SHRINK_END
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.icon_alignment = 1
		btn.vertical_icon_alignment = 1
		btn.expand_icon = true
		dock_row.add_child(btn)
		_wire_dock_magnification(btn)
		_layout_dock()
	else:
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var idx: int = btn_app_launcher.get_index() + 1
		taskbar_row.add_child(btn)
		taskbar_row.move_child(btn, idx)

func _style_taskbar_button(app_id: String) -> void:
	var p: OsVisualProfile = OsVisualProfile.get_profile(visual_service.current_profile_id)
	var btn: Button = taskbar_buttons[app_id]
	btn.icon = _icon_for_app(app_id)
	btn.text = ""
	var title: String = str(window_manager.get_app_window(app_id).title) if window_manager.is_window_open(app_id) else app_id
	btn.tooltip_text = title
	var tile_size: float = DOCK_TILE if p.taskbar_position == "top" else TASKBAR_BUTTON_SIZE
	var icon_size: int = 44 if p.taskbar_position == "top" else 28
	btn.custom_minimum_size = Vector2(tile_size, tile_size)
	IconStyle.configure_icon_button(btn, icon_size, IconStyle.TILE_TINT)
	btn.texture_filter = IconStyle.FILTER
	btn.add_theme_stylebox_override("hover", _bar_tile_style(Color(1, 1, 1, 0.14) if p.taskbar_position == "top" or _is_dark(p.taskbar_bg) else Color(0, 0, 0, 0.07)))
	btn.add_theme_stylebox_override("pressed", _bar_tile_style(Color(1, 1, 1, 0.22) if p.taskbar_position == "top" or _is_dark(p.taskbar_bg) else Color(0, 0, 0, 0.12)))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

func _bar_tile_style(bg: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 0.0
	sb.content_margin_right = 0.0
	sb.content_margin_top = 0.0
	sb.content_margin_bottom = 0.0
	return sb

func _restyle_taskbar_buttons() -> void:
	for app_id in taskbar_buttons.keys():
		_style_taskbar_button(app_id)
		_place_taskbar_button(app_id, taskbar_buttons[app_id])
		_update_taskbar_button_style(app_id)

func _on_window_closed(app_id: String) -> void:
	if taskbar_buttons.has(app_id):
		var btn: Button = taskbar_buttons[app_id]
		taskbar_buttons.erase(app_id)
		if btn.get_parent() != null:
			btn.get_parent().remove_child(btn)
		btn.queue_free()
		_layout_dock()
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
	var p: OsVisualProfile = OsVisualProfile.get_profile(visual_service.current_profile_id)
	var active: bool = window_manager.is_focused(app_id)
	var sb: StyleBox = StyleBoxEmpty.new() if not active else StyleBoxFlat.new()
	if active:
		(sb as StyleBoxFlat).bg_color = Color(p.accent.r, p.accent.g, p.accent.b, 0.28)
		(sb as StyleBoxFlat).corner_radius_top_left = 6
		(sb as StyleBoxFlat).corner_radius_top_right = 6
		(sb as StyleBoxFlat).corner_radius_bottom_left = 6
		(sb as StyleBoxFlat).corner_radius_bottom_right = 6
		(sb as StyleBoxFlat).content_margin_left = 0.0
		(sb as StyleBoxFlat).content_margin_right = 0.0
		(sb as StyleBoxFlat).content_margin_top = 0.0
		(sb as StyleBoxFlat).content_margin_bottom = 0.0
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_color_override("font_color", p.accent if active else p.text)
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	btn.expand_icon = true
	IconStyle.apply_filter(btn)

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
