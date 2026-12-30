class_name RuntimeErrorRegressionTest
extends Node

var passed: int = 0
var failed: int = 0
var finished: bool = false

func is_test_finished() -> bool:
	return finished

func _ready() -> void:
	_run_all()

func _run_all() -> void:
	var git: SimulatedGit = SimulatedGit.new()
	var clone: Dictionary = git.handle(["clone", "https://git.local/northstar/demo-app.git"], "/home/player/")
	_check("RRE-01: git clone formats 100% progress", "Cloning into 'demo-app'" in str(clone.get("stdout", "")) and "100% (18/18)" in str(clone.get("stdout", "")))

	var files: FilesApp = load("res://scenes/apps/files/FilesApp.tscn").instantiate()
	get_tree().root.add_child(files)
	await get_tree().process_frame
	var item: TreeItem = files.tree.get_root()
	while item != null:
		if str(item.get_text(0)) == "README.md":
			break
		item = item.get_next_in_tree()
	if item != null:
		files.tree.item_selected.emit(item, 0)
	_check("RRE-02: FilesApp reacts to Tree.item_selected(item, column)", item != null and "README.md" in files.view_path.text and "demo-app" in files.view_content.text)
	get_tree().root.remove_child(files)
	files.free()

	var boot: Node = load("res://scripts/boot/Boot.gd").new()
	boot.save_service = get_node("/root/SaveService")
	boot.visual_service = null
	boot._save_service_from_dict({"save_version": 1, "terminal_profile": "linux"})
	_check("RRE-03: Boot tolerates missing visual service", boot.save_service.terminal_profile == "linux")
	boot.free()

	_print_summary()
	finished = true

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("RuntimeErrorRegressionTest: %d passed, %d failed" % [passed, failed])
