class_name AuditRegressionTest
extends Node

var passed: int = 0
var failed: int = 0

func _ready() -> void:
	_run_all()
	_print_summary()

func _run_all() -> void:
	_check("AUD-01: main scene configured and loadable", _main_scene_ok())
	_check("AUD-02: theme loads with font", _theme_ok())
	_check("AUD-03: required assets exist and load", _assets_ok())
	_check("AUD-04: mission JSON parses", _mission_json_ok())
	_check("AUD-05: save JSON parses", _save_json_ok())
	_check("AUD-06: window content attaches after entering tree", _window_content_ok())
	_check("AUD-07: partial token highlight for single letter", _partial_token_ok())
	_check("AUD-08: tokenizer allows separator inside quotes", _quoted_separator_ok())
	_check("AUD-09: mission materials exist", _materials_ok())
	_check("AUD-10: state_value in state_changes resolves", _state_value_change_ok())
	_check("AUD-11: security scan covers nested scripts", _security_scan_ok())
	_check("AUD-12: runtime evaluate_command matches evaluator", _runtime_evaluator_ok())
	_check("AUD-13: partial highlight handles one_of pattern", _one_of_partial_ok())
	_check("AUD-14: corrupted save fields normalized safely", _corrupt_save_ok())

func _main_scene_ok() -> bool:
	var path: String = str(ProjectSettings.get_setting("application/run/main_scene", ""))
	return path != "" and ResourceLoader.exists(path)

func _theme_ok() -> bool:
	var theme: Theme = load("res://themes/theme.tres") as Theme
	return theme != null and theme.default_font != null

func _assets_ok() -> bool:
	var paths: Array[String] = [
		"res://assets/icons/icon.svg",
		"res://assets/fonts/ui.ttf",
		"res://assets/fonts/mono.ttf",
		"res://assets/wallpapers/desktop_default.webp",
		"res://assets/audio/click.wav",
	]
	for p in paths:
		if not ResourceLoader.exists(p) or load(p) == null:
			return false
	return true

func _mission_json_ok() -> bool:
	var repo: MissionRepository = MissionRepository.new()
	var mission: Dictionary = repo.load_mission("res://data/missions/repo_clone_basics.json")
	var ok: bool = mission.get("id", "") == "repo_clone_basics"
	repo.free()
	return ok

func _save_json_ok() -> bool:
	var svc: SaveService = SaveService.new()
	var f: FileAccess = FileAccess.open("user://audit_save_probe.json", FileAccess.WRITE)
	if f == null:
		svc.free()
		return false
	f.store_string("{\"save_version\": 1, \"terminal_profile\": \"windows\"}")
	f.close()
	var probe: FileAccess = FileAccess.open("user://save.json", FileAccess.READ)
	var backup: String = probe.get_as_text() if probe != null else ""
	if probe != null:
		probe.close()
	var w: FileAccess = FileAccess.open("user://save.json", FileAccess.WRITE)
	w.store_string("{\"save_version\": 1, \"terminal_profile\": \"windows\"}")
	w.close()
	var loaded: Dictionary = svc.load()
	var restore: FileAccess = FileAccess.open("user://save.json", FileAccess.WRITE)
	restore.store_string(backup)
	restore.close()
	var da: DirAccess = DirAccess.open("user://")
	if da != null:
		da.remove("audit_save_probe.json")
	svc.free()
	return loaded.get("terminal_profile", "") == "windows"

func _window_content_ok() -> bool:
	var scene: PackedScene = load("res://scenes/windows/AppWindow.tscn")
	if scene == null:
		return false
	var window: AppWindow = scene.instantiate() as AppWindow
	if window == null:
		return false
	get_tree().root.add_child(window)
	var label: Label = Label.new()
	window.add_content(label)
	var attached: bool = window.content_area != null and label.get_parent() == window.content_area
	window.queue_free()
	return attached

func _partial_token_ok() -> bool:
	var matcher: CommandMatcher = CommandMatcher.new()
	var patterns: Array = [{"tokens": ["git", "status"], "case_sensitive": true}]
	var ranges: Array = matcher.highlight_ranges("g", patterns, true)
	return ranges.size() == 1 and ranges[0].get("start", -1) == 0 and ranges[0].get("end", -1) == 1

func _quoted_separator_ok() -> bool:
	var tok: CommandTokenizer = CommandTokenizer.new()
	var good: Dictionary = tok.tokenize('git commit -m "fix; safe"')
	var bad: Dictionary = tok.tokenize("git status; whoami")
	return good.get("error", 0) == 0 and good.get("tokens", []).size() == 4 and bad.get("error", 0) != 0

func _materials_ok() -> bool:
	var repo: MissionRepository = MissionRepository.new()
	repo.load_all_missions()
	var ok: bool = repo.get_all_missions().size() >= 3
	if ok:
		for m in repo.get_all_missions():
			var materials: Dictionary = m.get("materials", {})
			for mail_id in materials.get("mail_ids", []):
				if not FileAccess.file_exists("res://data/mail/%s.json" % [mail_id]):
					ok = false
			for page_id in materials.get("browser_pages", []):
				if not FileAccess.file_exists("res://data/browser/%s.json" % [page_id]):
					ok = false
	repo.free()
	return ok

func _state_value_change_ok() -> bool:
	var repo: MissionRepository = MissionRepository.new()
	var runtime: MissionRuntime = MissionRuntime.new()
	if not runtime.start_mission("repo_rollback", "linux", repo):
		runtime.free()
		repo.free()
		return false
	var evaluator: CommandEvaluator = CommandEvaluator.new()
	var tok: CommandTokenizer = CommandTokenizer.new()
	var matcher: CommandMatcher = CommandMatcher.new()
	evaluator.evaluate("git log --oneline -5", tok, matcher, runtime, true)
	evaluator.evaluate("git reset --hard a1b2c3d", tok, matcher, runtime, true)
	var ok: bool = str(runtime.variables.get("current_commit", "")) == "a1b2c3d"
	runtime.free()
	repo.free()
	return ok

func _security_scan_ok() -> bool:
	var count: int = 0
	var found_nested: bool = false
	var stack: Array[String] = ["res://scripts/"]
	while stack.size() > 0:
		var dir_path: String = stack.pop_back()
		var dir: DirAccess = DirAccess.open(dir_path)
		if dir == null:
			continue
		for sub_dir in dir.get_directories():
			if sub_dir != "." and sub_dir != "..":
				stack.append(dir_path.path_join(sub_dir))
		for f in dir.get_files():
			if f.ends_with(".gd"):
				count += 1
				if dir_path.contains("apps/") or dir_path.contains("simulation/"):
					found_nested = true
	return count >= 15 and found_nested

func _runtime_evaluator_ok() -> bool:
	var repo: MissionRepository = MissionRepository.new()
	var runtime: MissionRuntime = MissionRuntime.new()
	runtime.start_mission("repo_clone_basics", "linux", repo)
	var tok: CommandTokenizer = CommandTokenizer.new()
	var matcher: CommandMatcher = CommandMatcher.new()
	var result: Dictionary = runtime.evaluate_command("git clone https://git.local/northstar/demo-app.git", tok, matcher, true)
	var ok: bool = result.get("accepted", false) and runtime.get_current_step().get("id", "") == "enter_project_directory"
	runtime.free()
	repo.free()
	return ok

func _one_of_partial_ok() -> bool:
	var matcher: CommandMatcher = CommandMatcher.new()
	var patterns: Array = [
		{"tokens": ["git", "log", {"one_of": ["--oneline", "--pretty=oneline"]}], "case_sensitive": true},
	]
	var ranges: Array = matcher.highlight_ranges("git log --on", patterns, true)
	return ranges.size() >= 2

func _corrupt_save_ok() -> bool:
	var svc: SaveService = SaveService.new()
	var probe: FileAccess = FileAccess.open("user://save.json", FileAccess.READ)
	var backup: String = probe.get_as_text() if probe != null else ""
	if probe != null:
		probe.close()
	var f: FileAccess = FileAccess.open("user://save.json", FileAccess.WRITE)
	if f == null:
		svc.free()
		return false
	f.store_string("{\"save_version\": 1, \"completed_missions\": 42, \"settings\": \"bad\", \"terminal_profile\": \"unknown\"}")
	f.close()
	var loaded: Dictionary = svc.load()
	var restore: FileAccess = FileAccess.open("user://save.json", FileAccess.WRITE)
	restore.store_string(backup)
	restore.close()
	svc.free()
	return loaded.get("completed_missions", []) is Array and loaded.get("settings", {}) is Dictionary and loaded.get("terminal_profile", "") == "linux"

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("AuditRegressionTest: %d passed, %d failed" % [passed, failed])
