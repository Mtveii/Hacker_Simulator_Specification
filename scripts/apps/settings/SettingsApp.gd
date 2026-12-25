class_name SettingsApp
extends Control

@onready var save_service: SaveService = get_node("/root/SaveService")
@onready var terminal_app: TerminalApp = null

@onready var profile_select: OptionButton = %ProfileSelect
@onready var btn_apply_profile: Button = %BtnApplyProfile
@onready var volume_slider: HSlider = %VolumeSlider
@onready var ui_scale_slider: HSlider = %UiScaleSlider

func _ready() -> void:
	profile_select.add_item("Linux (Bash)", 0)
	profile_select.add_item("Windows (PowerShell)", 1)
	profile_select.add_item("macOS (zsh)", 2)
	profile_select.select(0)
	if save_service.terminal_profile == "windows":
		profile_select.select(1)
	elif save_service.terminal_profile == "macos":
		profile_select.select(2)

	btn_apply_profile.pressed.connect(_on_apply_profile_pressed)
	volume_slider.value_changed.connect(_on_volume_changed)
	ui_scale_slider.value_changed.connect(_on_ui_scale_changed)

	volume_slider.value = 50
	ui_scale_slider.value = 100

func _on_apply_profile_pressed() -> void:
	var index: int = profile_select.selected
	var profile_id: String = "linux"
	match index:
		0: profile_id = "linux"
		1: profile_id = "windows"
		2: profile_id = "macos"

	save_service.terminal_profile = profile_id
	save_service.settings["terminal_profile"] = profile_id
	_save()

	if terminal_app != null:
		terminal_app.set_profile(profile_id)

func _on_volume_changed(value: float) -> void:
	save_service.settings["volume"] = value
	_save()

func _on_ui_scale_changed(value: float) -> void:
	save_service.settings["ui_scale"] = value
	_save()

func _save() -> void:
	var data: Dictionary = {
		"save_version": 1,
		"terminal_profile": save_service.terminal_profile,
		"completed_missions": save_service.completed_missions,
		"next_order": save_service.next_order,
		"active_mission_id": save_service.active_mission_id,
		"active_step_index": save_service.active_step_index,
		"settings": save_service.settings,
		"mission_variables": save_service.mission_variables,
		"mission_completed_steps": save_service.mission_completed_steps,
	}
	save_service.save(data)
