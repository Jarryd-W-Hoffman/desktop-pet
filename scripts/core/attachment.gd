class_name Attachment
## Works out what a dropped file is, and turns it into a message for the model.

const TEXT := "text"
const IMAGE := "image"
const PDF := "pdf"
const OTHER := "other"

const IMAGE_EXTS := ["png", "jpg", "jpeg", "webp", "gif", "bmp"]
## Small local models have small context windows, so long files are cut.
const MAX_CHARS := 6000


## What kind of file it is, from its extension and its first bytes.
static func kind(path: String, head: PackedByteArray) -> String:
	var ext := path.get_extension().to_lower()
	if ext in IMAGE_EXTS:
		return IMAGE
	if ext == "pdf" or (head.size() >= 4 and head.slice(0, 4).get_string_from_ascii() == "%PDF"):
		return PDF
	if head.has(0):
		return OTHER # text files don't contain NUL bytes
	# Invalid UTF-8 decodes to U+FFFD. The sample may end mid-character, so skip its tail.
	var sample := head.slice(0, maxi(0, head.size() - 3)) if head.size() >= 4096 else head
	if sample.get_string_from_utf8().contains("\ufffd"):
		return OTHER
	return TEXT


## The message that goes to the model: the file, fenced, then what to do with it.
static func prompt(file_name: String, text: String, ask: String) -> String:
	var body := text.strip_edges()
	var note := ""
	if body.length() > MAX_CHARS:
		body = body.left(MAX_CHARS)
		note = "\n(That's the first %d characters; the file is longer.)" % MAX_CHARS
	return "Here's a file called %s:\n```\n%s\n```%s\n%s" % [file_name, body.replace("```", "'''"), note, ask]


const CLIPBOARD_ASK := "What's this? If it's an error, say what's wrong and how to fix it. If it's writing, offer a tidier version. Otherwise explain it briefly."


## The message for text you copied or highlighted.
static func clipboard_prompt(text: String) -> String:
	return prompt("my clipboard", text, CLIPBOARD_ASK).replace("Here's a file called my clipboard:", "Here's some text I copied:")


## The bubble's short version of the copied text: its first line, cut short.
static func snippet(text: String, length := 40) -> String:
	var first := text.strip_edges().get_slice("\n", 0).strip_edges()
	return first if first.length() <= length else first.left(length - 1).strip_edges() + "…"


## What the bubble shows instead of the whole file.
static func label(file_name: String, ask: String) -> String:
	return "File: %s · %s" % [file_name, ask]
