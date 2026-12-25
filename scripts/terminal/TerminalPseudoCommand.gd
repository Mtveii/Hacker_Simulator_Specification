class_name TerminalPseudoCommand
extends RefCounted

const HOME_PATH: String = "/home/player/"

var cwd: String = HOME_PATH
var virtual_fs: Dictionary = {}

func _init() -> void:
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
									"content": "# demo-app\n\nУчебный проект Northstar Studio.\n"
								},
								"package.json": {
									"type": "file",
									"content": "{\n  \"name\": \"demo-app\",\n  \"version\": \"1.0.0\",\n  \"main\": \"index.js\"\n}\n"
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

func handle(input: String) -> Dictionary:
	var result: Dictionary = {
		"handled": false,
		"stdout": "",
		"stderr": "",
		"exit_code": 1
	}

	var raw: String = input.strip_edges()
	if raw == "":
		return result

	var tokens: Array = raw.split(" ")
	var cmd: String = tokens[0]
	var args: Array = tokens.slice(1)

	if cmd == "pwd":
		result["handled"] = true
		result["stdout"] = cwd + "\n"
		result["exit_code"] = 0
	elif cmd == "ls":
		result = _cmd_ls(args)
	elif cmd == "cd":
		result = _cmd_cd(args)
	elif cmd == "cat":
		result = _cmd_cat(args)
	elif cmd == "whoami":
		result["handled"] = true
		result["stdout"] = "player\n"
		result["exit_code"] = 0
	elif cmd == "id":
		result["handled"] = true
		result["stdout"] = "uid=1000(player) gid=1000(player) groups=1000(player)\n"
		result["exit_code"] = 0
	elif cmd == "date":
		result["handled"] = true
		result["stdout"] = Time.get_datetime_string_from_system() + "\n"
		result["exit_code"] = 0
	elif cmd == "uname":
		result["handled"] = true
		result["stdout"] = "Linux\n"
		result["exit_code"] = 0
	elif cmd == "hostname":
		result["handled"] = true
		result["stdout"] = "workstation\n"
		result["exit_code"] = 0
	elif cmd == "uptime":
		result["handled"] = true
		result["stdout"] = "  up 0 days, 0:00, 0 users, load average: 0.00, 0.00, 0.00\n"
		result["exit_code"] = 0
	elif cmd == "clear":
		result["handled"] = true
		result["stdout"] = "__CLEAR__\n"
		result["exit_code"] = 0
	elif cmd == "help":
		result["handled"] = true
		result["stdout"] = "Built-in: pwd, ls, cd, cat, whoami, id, date, uname, hostname, uptime, clear, help, history\nMission commands are matched per active scenario step.\n"
		result["exit_code"] = 0
	elif cmd == "history":
		result["handled"] = true
		result["stdout"] = ""
		result["exit_code"] = 0

	return result

func _cmd_ls(args: Array) -> Dictionary:
	var result: Dictionary = {
		"handled": true,
		"stdout": "",
		"stderr": "",
		"exit_code": 0
	}
	var node: Dictionary = _lookup(cwd)
	if node == {} or node.get("type", "") != "dir":
		result["stdout"] = "ls: cannot access '" + cwd + "': No such directory\n"
		result["exit_code"] = 2
		return result
	var children: Dictionary = node.get("children", {})
	var names: Array = children.keys()
	names.sort_custom(func(a, b): return a < b)
	var lines: Array = []
	for name in names:
		var child: Dictionary = children.get(name, {})
		var label: String = name
		if child.get("type", "") == "dir":
			if not label.ends_with("/"):
				label = label + "/"
		lines.append(label)
	var out: String = ""
	for i in range(lines.size()):
		if i > 0:
			out += "\n"
		out += lines[i]
	result["stdout"] = out + "\n"
	return result

func _cmd_cd(args: Array) -> Dictionary:
	var result: Dictionary = {
		"handled": true,
		"stdout": "",
		"stderr": "",
		"exit_code": 0
	}
	if args.size() == 0:
		cwd = "/home/player/"
		return result
	var target: String = args[0].strip_edges()
	if target == "~":
		cwd = "/home/player/"
		return result
	if target == ".":
		return result
	if target == "..":
		if cwd == "/home/player/":
			return result
		var trimmed: String = cwd.substr(0, cwd.length() - 1)
		var idx: int = trimmed.rfind("/")
		if idx <= 0:
			cwd = "/home/player/"
		else:
			cwd = trimmed.substr(0, idx + 1)
		return result
	var cand: String = ""
	if target.begins_with("/"):
		cand = _canonical(target)
	else:
		var base: String = cwd if cwd.ends_with("/") else cwd + "/"
		cand = _canonical(base + target)
	var node: Dictionary = _lookup(cand)
	if node != {} and node.get("type", "") == "dir":
		cwd = cand
		return result
	result["handled"] = true
	result["stdout"] = ""
	result["stderr"] = "bash: cd: " + target + ": No such file or directory\n"
	result["exit_code"] = 1
	return result

func _cmd_cat(args: Array) -> Dictionary:
	var result: Dictionary = {
		"handled": true,
		"stdout": "",
		"stderr": "",
		"exit_code": 0
	}
	if args.size() == 0:
		result["stdout"] = ""
		return result
	var parts: Array = []
	for path in args:
		var canon: String = _resolve_path(path)
		if canon == "":
			result["handled"] = true
			result["stdout"] = ""
			result["stderr"] = "cat: " + path + ": No such file\n"
			result["exit_code"] = 1
			return result
		var node: Dictionary = _lookup(canon)
		if node == {} or node.get("type", "") != "file":
			result["handled"] = true
			result["stdout"] = ""
			result["stderr"] = "cat: " + path + ": No such file\n"
			result["exit_code"] = 1
			return result
		parts.append(node.get("content", ""))
	var out: String = ""
	for i in range(parts.size()):
		if i > 0:
			out += "\n"
		out += parts[i]
	result["stdout"] = out + "\n"
	return result

func _resolve_path(path: String) -> String:
	var cand: String = ""
	if path.begins_with("/"):
		cand = _canonical(path)
	else:
		var base: String = cwd if cwd.ends_with("/") else cwd + "/"
		cand = _canonical(base + path)
	if _lookup(cand) != {}:
		return cand
	return ""

func _canonical(path: String) -> String:
	var p: String = path
	while p.find("//") != -1:
		p = p.replace("//", "/")
	if not p.ends_with("/") and p != "/":
		p = p + "/"
	return p

func _lookup(path: String) -> Dictionary:
	var normalized: String = path
	if not normalized.ends_with("/") and normalized != "/":
		normalized = normalized + "/"
	if virtual_fs.has(normalized):
		return virtual_fs.get(normalized, {})
	var rel: String = normalized
	if rel.begins_with(HOME_PATH):
		rel = rel.substr(HOME_PATH.length())
	elif rel.begins_with(HOME_PATH.substr(0, HOME_PATH.length() - 1)):
		rel = rel.substr(HOME_PATH.length() - 1)
	else:
		return {}
	if rel == "" or rel == "/":
		return virtual_fs.get(HOME_PATH, {})
	var parts: Array = rel.split("/")
	var current: Dictionary = virtual_fs.get(HOME_PATH, {})
	if current == {}:
		return {}
	for part in parts:
		if part == "":
			continue
		var children: Dictionary = current.get("children", {})
		var key: String = part
		if not children.has(key) and children.has(part + "/"):
			key = part + "/"
		if not children.has(key):
			return {}
		current = children.get(key, {})
	return current
