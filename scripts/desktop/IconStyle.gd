class_name IconStyle
extends RefCounted

## Shared helpers for crisp, contrast-safe icon rendering.
## Symbolic UI icons are authored white and tinted with Button theme colors,
## TreeItem icon modulations or CanvasItem.self_modulate. App tile icons keep
## their own colors, so they are tinted pure white.

const FILTER: int = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
const TILE_TINT: Color = Color(1, 1, 1, 1)

static func apply_filter(item: CanvasItem) -> void:
	if item != null:
		item.texture_filter = FILTER

static func set_indicator(rect: TextureRect, color: Color) -> void:
	if rect == null:
		return
	rect.self_modulate = color
	rect.texture_filter = FILTER
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

static func set_button_colors(button: Button, color: Color) -> void:
	set_button_state_colors(button, color, color, color, color)

static func set_button_state_colors(button: Button, normal: Color, hover: Color, pressed: Color, disabled: Color = Color(-1, -1, -1, 0)) -> void:
	if button == null:
		return
	var disabled_color: Color = normal if disabled.r < 0.0 else disabled
	button.add_theme_color_override("icon_normal_color", normal)
	button.add_theme_color_override("icon_hover_color", hover)
	button.add_theme_color_override("icon_pressed_color", pressed)
	button.add_theme_color_override("icon_hover_pressed_color", pressed)
	button.add_theme_color_override("icon_focus_color", normal)
	button.add_theme_color_override("icon_disabled_color", disabled_color)
	button.texture_filter = FILTER

## Configures a Button to show its icon at a fixed maximum width (height follows
## the texture aspect) instead of the rasterized SVG size (svg/scale x nominal).
static func configure_icon_button(button: Button, max_width: int, normal: Color, hover: Color = Color(-1, -1, -1, 0), pressed: Color = Color(-1, -1, -1, 0), disabled: Color = Color(-1, -1, -1, 0)) -> void:
	if button == null:
		return
	button.expand_icon = true
	if max_width > 0:
		button.add_theme_constant_override("icon_max_width", max_width)
	else:
		button.remove_theme_constant_override("icon_max_width")
	var hover_color: Color = normal if hover.r < 0.0 else hover
	var pressed_color: Color = pressed if pressed.r < 0.0 else pressed
	set_button_state_colors(button, normal, hover_color, pressed_color, disabled)
