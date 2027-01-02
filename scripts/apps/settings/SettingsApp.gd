class_name SettingsApp
extends Control

@onready var save_service: SaveService = get_node("/root/SaveService")
@onready var window_manager: DesktopWindowManager = get_node("/root/DesktopWindowManager")
@onready var visual_service: VisualThemeService = get_node("/root/VisualThemeService")

@onready var profile_select: OptionButton = %ProfileSelect
@onready var profile_desc: Label = $Shell/Body/Content/Scroll/Sections/Appearance/ProfileDesc
@onready var btn_apply_profile: Button = %BtnApplyProfile
@onready var wallpaper_select: OptionButton = %WallpaperSelect
@onready var animation_check: CheckButton = %AnimationCheck
@onready var volume_slider: HSlider = %VolumeSlider
@onready var ui_scale_slider: HSlider = %UiScaleSlider
@onready var title_label: Label = $Shell/Header/HeaderRow/Title
@onready var sidebar_items: VBoxContainer = $Shell/Body/Sidebar/SidebarBox/Items
@onready var sidebar_panel: PanelContainer = $Shell/Body/Sidebar
@onready var header_panel: PanelContainer = $Shell/Header
@onready var content_panel: PanelContainer = $Shell/Body/Content

var _terminal_app: TerminalApp = null

func _ready() -> void:
	profile_select.add_item("Linux Mint / Cinnamon (Bash)", 0)
	profile_select.add_item("Windows 11 (PowerShell)", 1)
	profile_select.add_item("macOS Sonoma (zsh)", 2)
	wallpaper_select.add_item("По умолчанию", 0)
	wallpaper_select.add_item("Альтернативные (Linux)", 1)
	profile_select.select(0)
	match save_service.terminal_profile:
		"windows": profile_select.select(1)
		"macos": profile_select.select(2)

	btn_apply_profile.pressed.connect(_on_apply_profile_pressed)
	wallpaper_select.item_selected.connect(_on_wallpaper_changed)
	animation_check.toggled.connect(_on_animation_toggled)
	volume_slider.value_changed.connect(_on_volume_changed)
	ui_scale_slider.value_changed.connect(_on_ui_scale_changed)

	visual_service.visual_profile_changed.connect(func(_id: String): _apply_os_visual())
	_apply_os_visual()

	volume_slider.value = float(save_service.settings.get("volume", 50.0))
	ui_scale_slider.value = float(save_service.settings.get("ui_scale", 100.0))
	animation_check.button_pressed = bool(save_service.settings.get("animations", true))
	wallpaper_select.select(1 if save_service.settings.get("wallpaper_variant", "default") == "alternate" else 0)
	btn_apply_profile.disabled = save_service.active_mission_id != ""
	_on_volume_changed(volume_slider.value)
	_on_ui_scale_changed(ui_scale_slider.value)

func _apply_os_visual() -> void:
	var p: OsVisualProfile = OsVisualProfile.get_profile(visual_service.current_profile_id)
	title_label.text = p.settings_title
	profile_desc.text = p.description
	_apply_toggle_icons(p)
	for child in sidebar_items.get_children():
		sidebar_items.remove_child(child)
		child.queue_free()
	var accent_label: Label = null
	for label_text in p.sidebar_items:
		var lbl: Label = Label.new()
		lbl.text = label_text.strip_edges()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.custom_minimum_size = Vector2(180, 36)
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 14)
		sidebar_items.add_child(lbl)
		if accent_label == null:
			accent_label = lbl
	if accent_label != null:
		accent_label.add_theme_color_override("font_color", p.accent)
	var sb_side: StyleBoxFlat = StyleBoxFlat.new()
	sb_side.bg_color = p.surface_light
	sb_side.border_color = p.border
	sb_side.border_width_right = 1
	sb_side.content_margin_left = 12.0
	sb_side.content_margin_right = 12.0
	sb_side.content_margin_top = 12.0
	sb_side.content_margin_bottom = 12.0
	sidebar_panel.add_theme_stylebox_override("panel", sb_side)
	var sb_head: StyleBoxFlat = StyleBoxFlat.new()
	sb_head.bg_color = p.titlebar_bg
	sb_head.border_color = p.border
	sb_head.border_width_bottom = 1
	sb_head.content_margin_left = 16.0
	sb_head.content_margin_right = 16.0
	sb_head.content_margin_top = 12.0
	sb_head.content_margin_bottom = 12.0
	header_panel.add_theme_stylebox_override("panel", sb_head)
	var sb_content: StyleBoxFlat = StyleBoxFlat.new()
	sb_content.bg_color = p.window_surface
	sb_content.content_margin_left = 16.0
	sb_content.content_margin_right = 16.0
	sb_content.content_margin_top = 16.0
	sb_content.content_margin_bottom = 16.0
	content_panel.add_theme_stylebox_override("panel", sb_content)

func _apply_toggle_icons(p: OsVisualProfile) -> void:
	# The engine's default CheckButton track is white and disappears on light surfaces.
	var off_track: Color = p.window_surface.lerp(p.text_muted, 0.5)
	animation_check.add_theme_icon_override("unchecked", _toggle_icon(off_track, Color.WHITE, false))
	animation_check.add_theme_icon_override("checked", _toggle_icon(p.accent, Color.WHITE, true))

func _toggle_icon(track: Color, knob: Color, on: bool) -> ImageTexture:
	var knob_cx: int = 23 if on else 9
	var svg: String = '<svg xmlns="http://www.w3.org/2000/svg" width="32" height="16" viewBox="0 0 32 16"><rect x="1" y="2" width="30" height="12" rx="6" fill="%s"/><circle cx="%d" cy="8" r="5" fill="%s"/></svg>' % [track.to_html(false), knob_cx, knob.to_html(false)]
	var image: Image = Image.new()
	image.load_svg_from_string(svg, 1.0)
	return ImageTexture.create_from_image(image)

func _on_apply_profile_pressed() -> void:
	if save_service.active_mission_id != "":
		return
	var profile_id: String = "linux"
	match profile_select.selected:
		1: profile_id = "windows"
		2: profile_id = "macos"
	save_service.terminal_profile = profile_id
	save_service.settings["terminal_profile"] = profile_id
	visual_service.apply(profile_id, str(save_service.settings.get("wallpaper_variant", "default")))
	_save()
	_terminal_app = window_manager.get_app_content("terminal") as TerminalApp
	if _terminal_app != null:
		_terminal_app.set_profile(profile_id)
	window_manager.play_sfx("click")

func _on_wallpaper_changed(_index: int) -> void:
	var variant: String = "alternate" if wallpaper_select.selected == 1 else "default"
	save_service.settings["wallpaper_variant"] = variant
	visual_service.apply(visual_service.current_profile_id, variant)
	_save()

func _on_animation_toggled(enabled: bool) -> void:
	save_service.settings["animations"] = enabled
	_save()

func _on_volume_changed(value: float) -> void:
	save_service.settings["volume"] = value
	window_manager.set_sfx_volume(value)
	_save()

func _on_ui_scale_changed(value: float) -> void:
	save_service.settings["ui_scale"] = value
	get_tree().root.content_scale_factor = clampf(value / 100.0, 0.5, 2.0)
	_save()

func _save() -> void:
	save_service.save()
