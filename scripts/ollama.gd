class_name Ollama
extends Node
## Minimal Ollama client. `list_models()` fetches /api/tags; `chat()` streams
## /api/chat token by token through `token`, then `finished` or `failed`.

signal models_listed(tags: Array)
## What a model can do (from /api/show): "completion", "vision", "tools"…
signal capabilities_listed(model: String, capabilities: Array)
signal token(text: String)
## The model wants to call tools: [{"function": {"name", "arguments"}}].
signal tool_calls(calls: Array)
signal finished
signal failed(message: String)
## The answer to an extract() call: the JSON it returned (null if it failed).
signal extracted(data: Variant)

var host := "127.0.0.1"
var port := 11434
var tls := false

var _client: HTTPClient
var _pending_body := ""
var _buffer := PackedByteArray()
var _sent := false
var _tags_request: HTTPRequest
var _show_request: HTTPRequest
var _show_model := ""
var _extract_request: HTTPRequest


func _init() -> void:
	var parts := Conversation.parse_host(OS.get_environment("OLLAMA_HOST"))
	host = parts[0]
	port = parts[1]
	tls = parts[2]


func base_url() -> String:
	return "%s://%s:%d" % ["https" if tls else "http", host, port]


func is_busy() -> bool:
	return _client != null


func list_models() -> void:
	if _tags_request == null:
		_tags_request = HTTPRequest.new()
		_tags_request.timeout = 5.0
		add_child(_tags_request)
		_tags_request.request_completed.connect(_on_tags)
	_tags_request.cancel_request()
	_tags_request.request(base_url() + "/api/tags")


func show_capabilities(model: String) -> void:
	if _show_request == null:
		_show_request = HTTPRequest.new()
		_show_request.timeout = 5.0
		add_child(_show_request)
		_show_request.request_completed.connect(_on_show)
	_show_request.cancel_request()
	_show_model = model
	_show_request.request(base_url() + "/api/show", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify({"model": model}))


## A one-off question answered as JSON matching `schema` (Ollama structured outputs), on
## its own connection so it doesn't get in the way of a chat. Answers with `extracted`.
func extract(model: String, messages: Array, schema: Dictionary) -> void:
	if _extract_request == null:
		_extract_request = HTTPRequest.new()
		_extract_request.timeout = 120.0
		add_child(_extract_request)
		_extract_request.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
			var data: Variant = null
			if result == HTTPRequest.RESULT_SUCCESS and code == 200:
				var reply: Variant = JSON.parse_string(body.get_string_from_utf8())
				if reply is Dictionary and reply.get("message") is Dictionary:
					data = JSON.parse_string(str(reply.message.get("content", "")))
			extracted.emit(data))
	_extract_request.cancel_request()
	var body := {"model": model, "stream": false, "format": schema, "options": {"temperature": 0},
		"messages": messages}
	_extract_request.request(base_url() + "/api/chat", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body))


func _on_show(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var caps: Array = []
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
		if parsed is Dictionary:
			caps = parsed.get("capabilities", [])
	capabilities_listed.emit(_show_model, caps)


func _on_tags(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		models_listed.emit([])
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	models_listed.emit(parsed.get("models", []) if parsed is Dictionary else [])


func chat(model: String, history: Array, system: String, tools: Array = []) -> void:
	cancel()
	_client = HTTPClient.new()
	_pending_body = Conversation.body(model, history, system, tools)
	_buffer = PackedByteArray()
	_sent = false
	var err := _client.connect_to_host(host, port, TLSOptions.client() if tls else null)
	if err != OK:
		_fail("Couldn't reach Ollama at %s." % base_url())


func cancel() -> void:
	if _client != null:
		_client.close()
		_client = null


func _process(_delta: float) -> void:
	if _client == null:
		return
	_client.poll()
	match _client.get_status():
		HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_REQUESTING:
			pass
		HTTPClient.STATUS_CONNECTED:
			if not _sent:
				_sent = true
				_client.request(HTTPClient.METHOD_POST, "/api/chat", ["Content-Type: application/json"], _pending_body)
			else:
				_complete()
		HTTPClient.STATUS_BODY:
			if _client.get_response_code() != 200:
				_read_error()
				return
			var chunk := _client.read_response_body_chunk()
			if chunk.size() > 0:
				var res := Ndjson.feed(_buffer, chunk)
				_buffer = res[1]
				_handle(res[0])
		HTTPClient.STATUS_DISCONNECTED:
			if _sent:
				_complete()
			else:
				_fail("Ollama closed the connection.")
		_:
			_fail("Couldn't reach Ollama at %s. Is it running?" % base_url())


func _handle(objects: Array) -> void:
	for obj: Dictionary in objects:
		if obj.has("error"):
			_fail(str(obj.error))
			return
		var msg: Dictionary = obj.get("message", {})
		var piece: String = msg.get("content", "")
		if not piece.is_empty():
			token.emit(piece)
		if msg.get("tool_calls") is Array and not msg.tool_calls.is_empty():
			tool_calls.emit(msg.tool_calls)
		if obj.get("done", false):
			_complete()
			return


func _read_error() -> void:
	var body := PackedByteArray()
	while _client != null and _client.get_status() == HTTPClient.STATUS_BODY:
		_client.poll()
		var chunk := _client.read_response_body_chunk()
		if chunk.is_empty():
			break
		body.append_array(chunk)
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	var msg := "Ollama returned HTTP %d." % (_client.get_response_code() if _client else 0)
	if parsed is Dictionary and parsed.has("error"):
		msg = str(parsed.error)
	_fail(msg)


func _complete() -> void:
	if _client == null:
		return
	_handle(Ndjson.flush(_buffer))
	if _client == null:
		return
	cancel()
	finished.emit()


func _fail(message: String) -> void:
	cancel()
	failed.emit(message)
