class_name AssetReferenceTest
extends Node

var passed: int = 0
var failed: int = 0

func _ready() -> void:
	_run_all()
	_print_summary()

func _run_all() -> void:
	var paths: Array[String] = _collect_ext_resources("res://scenes/")
	paths.append_array(_collect_ext_resources("res://themes/"))
	_check("AREF-01: ext resources found", paths.size() >= 20)
	for path in paths:
		var ok: bool = FileAccess.file_exists(path)
		if ok and (path.begins_with("res://assets/")):
			ok = FileAccess.file_exists(path + ".import")
		_check("AREF: %s" % [path], ok)

func _collect_ext_resources(root: String) -> Array[String]:
	var result: Array[String] = []
	var regex: RegEx = RegEx.new()
	regex.compile("path=\"(res://[^\"]+)\"")
	var stack: Array[String] = [root]
	while not stack.is_empty():
		var dir_path: String = stack.pop_back()
		var dir: DirAccess = DirAccess.open(dir_path)
		if dir == null:
			continue
		for sub in dir.get_directories():
			if sub != "." and sub != "..":
				stack.append(dir_path.path_join(sub))
		for file_name in dir.get_files():
			if not (file_name.ends_with(".tscn") or file_name.ends_with(".tres")):
				continue
			var f: FileAccess = FileAccess.open(dir_path.path_join(file_name), FileAccess.READ)
			if f == null:
				continue
			for line in f.get_as_text().split("\n"):
				if line.begins_with("[ext_resource"):
					var m: RegExMatch = regex.search(line)
					if m != null:
						var p: String = m.get_string(1)
						if not p in result:
							result.append(p)
			f.close()
	result.sort()
	return result

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("AssetReferenceTest: %d passed, %d failed" % [passed, failed])
