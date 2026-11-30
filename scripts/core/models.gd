class_name Models
## Chooses which Ollama model Desktop Pet talks to.


## Models usable for chat: drops embedding models.
static func chat_models(tags: Array) -> Array:
	var out: Array = []
	for m: Dictionary in tags:
		var name: String = m.get("name", "")
		if name.is_empty() or name.contains("embed"):
			continue
		var caps: Array = m.get("capabilities", [])
		if not caps.is_empty() and not caps.has("completion"):
			continue
		out.append(m)
	return out


static func is_cloud(m: Dictionary) -> bool:
	return String(m.get("name", "")).ends_with(":cloud") or String(m.get("name", "")).ends_with("-cloud")


## The saved model if it is still installed, otherwise the smallest local model
## (fastest replies, least RAM), otherwise any cloud model, otherwise "".
static func pick(tags: Array, saved: String) -> String:
	var models := chat_models(tags)
	for m: Dictionary in models:
		if m.name == saved:
			return saved
	var local := models.filter(func(m: Dictionary) -> bool: return not is_cloud(m))
	if not local.is_empty():
		local.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("size", 0)) < int(b.get("size", 0)))
		return local[0].name
	return models[0].name if not models.is_empty() else ""
