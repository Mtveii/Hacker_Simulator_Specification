class_name CommandCoverageTest
extends Node

var passed: int = 0
var failed: int = 0

func _ready() -> void:
	_run_all()
	_print_summary()

func _run_all() -> void:
	var h: TerminalPseudoCommand = TerminalPseudoCommand.new()
	var cases: Array = [
		["pwd", "/home/player/"],
		["ls", "projects/"],
		["ls -la", ".bashrc"],
		["cd projects", ""],
		["tree", "demo-app"],
		["mkdir newdir", ""],
		["touch note.txt", ""],
		["ls", "note.txt"],
		["cat note.txt", ""],
		["echo hello world", "hello world"],
		["printf a\\nb", "a\nb"],
		["head /home/player/projects/demo-app/README.md", "demo-app"],
		["tail /home/player/projects/demo-app/README.md", "Northstar"],
		["wc /home/player/projects/demo-app/README.md", "README.md"],
		["grep -n Northstar /home/player/projects/demo-app/README.md", "Northstar"],
		["nl /home/player/projects/demo-app/README.md", "1\t"],
		["sort /home/player/projects/demo-app/README.md", "demo-app"],
		["rm note.txt", ""],
		["rmdir newdir", ""],
		["basename /home/player/projects/demo-app/README.md", "README.md"],
		["dirname /home/player/projects/demo-app/README.md", "/home/player/projects/demo-app"],
		["realpath projects", "/home/player/projects"],
		["stat /home/player/projects/demo-app/README.md", "regular file"],
		["file /home/player/projects/demo-app/README.md", "ASCII text"],
		["du", "12K"],
		["df", "/dev/sda1"],
		["find", "README.md"],
		["which git", "/usr/bin/git"],
		["whoami", "player"],
		["id", "uid=1000(player)"],
		["groups", "sudo"],
		["who", "tty1"],
		["users", "player"],
		["last", "still logged in"],
		["ps", "bash"],
		["free", "Mem:"],
		["nproc", "8"],
		["lscpu", "x86_64"],
		["lsblk", "sda      8:0"],
		["lsmem", "16G"],
		["arch", "x86_64"],
		["env", "HOME=/home/player"],
		["date", ""],
		["uname -a", "GNU/Linux"],
		["hostname", "workstation"],
		["uptime", "load average"],
		["ip addr", "eth0"],
		["ss", "LISTEN"],
		["ping staging.lab", "icmp_seq"],
		["help", "pwd"],
	]
	for c in cases:
		var input: String = str(c[0])
		var expected: String = str(c[1])
		var r: Dictionary = h.handle(input)
		var out: String = r.get("stdout", "")
		var err: String = r.get("stderr", "")
		var ok: bool = r.get("handled", false) and err == "" and (expected == "" or expected in out)
		_check("COV: %s" % [input], ok)

	var err_cases: Array = [
		["cd missing_dir", "No such file or directory"],
		["cat missing.txt", "No such file"],
		["rm missing.txt", "No such file or directory"],
		["rmdir demo-app", "Directory not empty"],
		["grep Northstar", "usage"],
	]
	for c in err_cases:
		var r: Dictionary = h.handle(str(c[0]))
		_check("COV-ERR: %s" % [str(c[0])], r.get("handled", false) and str(c[1]) in r.get("stderr", ""))

	var forbidden: Array = ["not implemented", "заглушка", "TODO", "stub"]
	for c in cases:
		var r: Dictionary = h.handle(str(c[0]))
		var text: String = str(r.get("stdout", "")) + str(r.get("stderr", ""))
		for f in forbidden:
			if f.to_lower() in text.to_lower():
				_check("COV-REAL: %s has no %s" % [str(c[0]), f], false)

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("CommandCoverageTest: %d passed, %d failed" % [passed, failed])
