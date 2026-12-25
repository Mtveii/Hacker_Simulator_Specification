class_name FilesApp
extends Control

@onready var save_service: SaveService = get_node("/root/SaveService")

@onready var tree: Tree = %FileTree
@onready var view_path: Label = %ViewPath
@onready var view_content: RichTextLabel = %ViewContent

var virtual_fs: Dictionary = {}
var selected_path: String = ""
var _folder_icon: Texture2D = load("res://assets/icons/folder.svg")
var _file_icon: Texture2D = load("res://assets/icons/file.svg")

func _ready() -> void:
	tree.item_selected.connect(_on_tree_item_selected)
	_build_virtual_fs()
	_refresh_tree()

func _build_virtual_fs() -> void:
	virtual_fs = {
		"/home/player/": {
			"type": "dir",
			"children": {
				"projects/": {
					"type": "dir",
					"children": {
						"demo-app/": {
							"type": "dir",
							"children": {
								"README.md": {
									"type": "file",
									"content": "# demo-app\n\nУчебный проект Northstar Studio.\n\nПосле клонирования репозитория эта рабочая копия готова к развёртыванию.\n"
								},
								"package.json": {
									"type": "file",
									"content": "{\n  \"name\": \"demo-app\",\n  \"version\": \"1.0.0\",\n  \"description\": \"Учебное приложение Northstar Studio\",\n  \"main\": \"index.js\"\n}\n"
								},
								"src/": {
									"type": "dir",
									"children": {
										"index.js": {
											"type": "file",
											"content": "console.log('Hello from demo-app');\n"
										}
									}
								}
							}
						}
					}
				}
			}
		}
	}

func _refresh_tree() -> void:
	tree.clear()
	_populate_tree("/home/player/", virtual_fs.get("/home/player/", {}))

func _populate_tree(parent_path: String, node: Dictionary) -> void:
	if node.get("type", "") != "dir":
		return
	var children: Dictionary = node.get("children", {})
	for name in children.keys():
		var child: Dictionary = children.get(name, {})
		var item_id: TreeItem = tree.create_item()
		item_id.set_text(0, name)
		item_id.set_metadata(0, parent_path + name)
		if child.get("type", "") == "dir":
			item_id.set_icon(0, _folder_icon)
			_populate_tree(parent_path + name + "/", child)
		else:
			item_id.set_icon(0, _file_icon)

func _on_tree_item_selected(item: Object = null, column: int = 0) -> void:
	var path: String = item.get_metadata(column)
	selected_path = path
	view_path.text = path

	var node: Dictionary = _get_node_at_path(path)
	if node == {}:
		view_content.text = ""
		return

	if node.get("type", "") == "file":
		var content: String = node.get("content", "")
		view_content.text = _escape_bbcode(content)
	else:
		view_content.text = "[color=8e9aaf]Папка[/color]"

func _get_node_at_path(path: String) -> Dictionary:
	var rel_path: String = path.trim_prefix("/home/player/")
	var parts: Array = rel_path.split("/")
	var current: Dictionary = virtual_fs.get("/home/player/", {})
	for part in parts:
		if part == "":
			continue
		var children: Dictionary = current.get("children", {})
		var key: String = part
		if children.has(part + "/"):
			key = part + "/"
		if not children.has(key):
			return {}
		current = children.get(key, {})
	return current

func _escape_bbcode(text: String) -> String:
	return text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("[", "&#91;").replace("]", "&#93;")
