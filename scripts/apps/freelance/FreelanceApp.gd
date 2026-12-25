class_name FreelanceApp
extends Control

@onready var mission_repository: MissionRepository = get_node("/root/MissionRepository")
@onready var mission_runtime: MissionRuntime = get_node("/root/MissionRuntime")
@onready var save_service: SaveService = get_node("/root/SaveService")
@onready var window_manager: DesktopWindowManager = get_node("/root/DesktopWindowManager")

@onready var missions_list: ItemList = %MissionsList
@onready var card_container: Control = %CardContainer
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
var all_missions: Array = []

func _ready() -> void:
	btn_accept.pressed.connect(_on_accept_pressed)
	btn_start_terminal.pressed.connect(_on_start_terminal_pressed)
	_refresh()

func _refresh() -> void:
	missions_list.clear()
	all_missions = mission_repository.get_all_missions()
	# Сортируем по порядку кампании
	all_missions.sort_custom(func(a, b):
		return a.get("order", 0) < b.get("order", 0)
	)
	var profile_id = save_service.terminal_profile
	var available = mission_repository.get_missions_for_profile(profile_id)
	var completed: Array = save_service.completed_missions
	var next_order: int = save_service.next_order

	for m in available:
		var id: String = m.get("id", "")
		var status: String = "available"
		var order: int = m.get("order", 0)
		if id in completed:
			status = "completed"
		elif id == save_service.active_mission_id:
			status = "active"
		elif order > next_order:
			status = "locked"

		missions_list.add_item("%s [%s]" % [m.get("title", ""), status.to_upper()])
		missions_list.set_item_metadata(missions_list.get_item_count() - 1, id)

	missions_list.item_selected.connect(_on_mission_selected)
	if missions_list.get_item_count() > 0:
		missions_list.select(0)
		_on_mission_selected(0)

	_clear_card()

func _on_mission_selected(index: int) -> void:
	if index < 0 or index >= all_missions.size():
		return
	var m: Dictionary = all_missions[index]
	selected_mission_id = m.get("id", "")
	var completed: Array = save_service.completed_missions
	var is_completed: bool = selected_mission_id in completed
	var is_active: bool = selected_mission_id == save_service.active_mission_id

	card_title.text = m.get("title", "")
	card_category.text = m.get("category", "")
	card_difficulty.text = "Сложность: %d/3" % [m.get("difficulty", 1)]
	card_brief.bbcode_text = m.get("brief", "")
	var client: Dictionary = m.get("client", {})
	card_client.text = "Клиент: %s (%s)" % [client.get("name", ""), client.get("contact", "")]

	var step: Dictionary = mission_runtime.get_current_step()
	var goal: String = ""
	var hint: String = ""
	if is_active and mission_runtime.mission_id == selected_mission_id and step != {}:
		goal = step.get("goal", "")
		hint = step.get("hint_l1", "")
	card_goal.text = "Цель шага: %s" % [goal]
	card_hint.text = "Подсказка: %s" % [hint]

	var total: int = mission_runtime.get_progress().get("total_steps", 0)
	var done: int = mission_runtime.get_progress().get("completed_steps", []).size()
	card_progress.text = "Прогресс: %d/%d" % [done, total]

	btn_accept.disabled = is_active or is_completed
	if not is_active and not is_completed:
		btn_accept.text = "Принять заказ"
	elif is_active:
		btn_accept.text = "В работе"
	else:
		btn_accept.text = "Выполнено"
	btn_start_terminal.disabled = not is_active
	btn_start_terminal.text = "Открыть терминал"

func _clear_card() -> void:
	card_title.text = ""
	card_category.text = ""
	card_difficulty.text = ""
	card_brief.bbcode_text = ""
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
		return # один активный заказ

	# Проверяем, что это следующий заказ в кампании
	var m: Dictionary = mission_repository.get_mission(selected_mission_id)
	if m == {}:
		return
	if m.get("order", 0) != save_service.next_order and save_service.active_mission_id != selected_mission_id:
		return # не следующий в очереди

	save_service.active_mission_id = selected_mission_id
	save_service.active_step_index = 0
	_save()
	_refresh()

func _on_start_terminal_pressed() -> void:
	if save_service.active_mission_id == "":
		return
	# Открываем/фокусируем терминал
	if not window_manager.is_window_open("terminal"):
		window_manager.open_window("terminal", "res://scenes/apps/terminal/TerminalApp.tscn", "Терминал")
	var terminal: TerminalApp = window_manager.get_app_window("terminal").get_child(0) as TerminalApp
	terminal.start_mission(save_service.active_mission_id)
	_refresh()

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
