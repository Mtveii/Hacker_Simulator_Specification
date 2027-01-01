class_name AppWindow
extends Control

signal closed(app_id: String)
signal focused(app_id: String)

@export var app_id: String = ""
@export var title: String = "Окно"
@export var min_size: Vector2 = Vector2(400, 300)

const TITLEBAR_HEIGHT: int = 32
@export var taskbar_height: int = 44
var _top_bar: bool = false
const RESIZE_EDGE: int = 6

var _dragging: bool = false
var _drag_offset: Vector2 = Vector2()
var _resizing: bool = false
var _resize_edge: String = ""
var _resize_start_rect: Rect2 = Rect2()
var _resize_start_pos: Vector2 = Vector2()

var _state: String = "normal" # normal | minimized | maximized
var _normal_rect: Rect2 = Rect2()

@onready var title_label: Label = %TitleLabel
@onready var title_icon: TextureRect = %TitleIcon
@onready var content_area: Control = %ContentArea
@onready var btn_minimize: Button = %BtnMinimize
@onready var btn_maximize: Button = %BtnMaximize
@onready var btn_close: Button = %BtnClose

func _ready() -> void:
	title_label.text = title
	custom_minimum_size = min_size
	_normal_rect = Rect2(global_position, size)

	var visual_service: VisualThemeService = get_node("/root/VisualThemeService")
	visual_service.visual_profile_changed.connect(func(_id: String): _apply_os_visual())
	_apply_os_visual()

	btn_minimize.pressed.connect(_on_minimize_pressed)
	btn_maximize.pressed.connect(_on_maximize_pressed)
	btn_close.pressed.connect(_on_close_pressed)
	%Titlebar.gui_input.connect(_on_titlebar_gui_input)
	for edge in ["top", "bottom", "left", "right", "top_left", "top_right", "bottom_left", "bottom_right"]:
		var handle_name: String = _edge_name_to_handle(edge)
		if has_node("%" + handle_name):
			get_node("%" + handle_name).gui_input.connect(_on_resize_handle_gui_input.bind(edge))

func set_title_icon(texture: Texture2D) -> void:
	title_icon.texture = texture

func refresh_title_icon() -> void:
	if app_id == "":
		return
	var wm: DesktopWindowManager = get_node("/root/DesktopWindowManager")
	var path: String = wm.app_icon_path(app_id)
	if ResourceLoader.exists(path):
		title_icon.texture = load(path)

func _apply_os_visual() -> void:
	var visual_service: VisualThemeService = get_node("/root/VisualThemeService")
	var p: OsVisualProfile = OsVisualProfile.get_profile(visual_service.current_profile_id)
	refresh_title_icon()
	IconStyle.apply_filter(title_icon)
	_top_bar = p.taskbar_position == "top"
	btn_minimize.icon = load(p.window_button_icons["minimize"])
	btn_maximize.icon = load(p.window_button_icons["restore"] if _state == "maximized" else p.window_button_icons["maximize"])
	btn_close.icon = load(p.window_button_icons["close"])
	var is_mac: bool = p.id == "macos"
	var btn_size: Vector2 = Vector2(16, 16) if is_mac else (Vector2(46, 32) if p.id == "windows" else Vector2(32, 24))
	var icon_color: Color = Color.WHITE if is_mac else p.window_text
	var icon_size: int = 16 if is_mac else 14
	var hover_box: StyleBoxFlat = StyleBoxFlat.new()
	hover_box.corner_radius_top_left = 4
	hover_box.corner_radius_top_right = 4
	hover_box.corner_radius_bottom_left = 4
	hover_box.corner_radius_bottom_right = 4
	if p.id == "windows":
		hover_box.bg_color = Color(1, 1, 1, 0.10)
	elif p.id == "linux":
		hover_box.bg_color = Color(0, 0, 0, 0.08)
	else:
		hover_box.bg_color = Color(1, 1, 1, 0)
	var pressed_box: StyleBoxFlat = hover_box.duplicate() as StyleBoxFlat
	if p.id == "windows":
		pressed_box.bg_color = Color(1, 1, 1, 0.16)
	elif p.id == "linux":
		pressed_box.bg_color = Color(0, 0, 0, 0.16)
	var close_hover: StyleBoxFlat = StyleBoxFlat.new()
	close_hover.bg_color = Color(0.769, 0.169, 0.11, 1) if p.id == "windows" else (Color(0.78, 0.18, 0.18, 0.96) if p.id == "linux" else Color(1, 1, 1, 0))
	close_hover.corner_radius_top_left = 4
	close_hover.corner_radius_top_right = 4
	close_hover.corner_radius_bottom_left = 4
	close_hover.corner_radius_bottom_right = 4
	for b in [btn_minimize, btn_maximize, btn_close]:
		b.custom_minimum_size = btn_size
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("hover", hover_box)
		b.add_theme_stylebox_override("pressed", pressed_box)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		IconStyle.configure_icon_button(b, icon_size, icon_color)
	if not is_mac:
		btn_close.add_theme_stylebox_override("hover", close_hover)
		btn_close.add_theme_stylebox_override("pressed", close_hover)
		IconStyle.set_button_state_colors(btn_close, icon_color, Color.WHITE, Color.WHITE, icon_color)
	var titlebar: HBoxContainer = %Titlebar
	if p.window_controls_side == "left":
		titlebar.move_child(btn_close, 0)
		titlebar.move_child(btn_minimize, 1)
		titlebar.move_child(btn_maximize, 2)
		titlebar.move_child(title_icon, 3)
		titlebar.move_child(title_label, 4)
	else:
		titlebar.move_child(title_icon, 0)
		titlebar.move_child(title_label, 1)
		titlebar.move_child(btn_minimize, titlebar.get_child_count() - 2)
		titlebar.move_child(btn_maximize, titlebar.get_child_count() - 1)
		titlebar.move_child(btn_close, titlebar.get_child_count() - 1)
	get_node("WindowFrame").add_theme_stylebox_override("panel", _window_box(p))
	if _state == "maximized":
		maximize_area()

func _window_box(p: OsVisualProfile) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = p.window_surface
	sb.border_color = p.border
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.corner_radius_top_left = p.corner_radius
	sb.corner_radius_top_right = p.corner_radius
	sb.corner_radius_bottom_left = p.corner_radius
	sb.corner_radius_bottom_right = p.corner_radius
	sb.shadow_size = 4
	sb.shadow_color = Color(0, 0, 0, 0.25)
	return sb

func _on_minimize_pressed() -> void:
	minimize()

func _on_maximize_pressed() -> void:
	if _state == "maximized":
		restore()
	else:
		maximize()

func _on_close_pressed() -> void:
	closed.emit(app_id)

func is_maximized() -> bool:
	return _state == "maximized"

func minimize() -> void:
	if _state == "minimized":
		return
	_state = "minimized"
	visible = false

func restore() -> void:
	if _state == "normal":
		return
	_state = "normal"
	DesktopEffects.stop_tweens(self)
	modulate.a = 1.0
	scale = Vector2.ONE
	_apply_os_visual()
	visible = true
	if _normal_rect.has_area():
		global_position = _normal_rect.position
		size = _normal_rect.size
	clamp_to_screen()

func maximize() -> void:
	if _state == "maximized":
		return
	_state = "maximized"
	_normal_rect = Rect2(global_position, size)
	maximize_area()
	_apply_os_visual()

func maximize_area() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	global_position = Vector2(0, 40) if _top_bar else Vector2(0, 0)
	size = Vector2(viewport_size.x, viewport_size.y - float(taskbar_height) - (40.0 if _top_bar else 0.0))

func bring_to_front() -> void:
	var parent: Control = get_parent()
	if parent != null:
		parent.move_child(self, parent.get_child_count() - 1)

func add_content(node: Node) -> void:
	if content_area != null and node != null:
		content_area.add_child(node)
		if node is Control:
			var ctrl: Control = node as Control
			ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ctrl.size_flags_vertical = Control.SIZE_EXPAND_FILL

func rect_for_restore() -> Rect2:
	if _state == "maximized" and _normal_rect.has_area():
		return _normal_rect
	return Rect2(global_position, size)

func clamp_to_screen() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	var top_offset: float = 40.0 if _top_bar else 0.0
	size = Vector2(minf(size.x, viewport_size.x), minf(size.y, max(1.0, viewport_size.y - top_offset - float(taskbar_height))))
	var pos: Vector2 = global_position
	pos.x = clamp(pos.x, 0.0, max(0.0, viewport_size.x - size.x))
	pos.y = clamp(pos.y, top_offset, max(top_offset, viewport_size.y - size.y - float(taskbar_height)))
	global_position = pos

func _get_edge_at(local_pos: Vector2) -> String:
	var result: String = ""
	if local_pos.y < RESIZE_EDGE:
		result += "top"
	elif local_pos.y > size.y - RESIZE_EDGE:
		result += "bottom"
	if local_pos.x < RESIZE_EDGE:
		result += "left"
	elif local_pos.x > size.x - RESIZE_EDGE:
		result += "right"
	return result

func _edge_name_to_handle(edge: String) -> String:
	match edge:
		"right": return "ResizeRight"
		"bottom": return "ResizeBottom"
		"left": return "ResizeLeft"
		"top": return "ResizeTop"
		"top_left": return "ResizeTopLeft"
		"top_right": return "ResizeTopRight"
		"bottom_left": return "ResizeBottomLeft"
		"bottom_right": return "ResizeBottomRight"
		"": return ""
		_:
			var ordered: Array = ["top_left", "top_right", "bottom_left", "bottom_right", "top", "bottom", "left", "right"]
			for e in ordered:
				if edge.find(e) != -1:
					return _edge_name_to_handle(e)
			return ""

func _on_titlebar_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			focused.emit(app_id)
			_dragging = true
			_drag_offset = global_position - event.global_position
			%Titlebar.mouse_default_cursor_shape = Control.CURSOR_MOVE
		else:
			_dragging = false
			%Titlebar.mouse_default_cursor_shape = Control.CURSOR_ARROW

func _on_resize_handle_gui_input(event: InputEvent, edge: String) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			focused.emit(app_id)
			_resizing = true
			_resize_edge = edge
			_resize_start_rect = Rect2(global_position, size)
			_resize_start_pos = event.global_position
		else:
			_resizing = false

func _process(delta: float) -> void:
	if _dragging:
		var mouse_pos: Vector2 = get_viewport().get_mouse_position()
		global_position = mouse_pos + _drag_offset
		clamp_to_screen()

	if _resizing:
		var mouse_pos: Vector2 = get_viewport().get_mouse_position()
		_do_resize(mouse_pos)

func _do_resize(mouse_pos: Vector2) -> void:
	var new_rect: Rect2 = _resize_start_rect
	var delta: Vector2 = mouse_pos - _resize_start_pos

	match _resize_edge:
		"right":
			new_rect.size.x = max(min_size.x, _resize_start_rect.size.x + delta.x)
		"bottom":
			new_rect.size.y = max(min_size.y, _resize_start_rect.size.y + delta.y)
		"left":
			new_rect.position.x = _resize_start_rect.position.x + delta.x
			new_rect.size.x = max(min_size.x, _resize_start_rect.size.x - delta.x)
			if new_rect.size.x < min_size.x:
				new_rect.position.x = _resize_start_rect.position.x + _resize_start_rect.size.x - min_size.x
				new_rect.size.x = min_size.x
		"top":
			new_rect.position.y = _resize_start_rect.position.y + delta.y
			new_rect.size.y = max(min_size.y, _resize_start_rect.size.y - delta.y)
			if new_rect.size.y < min_size.y:
				new_rect.position.y = _resize_start_rect.position.y + _resize_start_rect.size.y - min_size.y
				new_rect.size.y = min_size.y
		"top_left":
			new_rect.position.x = _resize_start_rect.position.x + delta.x
			new_rect.size.x = max(min_size.x, _resize_start_rect.size.x - delta.x)
			if new_rect.size.x < min_size.x:
				new_rect.position.x = _resize_start_rect.position.x + _resize_start_rect.size.x - min_size.x
				new_rect.size.x = min_size.x
			new_rect.position.y = _resize_start_rect.position.y + delta.y
			new_rect.size.y = max(min_size.y, _resize_start_rect.size.y - delta.y)
			if new_rect.size.y < min_size.y:
				new_rect.position.y = _resize_start_rect.position.y + _resize_start_rect.size.y - min_size.y
				new_rect.size.y = min_size.y
		"top_right":
			new_rect.size.x = max(min_size.x, _resize_start_rect.size.x + delta.x)
			new_rect.position.y = _resize_start_rect.position.y + delta.y
			new_rect.size.y = max(min_size.y, _resize_start_rect.size.y - delta.y)
			if new_rect.size.y < min_size.y:
				new_rect.position.y = _resize_start_rect.position.y + _resize_start_rect.size.y - min_size.y
				new_rect.size.y = min_size.y
		"bottom_left":
			new_rect.position.x = _resize_start_rect.position.x + delta.x
			new_rect.size.x = max(min_size.x, _resize_start_rect.size.x - delta.x)
			if new_rect.size.x < min_size.x:
				new_rect.position.x = _resize_start_rect.position.x + _resize_start_rect.size.x - min_size.x
				new_rect.size.x = min_size.x
			new_rect.size.y = max(min_size.y, _resize_start_rect.size.y + delta.y)
		"bottom_right":
			new_rect.size.x = max(min_size.x, _resize_start_rect.size.x + delta.x)
			new_rect.size.y = max(min_size.y, _resize_start_rect.size.y + delta.y)
		_:
			pass

	global_position = new_rect.position
	size = new_rect.size
	clamp_to_screen()
