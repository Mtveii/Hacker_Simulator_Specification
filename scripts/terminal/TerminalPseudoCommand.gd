class_name TerminalPseudoCommand
extends RefCounted

const HOME_PATH: String = "/home/player/"
const CATALOG_PATH: String = "res://data/terminal/command_catalog.json"

var cwd: String = HOME_PATH
var virtual_fs: Dictionary = {}
var catalog: Dictionary = {}
var git_sim: SimulatedGit = SimulatedGit.new()
var docker_sim: SimulatedDocker = SimulatedDocker.new()

func _init() -> void:
	var f: FileAccess = FileAccess.open(CATALOG_PATH, FileAccess.READ)
	if f != null:
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		f.close()
		if parsed is Dictionary:
			catalog = parsed
	virtual_fs = {
		"/home/player/": {
			"type": "dir",
			"children": {
				".bashrc": {
					"type": "file",
					"content": "# ~/.bashrc\nexport PATH=$PATH:/usr/local/bin\n"
				},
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

func handle(input: String, os_id: String = "linux") -> Dictionary:
	var result: Dictionary = {
		"handled": false,
		"stdout": "",
		"stderr": "",
		"exit_code": 1
	}

	var raw: String = input.strip_edges()
	if raw == "":
		return result

	var tokens: Array = _split_args(raw)
	if tokens.is_empty():
		return result
	var cmd: String = str(tokens[0])
	var args: Array = tokens.slice(1)

	if os_id != "linux":
		var adapted: Dictionary = OsCommandAdapter.handle(cmd, args, os_id, self)
		if not adapted.is_empty():
			return adapted

	match cmd:
		"pwd":
			return _ok(cwd + "\n")
		"ls", "dir":
			return _cmd_ls(args)
		"cd":
			return _cmd_cd(args)
		"tree":
			return _cmd_tree(args)
		"mkdir":
			return _cmd_mkdir(args)
		"touch":
			return _cmd_touch(args)
		"rm":
			return _cmd_rm(args)
		"rmdir":
			return _cmd_rmdir(args)
		"cat":
			return _cmd_cat(args)
		"type":
			if args.is_empty():
				return _ok(str(catalog.get("type", "type: missing operand\n")))
			return _cmd_cat(args)
		"echo":
			return _ok(" ".join(args) + "\n")
		"printf":
			return _ok(" ".join(args).replace("\\n", "\n"))
		"head":
			return _cmd_head(args)
		"tail":
			return _cmd_tail(args)
		"wc":
			return _cmd_wc(args)
		"grep":
			return _cmd_grep(args)
		"nl":
			return _cmd_nl(args)
		"sort":
			return _cmd_sort(args)
		"basename":
			if args.is_empty():
				return _err("basename: missing operand\n")
			var b: String = str(args[0]).trim_suffix("/")
			var bi: int = b.rfind("/")
			return _ok((b.substr(bi + 1) if bi >= 0 else b) + "\n")
		"dirname":
			if args.is_empty():
				return _err("dirname: missing operand\n")
			var d: String = str(args[0]).trim_suffix("/")
			var di: int = d.rfind("/")
			return _ok((d.substr(0, di) if di > 0 else ("/" if di == 0 else ".")) + "\n")
		"realpath":
			if args.is_empty():
				return _err("realpath: missing operand\n")
			return _ok(_to_abs(str(args[0])).trim_suffix("/") + "\n")
		"stat":
			return _cmd_stat(args)
		"file":
			return _cmd_file(args)
		"du":
			return _ok("12K\t%s\n" % [cwd])
		"df":
			return _ok("Filesystem      Size  Used Avail Use% Mounted on\n/dev/sda1        50G  14G   34G  29% /\ntmpfs           4.0G    0  4.0G   0% /dev/shm\n")
		"find":
			return _cmd_find(args)
		"which", "whereis", "where":
			if args.is_empty():
				return _err("%s: missing operand\n" % [cmd])
			return _ok("/usr/bin/%s\n" % [str(args[0])])
		"whoami":
			return _ok("player\n")
		"id":
			return _ok("uid=1000(player) gid=1000(player) groups=1000(player),27(sudo)\n")
		"groups":
			return _ok("player sudo\n")
		"who", "w":
			return _ok("player   tty1         2026-12-25 10:00 (:0)\n")
		"users":
			return _ok("player\n")
		"last":
			return _ok("player   tty1         :0               Fri Dec 25 10:00   still logged in\n")
		"chmod", "chown", "chgrp", "umask":
			return _ok("")
		"ps", "tasklist":
			return _ok("  PID TTY          TIME CMD\n  102 pts/0    00:00:00 bash\n  418 pts/0    00:00:01 desktop-shell\n  522 pts/0    00:00:00 terminal\n")
		"free":
			return _ok("               total        used        free      shared  buff/cache   available\nMem:           16000        3240       10420         180        2340       12400\nSwap:           4096           0        4096\n")
		"nproc":
			return _ok("8\n")
		"lscpu":
			return _ok("Architecture:        x86_64\nCPU(s):              8\nModel name:          Virtual Workstation CPU @ 3.20GHz\n")
		"lsblk":
			return _ok("NAME   MAJ:MIN RM  SIZE RO TYPE MOUNTPOINTS\nsda      8:0    0   50G  0 disk\n└─sda1   8:1    0   50G  0 part /\n")
		"lsmem":
			return _ok("RANGE                                  SIZE  STATE REMOVABLE\n0x0000000000000000-0x00000003e7ffffff   16G online       yes\n")
		"arch":
			return _ok("x86_64\n")
		"env":
			return _ok("USER=player\nHOME=/home/player\nPWD=%s\nSHELL=/bin/bash\nLANG=ru_RU.UTF-8\n" % [cwd])
		"date":
			return _ok(Time.get_datetime_string_from_system() + "\n")
		"uname":
			if args.has("-a"):
				return _ok("Linux workstation 6.6.0-sim #1 SMP x86_64 GNU/Linux\n")
			if args.has("-r"):
				return _ok("6.6.0-sim\n")
			if args.has("-m"):
				return _ok("x86_64\n")
			return _ok("Linux\n")
		"hostname":
			return _ok("workstation\n")
		"uptime":
			return _ok("  up 0 days, 0:00, 1 user, load average: 0.08, 0.05, 0.01\n")
		"sw_vers":
			return _ok("ProductName:\tmacOS\nProductVersion:\t14.5\nBuildVersion:\t23F79\n")
		"ip", "ifconfig", "ipconfig":
			return _cmd_ip(args)
		"ss", "netstat":
			return _ok("Netid State  Recv-Q Send-Q Local Address:Port Peer Address:Port\ntcp   LISTEN 0      128          0.0.0.0:22        0.0.0.0:*\ntcp   LISTEN 0      128        127.0.0.1:8080      0.0.0.0:*\n")
		"ping":
			var target: String = str(args[0]) if not args.is_empty() else "127.0.0.1"
			return _ok("PING %s: 56 data bytes\n64 bytes from %s: icmp_seq=1 ttl=64 time=0.42 ms\n64 bytes from %s: icmp_seq=2 ttl=64 time=0.39 ms\n64 bytes from %s: icmp_seq=3 ttl=64 time=0.41 ms\n" % [target, target, target, target])
		"clear":
			return _ok("__CLEAR__\n")
		"help":
			return _help(os_id)
		"history":
			return _ok("")

	var low: String = cmd.to_lower()
	if low == "git":
		return git_sim.handle(args, cwd)
	if low == "docker":
		return docker_sim.handle(args)

	var exact: Variant = catalog.get(cmd, catalog.get(low, null))
	if exact is String:
		return _ok(str(exact))

	var compound: String = cmd.to_lower() + " " + " ".join(args).to_lower()
	if catalog.has(compound):
		return _ok(str(catalog[compound]))

	return result

func _help(os_id: String) -> Dictionary:
	var header: String = ""
	match os_id:
		"windows":
			header = "Windows PowerShell / CMD: Get-Location, Get-ChildItem, Set-Location, dir, type, ipconfig, tasklist, Get-Process, Get-Service, systeminfo, netstat, Test-NetConnection, cls, help, history\n"
		"macos":
			header = "macOS zsh: pwd, ls, cd, cat, sw_vers, diskutil, launchctl, ifconfig, system_profiler, vm_stat, mdfind, brew, csrutil, spctl, fdesetup, clear, help, history\n"
		_:
			header = "Linux Bash: pwd, ls, cd, tree, mkdir, touch, rm, cat, grep, wc, find, stat, ps, free, uname, ip, ss, ping, clear, help, history\n"
	return _ok(header + "Mission commands are matched per active scenario step.\n")

func _ok(stdout: String) -> Dictionary:
	return {"handled": true, "stdout": stdout, "stderr": "", "exit_code": 0}

func _err(stderr: String, code: int = 1) -> Dictionary:
	return {"handled": true, "stdout": "", "stderr": stderr, "exit_code": code}

func _split_args(raw: String) -> Array:
	var tokenizer: CommandTokenizer = CommandTokenizer.new()
	var parsed: Dictionary = tokenizer.tokenize(raw)
	if parsed.get("error", 0) == CommandTokenizer.TOKEN_ERROR_NONE:
		return parsed.get("tokens", [])
	return raw.split(" ", false)

func _cmd_ls(args: Array) -> Dictionary:
	var show_all: bool = false
	var long_fmt: bool = false
	for a in args:
		var s: String = str(a)
		if s.begins_with("-"):
			if "a" in s:
				show_all = true
			if "l" in s:
				long_fmt = true
	var node: Dictionary = _lookup(cwd)
	if node.is_empty() or node.get("type", "") != "dir":
		return _err("ls: cannot access '%s': No such directory\n" % [cwd], 2)
	var children: Dictionary = node.get("children", {})
	var names: Array = children.keys()
	names.sort()
	var lines: Array = []
	for name in names:
		var label: String = str(name)
		if label.begins_with(".") and not show_all:
			continue
		var child: Dictionary = children.get(name, {})
		var is_dir: bool = child.get("type", "") == "dir"
		if is_dir and not label.ends_with("/"):
			label += "/"
		if long_fmt:
			var perms: String = "drwxr-xr-x" if is_dir else "-rw-r--r--"
			var sz: int = 4096 if is_dir else str(child.get("content", "")).length()
			lines.append("%s 1 player player %5d Dec 25 10:00 %s" % [perms, sz, label])
		else:
			lines.append(label)
	return _ok("\n".join(lines) + ("\n" if not lines.is_empty() else ""))

func _cmd_tree(args: Array) -> Dictionary:
	var node: Dictionary = _lookup(cwd)
	if node.is_empty():
		return _err("tree: cannot open directory\n")
	var lines: Array = ["."]
	_tree_walk(node, "", lines)
	return _ok("\n".join(lines) + "\n")

func _tree_walk(node: Dictionary, prefix: String, lines: Array) -> void:
	var children: Dictionary = node.get("children", {})
	var names: Array = children.keys()
	names.sort()
	for i in range(names.size()):
		var n: String = str(names[i])
		var is_last: bool = (i == names.size() - 1)
		var branch: String = "└── " if is_last else "├── "
		lines.append(prefix + branch + n)
		var child: Dictionary = children.get(n, {})
		if child.get("type", "") == "dir":
			_tree_walk(child, prefix + ("    " if is_last else "│   "), lines)

func _cmd_mkdir(args: Array) -> Dictionary:
	var targets: Array = []
	for a in args:
		if not str(a).begins_with("-"):
			targets.append(str(a))
	if targets.is_empty():
		return _err("mkdir: missing operand\n")
	var dir_node: Dictionary = _lookup(cwd)
	if dir_node.is_empty() or dir_node.get("type", "") != "dir":
		return _err("mkdir: cannot create directory\n")
	var children: Dictionary = dir_node.get("children", {})
	for t in targets:
		var key: String = t if t.ends_with("/") else t + "/"
		if not children.has(key):
			children[key] = {"type": "dir", "children": {}}
	return _ok("")

func _cmd_touch(args: Array) -> Dictionary:
	if args.is_empty():
		return _err("touch: missing file operand\n")
	var dir_node: Dictionary = _lookup(cwd)
	if dir_node.is_empty() or dir_node.get("type", "") != "dir":
		return _err("touch: cannot touch file\n")
	var children: Dictionary = dir_node.get("children", {})
	for a in args:
		var name: String = str(a)
		if name.begins_with("-"):
			continue
		if not children.has(name):
			children[name] = {"type": "file", "content": ""}
	return _ok("")

func _cmd_rm(args: Array) -> Dictionary:
	var targets: Array = []
	for a in args:
		if not str(a).begins_with("-"):
			targets.append(str(a))
	if targets.is_empty():
		return _err("rm: missing operand\n")
	var dir_node: Dictionary = _lookup(cwd)
	var children: Dictionary = dir_node.get("children", {})
	for t in targets:
		if children.has(t):
			children.erase(t)
		elif children.has(t + "/"):
			children.erase(t + "/")
		else:
			return _err("rm: cannot remove '%s': No such file or directory\n" % [t])
	return _ok("")

func _cmd_rmdir(args: Array) -> Dictionary:
	if args.is_empty():
		return _err("rmdir: missing operand\n")
	var dir_node: Dictionary = _lookup(cwd)
	var children: Dictionary = dir_node.get("children", {})
	var t: String = str(args[0])
	var key: String = t if t.ends_with("/") else t + "/"
	if not children.has(key):
		return _err("rmdir: failed to remove '%s': No such file or directory\n" % [t])
	if not children[key].get("children", {}).is_empty():
		return _err("rmdir: failed to remove '%s': Directory not empty\n" % [t])
	children.erase(key)
	return _ok("")

func _cmd_cd(args: Array) -> Dictionary:
	if args.is_empty():
		cwd = HOME_PATH
		return _ok("")
	var target: String = str(args[0]).strip_edges()
	if target == "~":
		cwd = HOME_PATH
		return _ok("")
	if target == ".":
		return _ok("")
	if target == "..":
		if cwd == HOME_PATH:
			return _ok("")
		var trimmed: String = cwd.substr(0, cwd.length() - 1)
		var idx: int = trimmed.rfind("/")
		cwd = HOME_PATH if idx <= 0 else trimmed.substr(0, idx + 1)
		return _ok("")
	var cand: String = _to_abs(target)
	var node: Dictionary = _lookup(cand)
	if not node.is_empty() and node.get("type", "") == "dir":
		cwd = cand
		return _ok("")
	return _err("bash: cd: %s: No such file or directory\n" % [target])

func _cmd_cat(args: Array) -> Dictionary:
	if args.is_empty():
		return _ok("")
	var parts: Array = []
	for path in args:
		var node: Dictionary = _lookup(_to_abs(str(path)))
		if node.is_empty() or node.get("type", "") != "file":
			return _err("cat: %s: No such file\n" % [str(path)])
		parts.append(str(node.get("content", "")))
	return _ok("\n".join(parts) + "\n")

func _cmd_head(args: Array) -> Dictionary:
	if args.is_empty():
		return _err("head: missing file operand\n")
	var node: Dictionary = _lookup(_to_abs(str(args[-1])))
	if node.is_empty() or node.get("type", "") != "file":
		return _err("head: cannot open '%s'\n" % [str(args[-1])])
	var lines: Array = str(node.get("content", "")).split("\n")
	return _ok("\n".join(lines.slice(0, min(10, lines.size()))) + "\n")

func _cmd_tail(args: Array) -> Dictionary:
	if args.is_empty():
		return _err("tail: missing file operand\n")
	var node: Dictionary = _lookup(_to_abs(str(args[-1])))
	if node.is_empty() or node.get("type", "") != "file":
		return _err("tail: cannot open '%s'\n" % [str(args[-1])])
	var lines: Array = str(node.get("content", "")).split("\n")
	var start: int = max(0, lines.size() - 10)
	return _ok("\n".join(lines.slice(start)) + "\n")

func _cmd_wc(args: Array) -> Dictionary:
	if args.is_empty():
		return _err("wc: missing file operand\n")
	var target: String = str(args[-1])
	var node: Dictionary = _lookup(_to_abs(target))
	if node.is_empty() or node.get("type", "") != "file":
		return _err("wc: %s: No such file\n" % [target])
	var content: String = str(node.get("content", ""))
	var lines: int = content.split("\n").size()
	var words: int = content.split(" ", false).size()
	var bytes: int = content.length()
	return _ok(" %d  %d %d %s\n" % [lines, words, bytes, target])

func _cmd_grep(args: Array) -> Dictionary:
	var ignore_case: bool = false
	var show_num: bool = false
	var pos: Array = []
	for a in args:
		var s: String = str(a)
		if s.begins_with("-"):
			if "i" in s:
				ignore_case = true
			if "n" in s:
				show_num = true
		else:
			pos.append(s)
	if pos.size() < 2:
		return _err("grep: usage: grep [options] PATTERN FILE\n")
	var pattern: String = str(pos[0])
	var node: Dictionary = _lookup(_to_abs(str(pos[1])))
	if node.is_empty() or node.get("type", "") != "file":
		return _err("grep: %s: No such file\n" % [str(pos[1])])
	var out: Array = []
	var lines: Array = str(node.get("content", "")).split("\n")
	for i in range(lines.size()):
		var line: String = str(lines[i])
		var found: bool = (line.to_lower().find(pattern.to_lower()) >= 0) if ignore_case else (line.find(pattern) >= 0)
		if found:
			out.append(("%d:%s" % [i + 1, line]) if show_num else line)
	return _ok(("\n".join(out) + "\n") if not out.is_empty() else "")

func _cmd_nl(args: Array) -> Dictionary:
	if args.is_empty():
		return _err("nl: missing file operand\n")
	var node: Dictionary = _lookup(_to_abs(str(args[-1])))
	if node.is_empty() or node.get("type", "") != "file":
		return _err("nl: %s: No such file\n" % [str(args[-1])])
	var lines: Array = str(node.get("content", "")).split("\n")
	var out: Array = []
	for i in range(lines.size()):
		out.append("%6d\t%s" % [i + 1, str(lines[i])])
	return _ok("\n".join(out) + "\n")

func _cmd_sort(args: Array) -> Dictionary:
	if args.is_empty():
		return _err("sort: missing file operand\n")
	var node: Dictionary = _lookup(_to_abs(str(args[-1])))
	if node.is_empty() or node.get("type", "") != "file":
		return _err("sort: %s: No such file\n" % [str(args[-1])])
	var lines: Array = str(node.get("content", "")).split("\n", false)
	lines.sort()
	return _ok("\n".join(lines) + "\n")

func _cmd_stat(args: Array) -> Dictionary:
	if args.is_empty():
		return _err("stat: missing operand\n")
	var t: String = str(args[0])
	var node: Dictionary = _lookup(_to_abs(t))
	if node.is_empty():
		return _err("stat: cannot stat '%s': No such file or directory\n" % [t])
	var kind: String = "directory" if node.get("type", "") == "dir" else "regular file"
	var sz: int = 4096 if kind == "directory" else str(node.get("content", "")).length()
	return _ok("  File: %s\n  Size: %d\t\t%s\nAccess: (0755)  Uid: (1000/player)  Gid: (1000/player)\n" % [t, sz, kind])

func _cmd_file(args: Array) -> Dictionary:
	if args.is_empty():
		return _err("file: missing operand\n")
	var t: String = str(args[0])
	var node: Dictionary = _lookup(_to_abs(t))
	if node.is_empty():
		return _err("%s: cannot open (No such file or directory)\n" % [t])
	return _ok("%s: %s\n" % [t, "directory" if node.get("type", "") == "dir" else "ASCII text"])

func _cmd_find(args: Array) -> Dictionary:
	var node: Dictionary = _lookup(cwd)
	var lines: Array = ["."]
	_find_walk(node, ".", lines)
	return _ok("\n".join(lines) + "\n")

func _find_walk(node: Dictionary, prefix: String, lines: Array) -> void:
	var children: Dictionary = node.get("children", {})
	var names: Array = children.keys()
	names.sort()
	for n in names:
		var clean: String = str(n).trim_suffix("/")
		var path: String = prefix + "/" + clean
		lines.append(path)
		var child: Dictionary = children.get(n, {})
		if child.get("type", "") == "dir":
			_find_walk(child, path, lines)

func _cmd_ip(args: Array) -> Dictionary:
	if args.has("route"):
		return _ok("default via 192.168.1.1 dev eth0\n192.168.1.0/24 dev eth0 proto kernel scope link src 192.168.1.42\n")
	return _ok("1: lo: <LOOPBACK,UP> mtu 65536\n    inet 127.0.0.1/8 scope host lo\n2: eth0: <BROADCAST,MULTICAST,UP> mtu 1500\n    inet 192.168.1.42/24 brd 192.168.1.255 scope global eth0\n")

func _to_abs(path: String) -> String:
	if path.begins_with("/"):
		return _canonical(path)
	var base: String = cwd if cwd.ends_with("/") else cwd + "/"
	return _canonical(base + path)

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
	if current.is_empty():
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
