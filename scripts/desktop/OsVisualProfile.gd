class_name OsVisualProfile
extends RefCounted

var id: String
var display_name: String
var short_name: String
var wallpaper: String
var accent: Color
var accent_dim: Color
var surface: Color
var surface_light: Color
var border: Color
var text: Color
var text_muted: Color
var taskbar_bg: Color
var taskbar_position: String
var menu_label: String
var menu_icon: String
var settings_label: String
var window_controls_side: String
var window_button_icons: Dictionary
var titlebar_bg: Color
var prompt_color: Color
var corner_radius: int
var description: String

static var PROFILES: Dictionary = {}

static func _static_init() -> void:
	PROFILES = {
		"linux": OsVisualProfile._make(
			"linux", "Linux Mint / Cinnamon", "Linux",
			"res://assets/wallpapers/desktop_default.webp",
			Color(0.961, 0.62, 0.043, 1), Color(0.8, 0.482, 0.031, 1),
			Color(0.165, 0.184, 0.22, 1), Color(0.2, 0.227, 0.267, 1),
			Color(0.239, 0.271, 0.314, 1), Color(0.914, 0.918, 0.933, 1),
			Color(0.541, 0.569, 0.612, 1), Color(0.118, 0.133, 0.165, 0.95),
			"bottom_left", "Пуск", "res://assets/icons/menu.svg", "Настройки",
			"right",
			{
				"minimize": "res://assets/icons/minimize.svg",
				"maximize": "res://assets/icons/maximize.svg",
				"restore": "res://assets/icons/restore.svg",
				"close": "res://assets/icons/close.svg"
			},
			Color(0.165, 0.184, 0.22, 1), Color(0.161, 0.678, 0.51, 1), 6,
			"Тёмная рабочая среда в духе Linux Mint/Cinnamon: нижняя панель слева, меню «Пуск», оранжевый акцент."
		),
		"windows": OsVisualProfile._make(
			"windows", "Windows 11", "Windows",
			"res://assets/wallpapers/windows_default.webp",
			Color(0.0, 0.471, 0.831, 1), Color(0.0, 0.353, 0.624, 1),
			Color(0.125, 0.125, 0.133, 1), Color(0.169, 0.169, 0.176, 1),
			Color(0.314, 0.314, 0.329, 1), Color(0.955, 0.955, 0.965, 1),
			Color(0.647, 0.647, 0.671, 1), Color(0.118, 0.133, 0.165, 0.92),
			"bottom_center", "Пуск", "res://assets/icons/win_start.svg", "Параметры",
			"right",
			{
				"minimize": "res://assets/icons/win_minimize.svg",
				"maximize": "res://assets/icons/win_maximize.svg",
				"restore": "res://assets/icons/restore.svg",
				"close": "res://assets/icons/win_close.svg"
			},
			Color(0.125, 0.125, 0.133, 1), Color(0.247, 0.706, 0.98, 1), 8,
			"Визуал Windows 11: синие обои, центрированная панель задач, кнопка «Пуск» с плиткой, синий акцент, PowerShell."
		),
		"macos": OsVisualProfile._make(
			"macos", "macOS Sonoma", "macOS",
			"res://assets/wallpapers/macos_default.webp",
			Color(0.0, 0.478, 0.98, 1), Color(0.0, 0.353, 0.741, 1),
			Color(0.165, 0.165, 0.176, 1), Color(0.215, 0.215, 0.227, 1),
			Color(0.314, 0.314, 0.329, 1), Color(0.941, 0.941, 0.949, 1),
			Color(0.588, 0.588, 0.61, 1), Color(0.92, 0.92, 0.94, 0.85),
			"top", " Finder", "res://assets/icons/mac_apple.svg", "Системные настройки",
			"left",
			{
				"minimize": "res://assets/icons/mac_minimize.svg",
				"maximize": "res://assets/icons/mac_maximize.svg",
				"restore": "res://assets/icons/mac_restore.svg",
				"close": "res://assets/icons/mac_close.svg"
			},
			Color(0.215, 0.215, 0.227, 1), Color(0.161, 0.678, 0.51, 1), 10,
			"Визуал macOS: верхняя строка меню, светофоры слева в заголовке окна, Dock внизу, тёплые обои, zsh."
		),
	}

static func _make(
	p_id: String, p_display: String, p_short: String, p_wallpaper: String,
	p_accent: Color, p_accent_dim: Color, p_surface: Color, p_surface_light: Color,
	p_border: Color, p_text: Color, p_text_muted: Color, p_taskbar_bg: Color,
	p_taskbar_position: String, p_menu_label: String, p_menu_icon: String,
	p_settings_label: String, p_controls_side: String, p_button_icons: Dictionary,
	p_titlebar_bg: Color, p_prompt_color: Color, p_corner_radius: int, p_description: String
) -> OsVisualProfile:
	var p: OsVisualProfile = OsVisualProfile.new()
	p.id = p_id
	p.display_name = p_display
	p.short_name = p_short
	p.wallpaper = p_wallpaper
	p.accent = p_accent
	p.accent_dim = p_accent_dim
	p.surface = p_surface
	p.surface_light = p_surface_light
	p.border = p_border
	p.text = p_text
	p.text_muted = p_text_muted
	p.taskbar_bg = p_taskbar_bg
	p.taskbar_position = p_taskbar_position
	p.menu_label = p_menu_label
	p.menu_icon = p_menu_icon
	p.settings_label = p_settings_label
	p.window_controls_side = p_controls_side
	p.window_button_icons = p_button_icons
	p.titlebar_bg = p_titlebar_bg
	p.prompt_color = p_prompt_color
	p.corner_radius = p_corner_radius
	p.description = p_description
	return p

static func get_profile(profile_id: String) -> OsVisualProfile:
	return PROFILES.get(profile_id, PROFILES["linux"])

static func get_ids() -> Array:
	return PROFILES.keys()
