class_name MailApp
extends Control

@onready var save_service: SaveService = get_node("/root/SaveService")
@onready var window_manager: DesktopWindowManager = get_node("/root/DesktopWindowManager")

@onready var mail_list: ItemList = %MailList
@onready var view_sender: Label = %ViewSender
@onready var view_subject: Label = %ViewSubject
@onready var view_date: Label = %ViewDate
@onready var view_body: RichTextLabel = %ViewBody
@onready var view_links: VBoxContainer = %ViewLinks
@onready var btn_open_terminal: Button = %BtnOpenTerminal

var mails: Array = []
var selected_mail_id: String = ""

func _ready() -> void:
	mail_list.item_selected.connect(_on_mail_selected)
	btn_open_terminal.pressed.connect(_on_open_terminal_pressed)
	_refresh()

func _refresh() -> void:
	mail_list.clear()
	mails = []
	var dir: DirAccess = DirAccess.open("res://data/mail/")
	if dir == null:
		return
	var files: Array = dir.get_files()
	for path in files:
		if not path.ends_with(".json"):
			continue
		var f: FileAccess = FileAccess.open("res://data/mail/" + path, FileAccess.READ)
		if f == null:
			continue
		var text: String = f.get_as_text()
		f.close()
		var parsed: Variant = JSON.parse_string(text)
		if parsed == null or not (parsed is Dictionary):
			continue
		var mail: Dictionary = parsed
		mail["_file"] = path
		mails.append(mail)
		mail_list.add_item("%s — %s" % [mail.get("date", ""), mail.get("subject", "")])
		mail_list.set_item_metadata(mail_list.get_item_count() - 1, mail.get("id", ""))

	if mails.size() > 0:
		mail_list.select(0)
		_on_mail_selected(0)

func _on_mail_selected(index: int) -> void:
	if index < 0 or index >= mails.size():
		return
	var mail: Dictionary = mails[index]
	selected_mail_id = mail.get("id", "")

	view_sender.text = "От: %s" % [mail.get("from", "")]
	view_subject.text = "Тема: %s" % [mail.get("subject", "")]
	view_date.text = "Дата: %s" % [mail.get("date", "")]
	view_body.text = _escape_bbcode(mail.get("body", ""))

	# Помечаем прочитанным
	mail["read"] = true

	# Ссылки
	var children: Array = view_links.get_children()
	for child in children:
		view_links.remove_child(child)
		child.queue_free()
	var links: Array = mail.get("links", [])
	for link in links:
		var btn: Button = Button.new()
		btn.text = link.get("label", "")
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(180, 30)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		btn.add_theme_font_size_override("font_size", 13)
		btn.pressed.connect(func(url: String = link.get("url", "")): _on_link_clicked(url))
		view_links.add_child(btn)

	btn_open_terminal.disabled = false

func _on_link_clicked(url: String) -> void:
	if url.find("local://") == 0:
		var page_id: String = url.substr(8)
		window_manager.open_window("browser", "res://scenes/apps/browser/BrowserApp.tscn", "Браузер", Vector2(640, 440))
		var browser: BrowserApp = window_manager.get_app_content("browser") as BrowserApp
		if browser != null:
			browser.open_page(page_id)
		window_manager.play_sfx("click")

func _on_open_terminal_pressed() -> void:
	window_manager.open_window("terminal", "res://scenes/apps/terminal/TerminalApp.tscn", "Терминал", Vector2(640, 400))
	window_manager.play_sfx("click")

func _escape_bbcode(text: String) -> String:
	return text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("[", "&#91;").replace("]", "&#93;")
