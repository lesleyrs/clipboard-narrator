extends RefCounted

# Match the whole address, including query strings and fragments. Leave sentence
# punctuation outside the match. Avoid matching the domain part of an email.
const PREFIX := r"(?i)(?<![\p{L}\p{N}_@])(?:https?://|www\.)"
const BODY := r"[^\s<>“”‘’。，、；！？：〈〉《》【】（）]+"
var address := RegEx.create_from_string(PREFIX + BODY + r"(?<![.,!?;:])")
var markdown := RegEx.create_from_string(r"\[([^\]\n]*)\]\(" + PREFIX + r"(?:[^\s()]|\([^\s()]*\))+\)")
var wrappers := RegEx.create_from_string(r"""(?i)(?:\((?:https?://|www\.)(?:[^\s()]|\([^\s()]*\))+\)|<(?:https?://|www\.)[^\s<>]+>|\[(?:https?://|www\.)[^\s\]]+\]|"(?:https?://|www\.)[^\s"]+")""")
var line_edges := RegEx.create_from_string(r"(?m)^[ \t]+|[ \t]+(?=\r?$)")
var spaces := RegEx.create_from_string(r"[ \t]{2,}")
var punctuation := RegEx.create_from_string(r"[ \t]+([.,!?;:。，、；！？：])")
var word := RegEx.create_from_string(r"[\p{L}\p{N}\p{S}]")

func clean(source: String) -> String:
	if not address.search(source):
		return source
	var result := markdown.sub(source, "$1", true)
	result = wrappers.sub(result, "", true)
	result = address.sub(result, "", true)
	if not word.search(result):
		return ""
	result = spaces.sub(result, " ", true)
	result = line_edges.sub(result, "", true)
	return punctuation.sub(result, "$1", true).strip_edges()
