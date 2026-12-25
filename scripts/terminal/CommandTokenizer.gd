class_name CommandTokenizer
extends RefCounted

const TOKEN_ERROR_NONE: int = 0
const TOKEN_ERROR_UNTERMINATED_QUOTE: int = 1
const TOKEN_ERROR_UNSUPPORTED_SYNTAX: int = 2

struct TokenResult:
	tokens: Array[String]
	error: int
	error_message: String

func _init() -> void:
	pass

func tokenize(input: String) -> TokenResult:
	var result := TokenResult.new()
	result.tokens = []
	result.error = TOKEN_ERROR_NONE
	result.error_message = ""

	var unsupported: Array[String] = [";", "|", "&&", "||", ">", "<", "$(", "`"]
	for seq in unsupported:
		if input.find(seq) != -1:
			result.error = TOKEN_ERROR_UNSUPPORTED_SYNTAX
			result.error_message = "unsupported syntax: %s" % [seq]
			return result

	var tokens: Array[String] = []
	var current: String = ""
	var in_single_quote: bool = false
	var in_double_quote: bool = false
	var i: int = 0
	var len: int = input.length()

	while i < len:
		var c: String = input.substr(i, 1)

		if in_single_quote:
			if c == "'":
				in_single_quote = false
			else:
				current += c
		elif in_double_quote:
			if c == '"':
				in_double_quote = false
			elif c == "\\" and i + 1 < len:
				var next_c: String = input.substr(i + 1, 1)
				current += next_c
				i += 1
			else:
				current += c
		else:
			if c == "'":
				in_single_quote = true
			elif c == '"':
				in_double_quote = true
			elif c == " " or c == "\t":
				if current != "":
					tokens.append(current)
					current = ""
			else:
				current += c
		i += 1

	if in_single_quote or in_double_quote:
		result.error = TOKEN_ERROR_UNTERMINATED_QUOTE
		result.error_message = "unterminated quote"
		return result

	if current != "":
		tokens.append(current)

	result.tokens = tokens
	return result

func tokens_to_string(tokens: Array[String]) -> String:
	return tokens.join(" ")
