class_name VisualThemeService
extends Node

signal visual_profile_changed(profile_id: String)

var current_profile_id: String = "linux"
var wallpaper_variant: String = "default"

func _ready() -> void:
	apply(current_profile_id)

func apply(profile_id: String, variant: String = wallpaper_variant) -> void:
	var p: OsVisualProfile = OsVisualProfile.get_profile(profile_id)
	current_profile_id = p.id
	wallpaper_variant = variant
	var theme: Theme = _build_theme(p)
	get_tree().root.theme = theme
	visual_profile_changed.emit(p.id)
	_refresh_controls()

func _refresh_controls() -> void:
	var p: OsVisualProfile = OsVisualProfile.get_profile(current_profile_id)
	_apply_role_to_tree(get_tree().root, p)

func _apply_role_to_tree(node: Node, p: OsVisualProfile) -> void:
	if node is Control:
		var c: Control = node as Control
		var role: String = str(c.get_meta("os_role", ""))
		var color_prop: String = "default_color" if c is RichTextLabel else "font_color"
		match role:
			"accent":
				c.add_theme_color_override(color_prop, p.accent)
			"muted":
				c.add_theme_color_override(color_prop, p.text_muted)
			"text":
				c.add_theme_color_override(color_prop, p.text)
			"terminal_text":
				c.add_theme_color_override(color_prop, p.terminal_text)
			"window_text":
				c.add_theme_color_override(color_prop, p.window_text)
			"taskbar_text":
				c.add_theme_color_override(color_prop, p.taskbar_text)
			"prompt":
				c.add_theme_color_override("font_color", p.prompt_color)
			"":
				pass
	for child in node.get_children():
		_apply_role_to_tree(child, p)

func get_wallpaper() -> String:
	var p: OsVisualProfile = OsVisualProfile.get_profile(current_profile_id)
	if wallpaper_variant == "alternate" and p.id == "linux":
		return "res://assets/wallpapers/desktop_slate.webp"
	return p.wallpaper

func _build_theme(p: OsVisualProfile) -> Theme:
	var theme: Theme = Theme.new()
	theme.default_font = load("res://assets/fonts/ui.ttf")

	theme.set_color("desktop_bg", "Control", Color(0.118, 0.133, 0.165, 1))
	theme.set_color("surface", "Control", p.surface)
	theme.set_color("surface_light", "Control", p.surface_light)
	theme.set_color("border", "Control", p.border)
	theme.set_color("text", "Control", p.text)
	theme.set_color("text_muted", "Control", p.text_muted)
	theme.set_color("accent_orange", "Control", p.accent)
	theme.set_color("accent_orange_dim", "Control", p.accent_dim)
	theme.set_color("accent", "Control", p.accent)
	theme.set_color("accent_dim", "Control", p.accent_dim)
	theme.set_color("default_color", "RichTextLabel", p.text)
	theme.set_color("font_color", "Label", p.text)
	theme.set_color("font_color", "Tree", p.text)
	theme.set_color("font_color", "ItemList", p.text)
	theme.set_color("stderr", "Control", p.terminal_error)
	theme.set_color("stdout_dim", "Control", p.prompt_color)
	theme.set_color("terminal_bg", "Control", p.terminal_bg)
	theme.set_font("ui", "Control", load("res://assets/fonts/ui.ttf"))
	theme.set_font("mono", "Control", load("res://assets/fonts/mono.ttf"))
	theme.set_font_size("small", "Control", 12)
	theme.set_font_size("base", "Control", 14)
	theme.set_font_size("large", "Control", 16)
	theme.set_font_size("title", "Control", 20)

	theme.set_stylebox("panel", "PanelContainer", _box(p.surface, p.border, p.corner_radius))
	theme.set_stylebox("panel", "WindowFrame", _box(p.surface, p.border, p.corner_radius))
	theme.set_stylebox("normal", "Button", _box(p.surface_light, p.border, 4))
	theme.set_stylebox("hover", "Button", _box(p.surface_light.lerp(p.accent, 0.12), p.border, 4))
	theme.set_stylebox("pressed", "Button", _box(p.accent, p.accent_dim, 4))
	theme.set_stylebox("normal", "LineEdit", _box(p.window_surface, p.border, 3))
	theme.set_color("font_color", "Button", p.text)
	theme.set_color("font_color", "Control", p.text)
	theme.set_color("font_color", "LineEdit", p.window_text)
	return theme

func _box(bg: Color, border: Color, radius: int) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = 8.0
	sb.content_margin_top = 3.0
	sb.content_margin_right = 8.0
	sb.content_margin_bottom = 3.0
	return sb
