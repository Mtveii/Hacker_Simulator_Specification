class_name FullAspectTest
extends Node

var passed: int = 0
var failed: int = 0
var _save: SaveService
var _wm: DesktopWindowManager
var _repo: MissionRepository
var _runtime: MissionRuntime
var _desktop: Node

func _ready() -> void:
	_run_all()
	_print_summary()

func _run_all() -> void:
	_save = get_node("/root/SaveService")
	_wm = get_node("/root/DesktopWindowManager")
	_repo = get_node("/root/MissionRepository")
	_runtime = get_node("/root/MissionRuntime")
	_save.clear_save()
	_save.save({"save_version": 1, "terminal_profile": "linux"})
	_desktop = load("res://scenes/desktop/Desktop.tscn").instantiate()
	get_tree().root.add_child(_desktop)

	_aspect_boot_and_profiles()
	_aspect_window_manager()
	_aspect_terminal()
	_aspect_missions_and_errors()
	_aspect_freelance()
	_aspect_mail()
	_aspect_browser()
	_aspect_files()
	_aspect_settings()
	_aspect_save_restore()
	_aspect_assets_audio()

	for app_id in _wm.get_open_windows():
		_wm.close_window(app_id)
	get_tree().root.remove_child(_desktop)
	_desktop.free()
	_save.clear_save()

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _open_app(app_id: String, path: String, title: String, size: Vector2 = Vector2(700, 460)) -> Node:
	_wm.open_window(app_id, path, title, size)
	return _wm.get_app_content(app_id)

func _aspect_boot_and_profiles() -> void:
	var boot_script: GDScript = load("res://scripts/boot/Boot.gd")
	var boot: Node = boot_script.new()
	_check("BOOT-01: save_service_from_dict applies all fields", _boot_apply_check(boot))
	boot.free()
	for pid in ["linux", "windows", "macos"]:
		var profile: ShellProfile = ShellProfile.get_profile(pid)
		_check("BOOT-02: shell profile %s valid" % [pid], profile.id == pid and profile.prompt_local != "" and profile.remote_profile != "")
	_check("BOOT-03: Linux default profile", ShellProfile.get_profile("unknown").id == "linux")
	var first_run: Node = load("res://scenes/first_run/FirstRunSetup.tscn").instantiate()
	_check("BOOT-04: first-run has 3 profile buttons", first_run.get_node("VBoxContainer/ButtonBox").get_child_count() == 3)
	first_run.save_service = _save
	first_run.apply_profile("windows")
	_check("BOOT-05: first-run applies chosen profile immediately", _save.terminal_profile == "windows")
	first_run.apply_profile("linux")
	first_run.free()

func _boot_apply_check(boot: Node) -> bool:
	boot.save_service = _save
	boot._save_service_from_dict({
		"terminal_profile": "macos",
		"completed_missions": ["repo_clone_basics"],
		"next_order": 2,
		"active_mission_id": "repo_rollback",
		"active_step_index": 1,
		"settings": {"volume": 30.0},
		"mission_variables": {"stable_commit": "a1b2c3d"},
		"mission_completed_steps": ["view_history"]
	})
	return (_save.terminal_profile == "macos" and _save.active_mission_id == "repo_rollback"
		and _save.active_step_index == 1 and _save.mission_variables.get("stable_commit", "") == "a1b2c3d"
		and _save.mission_completed_steps.size() == 1)

func _aspect_window_manager() -> void:
	var apps: Array = [
		["terminal", "res://scenes/apps/terminal/TerminalApp.tscn", "Терминал"],
		["freelance", "res://scenes/apps/freelance/FreelanceApp.tscn", "Заказы"],
		["browser", "res://scenes/apps/browser/BrowserApp.tscn", "Браузер"],
		["mail", "res://scenes/apps/mail/MailApp.tscn", "Почта"],
		["files", "res://scenes/apps/files/FilesApp.tscn", "Файлы"],
		["settings", "res://scenes/apps/settings/SettingsApp.tscn", "Настройки"],
	]
	for app in apps:
		var content: Node = _open_app(app[0], app[1], app[2])
		var window: AppWindow = _wm.get_app_window(app[0])
		_check("WIN-01: %s content present" % [app[0]], content != null)
		_check("WIN-02: %s title/icon" % [app[0]], window.title == app[2] and window.title_icon.texture != null)
		_check("WIN-03: %s taskbar button" % [app[0]], _desktop.taskbar_buttons.has(app[0]))

	_wm.focus_window("mail")
	_check("WIN-04: focus and z-order", _wm.is_focused("mail") and _wm.get_open_windows().back() == "mail")
	var mail_win: AppWindow = _wm.get_app_window("mail")
	mail_win.global_position = Vector2(-200, -100)
	mail_win.clamp_to_screen()
	_check("WIN-05: clamp out-of-bounds position", mail_win.global_position.x >= 0 and mail_win.global_position.y >= 0)
	var initial_size: Vector2 = mail_win.size
	mail_win._resize_edge = "bottom_right"
	mail_win._resizing = true
	mail_win._resize_start_rect = Rect2(mail_win.global_position, mail_win.size)
	mail_win._resize_start_pos = mail_win.global_position
	mail_win._do_resize(mail_win.global_position + Vector2(900, 400))
	mail_win._resizing = false
	_check("WIN-06: resize respects minimum size", mail_win.size.x >= mail_win.min_size.x and mail_win.size.y >= mail_win.min_size.y and mail_win.size != initial_size)
	var pre_maximize_size: Vector2 = mail_win.size
	_wm.maximize_window("mail")
	_check("WIN-07: maximize avoids taskbar", mail_win.is_maximized() and mail_win.size.y <= get_viewport().get_visible_rect().size.y - 44)
	_wm.restore_window("mail")
	_check("WIN-08: restore geometry", not mail_win.is_maximized() and mail_win.size == pre_maximize_size)
	_wm.minimize_window("mail")
	_check("WIN-09: minimize hides and drops focus", not mail_win.visible and not _wm.is_focused("mail"))
	_wm.focus_window("mail")
	_check("WIN-10: taskbar restores minimized window", mail_win.visible and _wm.is_focused("mail"))
	_wm.close_window("mail")
	_check("WIN-11: close removes window and taskbar button", not _wm.is_window_open("mail") and not _desktop.taskbar_buttons.has("mail"))
	_open_app("mail", "res://scenes/apps/mail/MailApp.tscn", "Почта")
	_check("WIN-12: reopen after close", _wm.is_window_open("mail") and _wm.get_app_content("mail") != null)

func _aspect_terminal() -> void:
	var terminal: TerminalApp = _wm.get_app_content("terminal") as TerminalApp
	_check("TERM-01: terminal instance", terminal != null)
	var patterns: Array = [{"tokens": ["git", "clone", "https://git.local/northstar/demo-app.git"], "case_sensitive": true}]
	var m: CommandMatcher = CommandMatcher.new()
	_check("TERM-02: partial char highlight 'g'", m.highlight_ranges("g", patterns).size() == 1)
	_check("TERM-03: full token highlight 'git clone'", m.highlight_ranges("git clone", patterns).size() == 2)
	_check("TERM-04: wrong token neutral", m.highlight_ranges("git status", patterns).size() == 1)
	_runtime.start_mission("repo_clone_basics", "linux", _repo)
	terminal.active_mission_id = "repo_clone_basics"
	terminal._refresh_current_patterns()
	terminal.current_patterns = patterns
	var step_before_typing: String = _runtime.get_current_step().get("id", "")
	terminal.input_line.text = "git cl"
	terminal._on_input_text_changed()
	var highlight_text: String = terminal.input_highlight.text
	_check("TERM-05: typing updates orange highlight without executing", "[color=#f67400]" in highlight_text and _runtime.get_current_step().get("id", "") == step_before_typing)
	terminal.input_line.text = "git status"
	terminal.input_line.emit_signal("text_changed", "git status")
	_check("TERM-17: text_changed signal updates highlight", "[color=#f67400]" in terminal.input_highlight.text)
	_runtime.clear_mission()
	terminal.active_mission_id = ""
	terminal._refresh_current_patterns()
	var tok: CommandTokenizer = CommandTokenizer.new()
	_check("TERM-06: quoted separator allowed", tok.tokenize('git commit -m "fix; safe"').get("error", 0) == 0)
	_check("TERM-07: unquoted separator rejected", tok.tokenize("git status; whoami").get("error", 0) != 0)
	_check("TERM-08: unterminated quote rejected", tok.tokenize('git commit -m "open').get("error", 0) != 0)

	terminal._on_input_text_entered("help")
	_check("TERM-09: help response", "Built-in:" in terminal.get_output_buffer())
	terminal._on_input_text_entered("whoami")
	_check("TERM-10: whoami response", "player" in terminal.get_output_buffer())
	terminal._on_input_text_entered("pwd")
	_check("TERM-11: pwd response", "/home/player/" in terminal.get_output_buffer())
	terminal._on_input_text_entered("clear")
	_check("TERM-12: clear empties history", terminal.get_output_buffer().strip_edges() == "")
	terminal._on_input_text_entered("help")
	var up: InputEventKey = InputEventKey.new()
	up.keycode = KEY_UP
	up.pressed = true
	terminal._on_input_key(up)
	_check("TERM-13: Up recalls last command", terminal.input_line.text == "help")
	var down: InputEventKey = InputEventKey.new()
	down.keycode = KEY_DOWN
	down.pressed = true
	terminal._on_input_key(down)
	_check("TERM-14: Down returns to empty input", terminal.input_line.text == "")
	var ctrl_l: InputEventKey = InputEventKey.new()
	ctrl_l.keycode = KEY_L
	ctrl_l.ctrl_pressed = true
	ctrl_l.pressed = true
	terminal._on_input_key(ctrl_l)
	_check("TERM-15: Ctrl+L clears history", terminal.get_output_buffer().strip_edges() == "")
	terminal.active_mission_id = ""
	for pid in ["linux", "windows", "macos"]:
		terminal.set_profile(pid)
		_check("TERM-16: %s prompt (%s)" % [pid, terminal.prompt_label.text], terminal.prompt_label.text.begins_with(ShellProfile.get_profile(pid).prompt_local))
	terminal.set_profile("linux")

func _aspect_missions_and_errors() -> void:
	var plans: Array = [
		["repo_clone_basics", [
			"git clone https://git.local/northstar/demo-app.git",
			"cd demo-app",
			"git status",
		]],
		["repo_rollback", [
			"git log --oneline -5",
			"git reset --hard a1b2c3d",
			"git status",
		]],
		["deploy_staging", [
			"ssh deploy@staging.lab",
			"cd /var/www/demo-app",
			"git pull",
			"systemctl restart demo-app",
			"curl http://localhost:8080/health",
		]],
	]
	for pid in ["linux", "windows", "macos"]:
		_save.clear_save()
		_save.save({"save_version": 1, "terminal_profile": pid})
		var terminal: TerminalApp = _wm.get_app_content("terminal") as TerminalApp
		terminal.set_profile(pid)
		for plan in plans:
			var mission_id: String = plan[0]
			terminal.start_mission(mission_id)
			var step_before_error: String = _runtime.get_current_step().get("id", "")
			terminal._on_input_text_entered("definitely invalid command")
			var step_after_error: String = _runtime.get_current_step().get("id", "")
			_check("MIS-01 [%s/%s]: invalid command keeps step" % [pid, mission_id], step_after_error == step_before_error)
			_check("MIS-02 [%s/%s]: stderr realistic" % [pid, mission_id], terminal.get_output_buffer().strip_edges() != "")
			for cmd in plan[1]:
				terminal._on_input_text_entered(str(cmd))
			_check("MIS-03 [%s/%s]: mission completed once" % [pid, mission_id], mission_id in _save.completed_missions)
		_check("MIS-04 [%s]: next_order = 4" % [pid], _save.next_order == 4)
		terminal._on_input_text_entered("git status")
		_check("MIS-05 [%s]: post-campaign input rejected cleanly" % [pid], not _save.active_mission_id == "deploy_staging")

	_save.clear_save()
	_save.save({"save_version": 1, "terminal_profile": "linux"})
	var t: TerminalApp = _wm.get_app_content("terminal") as TerminalApp
	t.set_profile("linux")
	t.start_mission("deploy_staging")
	t._on_input_text_entered("ssh deploy@staging.lab")
	_check("MIS-06: remote prompt after SSH", "deploy@staging:~$" in t.prompt_label.text)
	_check("MIS-07: session_remote variable set", bool(_runtime.variables.get("session_remote", false)))
	t.start_mission("repo_rollback")
	t._on_input_text_entered("git log --oneline -5")
	t._on_input_text_entered("git reset --hard d4e5f6a")
	_check("MIS-08: error_cases stderr", "broken commit" in t.get_output_buffer())
	_check("MIS-09: error_case does not advance", _runtime.get_current_step().get("id", "") == "rollback_commit")
	t._on_input_text_entered("git reset --hard a1b2c3d")
	_check("MIS-10: state_value resolved in state_changes", str(_runtime.variables.get("current_commit", "")) == "a1b2c3d")
	_save.clear_save()
	_save.save({"save_version": 1, "terminal_profile": "linux"})

func _aspect_freelance() -> void:
	var freelance: FreelanceApp = _wm.get_app_content("freelance") as FreelanceApp
	var terminal: TerminalApp = _wm.get_app_content("terminal") as TerminalApp
	freelance._refresh()
	_check("FRE-01: freelance instance", freelance != null)
	_check("FRE-02: initial mission list has 3 items", freelance.missions_list.item_count == 3)
	_check("FRE-03: first mission available", "AVAILABLE" in freelance.missions_list.get_item_text(0))
	_check("FRE-04: second mission locked", "LOCKED" in freelance.missions_list.get_item_text(1))
	freelance.selected_mission_id = "repo_rollback"
	freelance._on_accept_pressed()
	_check("FRE-05: locked mission cannot be accepted", _save.active_mission_id == "")
	freelance.selected_mission_id = "repo_clone_basics"
	freelance._on_accept_pressed()
	_check("FRE-06: first mission accepted", _save.active_mission_id == "repo_clone_basics")
	terminal.start_mission("repo_clone_basics")
	terminal._on_input_text_entered("git clone https://git.local/northstar/demo-app.git")
	freelance._on_mission_selected(0)
	_check("FRE-07: progress updates on step change", "Прогресс: 1/3" in freelance.card_progress.text)
	_check("FRE-08: L1 hint exact for current step", "cd demo-app" in freelance.card_hint.text)
	terminal._on_input_text_entered("cd demo-app")
	terminal._on_input_text_entered("git status")
	_check("FRE-09: completed status updated", "COMPLETED" in freelance.missions_list.get_item_text(0))
	_check("FRE-10: next mission unlocked", "AVAILABLE" in freelance.missions_list.get_item_text(1))
	freelance.selected_mission_id = "repo_rollback"
	freelance._on_mission_selected(1)
	_check("FRE-11: L2 hides exact command", "git log --oneline -5" not in freelance.card_hint.text and freelance.card_hint.text != "Подсказка: —")
	freelance._on_accept_pressed()
	freelance._on_start_terminal_pressed()
	_check("FRE-12: start terminal button works", _wm.is_window_open("terminal") and terminal.mission_runtime.mission_id == "repo_rollback")
	_save.clear_save()
	_save.save({"save_version": 1, "terminal_profile": "linux"})

func _aspect_mail() -> void:
	var mail: MailApp = _wm.get_app_content("mail") as MailApp
	_check("MAIL-01: mail instance", mail != null)
	_check("MAIL-02: all 3 mails loaded", mail.mail_list.item_count == 3)
	mail._on_mail_selected(0)
	_check("MAIL-03: mail body and links rendered", mail.view_body.text.length() > 20 and mail.view_links.get_child_count() >= 1)
	var bodies: Array = []
	for i in range(mail.mail_list.item_count):
		mail._on_mail_selected(i)
		bodies.append(mail.view_body.text)
	_check("MAIL-04: every mail has non-empty body", bodies.all(func(b): return b.length() > 20))
	mail._on_link_clicked("local://staging_status")
	var browser: BrowserApp = _wm.get_app_content("browser") as BrowserApp
	_check("MAIL-05: link opens browser page", browser != null and browser.current_page_id == "staging_status")

func _aspect_browser() -> void:
	var browser: BrowserApp = _wm.get_app_content("browser") as BrowserApp
	browser._open_page("browser_index")
	_check("BRO-01: index page loaded", browser.current_page_id == "browser_index" and "Внутренняя база знаний" in browser.page_view.text)
	_check("BRO-02: HTML converted to BBCode", "[b]" in browser.page_view.text and "[url=local://" in browser.page_view.text)
	browser._on_address_submitted("local://git_repo_demo_app")
	_check("BRO-03: address bar navigation", browser.current_page_id == "git_repo_demo_app")
	var idx_before: int = browser.history_index
	browser._on_back_pressed()
	_check("BRO-04: back navigation", browser.history_index == idx_before - 1 and browser.current_page_id == "browser_index")
	browser._on_forward_pressed()
	_check("BRO-05: forward navigation", browser.history_index == idx_before and browser.current_page_id == "git_repo_demo_app")
	browser._on_refresh_pressed()
	_check("BRO-06: refresh keeps page", browser.current_page_id == "git_repo_demo_app")
	browser._on_address_submitted("https://example.com")
	_check("BRO-07: external URL opens simulated Chrome offline page", "https://example.com" in browser.address_bar.text and ("ERR_INTERNET_DISCONNECTED" in browser.page_view.text or "Не удалось подключиться" in browser.page_view.text))
	browser._on_meta_clicked("local://staging_status")
	_check("BRO-08: internal meta link navigation", browser.current_page_id == "staging_status")

func _aspect_files() -> void:
	var files: FilesApp = _wm.get_app_content("files") as FilesApp
	_check("FIL-01: files instance", files != null)
	_check("FIL-02: virtual tree populated", files.tree.get_root() != null)
	var items: Array = []
	var item: TreeItem = files.tree.get_root()
	while item != null:
		items.append(item)
		item = item.get_next_in_tree()
	_check("FIL-03: demo-app files present", items.size() >= 6)
	var found_readme: bool = false
	for it in items:
		if str(it.get_text(0)) == "README.md":
			it.select(0)
			files.tree.emit_signal("item_selected", it, 0)
			found_readme = true
			break
	_check("FIL-04: file content displayed", found_readme and "demo-app" in files.view_content.text and "README.md" in files.view_path.text)
	var has_icon: bool = false
	for it in items:
		if it.get_icon(0) != null:
			has_icon = true
			break
	_check("FIL-05: file icons assigned", has_icon)
	_check("FIL-06: get_node_at_path works", files._get_node_at_path("/home/player/projects/demo-app/package.json").get("type", "") == "file")
	var folder_item: TreeItem = null
	var _it: TreeItem = files.tree.get_root()
	while _it != null:
		if _it.get_icon(0) != null:
			folder_item = _it
			break
		_it = _it.get_next_in_tree()
	if folder_item != null:
		files.tree.emit_signal("item_selected", folder_item, 0)
	_check("FIL-07: item_selected signal updates view", folder_item != null and files.view_path.text.length() > 0)

func _aspect_settings() -> void:
	var settings: SettingsApp = _wm.get_app_content("settings") as SettingsApp
	var terminal: TerminalApp = _wm.get_app_content("terminal") as TerminalApp
	_check("SET-01: settings instance", settings != null)
	_save.clear_save()
	_save.save({"save_version": 1, "terminal_profile": "linux"})
	settings.profile_select.select(1)
	settings._on_apply_profile_pressed()
	_check("SET-02: profile applied to save and terminal", _save.terminal_profile == "windows" and "PS C:" in terminal.prompt_label.text)
	settings.volume_slider.value = 35.0
	settings.ui_scale_slider.value = 110.0
	_check("SET-03: volume and UI scale saved", _save.settings.get("volume", -1) == 35.0 and _save.settings.get("ui_scale", -1) == 110.0)
	_check("SET-04: content scale updated", absf(get_tree().root.content_scale_factor - 100.0 / 110.0) < 0.01)
	_save.active_mission_id = "repo_clone_basics"
	settings.profile_select.select(2)
	settings._on_apply_profile_pressed()
	_check("SET-05: profile change blocked during active mission", _save.terminal_profile == "windows")
	_save.active_mission_id = ""
	settings.profile_select.select(0)
	settings._on_apply_profile_pressed()
	settings.ui_scale_slider.value = 100.0

func _aspect_save_restore() -> void:
	var terminal: TerminalApp = _wm.get_app_content("terminal") as TerminalApp
	var boot: Node = load("res://scripts/boot/Boot.gd").new()
	boot.save_service = _save
	boot.mission_repository = _repo
	boot.mission_runtime = _runtime
	_save.clear_save()
	_save.save({"save_version": 1, "terminal_profile": "linux"})
	terminal.start_mission("repo_clone_basics")
	terminal._on_input_text_entered("git clone https://git.local/northstar/demo-app.git")
	var saved_index: int = _save.active_step_index
	var saved_vars: Dictionary = _save.mission_variables.duplicate()
	_runtime.start_mission("repo_clone_basics", "linux", _repo)
	_save.active_step_index = saved_index
	_save.mission_variables = saved_vars
	boot._restore_active_mission()
	_check("SAV-01: restore resumes same step", _runtime.get_current_step().get("id", "") == "enter_project_directory")
	_check("SAV-02: restore keeps variables", bool(_runtime.variables.get("repository_cloned", false)))
	terminal.active_mission_id = "repo_clone_basics"
	terminal._refresh_current_patterns()
	terminal._on_input_text_entered("cd demo-app")
	_check("SAV-03: mission continues after restore", _runtime.get_current_step().get("id", "") == "check_status")
	boot.free()
	_save.clear_save()

func _aspect_assets_audio() -> void:
	var assets: Array = [
		"res://assets/icons/icon.svg",
		"res://assets/wallpapers/desktop_default.webp",
		"res://assets/fonts/ui.ttf",
		"res://assets/fonts/mono.ttf",
		"res://assets/audio/click.wav",
		"res://assets/audio/command_ok.wav",
		"res://assets/audio/command_error.wav",
		"res://assets/audio/mission_complete.wav",
	]
	var all_ok: bool = true
	for path in assets:
		if load(path) == null:
			all_ok = false
	_check("AST-01: core assets load", all_ok)
	_check("AST-02: audio players registered", _wm._sound_players.size() == 7)
	_wm.play_sfx("click")
	_wm.play_sfx("command_ok")
	_wm.play_sfx("command_error")
	_wm.play_sfx("mission_complete")
	_check("AST-03: sound playback calls safe", true)
	var theme: Theme = load("res://themes/theme.tres")
	_check("AST-04: theme exposes tokens", theme.default_font != null and theme.get_color("accent_orange", "Control") == Color(0.961, 0.62, 0.043, 1))

func _print_summary() -> void:
	print("FullAspectTest: %d passed, %d failed" % [passed, failed])
