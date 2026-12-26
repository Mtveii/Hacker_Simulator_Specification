class_name BrowserChromeTest
extends Node

var passed: int = 0
var failed: int = 0
var finished: bool = false
var _browser: Control

func is_test_finished() -> bool:
	return finished

func _ready() -> void:
	_run_all()

func _run_all() -> void:
	var scene: PackedScene = load("res://scenes/apps/browser/BrowserApp.tscn")
	_browser = scene.instantiate()
	get_tree().root.add_child(_browser)
	await get_tree().process_frame
	await get_tree().process_frame

	var strip: Control = _browser.get_node_or_null("ChromeUI/TabStrip")
	var toolbar: Control = _browser.get_node_or_null("ChromeUI/Toolbar")
	var page_bg: PanelContainer = _browser.get_node_or_null("ChromeUI/PagePanel")
	_check("BCH-01: Chrome tab strip exists and is light", strip != null and _bg(strip) == Color(0.871, 0.882, 0.902, 1))
	_check("BCH-02: Chrome toolbar exists and is light", toolbar != null and _bg(toolbar) == Color(0.945, 0.953, 0.957, 1))
	_check("BCH-03: page panel has white background", page_bg != null and _bg(page_bg) == Color(1, 1, 1, 1))

	var addr: LineEdit = _browser.get_node_or_null("ChromeUI/Toolbar/ToolRow/AddressBar")
	_check("BCH-04: address bar has white pill style", addr != null and _bg(addr) == Color(1, 1, 1, 1))
	_check("BCH-05: back/forward/refresh/home/bookmark buttons present",
		_browser.get_node_or_null("ChromeUI/Toolbar/ToolRow/BtnBack") != null
		and _browser.get_node_or_null("ChromeUI/Toolbar/ToolRow/BtnForward") != null
		and _browser.get_node_or_null("ChromeUI/Toolbar/ToolRow/BtnRefresh") != null
		and _browser.get_node_or_null("ChromeUI/Toolbar/ToolRow/BtnHome") != null
		and _browser.get_node_or_null("ChromeUI/Toolbar/ToolRow/BtnBookmark") != null)

	_browser.call("_on_address_submitted", "https://example.com")
	var view: RichTextLabel = _browser.get_node("ChromeUI/PagePanel/PageView")
	_check("BCH-06: regular URL accepted in address bar", str(addr.text) == "https://example.com")
	_check("BCH-07: external URL shows Chrome-style offline page", "ERR_INTERNET_DISCONNECTED" in view.text or "Не удалось подключиться" in view.text)
	_check("BCH-08: no fake 'Страница не найдена: local://' for regular URL", "Страница не найдена: local://" not in view.text)
	_check("BCH-09: no real network node", _find_http_request(_browser) == 0)

	_browser.call("_on_address_submitted", "local://git_repo_demo_app")
	_check("BCH-10: local page still works", str(_browser.get("current_page_id")) == "git_repo_demo_app")
	_browser.call("_on_back_pressed")
	_check("BCH-11: back returns to external URL", "https://example.com" in str(addr.text))
	_browser.call("_on_forward_pressed")
	_check("BCH-12: forward returns to local page", str(_browser.get("current_page_id")) == "git_repo_demo_app")

	get_tree().root.remove_child(_browser)
	_browser.free()
	_print_summary()
	finished = true

func _bg(node: Control) -> Color:
	var sb: StyleBox = node.get_theme_stylebox("normal") if node is LineEdit else node.get_theme_stylebox("panel")
	if sb is StyleBoxFlat:
		return (sb as StyleBoxFlat).bg_color
	return Color(0, 0, 0, 0)

func _find_http_request(node: Node) -> int:
	var count: int = 0
	if node is HTTPRequest:
		count += 1
	for child in node.get_children():
		count += _find_http_request(child)
	return count

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("BrowserChromeTest: %d passed, %d failed" % [passed, failed])
