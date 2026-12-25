class_name MatcherTest
extends Node

var matcher: CommandMatcher
var passed: int = 0
var failed: int = 0

func _ready() -> void:
	matcher = CommandMatcher.new()
	_run_all()
	_print_summary()

func _run_all() -> void:
	var patterns: Array = [
		{"tokens": ["git", "status"], "case_sensitive": true, "allow_extra_whitespace": true},
		{"tokens": ["git", "clone", "https://git.local/northstar/demo-app.git"], "case_sensitive": true},
		{"tokens": ["git", "log", {"one_of": ["--oneline", "--pretty=oneline"]}, {"one_of": ["-5", "-n", "5"]}], "case_sensitive": true},
	]

	_check("MAT-01: exact match", _match_exact(matcher.match_tokens(["git", "status"], patterns), true))
	_check("MAT-02: wrong arg no match", not matcher.match_tokens(["git", "statuss"], patterns).get("matched", false))
	_check("MAT-03: alt flag matches", _match_exact(matcher.match_tokens(["git", "log", "--oneline", "-5"], patterns), true))
	_check("MAT-04: unknown flag no match", not matcher.match_tokens(["git", "log", "--unknown"], patterns).get("matched", false))
	_check("MAT-05: wrong order no match", not matcher.match_tokens(["status", "git"], patterns).get("matched", false))
	_check("MAT-06: empty input no match", not matcher.match_tokens([], patterns).get("matched", false))

	var partial := matcher.match_tokens(["git", "sta"], patterns)
	_check("MAT-07: partial prefix", partial.get("common_prefix", "") == "git")
	_check("MAT-07b: partial not full match", not partial.get("matched", false))

	var patterns2: Array = [
		{"tokens": ["git", "clone", "url1"], "case_sensitive": true},
		{"tokens": ["git", "clone", "url2"], "case_sensitive": true},
	]
	var partial2 := matcher.match_tokens(["git", "cl"], patterns2)
	_check("MAT-08: common prefix across patterns", partial2.get("common_prefix", "") == "git cl")

func _match_exact(result: Dictionary, expected: bool) -> bool:
	return result.get("matched", false) == expected

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("MatcherTest: %d passed, %d failed" % [passed, failed])
