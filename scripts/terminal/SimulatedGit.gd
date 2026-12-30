class_name SimulatedGit
extends RefCounted

var initialized: bool = false
var repo_name: String = "demo-app"
var branch: String = "main"
var head_commit: String = "a1b2c3d"
var staged: Array[String] = []
var modified: Array[String] = []
var untracked: Array[String] = []
var commits: Array = [
	{"hash": "a1b2c3d", "msg": "Fix critical security patch"},
	{"hash": "7f8e9d2", "msg": "Add new feature (broken)"},
	{"hash": "d4e5f6a", "msg": "Refactor login module"},
	{"hash": "c3b2a19", "msg": "Initial commit"},
]
var remotes: Dictionary = {"origin": "https://git.local/northstar/demo-app.git"}

func handle(args: Array, cwd: String) -> Dictionary:
	if args.is_empty():
		return _usage()
	var sub: String = str(args[0])
	var rest: Array = args.slice(1)
	match sub:
		"init":
			initialized = true
			staged.clear(); modified.clear(); untracked.clear()
			return _ok("Initialized empty Git repository in %s/.git/\n" % [cwd.trim_suffix("/")])
		"clone":
			var url: String = str(rest[0]) if not rest.is_empty() else ""
			if url == "":
				return _err("fatal: You must specify a repository to clone.\n")
			initialized = true
			var parts: PackedStringArray = url.trim_suffix("/").split("/")
			var name: String = parts[parts.size() - 1].trim_suffix(".git")
			if name == "":
				name = "repo"
			repo_name = name
			branch = "main"
			return _ok("Cloning into '%s'...\nremote: Enumerating objects: 18, done.\nReceiving objects: 100%% (18/18), done.\n" % [name])
		"status":
			return _status()
		"add":
			if rest.is_empty():
				return _err("Nothing specified, nothing added.\n")
			for f in rest:
				var name: String = str(f)
				if name == ".":
					staged.append_array(untracked)
					staged.append_array(modified)
					untracked.clear(); modified.clear()
				elif not (name in staged):
					staged.append(name)
			return _ok("")
		"commit":
			var msg: String = "update"
			for i in range(rest.size()):
				if str(rest[i]) in ["-m", "-am"]:
					if i + 1 < rest.size():
						msg = str(rest[i + 1])
			var h: String = _new_hash()
			commits.push_front({"hash": h, "msg": msg})
			head_commit = h
			var count: int = staged.size()
			staged.clear(); modified.clear()
			return _ok("[%s %s] %s\n %d file(s) changed\n" % [branch, h.substr(0, 7), msg, max(1, count)])
		"push":
			return _ok("Enumerating objects: 5, done.\nTo %s\n   %s..%s  %s -> %s\n" % [remotes.get("origin", "origin"), head_commit, head_commit, branch, branch])
		"pull":
			return _ok("remote: Enumerating objects: 5, done.\nUpdating %s..f9e8d7c\nFast-forward\n src/index.js | 2 +-\n 1 file changed, 1 insertion(+), 1 deletion(-)\n" % [head_commit])
		"fetch":
			return _ok("From %s\n   %s..f9e8d7c  main -> origin/main\n" % [remotes.get("origin", "origin"), head_commit])
		"log":
			return _log(rest)
		"diff":
			return _ok("diff --git a/README.md b/README.md\n--- a/README.md\n+++ b/README.md\n@@ -1,3 +1,3 @@\n-# demo-app\n+# demo-app (updated)\n")
		"show":
			var target: String = str(rest[0]) if not rest.is_empty() else head_commit
			return _ok("commit %s\nAuthor: player <player@workstation.local>\nDate:   Fri Dec 25 10:00:00 2026 +0000\n\n    %s\n" % [target, _msg_for(target)])
		"branch":
			if rest.is_empty():
				var out: String = ""
				for b in ["main", branch]:
					out += ("* " if b == branch else "  ") + b + "\n"
				return _ok(out)
			branch = str(rest[0])
			return _ok("Switched to a new branch '%s'\n" % [branch])
		"switch", "checkout":
			if rest.is_empty():
				return _err("fatal: missing branch or commit\n")
			var t: String = str(rest[0])
			if t == "-c" and rest.size() > 1:
				branch = str(rest[1])
				return _ok("Switched to a new branch '%s'\n" % [branch])
			branch = t
			return _ok("Switched to branch '%s'\n" % [branch])
		"reset":
			var target: String = str(rest.back()) if not rest.is_empty() else head_commit
			if "--hard" in rest:
				head_commit = target
				staged.clear(); modified.clear()
			return _ok("HEAD is now at %s %s\n" % [target, _msg_for(target)])
		"revert":
			return _ok("[%s %s] Revert \"%s\"\n 1 file changed\n" % [branch, _new_hash(), _msg_for(head_commit)])
		"reflog":
			return _ok("%s HEAD@{0}: commit: %s\n%s HEAD@{1}: clone: from %s\n" % [head_commit.substr(0, 7), _msg_for(head_commit), commits.back()["hash"].substr(0, 7), remotes.get("origin", "origin")])
		"merge":
			var b: String = str(rest[0]) if not rest.is_empty() else "main"
			return _ok("Merge made by the 'ort' strategy.\nAlready up to date with '%s'.\n" % [b])
		"rebase":
			return _ok("Successfully rebased and updated refs/heads/%s.\n" % [branch])
		"cherry-pick":
			return _ok("[%s %s] %s\n 1 file changed\n" % [branch, _new_hash(), _msg_for(head_commit)])
		"stash":
			return _ok("No local changes to save\n" if rest.is_empty() else "Saved working directory and index state WIP on %s: %s\n" % [branch, head_commit])
		"blame":
			return _ok("^%s (player 2026-12-25 10:00:00 +0000 1) # demo-app\n" % [head_commit])
		"bisect":
			return _ok("Bisecting: 1 revision left to test after this\n")
		"worktree":
			return _ok("/home/player/%s-extra  %s\n" % [repo_name, head_commit])
		"remote":
			if rest.is_empty():
				var r: String = ""
				for k in remotes:
					r += "%s\t%s (fetch)\n%s\t%s (push)\n" % [k, remotes[k], k, remotes[k]]
				return _ok(r)
			return _ok("")
		_:
			return _err("git: '%s' is not a git command. See 'git --help'.\n" % [sub])

func _usage() -> Dictionary:
	return _err("usage: git [-v | --version] [-h | --help] [-C <path>] [-c <name>=<value>]\n           [--exec-path[=<path>]] [--html-path] [--man-path] [--info-path]\n           <command> [<args>]\n")

func _status() -> Dictionary:
	var out: String = "On branch %s\n" % [branch]
	if staged.is_empty() and modified.is_empty() and untracked.is_empty():
		out += "Your branch is up to date with 'origin/%s'.\n\nnothing to commit, working tree clean\n" % [branch]
	else:
		if not staged.is_empty():
			out += "Changes to be committed:\n"
			for f in staged:
				out += "\tnew file:   %s\n" % [f]
		if not modified.is_empty():
			out += "Changes not staged for commit:\n"
			for f in modified:
				out += "\tmodified:   %s\n" % [f]
		if not untracked.is_empty():
			out += "Untracked files:\n"
			for f in untracked:
				out += "\t%s\n" % [f]
	return _ok(out)

func _log(args: Array) -> Dictionary:
	var limit: int = 5
	if "--oneline" in args or "--pretty=oneline" in args:
		var out: String = ""
		for i in range(mini(limit, commits.size())):
			var c: Dictionary = commits[i]
			out += "%s %s\n" % [c["hash"], c["msg"]]
		return _ok(out)
	var out: String = ""
	for i in range(mini(limit, commits.size())):
		var c: Dictionary = commits[i]
		out += "commit %s\nAuthor: player <player@workstation.local>\nDate:   Fri Dec 25 10:00:00 2026 +0000\n\n    %s\n\n" % [c["hash"], c["msg"]]
	return _ok(out)

func _msg_for(hash: String) -> String:
	for c in commits:
		if str(c["hash"]).begins_with(hash) or hash.begins_with(str(c["hash"])):
			return str(c["msg"])
	return "update"

func _new_hash() -> String:
	return "%07x" % [randi() % 0xFFFFFFF]

func _ok(stdout: String) -> Dictionary:
	return {"handled": true, "stdout": stdout, "stderr": "", "exit_code": 0}

func _err(stderr: String) -> Dictionary:
	return {"handled": true, "stdout": "", "stderr": stderr, "exit_code": 1}
