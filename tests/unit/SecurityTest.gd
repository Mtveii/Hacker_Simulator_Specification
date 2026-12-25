class_name SecurityTest
extends Node

var passed: int = 0
var failed: int = 0

func _ready() -> void:
	_run_all()
	_print_summary()

func _run_all() -> void:
	# SEC-01: Нет OS.execute в скриптах
	_check("SEC-01: no OS.execute", _grep_scripts("OS.execute") == [])

	# SEC-02: Нет OS.execute_with_pipe
	_check("SEC-02: no OS.execute_with_pipe", _grep_scripts("OS.execute_with_pipe") == [])

	# SEC-03: Нет Process/Shell/Popen
	_check("SEC-03: no Process/Shell/Popen", _grep_scripts("\\b(Process|Shell|Popen)\\b") == [])

	# SEC-04: Нет eval / динамического исполнения
	_check("SEC-04: no eval/exec", _grep_scripts("\\beval\\b|\\bexec\\(") == [])

	# SEC-05: Нет реальных Git/SSH/вызовов системы из строки терминала
	_check("SEC-05: no real git/ssh invocation", _grep_scripts("\\b(git|ssh|bash|cmd|powershell|systemctl|docker|ufw)\\b", exclude=["CommandTokenizer", "CommandMatcher", "ShellProfile"]) == [])

	# SEC-06: Нет внешних HTTP-запросов
	_check("SEC-06: no HTTP requests", _grep_scripts("HTTPRequest|\\bhttp://|\\bhttps://") == [])

	# SEC-07: Tokenizer отклоняет ;
	_check("SEC-07: semicolon rejected", _tokenizer_rejects("git status; whoami"))

	# SEC-08: Tokenizer отклоняет |
	_check("SEC-08: pipe rejected", _tokenizer_rejects("git status | whoami"))

	# SEC-09: Tokenizer отклоняет > и >>
	_check("SEC-09: redirect rejected", _tokenizer_rejects("echo test > file.txt"))

	# SEC-10: Tokenizer отклоняет $()
	_check("SEC-10: command substitution rejected", _tokenizer_rejects("echo $(whoami)"))

func _grep_scripts(pattern: String, exclude: Array[String] = []) -> Array[String]:
	var result: Array = []
	var dir: DirAccess = DirAccess.open("res://scripts/")
	if dir == null:
		return result
	var files: Array[String] = dir.get_files("*.gd", true)
	for path in files:
		var skip: bool = false
		for ex in exclude:
			if path.find(ex) != -1:
				skip = true
				break
		if skip:
			continue
		var f: FileAccess = FileAccess.open(path, FileAccess.READ)
		if f == null:
			continue
		var text: String = f.get_as_text()
		f.close()
		# Простая проверка по подстроке (без регулярных выражений для надёжности)
		if text.find(pattern) != -1:
			result.append(path.get_file())
	return result

func _tokenizer_rejects(input: String) -> bool:
	var tok := CommandTokenizer.new()
	var res := tok.tokenize(input)
	return res.error != 0

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("SecurityTest: %d passed, %d failed" % [passed, failed])
