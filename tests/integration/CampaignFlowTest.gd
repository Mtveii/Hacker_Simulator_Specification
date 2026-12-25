class_name CampaignFlowTest
extends Node

var passed: int = 0
var failed: int = 0
var _save_service: SaveService
var _window_manager: DesktopWindowManager
var _terminal: TerminalApp
var _freelance: FreelanceApp

func _ready() -> void:
	_run_all()
	_print_summary()

func _run_all() -> void:
	_save_service = get_node("/root/SaveService")
	_window_manager = get_node("/root/DesktopWindowManager")
	_save_service.clear_save()
	_save_service.save({"save_version": 1, "terminal_profile": "linux"})

	var desktop: Node = load("res://scenes/desktop/Desktop.tscn").instantiate()
	get_tree().root.add_child(desktop)
	_window_manager.open_window("freelance", "res://scenes/apps/freelance/FreelanceApp.tscn", "Заказы", Vector2(700, 480))
	_window_manager.open_window("terminal", "res://scenes/apps/terminal/TerminalApp.tscn", "Терминал", Vector2(700, 420))
	_freelance = _window_manager.get_app_content("freelance") as FreelanceApp
	_terminal = _window_manager.get_app_content("terminal") as TerminalApp
	_check("FLOW-01: freelance and terminal opened", _freelance != null and _terminal != null)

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

	for plan in plans:
		var mission_id: String = plan[0]
		var commands: Array = plan[1]
		_freelance.selected_mission_id = mission_id
		_freelance._on_accept_pressed()
		_check("FLOW-02: %s accepted" % [mission_id], _save_service.active_mission_id == mission_id)
		_terminal.start_mission(mission_id)
		for cmd in commands:
			_terminal._on_input_text_entered(str(cmd))
		_check("FLOW-03: %s completed" % [mission_id], mission_id in _save_service.completed_missions)

	_check("FLOW-04: all three missions completed", _save_service.completed_missions.size() == 3)
	_check("FLOW-05: next_order advanced to 4", _save_service.next_order == 4)
	_check("FLOW-06: active mission cleared", _save_service.active_mission_id == "")

	for app_id in ["freelance", "terminal"]:
		_window_manager.close_window(app_id)
	get_tree().root.remove_child(desktop)
	desktop.free()
	_save_service.clear_save()

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("CampaignFlowTest: %d passed, %d failed" % [passed, failed])
