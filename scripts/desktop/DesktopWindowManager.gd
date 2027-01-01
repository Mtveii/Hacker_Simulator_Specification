class_name DesktopWindowManager
extends Node

signal window_opened(app_id: String, window: Object)
signal window_closed(app_id: String)
signal window_focused(app_id: String)
signal window_minimized(app_id: String)
signal window_restored(app_id: String)

var windows: Dictionary = {}
var window_order: Array = []
var focused_app_id: String = ""

const WINDOWS_CONTAINER_PATH: NodePath = NodePath("/root/Desktop/WindowsContainer")
const APP_WINDOW_SCENE: String = "res://scenes/windows/AppWindow.tscn"
func app_icon_path(app_id: String) -> String:
	var visual_service: VisualThemeService = get_node("/root/VisualThemeService")
	var p: OsVisualProfile = OsVisualProfile.get_profile(visual_service.current_profile_id)
	var path: String = p.icon_dir + "/" + app_id + ".svg"
	return path if ResourceLoader.exists(path) else "res://assets/icons/%s.svg" % [app_id]
const SFX: Dictionary = {
	"window_open": "res://assets/audio/window_open.wav",
	"window_close": "res://assets/audio/window_close.wav",
	"click": "res://assets/audio/click.wav",
	"command_ok": "res://assets/audio/command_ok.wav",
	"command_error": "res://assets/audio/command_error.wav",
	"mission_complete": "res://assets/audio/mission_complete.wav",
	"notification": "res://assets/audio/notification.wav",
}

var _sound_players: Dictionary = {}
var _window_geometry: Dictionary = {}
var taskbar_height: int = 44

func _ready() -> void:
	for key in SFX:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.stream = load(SFX[key])
		player.volume_db = -12.0
		add_child(player)
		_sound_players[key] = player

func set_taskbar_height(height: int) -> void:
	taskbar_height = height
	for app_id in windows:
		windows[app_id].taskbar_height = height
		if windows[app_id].is_maximized():
			windows[app_id].maximize_area()

func play_sfx(sound_id: String) -> void:
	# Headless runs have no audio device; skipping playback also avoids dangling playbacks at exit.
	if DisplayServer.get_name() == "headless":
		return
	if _sound_players.has(sound_id):
		var player: AudioStreamPlayer = _sound_players[sound_id]
		player.play()

func set_sfx_volume(percent: float) -> void:
	var db: float = -60.0 if percent <= 0.0 else linear_to_db(clamp(percent / 100.0, 0.0, 1.0)) - 12.0
	for player in _sound_players.values():
		player.volume_db = db

func open_window(app_id: String, content_scene_path: String, title: String, min_size: Vector2 = Vector2(400, 300)) -> void:
	if windows.has(app_id):
		var existing: AppWindow = windows[app_id]
		if existing.is_maximized() or not existing.visible:
			restore_window(app_id)
		else:
			focus_window(app_id)
		return

	var window_scene: PackedScene = load(APP_WINDOW_SCENE)
	if window_scene == null:
		push_error("DesktopWindowManager: cannot load AppWindow scene")
		return

	var content_scene: PackedScene = load(content_scene_path)
	if content_scene == null:
		push_error("DesktopWindowManager: cannot load content scene %s" % [content_scene_path])
		return

	var container: Control = get_node(WINDOWS_CONTAINER_PATH)
	if container == null:
		push_error("DesktopWindowManager: WindowsContainer not found at %s" % [WINDOWS_CONTAINER_PATH])
		return

	var window: AppWindow = window_scene.instantiate()
	window.app_id = app_id
	window.title = title
	window.min_size = min_size
	var cascade: int = window_order.size() % 6
	var default_size: Vector2 = Vector2(max(min_size.x, 760.0), max(min_size.y, 480.0))
	window.position = Vector2(48.0 + cascade * 32.0, 48.0 + cascade * 28.0)
	window.size = default_size
	if _window_geometry.has(app_id):
		var saved: Dictionary = _window_geometry[app_id]
		window.position = saved.get("position", window.position)
		window.size = saved.get("size", window.size)
	container.add_child(window)
	window.clamp_to_screen()
	window.set_title_icon(load(app_icon_path(app_id)))
	window.add_content(content_scene.instantiate())
	window.bring_to_front()

	windows[app_id] = window
	window_order.append(app_id)
	focused_app_id = app_id

	window.connect("closed", Callable(self, "_on_window_closed"))
	window.connect("focused", Callable(self, "_on_window_focus_request"))

	var visual_service: VisualThemeService = get_node("/root/VisualThemeService")
	var save_service: SaveService = get_node("/root/SaveService")
	DesktopEffects.play_open(window, OsVisualProfile.get_profile(visual_service.current_profile_id), bool(save_service.settings.get("animations", true)))
	play_sfx("window_open")
	window_opened.emit(app_id, window)

func close_window(app_id: String) -> void:
	if not windows.has(app_id):
		return
	var window: AppWindow = windows[app_id]
	var rect: Rect2 = window.rect_for_restore()
	_window_geometry[app_id] = {"position": rect.position, "size": rect.size}
	window.disconnect("closed", Callable(self, "_on_window_closed"))
	window.disconnect("focused", Callable(self, "_on_window_focus_request"))
	window.queue_free()
	windows.erase(app_id)
	window_order.erase(app_id)
	if focused_app_id == app_id:
		focused_app_id = ""
		for candidate in window_order:
			var other: AppWindow = windows[candidate]
			if other.visible:
				focus_window(candidate)
				break
	play_sfx("window_close")
	window_closed.emit(app_id)

func focus_window(app_id: String) -> void:
	if not windows.has(app_id):
		return
	var window: AppWindow = windows[app_id]
	if not window.visible:
		window.restore()
	window.bring_to_front()

	window_order.erase(app_id)
	window_order.append(app_id)

	focused_app_id = app_id
	window_focused.emit(app_id)

func minimize_window(app_id: String) -> void:
	if not windows.has(app_id):
		return
	var window: AppWindow = windows[app_id]
	var visual_service: VisualThemeService = get_node("/root/VisualThemeService")
	var save_service: SaveService = get_node("/root/SaveService")
	DesktopEffects.play_minimize(window, OsVisualProfile.get_profile(visual_service.current_profile_id), bool(save_service.settings.get("animations", true)))
	window.minimize()
	if focused_app_id == app_id:
		focused_app_id = ""
		var next_focus: String = ""
		for candidate in window_order:
			if candidate != app_id and windows[candidate].visible:
				next_focus = candidate
				break
		if next_focus != "":
			focus_window(next_focus)
		else:
			window_focused.emit("")
	play_sfx("click")
	window_minimized.emit(app_id)

func maximize_window(app_id: String) -> void:
	if not windows.has(app_id):
		return
	var window: AppWindow = windows[app_id]
	if window.is_maximized():
		window.restore()
	else:
		window.maximize()
	play_sfx("click")

func restore_window(app_id: String) -> void:
	if not windows.has(app_id):
		return
	var window: AppWindow = windows[app_id]
	window.restore()
	focus_window(app_id)
	window_restored.emit(app_id)

func snap_window(app_id: String, side: String) -> void:
	if not windows.has(app_id) or (side != "left" and side != "right"):
		return
	var window: AppWindow = windows[app_id]
	if window.is_maximized():
		window.restore()
	var visual_service: VisualThemeService = get_node("/root/VisualThemeService")
	var p: OsVisualProfile = OsVisualProfile.get_profile(visual_service.current_profile_id)
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var top_offset: float = 40.0 if p.taskbar_position == "top" else 0.0
	var half_width: float = viewport_size.x / 2.0
	window.global_position = Vector2(0.0 if side == "left" else half_width, top_offset)
	window.size = Vector2(half_width, viewport_size.y - top_offset - float(taskbar_height))
	window.clamp_to_screen()
	focus_window(app_id)
	play_sfx("click")

func _unhandled_input(event: InputEvent) -> void:
	if focused_app_id == "" or not (event is InputEventKey):
		return
	var key: InputEventKey = event as InputEventKey
	if not key.pressed or key.echo or not key.ctrl_pressed or not key.alt_pressed:
		return
	if key.keycode == KEY_LEFT:
		snap_window(focused_app_id, "left")
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_RIGHT:
		snap_window(focused_app_id, "right")
		get_viewport().set_input_as_handled()

func get_app_window(app_id: String) -> AppWindow:
	return windows.get(app_id, null)

func get_app_content(app_id: String) -> Node:
	var window: AppWindow = windows.get(app_id, null)
	if window == null or window.content_area == null or window.content_area.get_child_count() == 0:
		return null
	return window.content_area.get_child(0)

func is_window_open(app_id: String) -> bool:
	return windows.has(app_id)

func get_open_windows() -> Array:
	return window_order.duplicate()

func is_focused(app_id: String) -> bool:
	return focused_app_id == app_id

func _on_window_closed(app_id: String) -> void:
	if windows.has(app_id):
		close_window(app_id)

func _on_window_focus_request(app_id: String) -> void:
	if focused_app_id != app_id:
		focus_window(app_id)
