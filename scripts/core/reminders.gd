class_name Reminders
## Reminders and timers: when they're due, what to say, and the tools that let the
## model set them ("remind me in 20 minutes to stretch").
## A reminder is {"id": String, "due": float (unix seconds), "text": String}.

const FOCUS_MINUTES := 25


## Adds one and keeps the list in order of when they're due.
static func add(list: Array, id: String, due: float, text: String) -> Array:
	var out := list.duplicate()
	out.append({"id": id, "due": due, "text": text.strip_edges()})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.due < b.due)
	return out


## [the ones due by `now`, the rest].
static func split_due(list: Array, now: float) -> Array:
	return [list.filter(func(r: Dictionary) -> bool: return r.due <= now),
		list.filter(func(r: Dictionary) -> bool: return r.due > now)]


## When a reminder is due, from the model's arguments: {"in_minutes": 20} or {"at": "15:30"}.
## `now` is a datetime dict plus its unix time. "at" a time already past means tomorrow.
## Returns -1 if neither makes sense.
static func due_from(args: Dictionary, now_unix: float, now: Dictionary) -> float:
	if args.has("in_minutes") and (args.in_minutes is float or args.in_minutes is int or str(args.in_minutes).is_valid_float()):
		var m := float(args.in_minutes)
		return now_unix + m * 60.0 if m > 0.0 and m <= 60.0 * 24.0 * 7.0 else -1.0
	if args.has("at"):
		var hm := parse_time(str(args.at))
		if hm.is_empty():
			return -1.0
		var secs_now: int = now.hour * 3600 + now.minute * 60 + now.get("second", 0)
		var secs_then: int = hm[0] * 3600 + hm[1] * 60
		var wait := secs_then - secs_now
		if wait <= 0:
			wait += 24 * 3600
		return now_unix + wait
	return -1.0


## "15:30", "3:30pm", "3 pm", "9am" → [hour, minute], or [] if it isn't a time.
static func parse_time(s: String) -> Array:
	var t := s.strip_edges().to_lower().replace(" ", "").replace(".", "")
	var pm := t.ends_with("pm")
	var am := t.ends_with("am")
	t = t.trim_suffix("pm").trim_suffix("am")
	var parts := t.split(":")
	if parts.size() > 2 or not parts[0].is_valid_int() or (parts.size() == 2 and not parts[1].is_valid_int()):
		return []
	var h := int(parts[0])
	var m := int(parts[1]) if parts.size() == 2 else 0
	if am or pm:
		if h < 1 or h > 12:
			return []
		h = h % 12 + (12 if pm else 0)
	if h < 0 or h > 23 or m < 0 or m > 59:
		return []
	return [h, m]


## "in 20 min", "in 1 h 5 min", "at 3:30 pm".
static func describe(r: Dictionary, now_unix: float) -> String:
	var mins := ceili((r.due - now_unix) / 60.0)
	if mins <= 0:
		return "now"
	if mins < 60:
		return "in %d min" % mins
	if mins < 12 * 60:
		return "in %d h %d min" % [mins / 60, mins % 60] if mins % 60 else "in %d h" % (mins / 60)
	var t := Time.get_datetime_dict_from_unix_time(int(r.due) + _utc_offset())
	var h12: int = 12 if t.hour % 12 == 0 else t.hour % 12
	return "at %d:%02d %s" % [h12, t.minute, "am" if t.hour < 12 else "pm"]


static func _utc_offset() -> int:
	return int(Time.get_time_zone_from_system().get("bias", 0)) * 60


## The tools offered to models that can call them.
static func tools() -> Array:
	return [
		{"type": "function", "function": {
			"name": "set_reminder",
			"description": "Set a reminder or timer. When it's due, you'll remind the user with the message. Give either in_minutes or at.",
			"parameters": {"type": "object", "required": ["message"], "properties": {
				"message": {"type": "string", "description": "What to remind them, e.g. \"Time to stretch!\""},
				"in_minutes": {"type": "number", "description": "Minutes from now"},
				"at": {"type": "string", "description": "A clock time today (or tomorrow if it's passed), like \"15:30\""},
			}}}},
		{"type": "function", "function": {
			"name": "list_reminders",
			"description": "List the reminders that are set.",
			"parameters": {"type": "object", "properties": {}}}},
		{"type": "function", "function": {
			"name": "cancel_reminder",
			"description": "Cancel a reminder by (part of) its message.",
			"parameters": {"type": "object", "required": ["message"], "properties": {
				"message": {"type": "string", "description": "Words from the reminder's message"}}}}},
	]


## Removes reminders whose text contains `words` (ignoring case). Returns [removed, kept].
static func cancel(list: Array, words: String) -> Array:
	var w := words.strip_edges().to_lower()
	var hit := func(r: Dictionary) -> bool: return not w.is_empty() and String(r.text).to_lower().contains(w)
	return [list.filter(hit), list.filter(func(r: Dictionary) -> bool: return not hit.call(r))]


## Reads the saved list, tolerating a missing or broken file.
static func parse(text: String) -> Array:
	var json := JSON.new()
	if text.is_empty() or json.parse(text) != OK or not json.data is Array:
		return []
	return (json.data as Array).filter(func(r: Variant) -> bool:
		return r is Dictionary and r.has("due") and r.has("text") and (r.due is float or r.due is int))
