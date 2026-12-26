class_name SimulatedDocker
extends RefCounted

var containers: Array = []
var images: Array = [
	{"repo": "demo-app", "tag": "1.0.0", "id": "a1b2c3d4e5f6", "size": "142MB"},
	{"repo": "ubuntu", "tag": "22.04", "id": "b2c3d4e5f6a7", "size": "77.8MB"},
	{"repo": "nginx", "tag": "alpine", "id": "c3d4e5f6a7b8", "size": "42.1MB"},
]

func handle(args: Array) -> Dictionary:
	if args.is_empty():
		return _ok("Usage:  docker [OPTIONS] COMMAND\n\nA self-sufficient runtime for containers\n\nManagement Commands:\n  build      Build an image from a Dockerfile\n  compose    Define and run multi-container applications with Docker\n  container  Manage containers\n  image      Manage images\n  network    Manage networks\n  volume     Manage volumes\n  system     Manage Docker\n\nRun 'docker COMMAND --help' for more information on a command.\n")
	var sub: String = str(args[0])
	var rest: Array = args.slice(1)
	match sub:
		"--version", "version":
			return _ok("Docker version 26.1.4, build 5650f9b\n")
		"ps", "container":
			return _ps(rest)
		"images", "image":
			return _images(rest)
		"build":
			var tag: String = "demo-app:latest"
			for i in range(rest.size()):
				if str(rest[i]) == "-t" and i + 1 < rest.size():
					tag = str(rest[i + 1])
			return _ok("[+] Building 3.4s (9/9) FINISHED\n => [internal] load build definition from Dockerfile\n => [1/2] FROM ubuntu:22.04\n => [2/2] COPY . /app\n => exporting to image\n => => naming to docker.io/library/%s\n" % [tag])
		"run":
			var img: String = "demo-app:latest"
			for a in rest:
				var s: String = str(a)
				if not s.begins_with("-") and s not in ["--name", "-p", "-d", "-e", "--rm"]:
					img = s
			var cid: String = _container_id()
			containers.append({"id": cid, "image": img, "status": "Up 2 seconds", "ports": "0.0.0.0:8080->8080/tcp", "name": "demo-%s" % [cid.substr(0, 4)]})
			return _ok("%s\n" % [cid])
		"exec":
			return _ok("")
		"logs":
			return _ok("2026-12-25 10:00:02 INFO  demo-app listening on 0.0.0.0:8080\n2026-12-25 10:00:03 INFO  health check ok\n")
		"inspect":
			return _ok("[\n    {\n        \"Id\": \"%s\",\n        \"Name\": \"/demo-app\",\n        \"State\": {\"Status\": \"running\"}\n    }\n]\n" % [_container_id()])
		"stats":
			return _ok("CONTAINER ID   NAME      CPU %     MEM USAGE / LIMIT     MEM %   NET I/O\n%s   demo-app  0.42%     18.4MiB / 16GiB      0.11%   1.2kB / 840B\n" % [_container_id().substr(0, 12)])
		"stop", "rm", "kill", "start", "restart":
			var target: String = str(rest.back()) if not rest.is_empty() else "demo-app"
			return _ok("%s\n" % [target])
		"network":
			return _ok("NETWORK ID     NAME      DRIVER    SCOPE\n7f3a2b1c9d0e   bridge    bridge    local\na1b2c3d4e5f6   host      host      local\n")
		"volume":
			return _ok("DRIVER    VOLUME NAME\nlocal     demo-data\nlocal     pgdata\n")
		"compose":
			return _compose(rest)
		"system":
			return _ok("TYPE            TOTAL     ACTIVE    SIZE      RECLAIMABLE\nImages          3         2         261.9MB   77.8MB (29%)\nContainers      1         1         12B       0B\nBuild cache     0         0         0B        0B\n" if "df" in rest else "Total reclaimed space: 0B\n")
		"login", "logout", "pull", "push":
			return _ok("Login Succeeded\n" if sub == "login" else ("%s: digest: sha256:a1b2c3d size: 528\n" % [str(rest[0]) if not rest.is_empty() else "demo-app"]))
		_:
			return _err("docker: '%s' is not a docker command.\nSee 'docker --help'\n" % [sub])

func _ps(rest: Array) -> Dictionary:
	if containers.is_empty():
		return _ok("CONTAINER ID   IMAGE     COMMAND   CREATED   STATUS    PORTS     NAMES\n")
	var out: String = "CONTAINER ID   IMAGE          STATUS              PORTS                    NAMES\n"
	for c in containers:
		out += "%s   %-14s %-19s %-24s %s\n" % [str(c["id"]).substr(0, 12), str(c["image"]), str(c["status"]), str(c["ports"]), str(c["name"])]
	return _ok(out)

func _images(rest: Array) -> Dictionary:
	var out: String = "REPOSITORY   TAG       IMAGE ID       CREATED        SIZE\n"
	for im in images:
		out += "%-12s %-8s %-14s 2 hours ago     %s\n" % [str(im["repo"]), str(im["tag"]), str(im["id"]).substr(0, 12), str(im["size"])]
	return _ok(out)

func _compose(rest: Array) -> Dictionary:
	var sub: String = str(rest[0]) if not rest.is_empty() else "up"
	match sub:
		"up":
			return _ok("[+] Running 2/2\n ✔ Container demo-db       Started\n ✔ Container demo-app      Started\n")
		"down":
			return _ok("[+] Running 2/2\n ✔ Container demo-app      Removed\n ✔ Container demo-db       Removed\n")
		"ps":
			return _ok("NAME         IMAGE          STATUS\ndemo-app     demo-app:1.0  Up 2 minutes\ndemo-db      postgres:15    Up 2 minutes\n")
		"logs":
			return _ok("demo-app  | listening on 0.0.0.0:8080\ndemo-db   | database system is ready to accept connections\n")
		_:
			return _ok("[+] Running 2/2\n")

func _container_id() -> String:
	return "%012x" % [randi() % 0xFFFFFFFFFFFF]

func _ok(stdout: String) -> Dictionary:
	return {"handled": true, "stdout": stdout, "stderr": "", "exit_code": 0}

func _err(stderr: String) -> Dictionary:
	return {"handled": true, "stdout": "", "stderr": stderr, "exit_code": 1}
