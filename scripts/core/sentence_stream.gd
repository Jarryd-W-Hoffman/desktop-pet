class_name SentenceStream
extends RefCounted
## Turns a reply arriving a few characters at a time into sentences ready to speak, so
## the pet can start talking at the first full stop instead of waiting for the end.
## Code blocks are skipped (with one short mention each), and it stops after about
## Speech.MAX_SPOKEN characters with "The rest is in the chat."

const CODE_NOTE := "There's some code in the chat."
const REST_NOTE := "The rest is in the chat."

var _buf := ""
var _in_code := false
var _spoken := 0
var _done := false


## Adds the next piece of the reply; returns the sentences it completed.
func feed(piece: String) -> PackedStringArray:
	_buf += piece
	return _take(false)


## The reply has finished: returns whatever's left.
func flush() -> PackedStringArray:
	return _take(true)


func _take(final: bool) -> PackedStringArray:
	var out := PackedStringArray()
	while not _done:
		if _in_code:
			var close := _buf.find("```")
			if close < 0:
				_buf = _buf.right(2) if not final else "" # might be the start of the closing fence
				break
			_buf = _buf.substr(close + 3)
			_in_code = false
			continue
		var fence := _buf.find("```")
		var end := _sentence_end(_buf, final)
		if fence >= 0 and (end < 0 or fence < end):
			_say(out, _buf.left(fence))
			_say(out, CODE_NOTE)
			_buf = _buf.substr(fence + 3)
			_in_code = true
			continue
		if end < 0:
			break
		_say(out, _buf.left(end))
		_buf = _buf.substr(end)
	return out


## Where the first sentence ends (just after its punctuation or line break), or -1.
## Mid-stream, punctuation only counts once whitespace follows it ("3.14" isn't an end).
static func _sentence_end(s: String, final: bool) -> int:
	for i in s.length():
		var c := s[i]
		if c == "\n":
			return i + 1
		if c in ".!?…":
			var j := i + 1
			while j < s.length() and s[j] in ".!?…\"')":
				j += 1
			if j < s.length() and s[j] in " \t\n":
				return j
			if j >= s.length() and final:
				return j
	return s.length() if final and not s.strip_edges().is_empty() else -1


func _say(out: PackedStringArray, raw: String) -> void:
	var words := Speech.clean(raw)
	if words.is_empty() or not RegEx.create_from_string("[\\p{L}\\p{N}]").search(words):
		return # nothing you can say out loud
	if _spoken + words.length() > Speech.MAX_SPOKEN and _spoken > 0:
		out.append(REST_NOTE)
		_done = true
		return
	_spoken += words.length()
	out.append(words)
