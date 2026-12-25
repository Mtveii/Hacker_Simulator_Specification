class_name CommandTokenizer
extends RefCounted

const TOKEN_ERROR_NONE: int = 0
const TOKEN_ERROR_UNTERMINATED_QUOTE: int = 1
const TOKEN_ERROR_UNSUPPORTED_SYNTAX: int = 2

const UNSUPPORTED_SEQUENCES: Array[String] = [";", "|", "&&", "||", ">", "<", "$(", "`"]

func _init() -> void:
	pass

func tokenize(input: String) -> Dictionary:
	var parsed: Dictionary = tokenize_with_positions(input)
	var tokens: Array = []
	for item in parsed.get("tokens", []):
		tokens.append(item["token"])
	return {
		"tokens": tokens,
		"error": parsed.get("error", TOKEN_ERROR_NONE),
		"error_message": parsed.get("error_message", "")
	}

func tokenize_with_positions(input: String) -> Dictionary:
	var result: Dictionary = {
		"tokens": [],
		"error": TOKEN_ERROR_NONE,
		"error_message": ""
	}

	var items: Array = []
	var current: String = ""
	var token_start: int = -1
	var content_start: int = -1
	var quote_char: String = ""
	var in_single_quote: bool = false
	var in_double_quote: bool = false
	var i: int = 0
	var length: int = input.length()

	while i < length:
		var c: String = input.substr(i, 1)

		if in_single_quote or in_double_quote:
			if (in_single_quote and c == "'") or (in_double_quote and c == '"'):
				in_single_quote = false
				in_double_quote = false
				quote_char = ""
			elif in_double_quote and c == "\\" and i + 1 < length:
				current += input.substr(i + 1, 1)
				i += 1
			else:
				current += c
		else:
			for seq in UNSUPPORTED_SEQUENCES:
				if input.substr(i).begins_with(seq):
					result["error"] = TOKEN_ERROR_UNSUPPORTED_SYNTAX
					result["error_message"] = "unsupported syntax: %s" % [seq]
					return result
			if c == "'" or c == '"':
				if token_start == -1:
					token_start = i
					content_start = i + 1
				quote_char = c
				if c == "'":
					in_single_quote = true
				else:
					in_double_quote = true
			elif c == " " or c == "\t":
				if current != "":
					items.append({
						"token": current,
						"start": token_start,
						"content_start": content_start,
						"end": i,
						"quote": quote_char
					})
					current = ""
					token_start = -1
					content_start = -1
					quote_char = ""
			else:
				if token_start == -1:
					token_start = i
					content_start = i
				current += c
		i += 1

	if in_single_quote or in_double_quote:
		result["error"] = TOKEN_ERROR_UNTERMINATED_QUOTE
		result["error_message"] = "unterminated quote"
		return result

	if current != "":
		items.append({
			"token": current,
			"start": token_start,
			"content_start": content_start,
			"end": length,
			"quote": quote_char
		})

	result["tokens"] = items
	return result

func tokens_to_string(tokens: Array) -> String:
	return " ".join(tokens)
