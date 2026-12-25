class_name BrowserApp
extends Control

@onready var address_bar: LineEdit = %AddressBar
@onready var btn_back: Button = %BtnBack
@onready var btn_forward: Button = %BtnForward
@onready var btn_refresh: Button = %BtnRefresh
@onready var btn_home: Button = %BtnHome
@onready var btn_bookmark: Button = %BtnBookmark
@onready var bookmarks_bar: HBoxContainer = %BookmarksBar
@onready var page_view: RichTextLabel = %PageView

var pages: Dictionary = {}
var history: Array = []
var history_index: int = -1
var current_page_id: String = ""
var bookmarks: Array[String] = ["browser_index"]

func _ready() -> void:
	btn_back.pressed.connect(_on_back_pressed)
	btn_forward.pressed.connect(_on_forward_pressed)
	btn_refresh.pressed.connect(_on_refresh_pressed)
	btn_home.pressed.connect(_on_home_pressed)
	btn_bookmark.pressed.connect(_on_bookmark_pressed)
	address_bar.text_submitted.connect(_on_address_submitted)
	page_view.meta_clicked.connect(_on_meta_clicked)
	_load_pages()
	_rebuild_bookmarks_bar()
	_open_page("browser_index")

func _load_pages() -> void:
	var dir: DirAccess = DirAccess.open("res://data/browser/")
	if dir == null:
		return
	for path in dir.get_files():
		if not path.ends_with(".json"):
			continue
		var f: FileAccess = FileAccess.open("res://data/browser/" + path, FileAccess.READ)
		if f == null:
			continue
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		f.close()
		if parsed is Dictionary:
			var id: String = str(parsed.get("id", ""))
			if id != "":
				pages[id] = parsed
				if id != "browser_index" and bookmarks.size() < 5 and not (id in bookmarks):
					bookmarks.append(id)

func _open_page(page_id: String) -> void:
	if not pages.has(page_id):
		_show_not_found(page_id)
		return

	var page: Dictionary = pages[page_id]
	current_page_id = page_id
	address_bar.text = "local://%s" % [page_id]
	page_view.text = _html_to_bbcode(str(page.get("content", "")))

	if history_index < history.size() - 1:
		history = history.slice(0, history_index + 1)
	if history.is_empty() or history.back() != page_id:
		history.append(page_id)
		history_index = history.size() - 1

	_btn_update()

func _show_not_found(page_id: String) -> void:
	current_page_id = ""
	address_bar.text = "local://%s" % [page_id]
	page_view.text = "[color=#dc2626]Страница не найдена: local://%s[/color]\n\n[url=local://browser_index]Вернуться на главную[/url]" % [_escape_bbcode(page_id)]
	_btn_update()

func _on_address_submitted(text: String) -> void:
	var url: String = text.strip_edges()
	if url == "":
		_open_page("browser_index")
	elif url.begins_with("local://"):
		_open_page(url.substr(8))
	elif pages.has(url):
		_open_page(url)
	else:
		_show_not_found(url)

func _on_back_pressed() -> void:
	_navigate_history(-1)

func _on_forward_pressed() -> void:
	_navigate_history(1)

func _on_home_pressed() -> void:
	_open_page("browser_index")

func _on_bookmark_pressed() -> void:
	if current_page_id == "":
		return
	if current_page_id in bookmarks:
		bookmarks.erase(current_page_id)
	else:
		bookmarks.append(current_page_id)
	_rebuild_bookmarks_bar()
	_btn_update()

func _rebuild_bookmarks_bar() -> void:
	for child in bookmarks_bar.get_children():
		child.queue_free()
	for page_id in bookmarks:
		var btn: Button = Button.new()
		var page: Dictionary = pages.get(page_id, {})
		btn.text = str(page.get("title", page_id))
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.tooltip_text = "local://%s" % [page_id]
		var captured_id: String = page_id
		btn.pressed.connect(func(): _open_page(captured_id))
		bookmarks_bar.add_child(btn)

func _navigate_history(delta: int) -> void:
	var next_index: int = history_index + delta
	if next_index < 0 or next_index >= history.size():
		return
	history_index = next_index
	current_page_id = str(history[history_index])
	address_bar.text = "local://%s" % [current_page_id]
	var page: Dictionary = pages.get(current_page_id, {})
	page_view.text = _html_to_bbcode(str(page.get("content", "")))
	_btn_update()

func _on_refresh_pressed() -> void:
	if current_page_id != "":
		_open_page(current_page_id)

func _on_meta_clicked(meta: Variant) -> void:
	var url: String = str(meta)
	if url.begins_with("local://"):
		_open_page(url.substr(8))

func _btn_update() -> void:
	btn_back.disabled = history_index <= 0
	btn_forward.disabled = history_index >= history.size() - 1
	btn_bookmark.disabled = current_page_id == ""
	if current_page_id != "" and current_page_id in bookmarks:
		btn_bookmark.text = "★"
		btn_bookmark.tooltip_text = "Удалить из закладок"
	else:
		btn_bookmark.text = "☆"
		btn_bookmark.tooltip_text = "Добавить в закладки"

func open_page(page_id: String) -> void:
	_open_page(page_id)

func _html_to_bbcode(html: String) -> String:
	var text: String = html
	text = text.replace("<h1>", "[b][size=18]").replace("</h1>", "[/size][/b]\n")
	text = text.replace("<h2>", "[b][size=16]").replace("</h2>", "[/size][/b]\n")
	text = text.replace("<p>", "").replace("</p>", "\n\n")
	text = text.replace("<ul>", "").replace("</ul>", "\n")
	text = text.replace("<li>", "• ").replace("</li>", "\n")
	text = text.replace("<code>", "[color=#f5b76b][font=res://assets/fonts/mono.ttf]").replace("</code>", "[/font][/color]")
	text = text.replace("<pre>", "[color=#e9eaf0][font=res://assets/fonts/mono.ttf]").replace("</pre>", "[/font][/color]\n")
	var link_regex: RegEx = RegEx.new()
	link_regex.compile("<a href=\"([^\"]+)\">(.*?)</a>")
	text = link_regex.sub(text, "[url=$1]$2[/url]", true)
	return text

func _escape_bbcode(text: String) -> String:
	return text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("[", "&#91;").replace("]", "&#93;")
