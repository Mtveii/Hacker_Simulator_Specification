class_name FirstRunSetup
extends Control

@onready var save_service: SaveService = get_node("/root/SaveService")
@onready var btn_linux: Button = %BtnLinux
@onready var btn_windows: Button = %BtnWindows
@onready var btn_macos: Button = %BtnMacos

func _ready() -> void:
	btn_linux.grab_focus()

func _on_btn_linux_pressed() -> void:
	_save_and_continue("linux")

func _on_btn_windows_pressed() -> void:
	_save_and_continue("windows")

func _on_btn_macos_pressed() -> void:
	_save_and_continue("macos")

func apply_profile(profile: String) -> void:
	var data: Dictionary = {
		"save_version": 1,
		"terminal_profile": profile,
		"completed_missions": [],
		"next_order": 1,
		"active_mission_id": "",
		"active_step_index": 0,
		"settings": {}
	}
	save_service.save_service_apply(data)
	if is_inside_tree():
		var visual_service: VisualThemeService = get_node("/root/VisualThemeService")
		visual_service.apply(profile)
	save_service.save(data)

func _save_and_continue(profile: String) -> void:
	apply_profile(profile)
	get_tree().change_scene_to_file("res://scenes/desktop/Desktop.tscn")
