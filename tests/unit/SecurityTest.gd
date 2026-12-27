class_name SecurityTest
extends Node

var passed: int = 0
var failed: int = 0

func _ready() -> void:
	_run_all()
	_print_summary()

func _run_all() -> void:
	# SEC-01: Нет OS.execute в скриптах
	var r1 := _grep_scripts("OS.execute")
	_check("SEC-01: no OS.execute", r1.size() == 0)

	# SEC-02: Нет OS.execute_with_pipe
	var r2 := _grep_scripts("OS.execute_with_pipe")
	_check("SEC-02: no OS.execute_with_pipe", r2.size() == 0)

	# SEC-03: Нет Process/Shell/Popen
	var r3 := _grep_scripts("Process.new")
	_check("SEC-03: no Process/Shell/Popen", r3.size() == 0)

	var r4 := _grep_scripts("eval(")
	_check("SEC-04: no eval/exec", r4.size() == 0)

	var r5 := _grep_scripts("Expression.new")
	_check("SEC-05: no dynamic expression evaluation", r5.size() == 0)

	# SEC-06: Нет внешних HTTP-запросов
	var r6 := _grep_scripts("HTTPRequest")
	_check("SEC-06: no HTTP requests", r6.size() == 0)

	# SEC-07: Tokenizer отклоняет ;
	var tok := CommandTokenizer.new()
	var res7 := tok.tokenize("git status; whoami")
	_check("SEC-07: semicolon rejected", res7.get("error", 0) != 0)

	# SEC-08: Tokenizer отклоняет |
	var res8 := tok.tokenize("git status | whoami")
	_check("SEC-08: pipe rejected", res8.get("error", 0) != 0)

	# SEC-09: Tokenizer отклоняет > и >>
	var res9 := tok.tokenize("echo test > file.txt")
	_check("SEC-09: redirect rejected", res9.get("error", 0) != 0)

	# SEC-10: Tokenizer отклоняет $()
	var res10 := tok.tokenize("echo $(whoami)")
	_check("SEC-10: command substitution rejected", res10.get("error", 0) != 0)

func _grep_scripts(pattern: String, exclude: Array = []) -> Array:
	var result: Array = []
	var stack: Array[String] = ["res://scripts/"]
	while not stack.is_empty():
		var dir_path: String = stack.pop_back()
		var dir: DirAccess = DirAccess.open(dir_path)
		if dir == null:
			continue
		for sub_dir in dir.get_directories():
			if sub_dir != "." and sub_dir != "..":
				stack.append(dir_path.path_join(sub_dir))
		for file_name in dir.get_files():
			if file_name.ends_with(".gd"):
				var skip: bool = false
				for ex in exclude:
					if file_name.find(ex) != -1:
						skip = true
						break
				if skip:
					continue
				var full_path: String = dir_path.path_join(file_name)
				var f: FileAccess = FileAccess.open(full_path, FileAccess.READ)
				if f == null:
					continue
				var text: String = f.get_as_text()
				f.close()
				if text.find(pattern) != -1:
					result.append(full_path)
	return result

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("SecurityTest: %d passed, %d failed" % [passed, failed])
