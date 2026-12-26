class_name CommandCatalogTest
extends Node

var passed: int = 0
var failed: int = 0

func _ready() -> void:
	_run_all()
	_print_summary()

func _run_all() -> void:
	var handler: TerminalPseudoCommand = TerminalPseudoCommand.new()
	var tokens: Array = _extract_commands()
	var silent_ok: Array = ["cd", "chmod", "chown", "chgrp", "umask", "kill", "killall", "pkill", "nice", "nohup", "mount", "umount", "mkfs", "fsck", "findmnt", "rmdir", "mkdir", "touch", "cp", "mv", "ln", "setfacl", "chattr", "truncate", "shred", "sudo", "su", "passwd", "exit", "wait", "bg", "fg", "jobs", "shutdown", "reboot", "poweroff", "halt", "clear", "history", "cat", "printf"]
	var cf: FileAccess = FileAccess.open("res://data/terminal/command_catalog.json", FileAccess.READ)
	if cf != null:
		var cat: Dictionary = JSON.parse_string(cf.get_as_text())
		cf.close()
		for k in cat:
			if str(cat[k]) == "" and not k in silent_ok:
				silent_ok.append(k)
	_check("CC-01: command document parsed", tokens.size() >= 800)
	var fail_count: int = 0
	var sample: String = ""
	for token in tokens:
		var r: Dictionary = handler.handle(token)
		var handled: bool = r.get("handled", false)
		var text: String = str(r.get("stdout", "")) + str(r.get("stderr", ""))
		var is_silent: bool = token in silent_ok
		var realistic: bool = (text != "" or is_silent) and not ("not implemented" in text.to_lower() or "заглушка" in text.to_lower() or "stub" in text.to_lower())
		if not (handled and realistic):
			fail_count += 1
			if sample == "":
				sample = "%s -> handled=%s text=%s" % [token, str(handled), text]
	_check("CC-02: all %d commands produce realistic output (%s)" % [tokens.size(), sample], fail_count == 0)

	var git_flow: Array = [
		"git init",
		"git status",
		"git add README.md",
		"git commit -m \"first commit\"",
		"git log --oneline -5",
		"git branch feature",
		"git switch feature",
		"git push",
		"git pull",
		"git diff",
	]
	for cmd in git_flow:
		var r: Dictionary = handler.handle(cmd)
		var is_silent: bool = cmd.begins_with("git add")
		_check("CC-GIT: %s" % [cmd], r.get("handled", false) and r.get("stderr", "") == "" and (str(r.get("stdout", "")) != "" or is_silent))

	var docker_flow: Array = [
		"docker --version",
		"docker images",
		"docker ps",
		"docker build -t demo-app:2.0 .",
		"docker run -d -p 8080:8080 demo-app:2.0",
		"docker ps",
		"docker logs demo-app",
		"docker network ls",
		"docker volume ls",
		"docker compose up -d",
		"docker system df",
	]
	for cmd in docker_flow:
		var r: Dictionary = handler.handle(cmd)
		_check("CC-DOCKER: %s" % [cmd], r.get("handled", false) and r.get("stderr", "") == "" and str(r.get("stdout", "")) != "")
	_check("CC-DOCKER: container listed after run", "demo-" in handler.handle("docker ps").get("stdout", ""))

func _extract_commands() -> Array:
	var result: Array = []
	var f: FileAccess = FileAccess.open("res://команды в игре.md", FileAccess.READ)
	if f == null:
		return result
	for line in f.get_as_text().split("\n"):
		if not line.begins_with("|"):
			continue
		var cells: Array = line.strip_edges().trim_prefix("|").trim_suffix("|").split("|")
		if cells.is_empty():
			continue
		var first: String = str(cells[0]).replace("★", "").strip_edges().trim_prefix("`").trim_suffix("`")
		var token: String = first.split(" ")[0]
		if token != "" and not token.begins_with("---") and not token.to_lower().begins_with("команда") and not token.begins_with("<"):
			if not token in result:
				result.append(token)
	f.close()
	return result

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("CommandCatalogTest: %d passed, %d failed" % [passed, failed])
