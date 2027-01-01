class_name OsVisualProfile
extends RefCounted

var id: String
var display_name: String
var short_name: String
var wallpaper: String
var accent: Color
var accent_dim: Color
var highlight_color: Color
var surface: Color
var surface_light: Color
var window_surface: Color
var window_text: Color
var border: Color
var text: Color
var text_muted: Color
var taskbar_bg: Color
var taskbar_text: Color
var taskbar_position: String
var menu_label: String
var menu_icon: String
var settings_label: String
var settings_title: String
var sidebar_items: Array
var window_controls_side: String
var window_button_icons: Dictionary
var titlebar_bg: Color
var prompt_color: Color
var terminal_bg: Color
var terminal_text: Color
var terminal_error: Color
var corner_radius: int
var icon_dir: String
var menu_window_size: Vector2
var menu_placement: String
var anim_name: String
var anim_open_seconds: float
var magnification: bool
var description: String

static var PROFILES: Dictionary = {}

static func _static_init() -> void:
	PROFILES = {
		"linux": OsVisualProfile._make({
			"id": "linux", "display": "Linux Mint / Cinnamon", "short": "Linux",
			"wallpaper": "res://assets/wallpapers/desktop_default.webp",
			"accent": Color(0.14, 0.65, 0.68, 1), "accent_dim": Color(0.09, 0.48, 0.51, 1),
			"highlight": Color(0.965, 0.62, 0.043, 1),
			"surface": Color(0.96, 0.965, 0.97, 1), "surface_light": Color(0.898, 0.91, 0.925, 1),
			"window_surface": Color(0.96, 0.965, 0.97, 1), "window_text": Color(0.13, 0.14, 0.16, 1),
			"border": Color(0.78, 0.8, 0.83, 1), "text": Color(0.13, 0.14, 0.16, 1),
			"text_muted": Color(0.42, 0.45, 0.49, 1), "taskbar_bg": Color(0.118, 0.133, 0.165, 0.95), "taskbar_text": Color(0.93, 0.94, 0.96, 1),
			"taskbar_position": "bottom_left", "menu_label": "Пуск",
			"menu_icon": "res://assets/icons/menu.svg", "settings_label": "Настройки",
			"settings_title": "Настройки системы",
			"sidebar_items": ["Внешний вид", "Панель и меню", "Звук", "Интерфейс", "О системе"],
			"controls_side": "right",
			"button_icons": {
				"minimize": "res://assets/icons/minimize.svg",
				"maximize": "res://assets/icons/maximize.svg",
				"restore": "res://assets/icons/restore.svg",
				"close": "res://assets/icons/close.svg"
			},
			"titlebar_bg": Color(0.925, 0.935, 0.945, 1), "prompt_color": Color(0.161, 0.678, 0.51, 1),
			"terminal_bg": Color(0.118, 0.133, 0.165, 1), "terminal_text": Color(0.914, 0.918, 0.933, 1), "terminal_error": Color(0.863, 0.149, 0.149, 1),
			"corner_radius": 6, "icon_dir": "res://assets/icons/os/linux", "menu_window_size": Vector2(320, 430), "menu_placement": "bottom_left", "anim_name": "fade", "anim_open_seconds": 0.14, "magnification": false,
			"description": "Linux Mint 22.3 / Cinnamon: тёмная нижняя панель, меню с боковой панелью и поиском, светлые окна Mint-Y с аква-акцентом, эффект плавного появления."
		}),
		"windows": OsVisualProfile._make({
			"id": "windows", "display": "Windows 11", "short": "Windows",
			"wallpaper": "res://assets/wallpapers/windows_default.webp",
			"accent": Color(0.0, 0.471, 0.831, 1), "accent_dim": Color(0.0, 0.353, 0.624, 1),
			"highlight": Color(0.0, 0.471, 0.831, 1),
			"surface": Color(0.125, 0.125, 0.133, 0.94), "surface_light": Color(0.169, 0.169, 0.176, 1),
			"window_surface": Color(0.169, 0.169, 0.176, 0.96), "window_text": Color(0.955, 0.955, 0.965, 1),
			"border": Color(0.314, 0.314, 0.329, 1), "text": Color(0.955, 0.955, 0.965, 1),
			"text_muted": Color(0.647, 0.647, 0.671, 1), "taskbar_bg": Color(0.118, 0.133, 0.165, 0.9), "taskbar_text": Color(0.957, 0.957, 0.965, 1),
			"taskbar_position": "bottom_center", "menu_label": "Пуск",
			"menu_icon": "res://assets/icons/win_start.svg", "settings_label": "Параметры",
			"settings_title": "Параметры",
			"sidebar_items": ["Система", "Персонализация", "Приложения", "Звук", "О системе"],
			"controls_side": "right",
			"button_icons": {
				"minimize": "res://assets/icons/win_minimize.svg",
				"maximize": "res://assets/icons/win_maximize.svg",
				"restore": "res://assets/icons/restore.svg",
				"close": "res://assets/icons/win_close.svg"
			},
			"titlebar_bg": Color(0.125, 0.125, 0.133, 0.88), "prompt_color": Color(0.247, 0.706, 0.98, 1),
			"terminal_bg": Color(0.047, 0.047, 0.047, 1), "terminal_text": Color(0.8, 0.8, 0.8, 1), "terminal_error": Color(0.945, 0.298, 0.298, 1),
			"corner_radius": 10, "icon_dir": "res://assets/icons/os/windows", "menu_window_size": Vector2(600, 640), "menu_placement": "bottom_center", "anim_name": "pop", "anim_open_seconds": 0.16, "magnification": false,
			"description": "Windows 11: центрированная панель, меню «Пуск» с поиском и закреплёнными плитками, полупрозрачные материалы Mica/Acrylic, синий акцент, мягкий pop-эффект."
		}),
		"macos": OsVisualProfile._make({
			"id": "macos", "display": "macOS Sonoma", "short": "macOS",
			"wallpaper": "res://assets/wallpapers/macos_default.webp",
			"accent": Color(0.0, 0.478, 0.98, 1), "accent_dim": Color(0.0, 0.353, 0.741, 1),
			"highlight": Color(0.0, 0.478, 0.98, 1),
			"surface": Color(0.165, 0.165, 0.176, 0.9), "surface_light": Color(0.215, 0.215, 0.227, 1),
			"window_surface": Color(0.21, 0.21, 0.225, 0.96), "window_text": Color(0.94, 0.94, 0.95, 1),
			"border": Color(0.314, 0.314, 0.329, 1), "text": Color(0.941, 0.941, 0.949, 1),
			"text_muted": Color(0.588, 0.588, 0.61, 1), "taskbar_bg": Color(0.92, 0.92, 0.94, 0.72), "taskbar_text": Color(0.11, 0.11, 0.13, 1),
			"taskbar_position": "top", "menu_label": "Finder",
			"menu_icon": "res://assets/icons/mac_apple.svg", "settings_label": "Системные настройки",
			"settings_title": "Системные настройки",
			"sidebar_items": ["Внешний вид", "Рабочий стол и Dock", "Звук", "Права доступа", "Об этом Mac"],
			"controls_side": "left",
			"button_icons": {
				"minimize": "res://assets/icons/mac_minimize.svg",
				"maximize": "res://assets/icons/mac_maximize.svg",
				"restore": "res://assets/icons/mac_restore.svg",
				"close": "res://assets/icons/mac_close.svg"
			},
			"titlebar_bg": Color(0.215, 0.215, 0.227, 0.92), "prompt_color": Color(0.161, 0.678, 0.51, 1),
			"terminal_bg": Color(0.99, 0.99, 0.99, 1), "terminal_text": Color(0.13, 0.13, 0.14, 1), "terminal_error": Color(0.75, 0.1, 0.1, 1),
			"corner_radius": 12, "icon_dir": "res://assets/icons/os/macos", "menu_window_size": Vector2(560, 420), "menu_placement": "center", "anim_name": "scale", "anim_open_seconds": 0.2, "magnification": true,
			"description": "macOS Sonoma: верхняя полупрозрачная строка меню, Dock с увеличением иконок и точками открытых программ, светофоры слева, эффект Genie/Scale."
		}),
	}

static func _make(cfg: Dictionary) -> OsVisualProfile:
	var p: OsVisualProfile = OsVisualProfile.new()
	p.id = str(cfg["id"])
	p.display_name = str(cfg["display"])
	p.short_name = str(cfg["short"])
	p.wallpaper = str(cfg["wallpaper"])
	p.accent = cfg["accent"]
	p.accent_dim = cfg["accent_dim"]
	p.highlight_color = cfg["highlight"]
	p.surface = cfg["surface"]
	p.surface_light = cfg["surface_light"]
	p.window_surface = cfg["window_surface"]
	p.window_text = cfg["window_text"]
	p.border = cfg["border"]
	p.text = cfg["text"]
	p.text_muted = cfg["text_muted"]
	p.taskbar_bg = cfg["taskbar_bg"]
	p.taskbar_text = cfg["taskbar_text"]
	p.taskbar_position = str(cfg["taskbar_position"])
	p.menu_label = str(cfg["menu_label"])
	p.menu_icon = str(cfg["menu_icon"])
	p.settings_label = str(cfg["settings_label"])
	p.settings_title = str(cfg["settings_title"])
	p.sidebar_items = cfg["sidebar_items"]
	p.window_controls_side = str(cfg["controls_side"])
	p.window_button_icons = cfg["button_icons"]
	p.titlebar_bg = cfg["titlebar_bg"]
	p.prompt_color = cfg["prompt_color"]
	p.terminal_bg = cfg["terminal_bg"]
	p.terminal_text = cfg["terminal_text"]
	p.terminal_error = cfg["terminal_error"]
	p.corner_radius = int(cfg["corner_radius"])
	p.icon_dir = str(cfg["icon_dir"])
	p.menu_window_size = cfg["menu_window_size"]
	p.menu_placement = str(cfg["menu_placement"])
	p.anim_name = str(cfg["anim_name"])
	p.anim_open_seconds = float(cfg["anim_open_seconds"])
	p.magnification = bool(cfg["magnification"])
	p.description = str(cfg["description"])
	return p

static func get_profile(profile_id: String) -> OsVisualProfile:
	return PROFILES.get(profile_id, PROFILES["linux"])

static func get_ids() -> Array:
	return PROFILES.keys()
