class_name DesktopWindowManager
extends Node

signal window_opened(app_id: String, window: Object)
signal window_closed(app_id: String)
signal window_focused(app_id: String)
signal window_minimized(app_id: String)
signal window_restored(app_id: String)

var windows: Dictionary = {}
var window_order: Array[String] = []
var focused_app_id: String = ""

const WINDOWS_CONTAINER_PATH: NodePath = NodePath("/root/Desktop/WindowsContainer")
const APP_WINDOW_SCENE: String = "res://scenes/windows/AppWindow.tscn"

func _ready() -> void:
	pass

func open_window(app_id: String, content_scene_path: String, title: String, min_size: Vector2 = Vector2(400, 300)) -> void:
	if windows.has(app_id):
		focus_window(app_id)
		return

	var window_scene: PackedScene = load(APP_WINDOW_SCENE)
	if window_scene == null:
		push_error("DesktopWindowManager: cannot load AppWindow scene")
		return

	var window: AppWindow = window_scene.instantiate()
	window.app_id = app_id
	window.title = title
	window.min_size = min_size

	var content_scene: PackedScene = load(content_scene_path)
	if content_scene == null:
		push_error("DesktopWindowManager: cannot load content scene %s" % [content_scene_path])
		return

	var content: Node = content_scene.instantiate()
	window.add_content(content)

	var container: Control = get_node(WINDOWS_CONTAINER_PATH)
	if container == null:
		push_error("DesktopWindowManager: WindowsContainer not found at %s" % [WINDOWS_CONTAINER_PATH])
		return

	container.add_child(window)
	window.move_to_front()

	windows[app_id] = window
	window_order.append(app_id)
	focused_app_id = app_id

	window.connect("closed", Callable(self, "_on_window_closed").bind(app_id))
	window.connect("focused", Callable(self, "_on_window_focus_request").bind(app_id))

	window_opened.emit(app_id, window)

func close_window(app_id: String) -> void:
	if not windows.has(app_id):
		return
	var window: AppWindow = windows[app_id]
	window.disconnect("closed", Callable(self, "_on_window_closed").bind(app_id))
	window.disconnect("focused", Callable(self, "_on_window_focus_request").bind(app_id))
	window.queue_free()
	windows.erase(app_id)
	window_order.erase(app_id)
	if focused_app_id == app_id:
		focused_app_id = window_order.back() if window_order.size() > 0 else ""
		if focused_app_id != "":
			focus_window(focused_app_id)
	window_closed.emit(app_id)

func focus_window(app_id: String) -> void:
	if not windows.has(app_id):
		return
	var window: AppWindow = windows[app_id]
	window.move_to_front()

	window_order.erase(app_id)
	window_order.append(app_id)

	focused_app_id = app_id
	window.focused.emit(app_id)
	window_focused.emit(app_id)

func minimize_window(app_id: String) -> void:
	if not windows.has(app_id):
		return
	var window: AppWindow = windows[app_id]
	window.minimize()
	window_minimized.emit(app_id)

func maximize_window(app_id: String) -> void:
	if not windows.has(app_id):
		return
	var window: AppWindow = windows[app_id]
	if window.is_maximized():
		window.restore()
	else:
		window.maximize()

func restore_window(app_id: String) -> void:
	if not windows.has(app_id):
		return
	var window: AppWindow = windows[app_id]
	window.restore()
	window_restored.emit(app_id)

func get_window(app_id: String) -> AppWindow:
	return windows.get(app_id, null)

func is_window_open(app_id: String) -> bool:
	return windows.has(app_id)

func get_open_windows() -> Array[String]:
	return window_order.duplicate()

func is_focused(app_id: String) -> bool:
	return focused_app_id == app_id

func _on_window_closed(app_id: String) -> void:
	if windows.has(app_id):
		close_window(app_id)

func _on_window_focus_request(app_id: String) -> void:
	focus_window(app_id)
