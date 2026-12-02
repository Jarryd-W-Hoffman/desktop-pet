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


static func body(model: String, history: Array, system: String) -> String:
	var messages: Array = [{"role": "system", "content": system}]
	for m: Dictionary in trim(history):
		var sent := m.duplicate()
		sent.erase("shown") # the bubble's short version; the model gets the real thing
		messages.append(sent)
	return JSON.stringify({
		"model": model,
		"messages": messages,
		"stream": true,
		# Thinking models (qwen3.x) would otherwise stream a long hidden monologue first.
		"think": false,
		"keep_alive": "10m",
	})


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
