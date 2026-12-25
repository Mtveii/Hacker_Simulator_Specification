class_name BrowserApp
extends Control

@onready var save_service: SaveService = get_node("/root/SaveService")
@onready var window_manager: DesktopWindowManager = get_node("/root/DesktopWindowManager")

@onready var address_bar: LineEdit = %AddressBar
@onready var btn_back: Button = %BtnBack
@onready var btn_forward: Button = %BtnForward
@onready var btn_refresh: Button = %BtnRefresh
@onready var page_view: RichTextLabel = %PageView

var pages: Dictionary = {}
var history: Array = []
var history_index: int = -1
var current_page_id: String = ""

func _ready() -> void:
	btn_back.pressed.connect(_on_back_pressed)
	btn_forward.pressed.connect(_on_forward_pressed)
	btn_refresh.pressed.connect(_on_refresh_pressed)
	address_bar.text_submitted.connect(_on_address_submitted)
	_load_pages()
	_open_page("browser_index")

func _load_pages() -> void:
	var dir: DirAccess = DirAccess.open("res://data/browser/")
	if dir == null:
		return
	var files: Array = dir.get_files()
	for path in files:
		if not path.ends_with(".json"):
			continue
		var f: FileAccess = FileAccess.open("res://data/browser/" + path, FileAccess.READ)
		if f == null:
			continue
		var text: String = f.get_as_text()
		f.close()
		var json: JSON = JSON.new()
		var parsed: Variant = json.parse(text)
		if parsed == null or not (parsed is Dictionary):
			continue
		var page: Dictionary = parsed
		pages[page.get("id", "")] = page

func _open_page(page_id: String) -> void:
	if not pages.has(page_id):
		_show_not_found(page_id)
		return

	var page: Dictionary = pages.get(page_id, {})
	current_page_id = page_id
	address_bar.text = "local://%s" % [page_id]
	page_view.bbcode_text = page.get("content", "")

	# История
	if history_index < history.size() - 1:
		history = history.slice(0, history_index + 1)
	if history.size() == 0 or history.back() != page_id:
		history.append(page_id)
		history_index = history.size() - 1

	_btn_update()

func _show_not_found(page_id: String) -> void:
	current_page_id = ""
	address_bar.text = "local://%s" % [page_id]
	page_view.bbcode_text = "[color=b32323]Страница не найдена: local://%s[/color]" % [page_id]
	_btn_update()

func _on_address_submitted(text: String) -> void:
	var url: String = text.strip_edges()
	if url.find("local://") == 0:
		var page_id: String = url.substr(8)
		_open_page(page_id)
	else:
		_show_not_found(url)

func _on_back_pressed() -> void:
	if history_index > 0:
		history_index -= 1
		var page_id: String = history[history_index]
		current_page_id = page_id
		address_bar.text = "local://%s" % [page_id]
		var page: Dictionary = pages.get(page_id, {})
		page_view.bbcode_text = page.get("content", "")
		_btn_update()

func _on_forward_pressed() -> void:
	if history_index < history.size() - 1:
		history_index += 1
		var page_id: String = history[history_index]
		current_page_id = page_id
		address_bar.text = "local://%s" % [page_id]
		var page: Dictionary = pages.get(page_id, {})
		page_view.bbcode_text = page.get("content", "")
		_btn_update()

func _on_refresh_pressed() -> void:
	if current_page_id != "":
		_open_page(current_page_id)

func _btn_update() -> void:
	btn_back.disabled = history_index <= 0
	btn_forward.disabled = history_index >= history.size() - 1

func open_page(page_id: String) -> void:
	_open_page(page_id)
