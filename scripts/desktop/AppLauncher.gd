class_name AppLauncher
extends PanelContainer

@onready var window_manager: DesktopWindowManager = get_node("/root/DesktopWindowManager")
@onready var visual_service: VisualThemeService = get_node("/root/VisualThemeService")
@onready var header_label: Label = $LauncherBox/Header
@onready var close_button: Button = $LauncherBox/BtnClose
@onready var menu_box: VBoxContainer = $LauncherBox

const WINDOWS_PINNED_COLUMNS: int = 6
const WINDOWS_DETAILED_COLUMNS: int = 3
const MACOS_COLUMNS: int = 4
const WINDOWS_TILE: float = 72.0
const WINDOWS_DETAILED_SIZE: Vector2 = Vector2(160, 40)
const MACOS_TILE: float = 84.0
const LINUX_ROW_HEIGHT: float = 40.0
const PANEL_PADDING: int = 14
const CLOSE_SIZE: Vector2 = Vector2(100, 32)

var app_list: Array[Dictionary] = [
	{"id": "terminal", "title": "Терминал", "scene": "res://scenes/apps/terminal/TerminalApp.tscn"},
	{"id": "freelance", "title": "Заказы", "scene": "res://scenes/apps/freelance/FreelanceApp.tscn"},
	{"id": "browser", "title": "Браузер", "scene": "res://scenes/apps/browser/BrowserApp.tscn"},
	{"id": "mail", "title": "Почта", "scene": "res://scenes/apps/mail/MailApp.tscn"},
	{"id": "files", "title": "Файлы", "scene": "res://scenes/apps/files/FilesApp.tscn"},
	{"id": "settings", "title": "Настройки", "scene": "res://scenes/apps/settings/SettingsApp.tscn"},
]

var _search: LineEdit = null
var _apps_host: Control = null
var _footer: HBoxContainer = null
var _all_apps_btn: Button = null
var _rec_hint: Label = null
var _show_all_apps: bool = false

func _ready() -> void:
	visible = false
	visual_service.visual_profile_changed.connect(func(_id: String): _build_menu())
	_build_menu()

func _clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func _build_menu() -> void:
	for child in menu_box.get_children():
		if child.get_meta("dynamic", false):
			menu_box.remove_child(child)
			child.queue_free()
	var menu: VBoxContainer = %Menu
	_clear_children(menu)

	var p: OsVisualProfile = OsVisualProfile.get_profile(visual_service.current_profile_id)
	_show_all_apps = false
	_all_apps_btn = null
	_footer = null
	_rec_hint = null
	_apps_host = null
	custom_minimum_size = p.menu_window_size
	size = p.menu_window_size
	add_theme_stylebox_override("panel", _menu_box(p))

	_search = LineEdit.new()
	_search.placeholder_text = "Поиск приложений..." if p.id != "windows" else "Поиск приложений, параметров и документов"
	_search.custom_minimum_size = Vector2(0, VisualThemeService.BUTTON_HEIGHT_STANDARD)
	_search.add_theme_font_size_override("font_size", 13)
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.set_meta("dynamic", true)
	menu_box.add_child(_search)
	_search.text_changed.connect(func(_t: String): _rebuild_apps())

	header_label.text = ""
	header_label.visible = true
	header_label.clip_text = true
	header_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	close_button.visible = true
	close_button.text = "Закрыть"
	close_button.custom_minimum_size = CLOSE_SIZE
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu.size_flags_vertical = Control.SIZE_EXPAND_FILL

	if p.id == "windows":
		_build_windows_layout(menu, p)
	elif p.id == "macos":
		_build_macos_layout(menu, p)
	else:
		_build_linux_layout(menu)

	_rebuild_apps()

func _build_linux_layout(menu: VBoxContainer) -> void:
	header_label.text = "Меню приложений"
	close_button.visible = true
	close_button.text = "Закрыть"
	menu.add_theme_constant_override("separation", 2)
	_apps_host = menu
	menu_box.add_theme_constant_override("separation", 10)
	_order_box_children([header_label, _search, menu, close_button])

func _build_windows_layout(menu: VBoxContainer, p: OsVisualProfile) -> void:
	header_label.text = "Закреплённые"
	close_button.visible = false
	menu.add_theme_constant_override("separation", 0)
	menu_box.add_theme_constant_override("separation", 8)

	var grid: GridContainer = GridContainer.new()
	grid.columns = WINDOWS_PINNED_COLUMNS
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.set_meta("dynamic", true)
	menu.add_child(grid)
	_apps_host = grid

	var all_btn: Button = Button.new()
	all_btn.text = "Все приложения  ›"
	all_btn.flat = true
	all_btn.custom_minimum_size = Vector2(160, VisualThemeService.BUTTON_HEIGHT_STANDARD)
	all_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	all_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	all_btn.add_theme_font_size_override("font_size", 13)
	all_btn.pressed.connect(_toggle_all_apps)
	all_btn.set_meta("dynamic", true)
	menu_box.add_child(all_btn)
	_all_apps_btn = all_btn

	var sep: ColorRect = ColorRect.new()
	sep.color = p.border
	sep.custom_minimum_size = Vector2(0, 1)
	sep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sep.set_meta("dynamic", true)
	menu_box.add_child(sep)

	var rec_label: Label = Label.new()
	rec_label.text = "Рекомендации"
	rec_label.add_theme_font_size_override("font_size", 15)
	rec_label.add_theme_color_override("font_color", p.text)
	rec_label.set_meta("dynamic", true)
	menu_box.add_child(rec_label)

	var rec_hint: Label = Label.new()
	rec_hint.text = "Нет недавних элементов"
	rec_hint.add_theme_font_size_override("font_size", 12)
	rec_hint.add_theme_color_override("font_color", p.text_muted)
	rec_hint.set_meta("dynamic", true)
	menu_box.add_child(rec_hint)
	_rec_hint = rec_hint

	var bottom_spacer: Control = Control.new()
	bottom_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_spacer.set_meta("dynamic", true)
	menu_box.add_child(bottom_spacer)

	_footer = HBoxContainer.new()
	var user: Button = Button.new()
	user.text = "player"
	user.flat = true
	user.alignment = HORIZONTAL_ALIGNMENT_LEFT
	user.custom_minimum_size = Vector2(120, VisualThemeService.BUTTON_HEIGHT_STANDARD)
	user.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	user.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	user.add_theme_font_size_override("font_size", 13)
	user.add_theme_color_override("font_color", p.text)
	user.pressed.connect(func(): _open_app("settings", "res://scenes/apps/settings/SettingsApp.tscn"))
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_footer.add_child(user)
	_footer.add_child(spacer)
	_footer.set_meta("dynamic", true)
	menu_box.add_child(_footer)

	_order_box_children([header_label, _search, menu, all_btn, sep, rec_label, rec_hint, bottom_spacer, _footer])

func _build_macos_layout(menu: VBoxContainer, p: OsVisualProfile) -> void:
	header_label.text = "Приложения"
	close_button.visible = true
	close_button.text = "Готово"
	menu.add_theme_constant_override("separation", 0)
	menu_box.add_theme_constant_override("separation", 10)

	var grid: GridContainer = GridContainer.new()
	grid.columns = MACOS_COLUMNS
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.set_meta("dynamic", true)
	menu.add_child(grid)
	_apps_host = grid
	_order_box_children([header_label, _search, menu, close_button])

func _order_box_children(order: Array) -> void:
	for i in range(order.size()):
		menu_box.move_child(order[i], i)
	# Keep the hidden close button last so it never affects visible spacing.
	if not close_button.visible:
		menu_box.move_child(close_button, menu_box.get_child_count() - 1)

func _app_icon(app_id: String) -> Texture2D:
	var p: OsVisualProfile = OsVisualProfile.get_profile(visual_service.current_profile_id)
	var path: String = p.icon_dir + "/" + app_id + ".svg"
	return load(path) if ResourceLoader.exists(path) else null

func _toggle_all_apps() -> void:
	_show_all_apps = not _show_all_apps
	if _all_apps_btn != null:
		_all_apps_btn.text = "‹ Назад" if _show_all_apps else "Все приложения  ›"
	if _search != null:
		_search.text = ""
	_rebuild_apps()

func _rebuild_apps() -> void:
	if _apps_host == null:
		return
	_clear_children(_apps_host)
	var p: OsVisualProfile = OsVisualProfile.get_profile(visual_service.current_profile_id)
	var detailed: bool = p.id == "windows" and _show_all_apps
	if _apps_host is GridContainer:
		var grid: GridContainer = _apps_host as GridContainer
		if p.id == "windows":
			grid.columns = WINDOWS_DETAILED_COLUMNS if detailed else WINDOWS_PINNED_COLUMNS
			grid.add_theme_constant_override("h_separation", 8 if detailed else 12)
			grid.add_theme_constant_override("v_separation", 8 if detailed else 12)
		else:
			grid.columns = MACOS_COLUMNS
	var query: String = _search.text.strip_edges().to_lower() if _search != null else ""
	var entries: Array = []
	for app in app_list:
		if query != "" and not (query in str(app["title"]).to_lower() or query in str(app["id"]).to_lower()):
			continue
		entries.append(app)

	var grid_cols: int = 0
	var center_mac_rows: bool = false
	var remainder: int = 0
	var left_pad: int = 0
	var right_pad: int = 0
	if _apps_host is GridContainer and p.id == "macos":
		grid_cols = (_apps_host as GridContainer).columns
		remainder = entries.size() % grid_cols
		if remainder != 0:
			center_mac_rows = true
			left_pad = int((grid_cols - remainder) / 2)
			right_pad = grid_cols - remainder - left_pad
	var first_centered_index: int = entries.size() - remainder

	for i in range(entries.size()):
		if center_mac_rows and i == first_centered_index:
			for _pad in range(left_pad):
				_add_grid_spacer(MACOS_TILE)
		var app: Dictionary = entries[i]
		var btn: Button = Button.new()
		btn.text = str(app["title"]) if (detailed or p.id == "linux") else ""
		btn.tooltip_text = str(app["title"])
		btn.icon = _app_icon(str(app["id"]))
		btn.flat = true
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		IconStyle.set_button_colors(btn, IconStyle.TILE_TINT)
		var icon_max: int = 0
		if detailed:
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.custom_minimum_size = WINDOWS_DETAILED_SIZE
			btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			icon_max = 24
		elif p.id == "linux":
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.custom_minimum_size = Vector2(0, LINUX_ROW_HEIGHT)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			icon_max = 28
		elif p.id == "windows":
			btn.custom_minimum_size = Vector2(WINDOWS_TILE, WINDOWS_TILE)
			btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			icon_max = 44
		else:
			btn.custom_minimum_size = Vector2(MACOS_TILE, MACOS_TILE)
			btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			icon_max = 64
		IconStyle.configure_icon_button(btn, icon_max, IconStyle.TILE_TINT)
		_style_launcher_button(btn, p)
		btn.pressed.connect(func(app_id: String = app["id"], scene: String = app["scene"]): _open_app(app_id, scene))
		_apps_host.add_child(btn)
		if center_mac_rows and i == entries.size() - 1:
			for _pad in range(right_pad):
				_add_grid_spacer(MACOS_TILE)

func _add_grid_spacer(size_value: float) -> void:
	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(size_value, size_value)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _apps_host is GridContainer:
		(_apps_host as GridContainer).add_child(spacer)

func _style_launcher_button(btn: Button, p: OsVisualProfile) -> void:
	var radius: int = 8 if p.id == "windows" or p.id == "macos" else 6
	var normal: StyleBoxFlat = _launcher_button_box(Color(0, 0, 0, 0), radius)
	var hover: StyleBoxFlat = _launcher_button_box(Color(p.accent.r, p.accent.g, p.accent.b, 0.16), radius)
	var pressed: StyleBoxFlat = _launcher_button_box(Color(p.accent.r, p.accent.g, p.accent.b, 0.26), radius)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if btn.text != "":
		btn.add_theme_color_override("font_color", p.text)
		btn.add_theme_font_size_override("font_size", 13)

func _launcher_button_box(bg: Color, radius: int = 6) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	return sb

func _menu_box(p: OsVisualProfile) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = p.surface
	sb.border_color = p.accent if p.id == "windows" else p.border
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.corner_radius_top_left = p.corner_radius
	sb.corner_radius_top_right = p.corner_radius
	sb.corner_radius_bottom_left = p.corner_radius
	sb.corner_radius_bottom_right = p.corner_radius
	sb.shadow_size = 8
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.content_margin_left = float(PANEL_PADDING)
	sb.content_margin_top = float(PANEL_PADDING)
	sb.content_margin_right = float(PANEL_PADDING)
	sb.content_margin_bottom = float(PANEL_PADDING)
	return sb

func _get_title(app_id: String) -> String:
	for app in app_list:
		if app["id"] == app_id:
			return app["title"]
	return app_id

func _open_app(app_id: String, scene_path: String) -> void:
	window_manager.open_window(app_id, scene_path, _get_title(app_id))
	window_manager.play_sfx("click")
	hide()

func toggle() -> void:
	visible = not visible
	if visible and _search != null:
		_search.grab_focus()

func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		hide()
		get_viewport().set_input_as_handled()

func _on_btn_close_pressed() -> void:
	hide()
