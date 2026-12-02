extends SceneTree
## Manual smoke test against a real Ollama (not part of run_tests):
## OLLAMA_HOST=127.0.0.1:11434 godot --headless --path . -s tests/live_chat.gd

var o: Ollama
var tokens := 0
var model := ""


func _init() -> void:
	o = Ollama.new()
	root.add_child.call_deferred(o)
	o.models_listed.connect(func(tags: Array) -> void:
		model = Models.pick(tags, "")
		print("model: ", model)
		if model.is_empty():
			quit(1)
			return
		var pet := Slime.new()
		var system := Conversation.system_prompt(pet.pet_name, pet.description, Personality.line("Cheerful"))
		pet.free()
		o.chat(model, [{"role": "user", "content": "What are you, and what's your name?"}], system))
	o.token.connect(func(t: String) -> void:
		tokens += 1
		printraw(t))
	o.finished.connect(func() -> void:
		print("\n[done, %d tokens]" % tokens)
		quit(0 if tokens > 0 else 1))
	o.failed.connect(func(m: String) -> void:
		print("\n[failed] ", m)
		quit(1))
	(func() -> void: o.list_models()).call_deferred()
	create_timer(120).timeout.connect(func() -> void:
		print("timeout")
		quit(1))
