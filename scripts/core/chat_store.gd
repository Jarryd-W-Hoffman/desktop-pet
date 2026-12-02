class_name ChatStore
## Saved chats: the one you're in, and the recent ones you can go back to.
## Stored as JSON: {"current": chat, "recent": [chat, …]}, where a chat is
## {"id", "pet", "title", "updated", "messages": [{role, content, shown?}]}.

const MAX_RECENT := 10
const TITLE_LENGTH := 32


## Messages as they're saved: pictures are dropped (too big), the rest kept as is.
static func saveable(history: Array) -> Array:
	var out: Array = []
	for m: Dictionary in history:
		if m.role not in ["user", "assistant"] or (m.role == "assistant" and String(m.content).strip_edges().is_empty()):
			continue # tool calls and their results belong to that moment, not the saved chat
		var copy := {"role": m.role, "content": m.content}
		if m.has("shown"):
			copy.shown = m.shown
		if m.has("images"):
			copy.shown = m.get("shown", m.content) + " (picture not saved)"
		out.append(copy)
	return out


## The chat's title: what you first said (or showed), cut short.
static func title(messages: Array) -> String:
	for m: Dictionary in messages:
		if m.role == "user":
			return Attachment.snippet(m.get("shown", m.content), TITLE_LENGTH)
	return "New chat"


static func make(id: String, pet: String, messages: Array, updated: String) -> Dictionary:
	return {"id": id, "pet": pet, "title": title(messages), "updated": updated, "messages": saveable(messages)}


## Puts `chat` at the front of `recent` (replacing an older copy), keeping the newest few.
## Empty chats aren't kept.
static func remember(recent: Array, chat: Dictionary) -> Array:
	var out := recent.filter(func(c: Dictionary) -> bool: return c.get("id", "") != chat.id)
	if not chat.messages.is_empty():
		out.push_front(chat)
	return out.slice(0, MAX_RECENT)


## Reads the saved JSON, tolerating a missing or broken file.
static func parse(text: String) -> Dictionary:
	var json := JSON.new() # instance parse: a broken file doesn't spam the log
	var data: Variant = json.data if not text.is_empty() and json.parse(text) == OK else null
	if not data is Dictionary:
		return {"current": {}, "recent": []}
	var recent: Array = data.get("recent", []) if data.get("recent") is Array else []
	var current: Dictionary = data.get("current", {}) if data.get("current") is Dictionary else {}
	return {"current": current, "recent": recent.filter(func(c: Variant) -> bool: return c is Dictionary and c.has("messages"))}


const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]


## "2 Dec" from "2026-12-02T15:04:05".
static func short_date(iso: String) -> String:
	var d := iso.get_slice("T", 0).split("-")
	if d.size() != 3 or not d[1].is_valid_int():
		return ""
	return "%d %s" % [int(d[2]), MONTHS[clampi(int(d[1]) - 1, 0, 11)]]
