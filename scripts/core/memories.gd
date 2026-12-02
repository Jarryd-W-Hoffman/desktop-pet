class_name Memories
## Things the pet remembers about you between chats (your name, your cat's name, what
## you're working on). The model saves and forgets them with tools; they go into every system prompt.
## A memory is {text: String, at: int (unix time it was saved)}. Kept on this computer only.

const MAX := 40 ## the oldest go first past this, so the prompt stays small
const MAX_LENGTH := 200


## Adds `text`. Returns [list, what happened: "saved", "already known", "empty" or "too long"].
static func add(list: Array, text: String, now: int) -> Array:
	var t := text.strip_edges().trim_suffix(".")
	if t.is_empty():
		return [list, "empty"]
	if t.length() > MAX_LENGTH:
		return [list, "too long"]
	for m: Dictionary in list:
		if String(m.text).to_lower() == t.to_lower():
			return [list, "already known"]
	var out := list.duplicate()
	out.append({"text": t, "at": now})
	while out.size() > MAX:
		out.remove_at(0)
	return [out, "saved"]


const _SMALL := ["the", "and", "that", "they", "their", "them", "user", "user's", "named", "called", "they're", "is", "are", "was", "to", "a", "an", "of", "in", "on", "for", "with", "about", "my", "i", "i'm", "me"]


## Removes memories that contain `words`, or failing that, every one of its main words
## (loosely: "playing the cello" matches "learning to play cello"). Returns [removed, kept].
static func forget(list: Array, words: String) -> Array:
	var w := words.strip_edges().trim_suffix(".").to_lower()
	var hit := func(m: Dictionary) -> bool: return not w.is_empty() and String(m.text).to_lower().contains(w)
	if not list.any(hit):
		var keys := _keys(w)
		hit = func(m: Dictionary) -> bool:
			var have := _keys(String(m.text).to_lower())
			return not keys.is_empty() and keys.all(func(k: String) -> bool: return have.has(k))
	return [list.filter(hit), list.filter(func(m: Dictionary) -> bool: return not hit.call(m))]


## The main words of `s`, cut to 4 letters so "playing" and "play" match.
static func _keys(s: String) -> Array:
	var out: Array = []
	for word in RegEx.create_from_string("[\\p{L}\\p{N}']+").search_all(s):
		var x := word.get_string()
		if not x in _SMALL and x.length() > 1:
			out.append(x.left(4))
	return out


## The system prompt lines, or "" if there's nothing remembered.
static func describe(list: Array) -> String:
	if list.is_empty():
		return ""
	var lines := PackedStringArray(["What you remember about the user from earlier chats (use it naturally; don't list it back unless asked):"])
	for m: Dictionary in list:
		lines.append("- " + String(m.text))
	return "\n".join(lines)


static func tools() -> Array:
	return [
		{"type": "function", "function": {
			"name": "remember",
			"description": "Remember a lasting fact about the user (their name, people and pets in their life, hobbies, work, likes) so you know it in future chats.",
			"parameters": {"type": "object", "required": ["fact"], "properties": {
				"fact": {"type": "string", "description": "The fact, written about the user"}}}}},
		{"type": "function", "function": {
			"name": "forget",
			"description": "Forget something you remembered about the user, when they ask you to or it's no longer true.",
			"parameters": {"type": "object", "required": ["words"], "properties": {
				"words": {"type": "string", "description": "A word or two from the memory to forget"}}}}},
	]


## A memory as said to you: "The user has a cat" -> "You have a cat".
static func shown(text: String) -> String:
	for pair in [["The user's ", "Your "], ["The user is ", "You're "], ["The user was ", "You were "], ["The user has ", "You have "],
			["The user does ", "You do "], ["The user ", "You "]]:
		if text.begins_with(pair[0]):
			var rest := text.substr(pair[0].length())
			if pair[0] == "The user ": # "likes" -> "like", "lives" -> "live"
				var verb := rest.get_slice(" ", 0)
				if verb.ends_with("ies"):
					verb = verb.left(-3) + "y"
				elif verb.ends_with("es") and verb.left(-2).right(2) in ["sh", "ch", "ss"]:
					verb = verb.left(-2)
				elif verb.ends_with("s") and not verb.ends_with("ss"):
					verb = verb.left(-1)
				rest = verb + rest.substr(rest.get_slice(" ", 0).length())
			return pair[1] + rest
	return text


## Whether a message might say something lasting about its writer (worth asking the model to
## pick out): "my", "I'm", "I love"… A cheap filter, so most messages cost nothing extra.
static func mentions_self(text: String) -> bool:
	var rx := RegEx.create_from_string("(?i)\\b(my|i'm|im|i am|i've|i have|i love|i like|i hate|i work|i live|i study|call me|me and)\\b")
	return rx.search(text) != null


const EXTRACT_SCHEMA := {"type": "object", "required": ["facts"], "properties": {
	"facts": {"type": "array", "items": {"type": "string"}}}}


## The system prompt for picking lasting facts out of a message.
const EXTRACT_SYSTEM := "List what this message reveals about the person who wrote it that would still be true next month.\nInclude: their name; pets and people they mention, with names; where they live; their job; hobbies; what they're learning or working on; things they love or hate.\nLeave out: today's events and moods, questions, requests.\nEach item is one short fact starting with \"The user\". Use {\"facts\": []} if there's nothing."

## Worked examples, as earlier turns: small models follow these far better than rules alone.
## Their names can leak into answers, which grounded() catches.
const EXTRACT_EXAMPLES := [
	["My dog Rex chewed my shoes again!", ["The user has a dog called Rex"]],
	["What's the capital of Peru?", []],
	["I'm in Leeds and I've just started learning chess.", ["The user lives in Leeds", "The user is learning chess"]],
	["Ugh, I'm hungry. I'm watching a film tonight.", []],
	["Hey there, I'm Priya!", ["The user's name is Priya"]],
]


## The messages for an extract() call about `text`.
static func extract_messages(text: String) -> Array:
	var out: Array = [{"role": "system", "content": EXTRACT_SYSTEM}]
	for ex: Array in EXTRACT_EXAMPLES:
		out.append({"role": "user", "content": ex[0]})
		out.append({"role": "assistant", "content": JSON.stringify({"facts": ex[1]})})
	out.append({"role": "user", "content": text})
	return out


## Whether `fact` really comes from `message`: every name in it is in the message, it shares a
## real word with it, and it isn't hedging or about today. Drops leaked examples and guesses.
static func grounded(fact: String, message: String) -> bool:
	var f := fact.to_lower()
	var m := message.to_lower()
	if RegEx.create_from_string("\\b(not|no|may|might|maybe|possibly|probably|today|tonight|this week|right now|currently|in the process|about to)\\b").search(f):
		return false
	var words := RegEx.create_from_string("[\\p{L}\\p{N}']+").search_all(fact)
	for word in words:
		var w := word.get_string()
		if w[0] != w[0].to_lower() and not w.to_lower() in ["the", "user", "user's", "i"] and not m.contains(w.to_lower()):
			return false # a name that isn't in the message
	var have := _keys(m)
	for k in _keys(f):
		if not k in ["name", "has", "have", "like", "love", "live", "work", "call", "name"] and have.has(k):
			return true
	return false


## The grounded facts from an extract() answer about `message`.
static func extracted_facts(data: Variant, message: String) -> PackedStringArray:
	var out := PackedStringArray()
	if data is Dictionary:
		for f in facts_from(data):
			if grounded(f, message):
				out.append(f.trim_suffix("."))
	return out


## The facts from a remember call: `fact`, or a `facts` list (some models send one anyway).
static func facts_from(args: Dictionary) -> PackedStringArray:
	var raw: Variant = args.get("facts", args.get("fact", []))
	if raw is String:
		var json := JSON.new()
		raw = json.data if json.parse(raw) == OK and json.data is Array else [raw]
	var out := PackedStringArray()
	if raw is Array:
		for f: Variant in raw:
			if f is String and not f.strip_edges().is_empty():
				out.append(f.strip_edges())
	return out


## Reads the saved list, tolerating a missing or broken file.
static func parse(text: String) -> Array:
	var json := JSON.new()
	if text.is_empty() or json.parse(text) != OK or not json.data is Array:
		return []
	var out: Array = []
	for m: Variant in json.data:
		if m is Dictionary and m.get("text") is String:
			out.append({"text": m.text, "at": int(m.get("at", 0))}) # JSON numbers come back as floats
	return out
