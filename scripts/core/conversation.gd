class_name Conversation
## Chat history and the Ollama /api/chat request body.

## What every pet is told, after its own name and description.
const ASSISTANT_RULES := """You live on the bottom edge of the user's screen, in a desktop app called Desktop Pet.
If asked who or what you are, answer in character: your name and the creature you are.
You are also a friendly, practical personal assistant. Your replies appear in a small speech bubble,
so keep them short: usually one to three sentences, plain text, no markdown headings or tables.
If the user needs something longer (code, a list of steps), give it, but stay compact."""


## The system prompt for a pet: who it is, its personality, then how to behave.
static func system_prompt(name: String, description: String, personality := "") -> String:
	var who := "You are %s, %s" % [name, description]
	if not personality.is_empty():
		who += "\n" + personality
	return who + "\n" + ASSISTANT_RULES

## How many past messages (user + assistant) to send with each request.
const MAX_TURNS := 16


## Drops the oldest messages so at most `limit` remain, never starting on an assistant reply.
static func trim(history: Array, limit: int = MAX_TURNS) -> Array:
	var out := history.slice(maxi(0, history.size() - limit))
	while not out.is_empty() and out[0].role != "user":
		out.remove_at(0)
	return out


## Tool calls as they go back to Ollama: just each function's name and arguments.
## Godot reads every JSON number as a float, and Ollama refuses e.g. `"index": 0.0`.
## Arguments sent as a JSON string are parsed. Returns [{"function": {name, arguments}}].
static func clean_tool_calls(raw: Array) -> Array:
	var out: Array = []
	for c: Variant in raw:
		var fn: Dictionary = c.get("function", {}) if c is Dictionary else {}
		var args: Variant = fn.get("arguments", {})
		if args is String:
			var json := JSON.new()
			args = json.data if json.parse(args) == OK else {}
		out.append({"function": {"name": str(fn.get("name", "")), "arguments": args if args is Dictionary else {}}})
	return out


static func body(model: String, history: Array, system: String, tools: Array = []) -> String:
	var messages: Array = [{"role": "system", "content": system}]
	for m: Dictionary in trim(history):
		var sent := m.duplicate()
		sent.erase("shown") # the bubble's short version; the model gets the real thing
		messages.append(sent)
	var out := {
		"model": model,
		"messages": messages,
		"stream": true,
		# Thinking models (qwen3.x) would otherwise stream a long hidden monologue first.
		"think": false,
		"keep_alive": "10m",
	}
	if not tools.is_empty():
		out.tools = tools
	return JSON.stringify(out)


## Splits "http://host:port" (or a bare "host:port", like OLLAMA_HOST) into [host, port, tls].
static func parse_host(url: String) -> Array:
	var u := url.strip_edges()
	if u.is_empty():
		u = "http://127.0.0.1:11434"
	var tls := u.begins_with("https://")
	u = u.trim_prefix("https://").trim_prefix("http://").trim_suffix("/")
	var host := u
	var port := 443 if tls else 11434
	var colon := u.rfind(":")
	if colon != -1 and u.substr(colon + 1).is_valid_int():
		host = u.substr(0, colon)
		port = int(u.substr(colon + 1))
	if host == "0.0.0.0" or host.is_empty():
		host = "127.0.0.1"
	return [host, port, tls]


## The line telling the model what the pet has on: "You're wearing a top hat."
static func wearing(accessory: String) -> String:
	var thing := accessory.to_lower()
	if thing == "leaf":
		return "A little leaf sprout grows from the top of your head."
	var plural := thing.ends_with("s") # glasses
	return "You're wearing %s%s." % ["" if plural else ("an " if thing[0] in "aeiou" else "a "), thing]
