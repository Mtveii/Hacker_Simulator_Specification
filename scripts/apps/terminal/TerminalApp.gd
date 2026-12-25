class_name TerminalApp
extends Control

const HIGHLIGHT_COLOR: String = "#f67400"
const ERROR_COLOR: String = "#b32323"
const OUTPUT_COLOR: String = "#e6e6e6"
const INPUT_COLOR: String = "#4daf8c"
const SYSTEM_COLOR: String = "#8e9aaf"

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
var shell_profile: ShellProfile

var _profile_id: String = "linux"
var current_patterns: Array = []
var _case_sensitive: bool = true
var command_history: Array = []
var history_index: int = -1
var max_history_lines: int = 500

var active_mission_id: String = ""

@onready var save_service: SaveService = get_node("/root/SaveService")

func _ready() -> void:
	tokenizer = CommandTokenizer.new()
	matcher = CommandMatcher.new()
	evaluator = CommandEvaluator.new()

	mission_repository = get_node("/root/MissionRepository")
	mission_runtime = get_node("/root/MissionRuntime")

	input_line.text_changed.connect(_on_input_text_changed)
	input_line.text_entered.connect(_on_input_text_entered)

	current_patterns = []

	_profile_id = "linux"
	_case_sensitive = true
	_update_prompt()
	input_line.grab_focus()

	_print_output("Hacker Simulator Terminal v1.0", OUTPUT_SYSTEM)
	_print_output("Type 'help' for available commands.", OUTPUT_SYSTEM)
	_print_output("", OUTPUT_NORMAL)

	mission_runtime.connect("step_changed", Callable(self, "_on_mission_step_changed"))
	mission_runtime.connect("mission_completed", Callable(self, "_on_mission_completed"))
	mission_runtime.connect("state_changed", Callable(self, "_on_mission_state_changed"))

func set_profile(profile_id: String) -> void:
	_profile_id = profile_id
	var profile := shell_profile.get_profile(profile_id)
	_case_sensitive = profile.case_sensitive
	_update_prompt()
	_print_output("Switched to profile: %s" % [profile.name], OUTPUT_SYSTEM)

func start_mission(mission_id: String) -> void:
	active_mission_id = mission_id
	var ok: bool = mission_runtime.start_mission(mission_id, _profile_id, mission_repository)
	if not ok:
		_print_output("Failed to start mission: %s" % [mission_id], OUTPUT_SYSTEM)
		return

	var step: Dictionary = mission_runtime.get_current_step()
	if step != {}:
		current_patterns = step.get("accepted_patterns", [])
		_case_sensitive = step.get("case_sensitive", _case_sensitive)

	_update_prompt()
	_print_output("Mission started: %s" % [mission_id], OUTPUT_SYSTEM)
	var goal: String = step.get("goal", "")
	_print_output("Goal: %s" % [goal], OUTPUT_SYSTEM)
	var hint_l1: String = step.get("hint_l1", "")
	if hint_l1 != "":
		_print_output("Hint: %s" % [hint_l1], OUTPUT_SYSTEM)

func _update_prompt() -> void:
	var profile := shell_profile.get_profile(_profile_id)
	var prompt: String = profile.prompt_local
	if mission_runtime.is_completed:
		prompt = "player@workstation:~$ "
	prompt_label.text = prompt + " "

func _on_input_text_changed() -> void:
	var text: String = input_line.text
	var ranges: Array = matcher.highlight_ranges(text, current_patterns, _case_sensitive)
	var bbcode: String = _build_highlight_bbcode(text, ranges)
	input_highlight.bbcode_text = bbcode

func _on_input_text_entered(text: String) -> void:
	if text == "":
		return

	command_history.append(text)
	history_index = command_history.size()

	input_line.text = ""
	input_highlight.bbcode_text = ""

	var profile := shell_profile.get_profile(_profile_id)
	_print_output("%s%s" % [prompt_label.text.strip_edges(), text], OUTPUT_INPUT)

	# Встроенные псевдокоманды (не misionные)
	var lower: String = text.strip_edges().to_lower()
	if lower == "clear":
		_clear_history()
		input_line.grab_focus()
		return
	elif lower == "help":
		_print_help()
		input_line.grab_focus()
		return
	elif lower == "whoami":
		_print_output("player\n", OUTPUT_MSG)
		input_line.grab_focus()
		return
	elif lower == "pwd":
		_print_output("~\n", OUTPUT_MSG)
		input_line.grab_focus()
		return

	# Оценка команды через сценарный движок
	var result: Dictionary = evaluator.evaluate(text, tokenizer, matcher, mission_runtime, _case_sensitive)
	_handle_eval_result(result)

	# Обновляем паттерны для подсветки после перехода шага
	if result.has("advance_step") and result["advance_step"]:
		var step: Dictionary = mission_runtime.get_current_step()
		if step != {}:
			current_patterns = step.get("accepted_patterns", [])
			_case_sensitive = step.get("case_sensitive", _case_sensitive)

	# Применяем переопределение приглашения (например, после SSH)
	if result.has("prompt_override") and result["prompt_override"] != "":
		prompt_label.text = result["prompt_override"] + " "
	else:
		_update_prompt()
	input_line.grab_focus()

func _handle_eval_result(result: Dictionary) -> void:
	if result.has("stdout") and result["stdout"] != "":
		_print_output(result["stdout"], OUTPUT_MSG)
	if result.has("stderr") and result["stderr"] != "":
		_print_output(result["stderr"], OUTPUT_ERROR)

	if result.has("mission_completed") and result["mission_completed"]:
		_print_output("Mission completed.", OUTPUT_SYSTEM)

	_scroll_to_bottom()

func _on_mission_step_changed(step_id: String, step_index: int) -> void:
	var step: Dictionary = mission_runtime.get_current_step()
	if step != {}:
		current_patterns = step.get("accepted_patterns", [])
		_case_sensitive = step.get("case_sensitive", _case_sensitive)
		var goal: String = step.get("goal", "")
		_print_output("Step: %s" % [goal], OUTPUT_SYSTEM)
		var hint_l1: String = step.get("hint_l1", "")
		if hint_l1 != "":
			_print_output("Hint: %s" % [hint_l1], OUTPUT_SYSTEM)
	_save_mission_state()

func _on_mission_completed(mission_id: String) -> void:
	_print_output("Mission '%s' completed." % [mission_id], OUTPUT_SYSTEM)
	_save_mission_state()
	# Отмечаем миссию выполненной и открываем следующую
	if mission_id in save_service.completed_missions:
		return
	save_service.completed_missions.append(mission_id)
	var m: Dictionary = mission_repository.get_mission(mission_id)
	if m != {}:
		save_service.next_order = max(save_service.next_order, m.get("order", 1) + 1)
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

func _on_mission_state_changed(variable: String, value: Variant) -> void:
	_save_mission_state()

func _save_mission_state() -> void:
	if active_mission_id == "":
		return
	var progress: Dictionary = mission_runtime.get_progress()
	save_service.save_mission_state(
		active_mission_id,
		mission_runtime.current_step_index,
		mission_runtime.variables.duplicate(),
		mission_runtime.completed_step_ids.duplicate()
	)

func _build_highlight_bbcode(text: String, ranges: Array) -> String:
	if text == "":
		return ""

	var escaped: String = _escape_bbcode(text)
	if ranges.size() == 0:
		return escaped

	var result: String = ""
	var last_end: int = 0

	for r in ranges:
		var start: int = r.get("start", 0)
		var end: int = r.get("end", 0)
		if start < last_end:
			continue
		if start > last_end:
			result += _escape_bbcode(text.substr(last_end, start - last_end))
		var token: String = text.substr(start, end - start)
		result += "[color=%s]%s[/color]" % [HIGHLIGHT_COLOR, _escape_bbcode(token)]
		last_end = end

	if last_end < escaped.length():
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
	var color: String = OUTPUT_COLOR
	if output_type == OUTPUT_INPUT:
		color = INPUT_COLOR
	elif output_type == OUTPUT_ERROR:
		color = ERROR_COLOR
	elif output_type == OUTPUT_SYSTEM:
		color = SYSTEM_COLOR
	elif output_type == OUTPUT_MSG:
		color = OUTPUT_COLOR

	var bbcode: String = _escape_bbcode(text)
	if color != OUTPUT_COLOR:
		bbcode = "[color=%s]%s[/color]" % [color, bbcode]

	var line: String = bbcode + "\n"
	history.bbcode_text += line

	var lines: Array = history.bbcode_text.split("\n")
	if lines.size() > max_history_lines:
		lines = lines.slice(lines.size() - max_history_lines)
		history.bbcode_text = "\n".join(lines)

func _clear_history() -> void:
	history.bbcode_text = ""
	_print_output("Terminal cleared.", OUTPUT_SYSTEM)

func _print_help() -> void:
	var help_text: String = """
Available commands:
  clear              Clear terminal
  help               Show this help
  whoami             Show current user
  pwd                Show current directory
"""
	_print_output(help_text, OUTPUT_SYSTEM)

func _scroll_to_bottom() -> void:
	var scroll: ScrollContainer = %ScrollContainer
	scroll.scroll_vertical = scroll.get_max_scroll()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and event.keycode == KEY_UP:
			_history_navigate(-1)
			event.accepted = true
		elif event.pressed and event.keycode == KEY_DOWN:
			_history_navigate(1)
			event.accepted = true
		elif event.pressed and event.keycode == KEY_L and event.control:
			_clear_history()
			event.accepted = true

func _history_navigate(direction: int) -> void:
	if command_history.size() == 0:
		return

	history_index += direction
	history_index = clamp(history_index, 0, command_history.size() - 1)

	if history_index >= 0 and history_index < command_history.size():
		input_line.text = command_history[history_index]
