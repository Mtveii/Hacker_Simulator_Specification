class_name FreelanceApp
extends Control

@onready var mission_repository: MissionRepository = get_node("/root/MissionRepository")
@onready var mission_runtime: MissionRuntime = get_node("/root/MissionRuntime")
@onready var save_service: SaveService = get_node("/root/SaveService")
@onready var window_manager: DesktopWindowManager = get_node("/root/DesktopWindowManager")

@onready var missions_list: ItemList = %MissionsList
@onready var card_title: Label = %CardTitle
@onready var card_category: Label = %CardCategory
@onready var card_difficulty: Label = %CardDifficulty
@onready var card_brief: RichTextLabel = %CardBrief
@onready var card_client: Label = %CardClient
@onready var card_goal: Label = %CardGoal
@onready var card_hint: Label = %CardHint
@onready var card_progress: Label = %CardProgress
@onready var btn_accept: Button = %BtnAccept
@onready var btn_start_terminal: Button = %BtnStartTerminal

var selected_mission_id: String = ""
var visible_missions: Array = []

func _ready() -> void:
	btn_accept.pressed.connect(_on_accept_pressed)
	btn_start_terminal.pressed.connect(_on_start_terminal_pressed)
	missions_list.item_selected.connect(_on_mission_selected)
	mission_runtime.connect("step_changed", func(_id: String, _index: int): _refresh())
	mission_runtime.connect("mission_completed", func(_id: String): _refresh())
	_refresh()

func _refresh() -> void:
	var previous: String = selected_mission_id
	missions_list.clear()
	visible_missions = mission_repository.get_missions_for_profile(save_service.terminal_profile)
	visible_missions.sort_custom(func(a, b): return int(a.get("order", 0)) < int(b.get("order", 0)))

	var completed: Array = save_service.completed_missions
	var next_order: int = save_service.next_order
	for m in visible_missions:
		var id: String = str(m.get("id", ""))
		var status: String = "available"
		var order: int = int(m.get("order", 0))
		if id in completed:
			status = "completed"
		elif id == save_service.active_mission_id:
			status = "active"
		elif order > next_order:
			status = "locked"
		missions_list.add_item("%s [%s]" % [str(m.get("title", "")), status.to_upper()])
		missions_list.set_item_metadata(missions_list.get_item_count() - 1, id)

	var selected_index: int = -1
	for i in range(visible_missions.size()):
		if visible_missions[i].get("id", "") == previous:
			selected_index = i
			break
	if selected_index == -1:
		selected_index = 0
	if visible_missions.size() > 0:
		missions_list.select(selected_index)
		_on_mission_selected(selected_index)
	else:
		_clear_card()

func _on_mission_selected(index: int) -> void:
	if index < 0 or index >= visible_missions.size():
		return
	var m: Dictionary = visible_missions[index]
	selected_mission_id = str(m.get("id", ""))
	var difficulty: int = int(m.get("difficulty", 1))
	var is_completed: bool = selected_mission_id in save_service.completed_missions
	var is_active: bool = selected_mission_id == save_service.active_mission_id
	var order: int = int(m.get("order", 0))
	var is_locked: bool = order > save_service.next_order and not is_active and not is_completed

	card_title.text = str(m.get("title", ""))
	card_category.text = str(m.get("category", ""))
	card_difficulty.text = "Сложность: %d/3" % [difficulty]
	card_brief.text = _escape_bbcode(str(m.get("brief", "")))
	var client: Dictionary = m.get("client", {})
	card_client.text = "Клиент: %s (%s)" % [str(client.get("name", "")), str(client.get("contact", ""))]

	var step: Dictionary = {}
	if is_active and mission_runtime.mission_id == selected_mission_id:
		step = mission_runtime.get_current_step()
	elif m.get("profiles", {}).has(save_service.terminal_profile):
		var steps: Array = m["profiles"][save_service.terminal_profile].get("steps", [])
		if not steps.is_empty():
			step = steps[0]

	var goal: String = ""
	var hint: String = ""
	if not step.is_empty() and not is_completed:
		goal = str(step.get("goal", ""))
		if difficulty <= 1:
			hint = str(step.get("hint_l1", ""))
		elif difficulty == 2:
			hint = str(step.get("hint_l2", ""))
	card_goal.text = "Цель шага: %s" % [goal]
	card_hint.text = "Подсказка: %s" % [hint if hint != "" else "—"]

	var done: int = 0
	var total: int = 0
	if is_active and mission_runtime.mission_id == selected_mission_id:
		var progress: Dictionary = mission_runtime.get_progress()
		done = int(progress.get("completed_steps", []).size())
		total = int(progress.get("total_steps", 0))
	card_progress.text = "Прогресс: %d/%d" % [done, total]

	btn_accept.disabled = is_active or is_completed or is_locked
	if is_active:
		btn_accept.text = "В работе"
	elif is_completed:
		btn_accept.text = "Выполнено"
	elif is_locked:
		btn_accept.text = "Недоступно"
	else:
		btn_accept.text = "Принять заказ"
	btn_start_terminal.disabled = not is_active
	btn_start_terminal.text = "Открыть терминал"

func _clear_card() -> void:
	card_title.text = ""
	card_category.text = ""
	card_difficulty.text = ""
	card_brief.text = ""
	card_client.text = ""
	card_goal.text = ""
	card_hint.text = ""
	card_progress.text = ""
	btn_accept.disabled = true
	btn_start_terminal.disabled = true

func _on_accept_pressed() -> void:
	if selected_mission_id == "":
		return
	if save_service.active_mission_id != "" and save_service.active_mission_id != selected_mission_id:
		return
	var m: Dictionary = mission_repository.get_mission(selected_mission_id)
	if m.is_empty():
		return
	if int(m.get("order", 0)) != save_service.next_order and save_service.active_mission_id != selected_mission_id:
		return
	save_service.active_mission_id = selected_mission_id
	save_service.active_step_index = 0
	save_service.save()
	_refresh()

func _on_start_terminal_pressed() -> void:
	if save_service.active_mission_id == "":
		return
	window_manager.open_window("terminal", "res://scenes/apps/terminal/TerminalApp.tscn", "Терминал", Vector2(640, 400))
	var terminal: TerminalApp = window_manager.get_app_content("terminal") as TerminalApp
	if terminal != null:
		terminal.start_mission(save_service.active_mission_id)
	_refresh()

func _escape_bbcode(text: String) -> String:
	return text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("[", "&#91;").replace("]", "&#93;")
