class_name VisualThemeService
extends Node

signal visual_profile_changed(profile_id: String)

## Shared spacing/control scale (4 px grid). Scenes use the same values via
## theme constants so shell chrome and app surfaces keep one rhythm.
const SPACE_XS: int = 4
const SPACE_S: int = 8
const SPACE_M: int = 12
const SPACE_L: int = 16
const SPACE_XL: int = 24
const SPACE_XXL: int = 32
const BUTTON_HEIGHT_COMPACT: int = 28
const BUTTON_HEIGHT_STANDARD: int = 32
const BUTTON_HEIGHT_PRIMARY: int = 36
const ICON_BUTTON_SIZE: int = 32
const WINDOW_CONTENT_PADDING: int = 12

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

	theme.set_constant("spacing_xs", "Control", SPACE_XS)
	theme.set_constant("spacing_s", "Control", SPACE_S)
	theme.set_constant("spacing_m", "Control", SPACE_M)
	theme.set_constant("spacing_l", "Control", SPACE_L)
	theme.set_constant("spacing_xl", "Control", SPACE_XL)
	theme.set_constant("spacing_xxl", "Control", SPACE_XXL)
	theme.set_constant("button_height_compact", "Control", BUTTON_HEIGHT_COMPACT)
	theme.set_constant("button_height_standard", "Control", BUTTON_HEIGHT_STANDARD)
	theme.set_constant("button_height_primary", "Control", BUTTON_HEIGHT_PRIMARY)
	theme.set_constant("icon_button_size", "Control", ICON_BUTTON_SIZE)
	theme.set_constant("content_padding", "Control", WINDOW_CONTENT_PADDING)

	theme.set_stylebox("panel", "PanelContainer", _box(p.surface, p.border, p.corner_radius))
	theme.set_stylebox("panel", "WindowFrame", _box(p.surface, p.border, p.corner_radius))
	theme.set_stylebox("normal", "Button", _box(p.surface_light, p.border, 4, 12.0, 5.0))
	theme.set_stylebox("hover", "Button", _box(p.surface_light.lerp(p.accent, 0.12), p.border, 4, 12.0, 5.0))
	theme.set_stylebox("pressed", "Button", _box(p.accent, p.accent_dim, 4, 12.0, 5.0))
	var disabled_box: StyleBoxFlat = _box(p.surface_light.lerp(p.surface, 0.45), p.border, 4, 12.0, 5.0)
	disabled_box.bg_color.a *= 0.8
	theme.set_stylebox("disabled", "Button", disabled_box)
	var focus_box: StyleBoxFlat = _box(Color(0, 0, 0, 0), p.accent, 4, 12.0, 5.0)
	theme.set_stylebox("focus", "Button", focus_box)
	theme.set_stylebox("normal", "LineEdit", _box(p.window_surface, p.border, 3, 10.0, 5.0))
	theme.set_color("font_color", "Button", p.text)
	theme.set_color("font_color", "Control", p.text)
	theme.set_color("font_hover_color", "Button", p.text)
	theme.set_color("font_pressed_color", "Button", p.text)
	theme.set_color("font_focus_color", "Button", p.text)
	theme.set_color("font_disabled_color", "Button", p.text_muted)
	theme.set_color("font_color", "LineEdit", p.window_text)
	theme.set_color("font_color", "CheckButton", p.text)
	theme.set_color("font_hover_color", "CheckButton", p.text)
	theme.set_color("font_pressed_color", "CheckButton", p.text)
	theme.set_color("font_focus_color", "CheckButton", p.text)
	# CheckButton inherits Button styleboxes unless overridden; without this a
	# switched-on toggle paints the whole row with the accent pressed fill.
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		theme.set_stylebox(state, "CheckButton", StyleBoxEmpty.new())
	return theme

func _box(bg: Color, border: Color, radius: int, pad_h: float = 8.0, pad_v: float = 3.0) -> StyleBoxFlat:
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
	sb.content_margin_left = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_right = pad_h
	sb.content_margin_bottom = pad_v
	return sb
