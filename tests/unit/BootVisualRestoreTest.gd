class_name BootVisualRestoreTest
extends Node

var passed: int = 0
var failed: int = 0

func _ready() -> void:
	_run_all()
	_print_summary()

func _run_all() -> void:
	var save: SaveService = get_node("/root/SaveService")
	var visual: VisualThemeService = get_node("/root/VisualThemeService")
	var backup: String = _read_save()
	var boot: Node = load("res://scripts/boot/Boot.gd").new()
	boot.save_service = save
	boot.visual_service = visual

	save.save({"save_version": 1, "terminal_profile": "windows", "settings": {"wallpaper_variant": "default"}})
	visual.apply("linux")
	boot._save_service_from_dict({
		"save_version": 1,
		"terminal_profile": "windows",
		"settings": {"wallpaper_variant": "default"},
		"completed_missions": ["repo_clone_basics"],
		"next_order": 2
	})
	_check("BVR-01: saved OS profile applied on boot", visual.current_profile_id == "windows")
	_check("BVR-02: shell profile matches visual profile", save.terminal_profile == "windows")
	_check("BVR-03: saved progress applied", save.next_order == 2 and "repo_clone_basics" in save.completed_missions)

	visual.apply("linux")
	boot._save_service_from_dict({"save_version": 1, "terminal_profile": "unknown", "completed_missions": 42, "settings": "bad"})
	_check("BVR-04: invalid saved data normalized safely", save.terminal_profile == "linux" and save.completed_missions is Array and save.settings is Dictionary)
	_check("BVR-05: visual profile stays valid on corrupt save", visual.current_profile_id == "linux")

	boot.free()
	_restore_save(backup)
	visual.apply("linux")

func _read_save() -> String:
	var f: FileAccess = FileAccess.open("user://save.json", FileAccess.READ)
	if f == null:
		return ""
	var text: String = f.get_as_text()
	f.close()
	return text

func _restore_save(backup: String) -> void:
	var f: FileAccess = FileAccess.open("user://save.json", FileAccess.WRITE)
	if f != null:
		f.store_string(backup)
		f.close()

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("BootVisualRestoreTest: %d passed, %d failed" % [passed, failed])
