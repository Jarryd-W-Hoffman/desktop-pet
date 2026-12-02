extends SceneTree
## Headless tests: godot --headless --path . -s tests/run_tests.gd

var checks := 0
var failures := 0


func check(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		printerr("FAIL: ", what)


func _init() -> void:
	test_scripts_compile()
	test_pets()
	test_customise()
	test_pet_name()
	test_autostart()
	test_strokes()
	test_personality()
	test_day_time()
	test_chase()
	test_attachment()
	test_markup()
	test_chat_store()
	test_reminders()
	test_palette()
	test_screens()
	test_xwin()
	test_speech()
	test_sentence_stream()
	test_system_state()
	test_memories()
	test_wearing()
	test_ndjson()
	test_models()
	test_conversation()
	test_passthrough()
	print("%d checks, %d failed" % [checks, failures])
	if failures == 0:
		print("ALL TESTS PASSED")
	quit(1 if failures > 0 else 0)


func test_scripts_compile() -> void:
	for path in ["res://scripts/main.gd", "res://scripts/pet.gd", "res://scripts/slime.gd", "res://scripts/chat_panel.gd", "res://scripts/ollama.gd"]:
		var script: GDScript = load(path)
		check(script != null and script.can_instantiate(), path + " compiles")


## Every pet builds, poses in every mood, facing either way, at every size, and stays
## inside the bounds the window uses for clicks and passthrough.
func test_pets() -> void:
	var main: GDScript = load("res://scripts/main.gd")
	var pets: Dictionary = main.get_script_constant_map().PETS
	check(not pets.is_empty(), "at least one pet")
	for kind: String in pets:
		var probe: Pet = (load(pets[kind]) as GDScript).new()
		check(not probe.outline_points().is_empty(), kind + " reports its outline, so the bounds checks cover it")
		probe.free()
	for kind: String in pets:
		var pet: Pet = (load(pets[kind]) as GDScript).new()
		check(pet != null, kind + " builds")
		check(pet._body.get_parent() == pet, kind + " calls super() in _init, so its layers are in the scene")
		check(pet.pet_name != "Pet" and pet.description != "a small creature.", kind + " has its own name and description")
		root.add_child(pet)
		for size in [0.95, 1.15, 1.5]:
			pet.pet_scale = size
			var bounds := pet.local_bounds().grow(1.0)
			for f in [1.0, -1.0]:
				pet.facing = f
				for m in Pet.Mood.values():
					pet.mood = m
					for step in 12:
						pet._process(0.07)
					var out := _out_of(pet, bounds)
					check(out == 0, "%s %s at %.2f facing %d stays in bounds (%d points out)" % [kind, Pet.Mood.keys()[m], size, f, out])
			# Dragged as fast as it goes in every direction, held by the top or the middle.
			for m in [Pet.Mood.HELD, Pet.Mood.FALL]:
				pet.mood = m
				for grab_y in [-0.95, -0.5]:
					pet.grab(Vector2(0, grab_y * 90.0 * size))
					for i in 8:
						pet._lag = Vector2.from_angle(TAU * i / 8.0) * Pet.LAG_MAX * size
						pet._lag_v = Vector2.ZERO
						pet._process(0.0)
						var out := _out_of(pet, bounds)
						check(out == 0, "%s dragged %s (grab %.2f, %s) at %.2f stays in bounds (%d out)" % [kind, pet._lag.round(), grab_y, Pet.Mood.keys()[m], size, out])
				pet.let_go()
				for i in 200:
					pet._process(1.0 / 60.0)
				check(pet._lag == Vector2.ZERO, "%s springs back after being let go" % kind)
			check(pet.local_bounds().encloses(pet.click_rect()), "%s click area is inside its bounds" % kind)
			# A full squish, all the way through the splat, hold and spring back.
			for m in [Pet.Mood.IDLE, Pet.Mood.HELD, Pet.Mood.HAPPY]:
				pet.mood = m
				pet.squish(1.0)
				var reported := false
				var flattest := 0.0
				var tallest := 0.0
				for step in 60:
					pet._process(1.0 / 40.0)
					flattest = maxf(flattest, pet._squish)
					tallest = minf(tallest, pet._squish)
					var out := _out_of(pet, bounds)
					if out > 0 and not reported:
						reported = true
						check(false, "%s squish in %s at %.2f, step %d: %d points out" % [kind, Pet.Mood.keys()[m], size, step, out])
				check(flattest > 0.9 and tallest < -0.3, "%s squishes flat (%.2f) and springs back tall (%.2f)" % [kind, flattest, tallest])
				check(absf(pet._squish) < 0.05, "%s settles after a squish (%.2f)" % [kind, pet._squish])
		pet.free()


func _check_bounce(pet: Pet, kind: String) -> void:
	pet.mood = Pet.Mood.IDLE
	pet.bounce()
	var peak := 0.0
	var bounds := pet.local_bounds().grow(1.0)
	var out := 0
	for step in 60:
		pet._process(1.0 / 60.0)
		peak = minf(peak, pet._jump)
		out += _out_of(pet, bounds)
	check(peak < -40.0 and pet._jump == 0.0 and out == 0, "%s bounces up (%.0f px), lands, and stays in bounds (%d out)" % [kind, peak, out])


## How many of the pet's outline points are outside `bounds`.
func _out_of(pet: Pet, bounds: Rect2) -> int:
	var out := 0
	for p in pet.outline_points():
		if not bounds.has_point(p):
			out += 1
	return out


func test_ndjson() -> void:
	var a := '{"message":{"content":"Hel"}}\n{"message":{"content":"lo'.to_utf8_buffer()
	var res := Ndjson.feed(PackedByteArray(), a)
	check(res[0].size() == 1 and res[0][0].message.content == "Hel", "first full line parsed")
	res = Ndjson.feed(res[1], '"}}\n\n'.to_utf8_buffer())
	check(res[0].size() == 1 and res[0][0].message.content == "lo", "line split across chunks")
	check(res[1].is_empty(), "nothing left over")

	# A multibyte character split mid-sequence must survive.
	var bytes := '{"message":{"content":"café 🐦"}}\n'.to_utf8_buffer()
	var cut := bytes.size() - 6
	res = Ndjson.feed(PackedByteArray(), bytes.slice(0, cut))
	check(res[0].is_empty(), "no line until newline")
	res = Ndjson.feed(res[1], bytes.slice(cut))
	check(res[0][0].message.content == "café 🐦", "utf-8 split across chunks")

	check(Ndjson.flush('{"done":true}'.to_utf8_buffer())[0].done == true, "flush trailing line")
	check(Ndjson.flush("not json".to_utf8_buffer()).is_empty(), "garbage skipped")
	check(Ndjson.feed(PackedByteArray(), "[1,2]\n".to_utf8_buffer())[0].is_empty(), "non-object skipped")


func test_models() -> void:
	var tags := [
		{"name": "qwen3.5:latest", "size": 6_000_000_000, "capabilities": ["completion", "thinking"]},
		{"name": "kimi-k2.7-code:cloud", "size": 388, "capabilities": ["completion"]},
		{"name": "nomic-embed-text:latest", "size": 200_000_000, "capabilities": ["embedding"]},
		{"name": "qwen2.5:1.5b", "size": 900_000_000},
	]
	check(Models.chat_models(tags).size() == 3, "embedding model dropped")
	check(Models.pick(tags, "") == "qwen2.5:1.5b", "smallest local model by default")
	check(Models.pick(tags, "qwen3.5:latest") == "qwen3.5:latest", "saved model kept")
	check(Models.pick(tags, "gone:7b") == "qwen2.5:1.5b", "missing saved model falls back")
	check(Models.pick([tags[1]], "") == "kimi-k2.7-code:cloud", "cloud only as last resort")
	check(Models.pick([], "x") == "", "nothing installed")


## Every pet's colours and name: each colour recolours it and tells the model, and a
## renamed pet introduces itself by its new name.
func test_customise() -> void:
	var main: GDScript = load("res://scripts/main.gd")
	var pets: Dictionary = main.get_script_constant_map().PETS
	for kind: String in pets:
		var pet: Pet = (load(pets[kind]) as GDScript).new()
		check(pet.pet_name == pet.default_name and pet.default_name != "Pet", kind + " starts with its own name")
		var names := pet.colors()
		check(not names.is_empty() and pet.color == names[0], kind + " starts in its default colour")
		var seen := {}
		var descriptions := {}
		for c in names:
			pet.color = c
			check(pet.color == c, "%s can be %s" % [kind, c])
			descriptions[pet.description] = true
			if pet is Slime:
				var s := pet as Slime
				var look := [s._light, s._base, s._deep]
				check(not seen.has(look), "%s %s has its own palette" % [kind, c])
				seen[look] = true
				var word: String = s.palettes()[c].word
				check(pet.description.contains(word), "%s %s is described as %s" % [kind, c, word])
				check(s._light.get_luminance() > s._base.get_luminance() and s._base.get_luminance() > s._deep.get_luminance(), "%s %s shades from light to deep" % [kind, c])
		check(descriptions.size() == names.size(), kind + " describes each colour differently")
		_check_bounce(pet, kind)
		if pet is Slime:
			var sl := pet as Slime
			for wear in pet.accessories():
				pet.accessory = wear
				var out := 0
				var bounds := pet.local_bounds().grow(1.0)
				for size in [0.95, 1.5]:
					pet.pet_scale = size
					for m in Pet.Mood.values():
						pet.mood = m
						for step in 6:
							pet._process(0.07)
						for shape: Dictionary in sl._accessory_shapes():
							for p: Vector2 in shape.pts:
								if not bounds.has_point(sl._xf(p)):
									out += 1
				check(out == 0, "%s wearing %s stays in bounds in every mood (%d out)" % [kind, wear, out])
				check(not sl._accessory_shapes().is_empty(), "%s %s draws something" % [kind, wear])
			pet.color = "#3366ff"
			check(pet.color == "#3366ff" and sl.description.contains("blue"), "%s can be any colour, and knows it (%s)" % [kind, sl.description.get_slice(",", 2)])
			pet.color = "#zzzzzz"
			check(pet.color == pet.colors()[0], "a bad colour falls back")
			pet.accessory = "Crown"
			check(pet.accessory == "", "an unknown accessory means none")
			pet.pet_scale = 1.15
		pet.color = "Tartan"
		check(pet.color == names[0], kind + " falls back to its default colour for an unknown one")
		pet.pet_name = "Bubbles"
		check(Conversation.system_prompt(pet.pet_name, pet.description).begins_with("You are Bubbles, a "), kind + " introduces itself by its new name")
		pet.free()


func test_pet_name() -> void:
	check(PetName.clean("  Bubbles ") == "Bubbles", "name trimmed")
	check(PetName.clean("Sir\n  Wobbles\tIII") == "Sir Wobbles III", "line breaks and runs of spaces squashed")
	check(PetName.clean("   ") == "", "blank name means the default")
	check(PetName.clean("x".repeat(40)).length() == PetName.MAX_LENGTH, "long names cut short")
	check(PetName.clean("Mochi Mochi Mochi Mochi Mochi") == "Mochi Mochi Mochi Mochi", "no trailing space after cutting")


func test_autostart() -> void:
	check(Autostart.path("", "/home/u") == "/home/u/.config/autostart/desktop-pet.desktop", "autostart in ~/.config")
	check(Autostart.path("/x/cfg", "/home/u") == "/x/cfg/autostart/desktop-pet.desktop", "autostart honours XDG_CONFIG_HOME")
	var e := Autostart.entry("/opt/godot", "/home/u/My Pets/perch", "127.0.0.1:11436")
	check(e.begins_with("[Desktop Entry]\n") and e.contains("\nType=Application\n"), "desktop entry header")
	check(e.contains('\nExec=env OLLAMA_HOST=127.0.0.1:11436 /opt/godot --path "/home/u/My Pets/perch"\n'), "exec keeps OLLAMA_HOST and quotes paths with spaces")
	check(Autostart.entry("/opt/pet", "", "").contains("\nExec=/opt/pet\n"), "exported build runs on its own")
	check(Autostart.quote('a"b$c') == '"a\\"b\\$c"', "quotes and escapes")
	check(Autostart.quote("100%") == "100%%", "percent doubled")


func test_strokes() -> void:
	var st := Strokes.new()
	var t := 0.0
	for i in 60: # slowly: one sweep each way per second
		t += 1.0 / 30.0
		st.feed(sin(t * TAU) * 40.0, t)
	check(st.count(t) >= 2 and st.count(t) < 5, "slow strokes are petting (%d)" % st.count(t))
	for i in 30: # fast: four a second
		t += 1.0 / 30.0
		st.feed(sin(t * TAU * 4.0) * 40.0, t)
	check(st.count(t) >= 5, "fast strokes are tickling (%d)" % st.count(t))
	var still := Strokes.new()
	for i in 60:
		still.feed(100.0 + sin(i * 2.0) * 3.0, i / 30.0) # a jittery but still hand
	check(still.count(2.0) == 0, "jitter isn't a stroke")
	check(st.count(t + 2.0) == 0, "strokes fade after a while")


func test_personality() -> void:
	for n: String in Personality.NAMES:
		check(Personality.LINES.has(n) and Personality.HELLOS.has(n), n + " has a prompt line and a greeting")
		check(Personality.hello(n, "Bubbles").contains("Bubbles"), n + " greeting names the pet")
	check(Personality.pick("Grumpy") == "Cheerful", "unknown personality is cheerful")
	var p := Conversation.system_prompt("Bubbles", "a jelly slime.", Personality.line("Sarcastic"))
	check(p.begins_with("You are Bubbles, a jelly slime.\nYour personality: playfully sarcastic") and p.contains("speech bubble"), "personality goes after who it is")
	check(not Conversation.system_prompt("M", "x.").contains("\n\n"), "no blank line without a personality")
	var s := Slime.new()
	check(not s.description.contains("cheerful"), "the slime's description leaves personality to the preset")
	s.free()


func test_day_time() -> void:
	check(DayTime.period(5) == "morning" and DayTime.period(11) == "morning", "morning is 5 to 12")
	check(DayTime.period(12) == "afternoon" and DayTime.period(17) == "evening" and DayTime.period(22) == "night" and DayTime.period(3) == "night", "afternoon, evening, night")
	check(DayTime.greeting(8) == "Good morning!" and DayTime.greeting(23) == "You're up late!", "greetings")
	check(DayTime.sleep_after(23) < DayTime.sleep_after(19) and DayTime.sleep_after(19) < DayTime.sleep_after(10), "sleepier later in the day")
	check(DayTime.sleepy(22) and DayTime.sleepy(2) and not DayTime.sleepy(14), "yawns at night")
	var d := DayTime.describe({"year": 2026, "month": 12, "day": 2, "weekday": 3, "hour": 21, "minute": 4})
	check(d == "It's Wednesday 2 December 2026, 9:04 pm (evening).", "describes the time: " + d)
	check(DayTime.describe({"year": 2026, "month": 1, "day": 1, "weekday": 4, "hour": 0, "minute": 30}).contains("12:30 am (night)"), "midnight is 12 am")


func test_chase() -> void:
	check(Chase.tempting(200.0, 100.0, 900.0), "a fast pointer nearby and low is tempting")
	check(not Chase.tempting(200.0, 100.0, 200.0), "a slow pointer isn't")
	check(not Chase.tempting(900.0, 100.0, 900.0), "a far-off pointer isn't")
	check(not Chase.tempting(200.0, 800.0, 900.0), "a pointer high up the screen isn't")
	check(not Chase.tempting(200.0, -10.0, 900.0), "a pointer below the floor (on the panel) isn't")
	check(Chase.SPEED > 70.0, "chasing is faster than walking")


func test_attachment() -> void:
	check(Attachment.kind("notes.md", "# Hi\nthere".to_utf8_buffer()) == "text", "markdown is text")
	check(Attachment.kind("main.gd", "func f():\n\tpass ✓".to_utf8_buffer()) == "text", "code with unicode is text")
	check(Attachment.kind("photo.JPG", PackedByteArray([255, 216, 255])) == "image", "jpg is an image")
	check(Attachment.kind("paper", "%PDF-1.7".to_ascii_buffer()) == "pdf", "a PDF by its header")
	check(Attachment.kind("a.bin", PackedByteArray([1, 0, 2])) == "other", "NUL bytes mean binary")
	check(Attachment.kind("a.dat", PackedByteArray([0xff, 0xfe, 0xfd])) == "other", "invalid UTF-8 is binary")
	var p := Attachment.prompt("n.txt", "hello", "Summarise it.")
	check(p.begins_with("Here's a file called n.txt:\n```\nhello\n```\nSummarise it."), "file prompt fences the text")
	var long := Attachment.prompt("big.txt", "x".repeat(10000), "Go.")
	check(long.contains("first 6000 characters") and long.length() < 6200, "long files are cut, and it says so")
	check(not Attachment.prompt("f", "a ``` b", "Go.").contains("a ``` b"), "fences inside the file can't break out")
	var c := Attachment.clipboard_prompt("TypeError: x is undefined")
	check(c.begins_with("Here's some text I copied:\n```\nTypeError") and c.contains("how to fix it"), "clipboard prompt")
	check(Attachment.snippet("  first line\nsecond") == "first line", "snippet is the first line")
	check(Attachment.snippet("x".repeat(80)).length() == 40 and Attachment.snippet("x".repeat(80)).ends_with("…"), "long snippets are cut")
	check(Attachment.label("n.txt", "Summarise it.") == "File: n.txt · Summarise it.", "bubble label")


func test_markup() -> void:
	var code := "[bgcolor=#f1e6d0][code]%s[/code][/bgcolor]"
	check(Markup.reply("Try ```python\nx = int(y)\n``` then.") == "Try " + code % "x = int(y)" + " then.", "fenced code, language dropped")
	check(Markup.reply("Use `ls -la` here") == "Use " + code % "ls -la" + " here", "inline code")
	check(Markup.reply("a **big** deal") == "a [b]big[/b] deal", "bold")
	check(Markup.reply("x[0] and [b]") == "x[lb]0] and [lb]b]", "brackets can't inject BBCode")
	check(Markup.reply("Streaming ```\nprint(1") == "Streaming " + code % "print(1", "an unclosed fence runs to the end")
	check(Markup.reply("a lone ` tick") == "a lone ` tick", "a lone backtick stays")
	check(Markup.reply("2 ** 3 is 8") == "2 ** 3 is 8", "lone stars stay")


func test_chat_store() -> void:
	var hist := [
		{"role": "user", "content": "Here's a file…long…", "shown": "File: notes.txt · Summarise it."},
		{"role": "assistant", "content": "It's about a standup."},
		{"role": "user", "content": "What's this?", "images": ["AAAA"]},
	]
	var saved := ChatStore.saveable(hist)
	check(saved[0].shown == "File: notes.txt · Summarise it." and saved[0].content.begins_with("Here's a file"), "shown and real text both saved")
	check(not saved[2].has("images") and saved[2].shown.contains("picture not saved"), "pictures aren't saved")
	check(ChatStore.title(hist) == "File: notes.txt · Summarise it.", "title from what you first saw")
	check(ChatStore.title([]) == "New chat", "empty chat title")
	var recent: Array = []
	for i in 12:
		recent = ChatStore.remember(recent, ChatStore.make(str(i), "Slime", [{"role": "user", "content": "q%d" % i}], "2026-12-02T10:00:00"))
	check(recent.size() == ChatStore.MAX_RECENT and recent[0].id == "11", "newest first, at most ten")
	recent = ChatStore.remember(recent, ChatStore.make("5", "Slime", [{"role": "user", "content": "again"}], "2026-12-02T11:00:00"))
	check(recent[0].id == "5" and recent.filter(func(c: Dictionary) -> bool: return c.id == "5").size() == 1, "reopened chat moves to the front, once")
	check(ChatStore.remember([], ChatStore.make("x", "Slime", [], "")).is_empty(), "empty chats aren't kept")
	check(ChatStore.parse("not json").current.is_empty() and ChatStore.parse("").recent.is_empty(), "broken or missing file is fine")
	check(ChatStore.parse('{"recent": [1, {"messages": []}]}').recent.size() == 1, "junk entries skipped")
	check(ChatStore.short_date("2026-12-02T15:04:05") == "2 Dec", "short date")
	var body: Dictionary = JSON.parse_string(Conversation.body("m", [{"role": "user", "content": "real", "shown": "short"}], "sys"))
	check(not body.messages[1].has("shown") and body.messages[1].content == "real", "the model gets the real text, not the bubble's")


func test_reminders() -> void:
	var now := {"hour": 14, "minute": 0, "second": 0}
	check(Reminders.due_from({"in_minutes": 20}, 1000.0, now) == 2200.0, "in 20 minutes")
	check(Reminders.due_from({"in_minutes": "5"}, 0.0, now) == 300.0, "minutes as a string")
	check(Reminders.due_from({"in_minutes": -3}, 0.0, now) < 0.0 and Reminders.due_from({}, 0.0, now) < 0.0, "nonsense is refused")
	check(Reminders.due_from({"at": "15:30"}, 0.0, now) == 5400.0, "at a later time today")
	check(Reminders.due_from({"at": "9am"}, 0.0, now) == 19.0 * 3600.0, "a time that's passed means tomorrow")
	check(Reminders.parse_time("3:30 pm") == [15, 30] and Reminders.parse_time("12am") == [0, 0] and Reminders.parse_time("12pm") == [12, 0], "12-hour times")
	check(Reminders.parse_time("25:00").is_empty() and Reminders.parse_time("soon").is_empty() and Reminders.parse_time("13pm").is_empty(), "not times")
	var list := Reminders.add([], "b", 500.0, "later")
	list = Reminders.add(list, "a", 100.0, " sooner ")
	check(list[0].id == "a" and list[0].text == "sooner", "kept in order, text trimmed")
	var parts := Reminders.split_due(list, 200.0)
	check(parts[0].size() == 1 and parts[1].size() == 1 and parts[1][0].id == "b", "due ones split off")
	check(Reminders.describe({"due": 1200.0}, 0.0) == "in 20 min" and Reminders.describe({"due": 3900.0}, 0.0) == "in 1 h 5 min", "describes when")
	var c := Reminders.cancel(list, "LATER")
	check(c[0].size() == 1 and c[1].size() == 1, "cancel by words, ignoring case")
	check(Reminders.cancel(list, "")[0].is_empty(), "empty words cancel nothing")
	check(Reminders.parse("[{\"id\": \"x\", \"due\": 5, \"text\": \"hi\"}, 3, {\"text\": \"no due\"}]").size() == 1 and Reminders.parse("{oops").is_empty(), "saved list read safely")
	var names := Reminders.tools().map(func(t: Dictionary) -> String: return t.function.name)
	check(names == ["set_reminder", "list_reminders", "cancel_reminder"], "three tools")
	var body: Dictionary = JSON.parse_string(Conversation.body("m", [{"role": "user", "content": "hi"}], "s", Reminders.tools()))
	check(body.tools.size() == 3 and not JSON.parse_string(Conversation.body("m", [], "s")).has("tools"), "tools only when given")
	var raw: Array = JSON.parse_string('[{"function": {"index": 0, "name": "set_reminder", "arguments": {"in_minutes": 2}}}, {"function": {"name": "x", "arguments": "{\\"a\\": 1}"}}, 7]')
	var clean := Conversation.clean_tool_calls(raw)
	check(clean.size() == 3 and not clean[0].function.has("index") and clean[0].function.arguments.in_minutes == 2, "tool calls go back as name and arguments only")
	check(clean[1].function.arguments.a == 1 and clean[2].function.name == "", "string arguments parsed, junk tolerated")
	check(ChatStore.saveable([{"role": "user", "content": "q"}, {"role": "assistant", "content": "", "tool_calls": []}, {"role": "tool", "content": "ok"}, {"role": "assistant", "content": "Done!"}]).size() == 2, "tool steps aren't saved")


func test_palette() -> void:
	check(Palette.word(Color("ff2a2a")) == "bright red" and Palette.word(Color("2a6cff")) == "bright blue", "bright colours")
	check(Palette.word(Color("c8b4e6")) == "pale purple" and Palette.word(Color("1a3d1a")) == "deep green", "pale and deep")
	check(Palette.word(Color("eeeeee")) == "silvery-white" and Palette.word(Color("777777")) == "grey", "greys")
	check(Palette.word(Color("ff66b2")).ends_with("pink") and Palette.word(Color("33ccbb")).ends_with("teal"), "pink and teal")
	for hex in ["ff0000", "00ff88", "222244", "ffffff", "ffe066"]:
		var p := Palette.from_color(Color(hex))
		check(p.light.get_luminance() > p.base.get_luminance() and p.base.get_luminance() > p.deep.get_luminance(), "#%s shades light to deep" % hex)
	check(Palette.from_color(Color("ff77aa")).blush != Palette.from_color(Color("77aaff")).blush, "pink jelly gets deeper blush")


func test_screens() -> void:
	# A laptop with a taller monitor to its right, and one above it that doesn't touch the side.
	var screens := [Rect2i(0, 300, 1920, 1050), Rect2i(1920, 0, 2560, 1400), Rect2i(0, -1080, 1920, 1080)]
	check(Screens.at(screens, Vector2(100, 900)) == 0 and Screens.at(screens, Vector2(3000, 500)) == 1, "the screen under a point")
	check(Screens.at(screens, Vector2(5000, 500)) == 1, "off every screen: the nearest")
	check(Screens.at([], Vector2.ZERO) == -1, "no screens")
	check(Screens.beside(screens, 0, 1) == 1 and Screens.beside(screens, 1, -1) == 0, "side by side")
	check(Screens.beside(screens, 0, -1) == -1 and Screens.beside(screens, 2, 1) == -1, "nothing beside")


func test_xwin() -> void:
	check(XWin.parse_ids("_NET_CLIENT_LIST_STACKING(WINDOW): window id # 0x1600007, 0x2a00003") == PackedStringArray(["0x1600007", "0x2a00003"]), "window ids")
	check(XWin.parse_ids("_NET_ACTIVE_WINDOW(WINDOW): window id # 0x0").is_empty(), "no active window")
	check(XWin.parse_ids("").is_empty() and XWin.parse_ids("_NET_CLIENT_LIST_STACKING:  not found.").is_empty(), "no xprop")
	var geo := XWin.parse_geometry("""
  Absolute upper-left X:  2706
  Absolute upper-left Y:  1128
  Relative upper-left X:  0
  Width: 722
  Height: 1176
  Map State: IsViewable
""")
	check(geo.rect == Rect2i(2706, 1128, 722, 1176) and geo.viewable, "geometry")
	check(not XWin.parse_geometry("xwininfo: error: No such window").viewable, "a closed window")
	check(not XWin.parse_geometry("  Absolute upper-left X:  1\n  Absolute upper-left Y:  2\n  Width: 3\n  Height: 4\n  Map State: IsUnMapped").viewable, "a minimised window")
	check(XWin.parse_extents("_NET_FRAME_EXTENTS(CARDINAL) = 0, 0, 37, 0") == [0, 0, 37, 0], "frame extents")
	check(XWin.parse_extents("_GTK_FRAME_EXTENTS:  not found.") == [0, 0, 0, 0], "no extents")
	check(XWin.visible_rect(Rect2i(100, 137, 800, 600), [0, 0, 37, 0], [0, 0, 0, 0]) == Rect2i(100, 100, 800, 637), "a title bar counts")
	check(XWin.visible_rect(Rect2i(100, 100, 800, 600), [0, 0, 0, 0], [20, 20, 15, 25]) == Rect2i(120, 115, 760, 560), "GTK shadows don't")
	var usable := Rect2i(0, 0, 1920, 1050)
	check(XWin.sittable(Rect2i(300, 400, 900, 500), usable), "a normal window")
	check(not XWin.sittable(Rect2i(300, 400, 120, 500), usable), "too narrow")
	check(not XWin.sittable(Rect2i(0, 0, 1920, 1050), usable), "maximised: no room above")
	check(not XWin.sittable(Rect2i(300, 1020, 900, 500), usable), "almost off the bottom")
	var wins := [
		{"id": "a", "rect": Rect2i(300, 400, 900, 500), "viewable": true, "normal": true, "own": false},
		{"id": "b", "rect": Rect2i(200, 300, 700, 500), "viewable": true, "normal": true, "own": false},
		{"id": "me", "rect": Rect2i(200, 300, 700, 500), "viewable": true, "normal": true, "own": true},
		{"id": "dock", "rect": Rect2i(200, 600, 700, 50), "viewable": true, "normal": false, "own": false},
	]
	check(XWin.pick(wins, usable, "a") == 0, "the active window first")
	check(XWin.pick(wins, usable, "me") == 1, "else the topmost that isn't us or a dock")
	check(XWin.pick([wins[2], wins[3]], usable, "") == -1, "nothing to sit on")


func test_wearing() -> void:
	check(Conversation.wearing("Top hat") == "You're wearing a top hat.", "a top hat")
	check(Conversation.wearing("Glasses") == "You're wearing glasses.", "glasses")
	check(Conversation.wearing("Leaf").contains("sprout"), "the sprout grows, it isn't worn")


## Feeds `text` to a SentenceStream in `step`-character pieces; returns every sentence said.
func _stream(text: String, step: int) -> PackedStringArray:
	var st := SentenceStream.new()
	var out := PackedStringArray()
	var i := 0
	while i < text.length():
		out.append_array(st.feed(text.substr(i, step)))
		i += step
	out.append_array(st.flush())
	return out


func test_sentence_stream() -> void:
	var st := SentenceStream.new()
	check(st.feed("Sure! I can ").size() == 1 and st.feed("help with that").is_empty(), "speaks at the first full stop, waits for the next")
	check(st.flush() == PackedStringArray(["I can help with that"]), "the end of the reply flushes what's left")
	for step in [1, 3, 7, 1000]:
		var said := _stream("Pi is 3.14 or so. Neat, right? Here:\n```py\nprint(3.14)\n```\nThat's it!", step)
		check(said == PackedStringArray(["Pi is 3.14 or so.", "Neat, right?", "Here:", SentenceStream.CODE_NOTE, "That's it!"]), "sentences and code, %d characters at a time (%s)" % [step, said])
	check(_stream("Use `ls -la` to see **all** files 🙂. Done.", 2) == PackedStringArray(["Use ls -la to see all files.", "Done."]), "markup and emoji go")
	check(_stream("- one\n- two\n", 4) == PackedStringArray(["one", "two"]), "list items are sentences")
	check(_stream("```\nunclosed code", 3) == PackedStringArray([SentenceStream.CODE_NOTE]), "an unclosed code block isn't read")
	check(_stream("...\n🙂\n", 2).is_empty(), "nothing sayable, nothing said")
	var long := _stream("This sentence is about forty characters. ".repeat(40), 9)
	var chars := 0
	for x in long:
		chars += x.length()
	check(long[-1] == SentenceStream.REST_NOTE and chars < Speech.MAX_SPOKEN + 60, "long replies stop with a note (%d characters)" % chars)


func test_system_state() -> void:
	var names := SystemState.mpris_names("(['org.freedesktop.DBus', ':1.4', 'org.mpris.MediaPlayer2.spotify', 'org.mpris.MediaPlayer2.firefox.instance_1_42'],)")
	check(names == PackedStringArray(["org.mpris.MediaPlayer2.spotify", "org.mpris.MediaPlayer2.firefox.instance_1_42"]), "finds MPRIS players")
	check(SystemState.playback("(<'Playing'>,)") == "Playing" and SystemState.playback("") == "", "playback status")
	var meta := "(<{'mpris:trackid': <'/x'>, 'xesam:artist': <['Daft Punk', 'Other']>, 'xesam:title': <\"Harder, Better, Don't Stop\">}>,)"
	check(SystemState.track(meta) == "Daft Punk – Harder, Better, Don't Stop", "track with artist, double-quoted title (%s)" % SystemState.track(meta))
	check(SystemState.track("(<{'xesam:title': <'Just a title'>}>,)") == "Just a title", "title only")
	check(SystemState.track("(<{}>,)") == "", "no metadata")
	var bat := SystemState.battery([
		{"name": "ADP1", "type": "Mains", "scope": "", "capacity": "", "status": ""},
		{"name": "hid-mouse", "type": "Battery", "scope": "Device", "capacity": "0", "status": "Unknown"},
		{"name": "BAT0", "type": "Battery", "scope": "", "capacity": "91", "status": "Charging"}])
	check(bat == {"percent": 91, "charging": true}, "the laptop battery, not the mouse (%s)" % bat)
	check(SystemState.battery([{"type": "Battery", "capacity": "15", "status": "Discharging"}]).charging == false, "discharging")
	check(SystemState.battery([]).is_empty(), "desktop: no battery")
	check(is_equal_approx(SystemState.load_per_core("4.00 1.38 1.22 1/2147 39", 8), 0.5), "load per core")
	check(SystemState.load_per_core("", 8) == 0.0, "no loadavg")
	check(SystemState.busy(false, 0.95) and not SystemState.busy(false, 0.8) and SystemState.busy(true, 0.8) and not SystemState.busy(true, 0.5), "busy has a gap so it doesn't flicker")
	var base := SystemState.empty()
	base.battery = 80
	var a := base.duplicate()
	a.music = true
	a.track = "A"
	check(SystemState.events(base, a) == PackedStringArray(["music_on"]), "music starts")
	var b := a.duplicate()
	b.track = "B"
	check(SystemState.events(a, b) == PackedStringArray(["track_changed"]), "next track")
	check(SystemState.events(b, base) == PackedStringArray(["music_off"]), "music stops")
	var low := base.duplicate()
	low.battery = 19
	check(SystemState.events(base, low) == PackedStringArray(["battery_low"]), "battery low once")
	var lower := low.duplicate()
	lower.battery = 17
	check(SystemState.events(low, lower).is_empty(), "not again as it keeps falling")
	var crit := low.duplicate()
	crit.battery = 9
	check(SystemState.events(lower, crit) == PackedStringArray(["battery_critical"]), "critical")
	var plugged := crit.duplicate()
	plugged.charging = true
	check(SystemState.events(crit, plugged) == PackedStringArray(["plugged_in"]), "plugged in")
	check(SystemState.events(SystemState.empty(), low) == PackedStringArray(["battery_low"]), "already low at start: says so once")
	check(SystemState.tired(low) and not SystemState.tired(plugged) and not SystemState.tired(SystemState.empty()), "tired on low battery only")
	var busy := base.duplicate()
	busy.busy = true
	check(SystemState.events(base, busy) == PackedStringArray(["busy_on"]) and SystemState.events(busy, base) == PackedStringArray(["busy_off"]), "busy on and off")
	check(SystemState.describe(SystemState.empty()) == "", "nothing to describe")
	check(SystemState.describe(a) == "On the user's computer right now: music is playing (A), the battery is at 80% and draining.", "describe (%s)" % SystemState.describe(a))


func test_memories() -> void:
	var r := Memories.add([], "  Their name is Sam. ", 100)
	check(r[1] == "saved" and r[0] == [{"text": "Their name is Sam", "at": 100}], "saves, trimmed")
	check(Memories.add(r[0], "their name is sam", 200)[1] == "already known", "no duplicates")
	check(Memories.add(r[0], "   ", 200)[1] == "empty" and Memories.add(r[0], "x".repeat(201), 200)[1] == "too long", "empty and too long")
	var many: Array = []
	for i in Memories.MAX + 3:
		many = Memories.add(many, "fact %d" % i, i)[0]
	check(many.size() == Memories.MAX and many[0].text == "fact 3", "oldest go past the limit")
	var list: Array = Memories.add(Memories.add(r[0], "They're learning Spanish", 1)[0], "They love Spanish food", 2)[0]
	var f := Memories.forget(list, "spanish.")
	check(f[0].size() == 2 and f[1].size() == 1, "forget removes every match")
	check(Memories.forget(list, " ")[0].is_empty(), "forget with no words forgets nothing")
	var loose := Memories.forget(Memories.add([], "They are learning to play the cello", 0)[0], "playing the cello")
	check(loose[0].size() == 1, "forget matches loosely when there's no exact match")
	check(Memories.forget(list, "the user")[0].is_empty(), "small words alone match nothing")
	check(Memories.forget(list, "piano")[0].is_empty(), "unrelated words match nothing")
	check(Memories.describe([]) == "", "nothing remembered, no prompt")
	check(Memories.describe(r[0]).ends_with("\n- Their name is Sam"), "prompt lists them")
	check(Memories.parse(JSON.stringify(list)) == list and Memories.parse("{oops").is_empty() and Memories.parse("[1, {\"text\": 2}]").is_empty(), "parse round trip, tolerates junk")
	check(Memories.facts_from({"facts": ["a", " ", "b "]}) == PackedStringArray(["a", "b"]), "facts from a list")
	check(Memories.facts_from({"facts": "[\"a\", \"b\"]"}) == PackedStringArray(["a", "b"]) and Memories.facts_from({"fact": "a"}) == PackedStringArray(["a"]) and Memories.facts_from({}).is_empty(), "facts sent as a string, or as fact")
	check(Memories.mentions_self("Hi! My name's Sam") and Memories.mentions_self("i'm learning the cello") and Memories.mentions_self("I love jazz"), "notices things said about yourself")
	check(not Memories.mentions_self("What's a good snack?") and not Memories.mentions_self("Mystery novels are fun") and not Memories.mentions_self("Write a haiku about Myanmar"), "and not other messages")
	var msg := "Hi! My name's Sam, and my cat Biscuit hates mornings."
	var got := Memories.extracted_facts({"facts": ["The user's name is Sam.", "The user has a cat named Biscuit", "The user's name is Priya", "Priya has a cat", "The user is tired today", "The user is in the process of cooking pasta", "The user may like cats", "The user enjoys music", ""]}, msg)
	check(got == PackedStringArray(["The user's name is Sam", "The user has a cat named Biscuit"]), "only facts grounded in the message (%s)" % got)
	check(Memories.extracted_facts(null, msg).is_empty() and Memories.extracted_facts([1], msg).is_empty(), "junk answers give nothing")
	var em := Memories.extract_messages("hello")
	check(em[0].role == "system" and em[-1] == {"role": "user", "content": "hello"} and em.size() == 2 + Memories.EXTRACT_EXAMPLES.size() * 2, "extraction messages: rules, examples, then the message")
	var said := ["The user's name is Sam", "The user is learning chess", "The user has a cat", "The user lives in Leeds", "The user hates mornings", "The user studies law", "The user watches anime", "Sam plays golf"].map(Memories.shown)
	check(said == ["Your name is Sam", "You're learning chess", "You have a cat", "You live in Leeds", "You hate mornings", "You study law", "You watch anime", "Sam plays golf"], "memories said to you (%s)" % [said])
	var names := Memories.tools().map(func(t: Dictionary) -> String: return t.function.name)
	check(names == ["remember", "forget"], "tools")


func test_speech() -> void:
	check(Speech.voice_dir("", "/home/a") == "/home/a/.local/share/desktop-pet/voice", "voice folder")
	check(Speech.voice_dir("/x", "/home/a") == "/x/desktop-pet/voice", "voice folder honours XDG_DATA_HOME")
	var files := {}
	var exists := func(f: String) -> bool: return files.has(f)
	var cmds := {}
	var on_path := func(c: String) -> String: return cmds.get(c, "")
	var none := Speech.detect("/v", exists, on_path)
	check(none.tts == "" and none.stt == "" and none.recorder == "", "nothing installed")
	check(Speech.setup_hint(none).contains("microphone"), "no recorder: says so")
	for c in ["spd-say", "pw-record", "pw-play"]:
		cmds[c] = "/usr/bin/" + c
		files["/usr/bin/" + c] = true
	var basic := Speech.detect("/v", exists, on_path)
	check(basic.tts == "spd-say" and basic.stt == "" and basic.recorder == "/usr/bin/pw-record", "speech-dispatcher, no whisper")
	check(Speech.setup_hint(basic).contains("get_voice.sh"), "points at the setup script")
	for f in ["/v/piper/piper", "/v/voice.onnx", "/v/whisper-cli", "/v/whisper.bin"]:
		files[f] = true
	var full := Speech.detect("/v", exists, on_path)
	check(full.tts == "piper" and full.piper_model == "/v/voice.onnx" and full.player == "/usr/bin/pw-play", "Piper once set up")
	check(full.stt == "whisper" and full.whisper == "/v/whisper-cli" and Speech.setup_hint(full) == "", "whisper.cpp once set up")
	files.erase("/v/whisper.bin")
	check(Speech.detect("/v", exists, on_path).stt == "", "no model, no listening")

	check(Speech.speakable("**Hi** there! 🏃‍♂️ See `ls` and https://x.y/z") == "Hi there! See ls and a link", "markdown, emoji and links go")
	check(Speech.speakable("Try:\n```gd\nprint(1)\n```\nDone.").contains("some code in the chat") and not Speech.speakable("```\nx = 1\n```").contains("x = 1"), "code isn't read out")
	check(Speech.speakable("[the docs](http://a.b) say so") == "the docs say so", "link text is kept")
	var long := "This is a sentence. ".repeat(80)
	var said := Speech.speakable(long)
	check(said.length() < Speech.MAX_SPOKEN + 40 and said.ends_with("The rest is in the chat."), "long replies are cut at a sentence")

	var rec := Speech.record_command("/usr/bin/pw-record", "/t/a.wav")
	check(rec[0] == "/usr/bin/pw-record" and "16000" in rec[1] and rec[1][-1] == "/t/a.wav", "pw-record at 16 kHz")
	var arec := Speech.record_command("/usr/bin/arecord", "/t/a.wav")
	check("S16_LE" in arec[1] and "-d" in arec[1], "arecord, with a time limit")
	check(Speech.whisper_args("/m.bin", "/a.wav", 40).has("8") and Speech.whisper_args("/m.bin", "/a.wav", 0).has("1"), "whisper threads clamped")
	var say := Speech.synth_command("/p", "/m.onnx", "it's $(rm -rf ~) \"quoted\"", "/t/s.wav")
	check(say[0] == "sh" and not String(say[1][1]).contains("rm -rf") and say[1][3] == "it's $(rm -rf ~) \"quoted\"", "text goes in as an argument, never into the script")

	check(Speech.clean_transcript(" [BLANK_AUDIO] ") == "", "silence")
	check(Speech.clean_transcript(" Remind me to stretch (coughs) in ten minutes.\n") == "Remind me to stretch in ten minutes.", "notes and newlines go")


func test_conversation() -> void:
	check(Conversation.parse_host("") == ["127.0.0.1", 11434, false], "default host")
	check(Conversation.parse_host("0.0.0.0:11437") == ["127.0.0.1", 11437, false], "OLLAMA_HOST bind address")
	check(Conversation.parse_host("http://box.lan:9000/") == ["box.lan", 9000, false], "http url")
	check(Conversation.parse_host("https://ollama.example") == ["ollama.example", 443, true], "https default port")

	var hist: Array = []
	for i in 10:
		hist.append({"role": "user", "content": "q%d" % i})
		hist.append({"role": "assistant", "content": "a%d" % i})
	var t := Conversation.trim(hist, 5)
	check(t.size() == 4 and t[0].role == "user" and t[0].content == "q8", "trim never starts on assistant")

	var prompt := Conversation.system_prompt("Mochi", "a jelly slime.")
	check(prompt.begins_with("You are Mochi, a jelly slime.") and prompt.contains("speech bubble"), "system prompt names the pet")
	var body: Dictionary = JSON.parse_string(Conversation.body("m", [{"role": "user", "content": "hi"}], prompt))
	check(body.model == "m" and body.stream == true and body.think == false, "body flags")
	check(body.messages[0].role == "system" and body.messages[0].content == prompt and body.messages[1].content == "hi", "system prompt first")


func test_passthrough() -> void:
	var body := Rect2(140, 350, 100, 110)
	var oct := Passthrough.around(body)
	check(oct.size() == 8, "octagon")
	check(Geometry2D.is_point_in_polygon(body.get_center(), oct), "centre inside")
	check(not Geometry2D.is_point_in_polygon(body.position + Vector2(1, 1), oct), "corner click-through")

	var panel := Rect2(20, 40, 340, 300)
	var shape := Passthrough.panel_and_body(panel, body)
	check(Geometry2D.is_point_in_polygon(Vector2(30, 50), shape), "panel corner inside")
	check(Geometry2D.is_point_in_polygon(body.get_center(), shape), "body inside")
	check(not Geometry2D.is_point_in_polygon(Vector2(30, 420), shape), "beside the body is click-through")
	check(Geometry2D.triangulate_polygon(shape).size() > 0, "outline is a simple polygon")
