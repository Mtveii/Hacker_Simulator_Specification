class_name BrowserApp
extends Control

@onready var address_bar: LineEdit = %AddressBar
@onready var btn_back: Button = %BtnBack
@onready var btn_forward: Button = %BtnForward
@onready var btn_refresh: Button = %BtnRefresh
@onready var btn_home: Button = %BtnHome
@onready var btn_bookmark: Button = %BtnBookmark
@onready var bookmarks_bar: HBoxContainer = $ChromeUI/BookmarksBar/BookmarksRow
@onready var page_view: RichTextLabel = %PageView
@onready var tab_label: Label = %TabLabel

const LOCAL_MARKER: String = "url:"
const LOCAL_DOMAINS: Dictionary = {
	"git.local": "git_repo_demo_app",
	"staging.lab": "staging_status",
	"northstar.local": "browser_index",
}

var pages: Dictionary = {}
var history: Array = []
var history_index: int = -1
var current_page_id: String = ""
var bookmarks: Array[String] = ["browser_index"]

const TOOLBAR_ICON: Color = Color(0.373, 0.388, 0.408, 1)
const TOOLBAR_ICON_HOVER: Color = Color(0.125, 0.129, 0.141, 1)
const TOOLBAR_ICON_DISABLED: Color = Color(0.396, 0.416, 0.439, 1)

@onready var security_icon: TextureRect = %SecurityIcon

func _ready() -> void:
	_setup_toolbar_icons()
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

func _setup_toolbar_icons() -> void:
	for btn in [btn_back, btn_forward, btn_refresh, btn_home]:
		IconStyle.configure_icon_button(btn, 18, TOOLBAR_ICON, TOOLBAR_ICON_HOVER, TOOLBAR_ICON_HOVER, TOOLBAR_ICON_DISABLED)
	IconStyle.configure_icon_button(btn_bookmark, 18, TOOLBAR_ICON, TOOLBAR_ICON_HOVER, TOOLBAR_ICON_HOVER, TOOLBAR_ICON_DISABLED)
	IconStyle.set_indicator(security_icon, TOOLBAR_ICON)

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
	tab_label.text = str(page.get("title", page_id))
	page_view.text = _html_to_bbcode(str(page.get("content", "")))
	_push_history(page_id)
	_btn_update()

func _open_url(raw_url: String, push: bool = true) -> void:
	var url: String = raw_url.strip_edges()
	if not (url.begins_with("http://") or url.begins_with("https://") or url.begins_with("ftp://")):
		url = "https://" + url
	var host: String = _host_of(url)
	var mapped_id: String = ""
	for domain in LOCAL_DOMAINS:
		if host == domain or host.ends_with("." + domain):
			mapped_id = str(LOCAL_DOMAINS[domain])
			break
	if mapped_id != "" and pages.has(mapped_id):
		_open_page(mapped_id)
		return
	current_page_id = LOCAL_MARKER + url
	address_bar.text = url
	tab_label.text = host
	page_view.text = _chrome_offline_page(url, host)
	if push:
		_push_history(current_page_id)
	_btn_update()

func _chrome_offline_page(url: String, host: String) -> String:
	var code: String = "ERR_INTERNET_DISCONNECTED"
	return "[center][img=64]res://assets/icons/browser_offline.svg[/img]\n\n[b][font_size=18]Не удалось подключиться к сайту[/font_size][/b]\n\nПри проверке адреса [b]%s[/b] возникла ошибка: [color=#5f6368]%s[/color]\n\nПроверьте подключение к сети.\n\n[color=#5f6368]В этой виртуальной ОС внешний интернет отключён. Доступны только локальные игровые страницы.[/color]\n\n[color=#1a73e8][url=local://browser_index]Открыть локальную базу знаний[/url][/color][/center]" % [_escape_bbcode(host), code]

func _show_not_found(page_id: String) -> void:
	current_page_id = ""
	address_bar.text = "local://%s" % [page_id]
	tab_label.text = "Страница не найдена"
	page_view.text = "[center][img=64]res://assets/icons/browser_offline.svg[/img]\n\n[b][font_size=18]Страница не найдена[/font_size][/b]\n\n[color=#5f6368]local://%s[/color]\n\n[color=#1a73e8][url=local://browser_index]Вернуться на главную[/url][/color][/center]" % [_escape_bbcode(page_id)]
	_btn_update()

func _host_of(url: String) -> String:
	var rest: String = url
	for scheme in ["https://", "http://", "ftp://"]:
		if rest.begins_with(scheme):
			rest = rest.substr(scheme.length())
			break
	var slash: int = rest.find("/")
	if slash >= 0:
		rest = rest.substr(0, slash)
	return rest

func _push_history(entry: String) -> void:
	if history_index < history.size() - 1:
		history = history.slice(0, history_index + 1)
	if history.is_empty() or history.back() != entry:
		history.append(entry)
		history_index = history.size() - 1

func _on_address_submitted(text: String) -> void:
	var url: String = text.strip_edges()
	if url == "":
		_open_page("browser_index")
	elif url.begins_with("local://"):
		_open_page(url.substr(8))
	elif pages.has(url):
		_open_page(url)
	else:
		_open_url(url)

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
		bookmarks_bar.remove_child(child)
		child.queue_free()
	for entry in bookmarks:
		var title: String = ""
		if entry.begins_with(LOCAL_MARKER):
			title = _host_of(entry.substr(LOCAL_MARKER.length()))
		else:
			title = str(pages.get(entry, {}).get("title", entry))
		var btn: Button = Button.new()
		btn.text = title
		btn.flat = true
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.tooltip_text = entry.substr(LOCAL_MARKER.length()) if entry.begins_with(LOCAL_MARKER) else "local://%s" % [entry]
		btn.add_theme_color_override("font_color", Color(0.102, 0.451, 0.91, 1))
		btn.add_theme_font_size_override("font_size", 12)
		var captured: String = entry
		btn.pressed.connect(func(): _render_entry(captured, false))
		bookmarks_bar.add_child(btn)

func _render_entry(entry: String, push: bool = true) -> void:
	if entry.begins_with(LOCAL_MARKER):
		_open_url(entry.substr(LOCAL_MARKER.length()), push)
	else:
		if push:
			_open_page(entry)
			return
		if not pages.has(entry):
			_show_not_found(entry)
			return
		var page: Dictionary = pages[entry]
		current_page_id = entry
		address_bar.text = "local://%s" % [entry]
		tab_label.text = str(page.get("title", entry))
		page_view.text = _html_to_bbcode(str(page.get("content", "")))
		_btn_update()

func _navigate_history(delta: int) -> void:
	var next_index: int = history_index + delta
	if next_index < 0 or next_index >= history.size():
		return
	history_index = next_index
	_render_entry(str(history[history_index]), false)

func _on_refresh_pressed() -> void:
	if current_page_id == "":
		return
	_render_entry(current_page_id, false)

func _on_meta_clicked(meta: Variant) -> void:
	var url: String = str(meta)
	if url.begins_with("local://"):
		_open_page(url.substr(8))
	elif url.begins_with("http://") or url.begins_with("https://"):
		_open_url(url)

func _btn_update() -> void:
	btn_back.disabled = history_index <= 0
	btn_forward.disabled = history_index >= history.size() - 1
	btn_bookmark.disabled = current_page_id == ""
	var is_bookmarked: bool = current_page_id != "" and current_page_id in bookmarks
	btn_bookmark.icon = load("res://assets/icons/browser_star_on.svg" if is_bookmarked else "res://assets/icons/browser_star.svg")
	if is_bookmarked:
		IconStyle.set_button_state_colors(btn_bookmark, IconStyle.TILE_TINT, IconStyle.TILE_TINT, IconStyle.TILE_TINT, IconStyle.TILE_TINT)
	else:
		IconStyle.set_button_state_colors(btn_bookmark, TOOLBAR_ICON, TOOLBAR_ICON_HOVER, TOOLBAR_ICON_HOVER, TOOLBAR_ICON_DISABLED)
	btn_bookmark.tooltip_text = "Удалить из закладок" if is_bookmarked else "Добавить в закладки"

func open_page(page_id: String) -> void:
	_open_page(page_id)

func _html_to_bbcode(html: String) -> String:
	var text: String = html.replace("[", "&#91;").replace("]", "&#93;")
	text = text.replace("<h1>", "[b][font_size=18]").replace("</h1>", "[/font_size][/b]\n")
	text = text.replace("<h2>", "[b][font_size=16]").replace("</h2>", "[/font_size][/b]\n")
	text = text.replace("<p>", "").replace("</p>", "\n\n")
	text = text.replace("<ul>", "").replace("</ul>", "\n")
	text = text.replace("<li>", "• ").replace("</li>", "\n")
	text = text.replace("<code>", "[color=#5f6368][font=res://assets/fonts/mono.ttf]").replace("</code>", "[/font][/color]")
	text = text.replace("<pre>", "[color=#202124][font=res://assets/fonts/mono.ttf]").replace("</pre>", "[/font][/color]\n")
	var link_regex: RegEx = RegEx.new()
	link_regex.compile("<a href=\"([^\"]+)\">(.*?)</a>")
	text = link_regex.sub(text, "[color=#1a73e8][url=$1]$2[/url][/color]", true)
	return text

func _escape_bbcode(text: String) -> String:
	return text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("[", "&#91;").replace("]", "&#93;")
