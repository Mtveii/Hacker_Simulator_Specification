class_name SettingsApp
extends Control

@onready var save_service: SaveService = get_node("/root/SaveService")
@onready var window_manager: DesktopWindowManager = get_node("/root/DesktopWindowManager")
@onready var visual_service: VisualThemeService = get_node("/root/VisualThemeService")

@onready var profile_select: OptionButton = %ProfileSelect
@onready var btn_apply_profile: Button = %BtnApplyProfile
@onready var volume_slider: HSlider = %VolumeSlider
@onready var ui_scale_slider: HSlider = %UiScaleSlider
@onready var title_label: Label = $VBox/Title

var _terminal_app: TerminalApp = null

func _ready() -> void:
	profile_select.add_item("Linux Mint / Cinnamon (Bash)", 0)
	profile_select.add_item("Windows 11 (PowerShell)", 1)
	profile_select.add_item("macOS Sonoma (zsh)", 2)
	profile_select.select(0)
	if save_service.terminal_profile == "windows":
		profile_select.select(1)
	elif save_service.terminal_profile == "macos":
		profile_select.select(2)

	btn_apply_profile.pressed.connect(_on_apply_profile_pressed)
	volume_slider.value_changed.connect(_on_volume_changed)
	ui_scale_slider.value_changed.connect(_on_ui_scale_changed)

	visual_service.visual_profile_changed.connect(func(_id: String): _apply_os_labels())
	_apply_os_labels()

	volume_slider.value = float(save_service.settings.get("volume", 50.0))
	ui_scale_slider.value = float(save_service.settings.get("ui_scale", 100.0))
	btn_apply_profile.disabled = save_service.active_mission_id != ""
	_on_volume_changed(volume_slider.value)
	_on_ui_scale_changed(ui_scale_slider.value)

func _apply_os_labels() -> void:
	var p: OsVisualProfile = OsVisualProfile.get_profile(visual_service.current_profile_id)
	match p.id:
		"windows":
			title_label.text = "Параметры"
		"macos":
			title_label.text = "Системные настройки"
		_:
			title_label.text = "Настройки"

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

func _on_volume_changed(value: float) -> void:
	save_service.settings["volume"] = value
	window_manager.set_sfx_volume(value)
	_save()

func _on_ui_scale_changed(value: float) -> void:
	save_service.settings["ui_scale"] = value
	get_tree().root.content_scale_factor = 100.0 / max(value, 1.0)
	_save()

func _save() -> void:
	save_service.save()
