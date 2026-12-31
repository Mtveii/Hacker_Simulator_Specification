class_name TerminalApp
extends Control

var highlight_color: String = "#f69e0b"
var error_color: String = "#dc2626"
var output_color: String = "#e9eaf0"
var input_color: String = "#29ad82"
var system_color: String = "#8a91a1"

const OUTPUT_NORMAL: int = 0
const OUTPUT_INPUT: int = 1
const OUTPUT_MSG: int = 2
const OUTPUT_ERROR: int = 3
const OUTPUT_SYSTEM: int = 4

@onready var history: RichTextLabel = %History
@onready var input_highlight: RichTextLabel = %InputHighlight
@onready var input_line: LineEdit = %InputLine
@onready var prompt_label: Label = %PromptLabel

var tokenizer: CommandTokenizer
var matcher: CommandMatcher
var evaluator: CommandEvaluator
var mission_repository: MissionRepository
var mission_runtime: MissionRuntime
var window_manager: DesktopWindowManager
var pseudo: TerminalPseudoCommand
var pseudo_commands: Array = ["pwd", "ls", "cd", "cat", "whoami", "id", "date", "uname", "hostname", "uptime", "clear", "help", "history"]
const MISSION_SAFE_FALLBACK: Array = ["pwd", "ls", "tree", "whoami", "id", "groups", "date", "uname", "hostname", "uptime", "env", "echo", "printf", "cat", "head", "tail", "grep", "wc", "nl", "sort", "stat", "file", "find", "du", "df", "basename", "dirname", "realpath", "which", "ps", "free", "nproc", "lscpu", "lsblk", "lsmem", "arch", "ip", "ss", "ping"]

var _profile_id: String = "linux"
var current_patterns: Array = []
var _case_sensitive: bool = true
var command_history: Array = []
var history_index: int = -1
var max_history_lines: int = 500
var _output_entries: int = 0
var _history_text: String = ""
var active_mission_id: String = ""

func get_output_buffer() -> String:
	return _history_text

@onready var save_service: SaveService = get_node("/root/SaveService")

func _ready() -> void:
	tokenizer = CommandTokenizer.new()
	matcher = CommandMatcher.new()
	evaluator = CommandEvaluator.new()
	pseudo = TerminalPseudoCommand.new()

	mission_repository = get_node("/root/MissionRepository")
	mission_runtime = get_node("/root/MissionRuntime")
	window_manager = get_node("/root/DesktopWindowManager")

	input_line.text_changed.connect(_on_input_text_changed)
	input_line.text_submitted.connect(_on_input_text_entered)
	input_line.gui_input.connect(_on_input_key)

	current_patterns = []
	_profile_id = save_service.terminal_profile
	_case_sensitive = ShellProfile.get_profile(_profile_id).case_sensitive
	_update_prompt()
	input_line.grab_focus()

	var visual_service: VisualThemeService = get_node("/root/VisualThemeService")
	visual_service.visual_profile_changed.connect(func(_id: String): _apply_os_visual())
	_apply_os_visual()

	mission_runtime.connect("step_changed", Callable(self, "_on_mission_step_changed"))
	mission_runtime.connect("mission_completed", Callable(self, "_on_mission_completed"))
	mission_runtime.connect("state_changed", Callable(self, "_on_mission_state_changed"))

	if save_service.active_mission_id != "" and mission_runtime.mission_id == save_service.active_mission_id:
		active_mission_id = save_service.active_mission_id
	_refresh_current_patterns()
	_update_prompt()

func _apply_os_visual() -> void:
	var p: OsVisualProfile = OsVisualProfile.get_profile(_profile_id)
	highlight_color = _color_hex(p.highlight_color)
	input_color = _color_hex(p.prompt_color)
	output_color = _color_hex(p.terminal_text)
	error_color = _color_hex(p.terminal_error)
	system_color = _color_hex(p.text_muted)
	var bg: PanelContainer = $Background
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = p.terminal_bg
	sb.content_margin_left = 8.0
	sb.content_margin_top = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_bottom = 8.0
	bg.add_theme_stylebox_override("panel", sb)
	input_line.add_theme_color_override("font_color", Color(p.terminal_text.r, p.terminal_text.g, p.terminal_text.b, 0.0))
	input_line.add_theme_color_override("caret_color", p.terminal_text)
	input_line.add_theme_color_override("selection_color", Color(p.highlight_color.r, p.highlight_color.g, p.highlight_color.b, 0.3))
	input_highlight.offset_top = 5.0
	_on_input_text_changed()

func _color_hex(c: Color) -> String:
	return "#%02x%02x%02x" % [int(c.r * 255), int(c.g * 255), int(c.b * 255)]

func set_profile(profile_id: String) -> void:
	_profile_id = profile_id
	var profile: ShellProfile = ShellProfile.get_profile(profile_id)
	_case_sensitive = profile.case_sensitive
	_update_prompt()
	_refresh_current_patterns()

func start_mission(mission_id: String) -> void:
	active_mission_id = mission_id
	var ok: bool = mission_runtime.start_mission(mission_id, _profile_id, mission_repository)
	if not ok:
		return
	_update_prompt()
	_refresh_current_patterns()
	_save_mission_state()

func _pseudo_cwd_display() -> String:
	var path: String = pseudo.cwd if pseudo != null else TerminalPseudoCommand.HOME_PATH
	if path == TerminalPseudoCommand.HOME_PATH:
		return "~"
	if path.begins_with(TerminalPseudoCommand.HOME_PATH):
		return "~" + path.substr(TerminalPseudoCommand.HOME_PATH.length() - 1).trim_suffix("/")
	return path.trim_suffix("/")

func _profile_prompt() -> String:
	var profile: ShellProfile = ShellProfile.get_profile(_profile_id)
	if active_mission_id == "" or mission_runtime.mission_id != active_mission_id or mission_runtime.is_completed:
		var rel: String = _pseudo_cwd_display()
		var base: String = profile.prompt_local
		if "C:\\Users\\player>" in base:
			var win_marker: String = "C:\\Users\\player>"
			var win_idx: int = base.find(win_marker)
			var win_rel: String = "" if rel == "~" else "\\" + rel.trim_prefix("~/").replace("/", "\\")
			return base.substr(0, win_idx) + "C:\\Users\\player" + win_rel + ">" + base.substr(win_idx + win_marker.length())
		if "~" in base:
			var tilde_idx: int = base.find("~")
			return base.substr(0, tilde_idx) + rel + base.substr(tilde_idx + 1)
		return base
	if bool(mission_runtime.variables.get("session_remote", false)):
		return str(mission_runtime.variables.get("prompt_remote", profile.prompt_remote))
	var mission: Dictionary = mission_repository.get_mission(active_mission_id)
	var profiles: Dictionary = mission.get("profiles", {})
	var profile_data: Dictionary = profiles.get(_profile_id, {})
	return str(profile_data.get("prompt_local", profile.prompt_local))

func _update_prompt() -> void:
	prompt_label.text = _profile_prompt() + " "

func _refresh_current_patterns() -> void:
	var step: Dictionary = mission_runtime.get_current_step()
	if step.is_empty():
		current_patterns = []
		case_sensitive_from_profile()
		return
	current_patterns = evaluator.resolve_patterns(step.get("accepted_patterns", []), mission_runtime.variables)
	_case_sensitive = step.get("case_sensitive", ShellProfile.get_profile(_profile_id).case_sensitive)

func case_sensitive_from_profile() -> void:
	_case_sensitive = ShellProfile.get_profile(_profile_id).case_sensitive

func _on_input_text_changed(_text: String = "") -> void:
	var text: String = input_line.text
	var ranges: Array = []
	if mission_runtime.mission_id == "":
		var sp: int = text.find(" ")
		var first: String = ""
		if sp >= 0:
			first = text.substr(0, sp)
		else:
			first = text
		if first in pseudo_commands:
			var idx: int = text.find(first)
			if idx >= 0:
				ranges.append({"start": idx, "end": idx + first.length()})
	else:
		ranges = matcher.highlight_ranges(text, current_patterns, _case_sensitive)
	input_highlight.text = _build_highlight_bbcode(text, ranges)

func _on_input_text_entered(text: String) -> void:
	if text.strip_edges() == "":
		input_line.text = ""
		input_highlight.text = ""
		return

	_print_output("%s %s" % [prompt_label.text.strip_edges(), text], OUTPUT_INPUT)
	command_history.append(text)
	history_index = command_history.size()

	input_line.text = ""
	input_highlight.text = ""

	var lower: String = text.strip_edges().to_lower()
	if lower == "clear":
		_clear_history()
		input_line.grab_focus()
		return
	elif lower == "history":
		var out: String = ""
		for i in range(command_history.size()):
			out += "%d  %s\n" % [i + 1, str(command_history[i])]
		if out != "":
			_print_output(out, OUTPUT_MSG)
		input_line.grab_focus()
		return

	if mission_runtime.mission_id == "":
		var pr: Dictionary = pseudo.handle(text, _profile_id)
		if pr.get("handled", false):
			_handle_pseudo(pr)
			_update_prompt()
			input_line.grab_focus()
			return
		elif lower == "help":
			_print_help()
			input_line.grab_focus()
			return
		else:
			var cmd_name: String = text.strip_edges().split(" ")[0]
			_print_output(_unknown_command_error(cmd_name), OUTPUT_ERROR)
			window_manager.play_sfx("command_error")
			_scroll_to_bottom()
			input_line.grab_focus()
			return

	var result: Dictionary = evaluator.evaluate(text, tokenizer, matcher, mission_runtime, _case_sensitive)
	if not result.get("accepted", false) and text.strip_edges().split(" ")[0].to_lower() in MISSION_SAFE_FALLBACK:
		var pr_fallback: Dictionary = pseudo.handle(text, _profile_id)
		if pr_fallback.get("handled", false):
			_handle_pseudo(pr_fallback)
			input_line.grab_focus()
			return
	_handle_eval_result(result)
	_refresh_current_patterns()
	_update_prompt()
	input_line.grab_focus()

func _handle_eval_result(result: Dictionary) -> void:
	if result.has("stdout") and result["stdout"] != "":
		_print_output(result["stdout"], OUTPUT_MSG)
	if result.has("stderr") and result["stderr"] != "":
		_print_output(result["stderr"], OUTPUT_ERROR)
	if result.get("accepted", false):
		window_manager.play_sfx("command_ok")
	elif result.get("stderr", "") != "":
		window_manager.play_sfx("command_error")
	if result.get("mission_completed", false):
		window_manager.play_sfx("mission_complete")
	_scroll_to_bottom()

func _handle_pseudo(result: Dictionary) -> void:
	var stdout: String = result.get("stdout", "")
	if stdout == "__CLEAR__\n":
		_clear_history()
	elif stdout != "":
		_print_output(stdout, OUTPUT_MSG)
	var stderr: String = result.get("stderr", "")
	if stderr != "":
		_print_output(stderr, OUTPUT_ERROR)
	_scroll_to_bottom()

func _on_mission_step_changed(step_id: String, step_index: int) -> void:
	_refresh_current_patterns()
	_update_prompt()
	_save_mission_state()

func _on_mission_completed(p_mission_id: String) -> void:
	if p_mission_id in save_service.completed_missions:
		return
	save_service.completed_missions.append(p_mission_id)
	var m: Dictionary = mission_repository.get_mission(p_mission_id)
	if not m.is_empty():
		save_service.next_order = max(save_service.next_order, int(m.get("order", 1)) + 1)
	save_service.active_mission_id = ""
	save_service.active_step_index = 0
	save_service.mission_variables = {}
	save_service.mission_completed_steps = []
	active_mission_id = ""
	mission_runtime.clear_mission()
	save_service.save()
	window_manager.play_sfx("mission_complete")

func _on_mission_state_changed(variable: String, value: Variant) -> void:
	_save_mission_state()

func _save_mission_state() -> void:
	if active_mission_id == "" or mission_runtime.mission_id != active_mission_id:
		return
	save_service.save_mission_state(
		active_mission_id,
		mission_runtime.current_step_index,
		mission_runtime.variables.duplicate(),
		mission_runtime.completed_step_ids.duplicate()
	)

func _build_highlight_bbcode(text: String, ranges: Array) -> String:
	if text == "":
		return ""

	if ranges.is_empty():
		return _escape_bbcode(text)

	var result: String = ""
	var last_end: int = 0
	for r in ranges:
		var start: int = int(r.get("start", 0))
		var end: int = int(r.get("end", 0))
		if start < last_end or start >= text.length():
			continue
		end = mini(end, text.length())
		if start > last_end:
			result += _escape_bbcode(text.substr(last_end, start - last_end))
		result += "[color=%s]%s[/color]" % [highlight_color, _escape_bbcode(text.substr(start, end - start))]
		last_end = end

	if last_end < text.length():
		result += _escape_bbcode(text.substr(last_end))

	return result

func _escape_bbcode(text: String) -> String:
	var result: String = text
	result = result.replace("&", "&amp;")
	result = result.replace("<", "&lt;")
	result = result.replace(">", "&gt;")
	result = result.replace("[", "&#91;")
	result = result.replace("]", "&#93;")
	return result

func _print_output(text: String, output_type: int = OUTPUT_NORMAL) -> void:
	var color: String = output_color
	if output_type == OUTPUT_INPUT:
		color = input_color
	elif output_type == OUTPUT_ERROR:
		color = error_color
	elif output_type == OUTPUT_SYSTEM:
		color = system_color

	var bbcode: String = _escape_bbcode(text)
	if color != output_color:
		bbcode = "[color=%s]%s[/color]" % [color, bbcode]

	history.append_text(bbcode + "\n")
	_history_text += bbcode + "\n"
	_output_entries += 1
	if _output_entries > max_history_lines:
		var lines: Array = _history_text.split("\n", false)
		lines = lines.slice(max(0, lines.size() - max_history_lines))
		_history_text = "\n".join(lines) + "\n"
		history.clear()
		history.append_text(_history_text)
		_output_entries = lines.size()
	_scroll_to_bottom()

func _clear_history() -> void:
	history.clear()
	_history_text = ""
	_output_entries = 0

func _unknown_command_error(cmd_name: String) -> String:
	match _profile_id:
		"windows":
			return "%s : The term '%s' is not recognized as the name of a cmdlet, function, script file, or operable program.\n" % [cmd_name, cmd_name]
		"macos":
			return "zsh: command not found: %s\n" % [cmd_name]
		_:
			return "bash: %s: command not found\n" % [cmd_name]

func _print_help() -> void:
	_print_output("Built-in: pwd, ls, cd, cat, whoami, id, date, uname, hostname, uptime, clear, help, history", OUTPUT_SYSTEM)

func _scroll_to_bottom() -> void:
	call_deferred("_do_scroll_to_bottom")

func _do_scroll_to_bottom() -> void:
	var scroll: ScrollContainer = %ScrollContainer
	if scroll == null:
		return
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	if bar != null:
		scroll.scroll_vertical = max(0, int(bar.max_value - bar.page))

func _on_input_key(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_UP:
			_history_navigate(-1)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_DOWN:
			_history_navigate(1)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_L and event.ctrl_pressed:
			_clear_history()
			get_viewport().set_input_as_handled()

func _history_navigate(direction: int) -> void:
	if command_history.is_empty():
		return
	history_index = clamp(history_index + direction, 0, command_history.size())
	if history_index == command_history.size():
		input_line.text = ""
	else:
		input_line.text = str(command_history[history_index])
	input_line.caret_column = input_line.text.length()
	_on_input_text_changed()
