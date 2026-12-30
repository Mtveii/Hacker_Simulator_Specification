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
		var cs: bool = pattern.get("case_sensitive", case_sensitive)
		if _tokens_match(input_tokens, pattern_tokens, cs):
			result["matched"] = true
			result["matched_tokens"] = input_tokens.duplicate()
			result["common_prefix"] = " ".join(input_tokens)
			result["pattern_index"] = i
			return result

	var common_full: Array = []
	var common_partial: String = ""
	var have_prefix: bool = false

	for i in range(patterns.size()):
		var pattern: Dictionary = patterns[i]
		var pattern_tokens: Array = pattern.get("tokens", [])
		var cs: bool = pattern.get("case_sensitive", case_sensitive)
		var descriptor: Dictionary = _prefix_descriptor(input_tokens, pattern_tokens, cs)
		if descriptor.is_empty():
			continue
		var full: Array = descriptor.get("full", [])
		var partial: String = descriptor.get("partial", "")
		if not have_prefix:
			common_full = full.duplicate()
			common_partial = partial
			have_prefix = true
		else:
			common_full = _common_tokens(common_full, full, cs)
			if common_full == full:
				common_partial = _common_string_prefix(common_partial, partial, cs)
			else:
				common_partial = ""

	if not have_prefix:
		return result

	var prefix_tokens: Array = common_full.duplicate()
	if common_partial != "":
		prefix_tokens.append(common_partial)
	result["common_prefix"] = " ".join(prefix_tokens)
	result["matched_tokens"] = prefix_tokens
	return result

func highlight_ranges(input: String, patterns: Array, case_sensitive: bool = true) -> Array:
	var ranges: Array = []
	if input == "" or patterns.is_empty():
		return ranges

	var tokenizer: Object = CommandTokenizer.new()
	var token_result: Dictionary = tokenizer.tokenize_with_positions(input)
	if token_result.get("error", 0) != 0:
		return ranges

	var items: Array = token_result.get("tokens", [])
	var tokens: Array = []
	for item in items:
		tokens.append(item["token"])

	var match_result: Dictionary = match_tokens(tokens, patterns, case_sensitive)
	var prefix: String = match_result.get("common_prefix", "")
	if prefix == "":
		return ranges

	var pi: int = 0
	for i in range(items.size()):
		if pi >= prefix.length():
			break
		if i > 0:
			while pi < prefix.length() and prefix[pi] == " ":
				pi += 1
		if pi >= prefix.length():
			break
		var item: Dictionary = items[i]
		var tok: String = str(item["token"])
		var take: int = 0
		while take < tok.length() and pi + take < prefix.length() and prefix[pi + take] != " ":
			if _case(tok[take], case_sensitive) != _case(prefix[pi + take], case_sensitive):
				break
			take += 1
		if take <= 0:
			break
		var start: int = int(item["content_start"])
		var end: int = start + take
		if take == tok.length() and item["quote"] != "":
			start = int(item["start"])
			end = int(item["end"])
		ranges.append({"start": start, "end": end})
		pi += take
		if take < tok.length():
			break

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
		if pattern_tok.has("one_of"):
			var options: Array = pattern_tok.get("one_of", [])
			var inp: String = _case(str(input_tok), case_sensitive)
			for opt in options:
				if inp == _case(str(opt), case_sensitive):
					return true
		return false
	var p_str: String = str(pattern_tok)
	return _case(str(input_tok), case_sensitive) == _case(p_str, case_sensitive)

func _prefix_descriptor(input: Array, pattern: Array, case_sensitive: bool) -> Dictionary:
	var len: int = mini(input.size(), pattern.size())
	var full: int = 0
	for i in range(len):
		if _token_equal(input[i], pattern[i], case_sensitive):
			full += 1
		else:
			break
	var partial: String = ""
	if full < input.size() and full < pattern.size():
		var patterns_to_check: Array = _pattern_token_options(pattern[full])
		var input_str: String = _case(str(input[full]), case_sensitive)
		var best: String = ""
		for candidate in patterns_to_check:
			var cand_str: String = _case(str(candidate), case_sensitive)
			var n: int = mini(input_str.length(), cand_str.length())
			var k: int = 0
			while k < n and input_str[k] == cand_str[k]:
				k += 1
			if k > best.length():
				best = input_str.substr(0, k)
		partial = best
	if full == 0 and partial == "":
		return {}
	return {"full": _array_slice(pattern, 0, full), "partial": partial}

func _pattern_token_options(token: Variant) -> Array:
	if token is Dictionary:
		if token.has("one_of"):
			return token.get("one_of", [])
		if token.has("state_value"):
			return []
	return [token]

func _common_tokens(a: Array, b: Array, case_sensitive: bool) -> Array:
	var result: Array = []
	var limit: int = mini(a.size(), b.size())
	for i in range(limit):
		if _token_equal(a[i], b[i], case_sensitive):
			result.append(a[i])
		else:
			break
	return result

func _common_string_prefix(a: String, b: String, case_sensitive: bool) -> String:
	var sa: String = _case(a, case_sensitive)
	var sb: String = _case(b, case_sensitive)
	var limit: int = mini(sa.length(), sb.length())
	var k: int = 0
	while k < limit and sa[k] == sb[k]:
		k += 1
	return a.substr(0, k)

func _case(value: String, case_sensitive: bool) -> String:
	return value if case_sensitive else value.to_lower()

func _array_slice(arr: Array, start: int, end: int) -> Array:
	var result: Array = []
	for i in range(start, end):
		result.append(arr[i])
	return result
