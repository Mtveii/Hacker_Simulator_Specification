class_name CommandMatcher
extends RefCounted

struct MatchResult:
	matched: bool
	matched_tokens: Array[String]
	common_prefix: String
	pattern_index: int

func _init() -> void:
	pass

func match_tokens(input_tokens: Array[String], patterns: Array[Dictionary], case_sensitive: bool = true) -> MatchResult:
	var result := MatchResult.new()
	result.matched = false
	result.matched_tokens = []
	result.common_prefix = ""
	result.pattern_index = -1

	if input_tokens.size() == 0:
		return result

	# Полное совпадение с любым паттерном
	for i in range(patterns.size()):
		var pattern: Dictionary = patterns[i]
		var pattern_tokens: Array = pattern.get("tokens", [])
		var cs: bool = pattern.has("case_sensitive") ? pattern["case_sensitive"] : case_sensitive
		if _tokens_match(input_tokens, pattern_tokens, cs):
			result.matched = true
			result.matched_tokens = input_tokens.duplicate()
			result.pattern_index = i
			return result

	# Частичный префикс для подсветки
	var common_prefix_tokens: Array[String] = []
	var any_partial: bool = false

	for i in range(patterns.size()):
		var pattern: Dictionary = patterns[i]
		var pattern_tokens: Array = pattern.get("tokens", [])
		var cs: bool = pattern.has("case_sensitive") ? pattern["case_sensitive"] : case_sensitive
		var prefix_len: int = _common_prefix_len(input_tokens, pattern_tokens, cs)
		if prefix_len > 0:
			any_partial = true
			if common_prefix_tokens.size() == 0:
				common_prefix_tokens = _array_slice(pattern_tokens, 0, prefix_len)
			else:
				var new_common: Array[String] = []
				var limit: int = min(common_prefix_tokens.size(), prefix_len)
				for j in range(limit):
					var a: String = common_prefix_tokens[j]
					var b: String = pattern_tokens[j]
					if _tokens_equal(a, b, cs):
						new_common.append(a)
					else:
						break
				common_prefix_tokens = new_common

	if any_partial:
		result.common_prefix = common_prefix_tokens.join(" ")
		result.matched_tokens = common_prefix_tokens.duplicate()

	return result

func highlight_ranges(input: String, patterns: Array[Dictionary], case_sensitive: bool = true) -> Array[Dictionary]:
	var ranges: Array[Dictionary] = []
	var tokenizer := CommandTokenizer.new()
	var token_result := tokenizer.tokenize(input)
	if token_result.error != 0:
		return ranges

	var tokens: Array[String] = token_result.tokens
	var match_result := match_tokens(tokens, patterns, case_sensitive)
	if match_result.matched_tokens.size() == 0:
		return ranges

	# Вычисляем позиции каждого токена в исходной строке
	var token_positions: Array[Dictionary] = []
	var search_from: int = 0
	for tok in tokens:
		var idx: int = input.find(tok, search_from)
		if idx == -1:
			search_from = 0
			idx = input.find(tok)
		if idx != -1:
			token_positions.append({"start": idx, "end": idx + tok.length(), "token": tok})
			search_from = idx + tok.length()

	var prefix_count: int = match_result.matched_tokens.size()
	for i in range(min(prefix_count, token_positions.size())):
		var pos: Dictionary = token_positions[i]
		ranges.append({"start": pos["start"], "end": pos["end"]})

	return ranges

func _tokens_match(input: Array, pattern: Array, case_sensitive: bool) -> bool:
	if input.size() != pattern.size():
		return false
	for i in range(input.size()):
		if not _token_equal(input[i], pattern[i], case_sensitive):
			return false
	return true

func _token_equal(input_tok: Variant, pattern_tok: Variant, case_sensitive: bool) -> bool:
	if pattern_tok is Dictionary:
		var options: Array = pattern_tok.get("one_of", [])
		var inp: String = String(input_tok)
		if not case_sensitive:
			inp = inp.to_lower()
		for opt in options:
			var opt_str: String = String(opt)
			if not case_sensitive:
				opt_str = opt_str.to_lower()
			if inp == opt_str:
				return true
		return false
	else:
		var p_str: String = String(pattern_tok)
		if not case_sensitive:
			return inp_to_lower(input_tok) == p_str.to_lower()
		return String(input_tok) == p_str

func _common_prefix_len(input: Array, pattern: Array, case_sensitive: bool) -> int:
	var len: int = min(input.size(), pattern.size())
	var matched: int = 0
	for i in range(len):
		if _token_equal(input[i], pattern[i], case_sensitive):
			matched += 1
		else:
			break
	return matched

func _tokens_equal(a: String, b: String, case_sensitive: bool) -> bool:
	if case_sensitive:
		return a == b
	return a.to_lower() == b.to_lower()

func inp_to_lower(v: Variant) -> String:
	return String(v).to_lower()

func _array_slice(arr: Array, start: int, end: int) -> Array:
	var result: Array = []
	for i in range(start, end):
		result.append(arr[i])
	return result
