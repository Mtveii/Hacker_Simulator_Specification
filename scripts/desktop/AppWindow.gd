class_name AppWindow
extends Control

signal closed(app_id: String)
signal focused(app_id: String)

@export var app_id: String = ""
@export var title: String = "Окно"
@export var min_size: Vector2 = Vector2(400, 300)

const TITLEBAR_HEIGHT: int = 32
const TASKBAR_HEIGHT: int = 44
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
	var viewport_size: Vector2 = get_viewport_rect().size
	var taskbar_height: float = float(TASKBAR_HEIGHT)
	global_position = Vector2(0, 0)
	size = Vector2(viewport_size.x, viewport_size.y - taskbar_height)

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

func clamp_to_screen() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	var taskbar_height: float = float(TASKBAR_HEIGHT)
	var pos: Vector2 = global_position
	pos.x = clamp(pos.x, 0.0, max(0.0, viewport_size.x - size.x))
	pos.y = clamp(pos.y, 0.0, max(0.0, viewport_size.y - size.y - taskbar_height))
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
