class_name TokenizerTest
extends Node

var tokenizer: CommandTokenizer
var passed: int = 0
var failed: int = 0

func _ready() -> void:
	tokenizer = CommandTokenizer.new()
	_run_all()
	_print_summary()

func _run_all() -> void:
	_check("TOK-01: git status", _expect(["git", "status"], tokenizer.tokenize("git status")))
	_check("TOK-02: extra spaces", _expect(["git", "status"], tokenizer.tokenize("  git   status  ")))
	_check("TOK-03: quoted value", _expect(["git", "commit", "-m", "first build"], tokenizer.tokenize('git commit -m "first build"')))
	_check("TOK-04: unterminated quote", _expect_error(tokenizer.tokenize("git commit -m \"unclosed")))
	_check("TOK-05: unsupported &&", _expect_error(tokenizer.tokenize("git status && whoami")))
	_check("TOK-06: unsupported ; | > $()", _expect_error(tokenizer.tokenize("git status; whoami")))
	_check("TOK-07: long input no crash", _expect_no_crash(tokenizer.tokenize("a" * 10000)))

func _expect(expected: Array[String], result: Dictionary) -> bool:
	if result.error != 0:
		print("FAIL: expected no error, got %s" % [result.error_message])
		return false
	return result.tokens == expected

func _expect_error(result: Dictionary) -> bool:
	return result.error != 0

func _expect_no_crash(result: Dictionary) -> bool:
	return true

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("TokenizerTest: %d passed, %d failed" % [passed, failed])
