class_name FilesApp
extends Control

@onready var save_service: SaveService = get_node("/root/SaveService")

@onready var tree: Tree = %FileTree
@onready var view_path: Label = %ViewPath
@onready var view_content: RichTextLabel = %ViewContent

var virtual_fs: Dictionary = {}
var selected_path: String = ""

func _ready() -> void:
	_tree_item_selected.connect(_on_tree_item_selected)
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
	_populate_tree("/", virtual_fs["/home/player/"])

func _populate_tree(parent_path: String, node: Dictionary) -> void:
	if node.get("type") != "dir":
		return
	var children: Dictionary = node.get("children", {})
	for name in children.keys():
		var child: Dictionary = children[name]
		var item_id: String = tree.create_item()
		item_id.set_text(0, name)
		item_id.set_metadata(0, parent_path + name)
		if child.get("type") == "dir":
			item_id.add_button(0, 0, "") # папка (иконка-заглушка)
			_populate_tree(parent_path + name + "/", child)

func _on_tree_item_selected(item: Object, column: int) -> void:
	var path: String = item.get_metadata(column)
	selected_path = path
	view_path.text = path

	var node: Dictionary = _get_node_at_path(path)
	if node == null:
		view_content.bbcode_text = ""
		return

	if node.get("type") == "file":
		var content: String = node.get("content", "")
		view_content.bbcode_text = _escape_bbcode(content)
	else:
		view_content.bbcode_text = "[color=8e9aaf]Папка[/color]"

func _get_node_at_path(path: String) -> Dictionary:
	var parts: Array[String] = path.strip_edges("/").split("/")
	var current: Dictionary = virtual_fs.get("/home/player/", {})
	for part in parts:
		if part == "":
			continue
		var children: Dictionary = current.get("children", {})
		var key: String = part + (children.has(part + "/") ? "/" : "")
		if not children.has(key):
			return null
		current = children[key]
	return current

func _escape_bbcode(text: String) -> String:
	var result: String = text
	result = result.replace("&", "&amp;")
	result = result.replace("<", "&lt;")
	result = result.replace(">", "&gt;")
	result = result.replace("\n", "\n")
	return result
