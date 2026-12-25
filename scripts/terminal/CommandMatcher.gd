class_name CommandMatcher
extends RefCounted

func _init() -> void:
	pass

func match_tokens(input_tokens: Array, patterns: Array, case_sensitive: bool = true) -> Dictionary:
	var result: Dictionary = {
		"matched": false,
		"matched_tokens": [],
		"common_prefix": "",
		"pattern_index": -1
	}

	if input_tokens.size() == 0:
		return result

	for i in range(patterns.size()):
		var pattern: Dictionary = patterns[i]
		var pattern_tokens: Array = pattern.get("tokens", [])
		var cs: bool = pattern.has("case_sensitive") if pattern.has("case_sensitive") else case_sensitive
		cs = pattern.get("case_sensitive", case_sensitive)
		if _tokens_match(input_tokens, pattern_tokens, cs):
			result["matched"] = true
			result["matched_tokens"] = input_tokens.duplicate()
			result["pattern_index"] = i
			return result

	var common_prefix_tokens: Array = []
	var any_partial: bool = false

	for i in range(patterns.size()):
		var pattern: Dictionary = patterns[i]
		var pattern_tokens: Array = pattern.get("tokens", [])
		var cs: bool = pattern.get("case_sensitive", case_sensitive)
		var prefix_len: int = _common_prefix_len(input_tokens, pattern_tokens, cs)
		if prefix_len > 0:
			any_partial = true
			if common_prefix_tokens.size() == 0:
				common_prefix_tokens = _array_slice(pattern_tokens, 0, prefix_len)
			else:
				var new_common: Array = []
				var limit: int = min(common_prefix_tokens.size(), prefix_len)
				for j in range(limit):
					var a: Variant = common_prefix_tokens[j]
					var b: Variant = pattern_tokens[j]
					if _tokens_equal_variant(a, b, cs):
						new_common.append(a)
					else:
						break
				common_prefix_tokens = new_common

	if any_partial:
		result["common_prefix"] = " ".join(common_prefix_tokens)
		result["matched_tokens"] = common_prefix_tokens.duplicate()

	return result

func highlight_ranges(input: String, patterns: Array, case_sensitive: bool = true) -> Array:
	var ranges: Array = []
	var tokenizer: Object = CommandTokenizer.new()
	var token_result: Dictionary = tokenizer.tokenize(input)
	if token_result.get("error", 0) != 0:
		return ranges

	var tokens: Array = token_result.get("tokens", [])
	var match_result: Dictionary = match_tokens(tokens, patterns, case_sensitive)
	var matched_tokens: Array = match_result.get("matched_tokens", [])
	if matched_tokens.size() == 0:
		return ranges

	var token_positions: Array = []
	var search_from: int = 0
	for tok in tokens:
		var idx: int = input.find(tok, search_from)
		if idx == -1:
			search_from = 0
			idx = input.find(tok)
		if idx != -1:
			token_positions.append({"start": idx, "end": idx + tok.length(), "token": tok})
			search_from = idx + tok.length()

	var prefix_count: int = matched_tokens.size()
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
		var inp: String = str(input_tok)
		if not case_sensitive:
			inp = inp.to_lower()
		for opt in options:
			var opt_str: String = str(opt)
			if not case_sensitive:
				opt_str = opt_str.to_lower()
			if inp == opt_str:
				return true
		return false
	else:
		var p_str: String = str(pattern_tok)
		if not case_sensitive:
			return str(input_tok).to_lower() == p_str.to_lower()
		return str(input_tok) == p_str

func _common_prefix_len(input: Array, pattern: Array, case_sensitive: bool) -> int:
	var len: int = min(input.size(), pattern.size())
	var matched: int = 0
	for i in range(len):
		if _token_equal(input[i], pattern[i], case_sensitive):
			matched += 1
		else:
			break
	return matched

func _tokens_equal_variant(a: Variant, b: Variant, case_sensitive: bool) -> bool:
	var a_str: String = str(a)
	var b_str: String = str(b)
	if case_sensitive:
		return a_str == b_str
	return a_str.to_lower() == b_str.to_lower()

func _array_slice(arr: Array, start: int, end: int) -> Array:
	var result: Array = []
	for i in range(start, end):
		result.append(arr[i])
	return result
