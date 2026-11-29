class_name Ndjson
## Splits a byte stream into newline-delimited JSON objects.
## Works on bytes so a multibyte UTF-8 character split across chunks survives.


## Appends `chunk` to `buffer` and returns [parsed_objects: Array, rest: PackedByteArray].
## Blank or unparseable lines are skipped.
static func feed(buffer: PackedByteArray, chunk: PackedByteArray) -> Array:
	var data := buffer + chunk
	var out: Array = []
	var start := 0
	for i in data.size():
		if data[i] == 10:
			var obj: Variant = _parse(data.slice(start, i))
			if obj != null:
				out.append(obj)
			start = i + 1
	return [out, data.slice(start)]


## Parses whatever is left once the stream ends (a final line with no newline).
static func flush(buffer: PackedByteArray) -> Array:
	var obj: Variant = _parse(buffer)
	return [] if obj == null else [obj]


static func _parse(line: PackedByteArray) -> Variant:
	var text := line.get_string_from_utf8().strip_edges()
	if text.is_empty():
		return null
	var json := JSON.new() # instance parse: bad lines don't spam the error log
	if json.parse(text) != OK:
		return null
	return json.data if json.data is Dictionary else null
