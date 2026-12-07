extends RefCounted
## Splits a script line into the parts the checks need.


## The line without its comment. With blank_strings the quotes stay but their content goes.
static func code(line: String, blank_strings: bool) -> String:
	var result := ""
	var quote := ""
	var index := 0
	while index < line.length():
		var character := line[index]
		if quote.is_empty():
			if character == "#":
				break
			if character == "\"" or character == "'":
				quote = character
			result += character
		elif character == "\\":
			if not blank_strings:
				result += line.substr(index, 2)
			index += 1
		elif character == quote:
			quote = ""
			result += character
		elif not blank_strings:
			result += character
		index += 1
	return result
