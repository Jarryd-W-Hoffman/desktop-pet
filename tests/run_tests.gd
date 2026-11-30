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
	test_ndjson()
	test_models()
	test_conversation()
	test_passthrough()
	test_toss()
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
		var pet: Pet = (load(pets[kind]) as GDScript).new()
		check(pet != null, kind + " builds")
		check(pet._body.get_parent() == pet, kind + " calls super() in _init, so its layers are in the scene")
		check(pet.local_bounds().encloses(pet.hit_box()), kind + " hit box sits inside its bounds")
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
					if pet is Slime:
						var out := 0
						for p in (pet as Slime)._outline():
							if not bounds.has_point((pet as Slime)._xf(p)):
								out += 1
						check(out == 0, "%s %s at %.2f facing %d stays in bounds (%d points out)" % [kind, Pet.Mood.keys()[m], size, f, out])
			# Flung as hard as possible, splatting on the floor and a wall at once.
			for v in [Vector2(0, -Toss.MAX_THROW), Vector2(Toss.MAX_THROW, 0)]:
				pet.mood = Pet.Mood.HELD
				pet.velocity = v
				pet.land(1.0)
				pet.hit_wall(1.0)
				pet._process(0.0)
				if pet is Slime:
					var out := 0
					for p in (pet as Slime)._outline():
						if not bounds.has_point((pet as Slime)._xf(p)):
							out += 1
					check(out == 0, "%s thrown %s at %.2f stays in bounds (%d points out)" % [kind, v, size, out])
			pet.velocity = Vector2.ZERO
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
					if pet is Slime:
						var out := 0
						for p in (pet as Slime)._outline():
							if not bounds.has_point((pet as Slime)._xf(p)):
								out += 1
						if out > 0 and not reported:
							reported = true
							check(false, "%s squish in %s at %.2f, step %d: %d points out" % [kind, Pet.Mood.keys()[m], size, step, out])
				check(flattest > 0.9 and tallest < -0.3, "%s squishes flat (%.2f) and springs back tall (%.2f)" % [kind, flattest, tallest])
				check(absf(pet._squish) < 0.05, "%s settles after a squish (%.2f)" % [kind, pet._squish])
		pet.free()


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


func test_toss() -> void:
	var box := Rect2(0, 0, 1000, 800) # floor at y = 800
	var line: Array = []
	for i in 6:
		line.append({"t": i * 0.016, "p": Vector2(i * 16.0, -i * 8.0)}) # 1000, -500 px/s
	check(Toss.release_velocity(line, 0.09).distance_to(Vector2(1000, -500)) < 1.0, "throw speed from pointer samples")
	var jitter := line.duplicate()
	jitter[3] = {"t": 0.048, "p": Vector2(48 + 40, -24)} # one wild sample
	check(Toss.release_velocity(jitter, 0.09).distance_to(Vector2(1000, -500)) < 600.0, "one jittery sample doesn't wreck the throw")
	check(Toss.release_velocity(line, 0.3) == Vector2.ZERO, "stopped before letting go: no throw")
	var fast := [{"t": 0.0, "p": Vector2.ZERO}, {"t": 0.01, "p": Vector2(1000, 0)}]
	check(Toss.release_velocity(fast, 0.01).length() <= Toss.MAX_THROW, "throw speed capped")
	check(Toss.release_velocity([], 0.0) == Vector2.ZERO, "no samples, no throw")

	var a := Toss.advance(Vector2(0, 0), Vector2.ZERO, 1.0 / 30.0, Rect2(0, 0, 100, 5000))
	var b := Vector2(0, 0)
	var bv := Vector2.ZERO
	for i in 2:
		var r := Toss.advance(b, bv, 1.0 / 60.0, Rect2(0, 0, 100, 5000))
		b = r.pos
		bv = r.vel
	check(a.pos.distance_to(b) < 0.5, "same motion at 30 and 60 fps")

	# Thrown up and right from mid-air: it should hit the wall, bounce, and come to rest on the floor.
	var pos := Vector2(500, 400)
	var vel := Vector2(3000, -1200)
	var walls := 0
	var floors := 0
	var rested := false
	for i in 1200:
		var r := Toss.advance(pos, vel, 1.0 / 60.0, box)
		pos = r.pos
		vel = r.vel
		if not box.grow(0.01).has_point(pos):
			check(false, "stays in the box (left it at %s)" % pos)
		walls += int(r.wall > 0.0)
		floors += int(r.floor > 0.0)
		if r.resting:
			rested = true
			break
	check(walls >= 1, "bounced off the wall")

	# Hitting a wall: splats and drops, rather than rebounding at the same speed.
	var hit := Toss.step(Vector2(999, 300), Vector2(3000, -800), 1.0 / 60.0, box)
	check(hit.wall > 0.0 and absf(hit.vel.x) < 3000 * 0.25 and hit.vel.x < 0.0, "wall takes most of the sideways speed")
	check(absf(hit.vel.y) < 800 * 0.6, "wall grips: vertical speed drops too")
	check(floors >= 1, "landed on the floor (%d hits)" % floors)
	check(rested and pos.y == box.end.y and vel == Vector2.ZERO, "comes to rest on the floor")

	var gentle := Toss.step(Vector2(10, 800), Vector2.ZERO, 1.0 / 60.0, box)
	check(gentle.resting, "already on the floor and still: resting")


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
