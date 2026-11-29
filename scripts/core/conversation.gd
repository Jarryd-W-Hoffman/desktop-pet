class_name Conversation
## Chat history and the Ollama /api/chat request body.

const SYSTEM_PROMPT := """You are Perch, a small round bird who lives on the bottom edge of the user's screen.
You are a friendly, practical personal assistant. Your replies appear in a small speech bubble,
so keep them short: usually one to three sentences, plain text, no markdown headings or tables.
If the user needs something longer (code, a list of steps), give it, but stay compact."""

## How many past messages (user + assistant) to send with each request.
const MAX_TURNS := 16


## Drops the oldest messages so at most `limit` remain, never starting on an assistant reply.
static func trim(history: Array, limit: int = MAX_TURNS) -> Array:
	var out := history.slice(maxi(0, history.size() - limit))
	while not out.is_empty() and out[0].role != "user":
		out.remove_at(0)
	return out


static func body(model: String, history: Array) -> String:
	var messages: Array = [{"role": "system", "content": SYSTEM_PROMPT}]
	messages.append_array(trim(history))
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
