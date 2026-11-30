extends Node2D
## Perch's window: a transparent, borderless, always-on-top window that walks
## along the bottom of the screen. Only the pet (and the chat bubble, when
## open) catch the mouse; everything else is click-through.
##
## Debug flags (after `--`): --shot=file.png --wait=S  --demo  --no-wander
##   --mood=sleep|think|talk|wave|happy|walk  --pet-size=0..2  --text-size=0..2  --pet=slime
##   --squish (big squish 0.5 s in)  --throw=vx,vy  (throw the pet from the middle of the screen; prints each bounce)

const SETTINGS_PATH := "user://perch.cfg"
const WALK_SPEED := 70.0
const IDLE_FPS := 30
const ACTIVE_FPS := 60
const SLEEP_AFTER := 120.0 ## seconds without interaction
const DRAG_THRESHOLD := 5.0
const MENU_CLEAR := 1000
const MENU_QUIT := 1001
const MENU_PET := 2000 ## + size index
const MENU_TEXT := 2100 ## + size index
const MENU_KIND := 2200 ## + index into PETS
## Menu name -> pet script. The first is the default.
## Add a pet: subclass Pet (see scripts/pet.gd) and list it here.
const PETS := {"Slime": "res://scripts/slime.gd"}
const SIZE_NAMES := ["Small", "Medium", "Large"]
## Pet scale and chat text scale, per menu choice.
const PET_SIZES := [0.95, 1.15, 1.5]
const TEXT_SIZES := [1.2, 1.5, 1.9]

var buddy: Pet
var panel: ChatPanel
var note: PanelContainer
var note_label: Label
var _note_box := StyleBoxFlat.new()
var menu: PopupMenu
var ollama: Ollama

var model := ""
var models: Array = []
var history: Array = []

var _args := {}
var _floor_y := 0
var _usable := Rect2i()
var _target_x := -1.0
var _wander_timer := 3.0
var _idle_time := 0.0
var _flying := false ## thrown or dropped, moving under Toss physics
var _pos := Vector2.ZERO ## sub-pixel window position while flying
var _vel := Vector2.ZERO
var _drag_samples: Array = [] ## recent {t, p} pointer samples, for the throw speed
var _wild := false ## thrown hard enough to be worth a cheer on landing
var _pressed := false
var _dragging := false
var _press_mouse := Vector2i.ZERO
var _press_window := Vector2i.ZERO
var _wx := 0.0 ## sub-pixel window x while walking
var _note_timer := 0.0
var _last_passthrough := PackedVector2Array()
var _reply_open := false ## streaming a reply right now
var _pet_size := 1
var _text_size := 1
var _pet_kind := ""


func _ready() -> void:
	_args = _parse_args()
	var win := get_window()
	win.transparent_bg = true
	win.title = "Perch"

	ollama = Ollama.new()
	add_child(ollama)
	ollama.models_listed.connect(_on_models)
	ollama.token.connect(_on_token)
	ollama.finished.connect(_on_finished)
	ollama.failed.connect(_on_failed)

	_pet_kind = str(_args.get("pet", _load_setting("pet", PETS.keys()[0]))).capitalize()
	_make_pet()

	panel = ChatPanel.new()
	panel.visible = false
	add_child(panel)
	panel.submitted.connect(_send)
	panel.close_requested.connect(close_chat)
	panel.set_pet_name(buddy.pet_name)
	panel.resized.connect(_layout)

	_build_note()
	_build_menu()

	_pet_size = int(_args.get("pet-size", _load_setting("pet_size", 1)))
	_text_size = int(_args.get("text-size", _load_setting("text_size", 1)))
	win.size_changed.connect(_layout)
	_apply_sizes(true)
	model = _load_setting("model", "")
	panel.set_model(model)
	if not _args.has("demo"):
		ollama.list_models()

	if _args.has("demo"):
		_demo()
	elif _args.has("mood"):
		buddy.mood = {
			"sleep": Pet.Mood.SLEEP, "think": Pet.Mood.THINK, "talk": Pet.Mood.TALK,
			"wave": Pet.Mood.WAVE, "happy": Pet.Mood.HAPPY, "walk": Pet.Mood.WALK,
		}.get(_args.mood, Pet.Mood.IDLE)
	else:
		buddy.flash(Pet.Mood.WAVE, 3.0)
		say("Hi, I'm %s! Click me to chat.\nRight-click for options." % buddy.pet_name, 5.0)
	if _args.get("facing", "") == "left":
		buddy.facing = -1.0

	if _args.has("shot"):
		_take_shot.call_deferred()
	if _args.has("throw"):
		_debug_throw.call_deferred()
	if _args.has("squish"):
		get_tree().create_timer(0.5).timeout.connect(buddy.squish.bind(1.0))


## Creates the pet for `_pet_kind`, taking over from the old one if there was one.
func _make_pet() -> void:
	if not PETS.has(_pet_kind):
		_pet_kind = PETS.keys()[0]
	var old := buddy
	buddy = (load(PETS[_pet_kind]) as GDScript).new()
	add_child(buddy)
	move_child(buddy, 0) # behind the bubble and notes
	if old != null:
		buddy.facing = old.facing
		buddy.mood = old.mood
		buddy.pet_scale = old.pet_scale
		buddy.position = old.position
		old.queue_free()
	if panel != null:
		panel.set_pet_name(buddy.pet_name)


# --- layout & window -------------------------------------------------------

## Applies the pet and text sizes and resizes the window to fit them,
## keeping the pet's feet where they were.
func _apply_sizes(first: bool = false) -> void:
	var ui: float = TEXT_SIZES[_text_size]
	buddy.pet_scale = PET_SIZES[_pet_size]
	panel.set_ui_scale(ui)
	note_label.add_theme_font_size_override("font_size", int(13 * ui))
	_note_box.set_corner_radius_all(int(14 * ui))
	_note_box.set_content_margin_all(10 * ui)
	_note_box.shadow_size = int(6 * ui)
	menu.add_theme_font_size_override("font_size", int(13 * ui))
	menu.add_theme_constant_override("v_separation", int(6 * ui))

	var body := buddy.local_bounds()
	var w := maxf(ChatPanel.WIDTH * ui, body.size.x) + 40.0 * ui
	var h := body.size.y + panel.max_height() + 30.0
	var win := get_window()
	var feet := win.position + Vector2i(win.size.x / 2, win.size.y)
	win.size = Vector2i(int(w), int(h))
	_layout()
	if first:
		_place_on_floor(true)
		return
	_place_on_floor(false)
	var x := clampi(feet.x - win.size.x / 2, _usable.position.x, _usable.end.x - win.size.x)
	win.position = Vector2i(x, _floor_y)
	_wx = x

func _layout() -> void:
	var size := get_viewport_rect().size
	buddy.position = Vector2(size.x * 0.5, size.y - 6)
	var body := _body_rect()
	if panel.visible:
		panel.position = Vector2((size.x - panel.size.x) * 0.5, body.position.y - panel.size.y - 14.0 * panel.ui_scale)
	if note.visible:
		note.size = note.get_combined_minimum_size()
		note.position = Vector2((size.x - note.size.x) * 0.5, body.position.y - note.size.y - 2)
	_update_passthrough()


func _body_rect() -> Rect2:
	var r := buddy.local_bounds()
	r.position += buddy.position
	return r


func _place_on_floor(center: bool) -> void:
	var win := get_window()
	var screen := DisplayServer.window_get_current_screen()
	_usable = DisplayServer.screen_get_usable_rect(screen)
	_floor_y = _usable.end.y - win.size.y
	if center:
		win.position = Vector2i(_usable.end.x - win.size.x - 80, _floor_y)
	_wx = win.position.x


func _update_passthrough() -> void:
	var poly: PackedVector2Array
	if menu != null and menu.visible:
		poly = PackedVector2Array() # whole window catches the mouse while the menu is open
	elif panel.visible:
		poly = Passthrough.panel_and_body(Rect2(panel.position, panel.size + Vector2(0, 16)), _body_rect())
	else:
		poly = Passthrough.around(_body_rect())
	if poly != _last_passthrough:
		_last_passthrough = poly
		DisplayServer.window_set_mouse_passthrough(poly)


# --- behaviour --------------------------------------------------------------

func _process(delta: float) -> void:
	# 30 fps is plenty for a pet sitting still and saves power; dragging and flying
	# move the whole window, which needs a smooth frame rate.
	Engine.max_fps = ACTIVE_FPS if _pressed or _flying else IDLE_FPS
	var win := get_window()
	var mouse := DisplayServer.mouse_get_position()
	buddy.look_at_point = Vector2(mouse - win.position) - buddy.position

	if _note_timer > 0.0:
		_note_timer -= delta
		if _note_timer <= 0.0:
			note.visible = false
			_update_passthrough()

	if _dragging:
		win.position = _press_window + (mouse - _press_mouse)
		_sample_pointer()
		buddy.velocity = Toss.release_velocity(_drag_samples, _now())
		buddy.in_air = win.position.y < _floor_y - 2
		return

	if _flying:
		_fly(delta)
		return

	_idle_time += delta
	if panel.visible:
		_target_x = -1.0
		if not _reply_open and buddy.mood != Pet.Mood.TALK:
			buddy.mood = Pet.Mood.LISTEN
		return

	if buddy.mood == Pet.Mood.SLEEP:
		return
	if _idle_time > SLEEP_AFTER and _target_x < 0.0:
		buddy.mood = Pet.Mood.SLEEP
		return

	if _target_x >= 0.0:
		var dx := _target_x - _wx
		if absf(dx) < 2.0:
			_target_x = -1.0
			buddy.mood = Pet.Mood.IDLE
		else:
			buddy.facing = signf(dx)
			buddy.mood = Pet.Mood.WALK
			_wx += signf(dx) * minf(WALK_SPEED * delta, absf(dx))
			win.position = Vector2i(int(_wx), _floor_y)
		return

	if _args.has("no-wander") or _args.has("shot"):
		return
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander_timer = randf_range(6.0, 16.0)
		if randf() < 0.6:
			var span := 500.0
			var lo := maxf(_usable.position.x, _wx - span)
			var hi := minf(_usable.end.x - win.size.x, _wx + span)
			_target_x = randf_range(lo, hi)
		else:
			buddy.facing = -buddy.facing


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		var on_body := _body_rect().has_point(mb.position)
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and on_body:
				buddy.press(true)
				_flying = false # catch it mid-air
				_drag_samples.clear()
				_pressed = true
				_dragging = false
				_press_mouse = DisplayServer.mouse_get_position()
				_press_window = get_window().position
				get_viewport().set_input_as_handled()
			elif not mb.pressed and _pressed:
				_pressed = false
				buddy.press(false)
				if _dragging:
					_dragging = false
					_drop()
				else:
					_on_click()
				get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and on_body:
			_open_menu(mb.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging:
		_sample_pointer() # motion events come faster than frames: more samples, steadier throws
	elif event is InputEventMouseMotion and _pressed and not _dragging:
		if Vector2(DisplayServer.mouse_get_position() - _press_mouse).length() > DRAG_THRESHOLD:
			_dragging = true
			buddy.press(false) # lifted: it springs out of the squish
			_wake()
			buddy.mood = Pet.Mood.HELD
			_target_x = -1.0
	elif event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_ESCAPE and panel.visible:
		close_chat()
		get_viewport().set_input_as_handled()


func _on_click() -> void:
	var was_asleep := buddy.mood == Pet.Mood.SLEEP
	_wake()
	if was_asleep:
		buddy.flash(Pet.Mood.WAVE, 2.0)
		say("Oh! Hi there.", 2.5)
		return
	if panel.visible:
		close_chat()
	else:
		open_chat()


func _now() -> float:
	return Time.get_ticks_usec() / 1_000_000.0


## Records where the pointer is (screen space) for measuring a throw.
func _sample_pointer() -> void:
	var now := _now()
	var p := Vector2(DisplayServer.mouse_get_position())
	if not _drag_samples.is_empty() and now - _drag_samples[-1].t < 0.002:
		return
	_drag_samples.append({"t": now, "p": p})
	while not _drag_samples.is_empty() and now - _drag_samples[0].t > 0.3:
		_drag_samples.remove_at(0)


## Let go of the pet: it keeps the pointer's speed and flies.
func _drop() -> void:
	_place_on_floor(false)
	_pos = Vector2(get_window().position)
	_sample_pointer()
	_vel = Toss.release_velocity(_drag_samples, _now())
	_drag_samples.clear()
	_wild = _vel.length() > 2500.0
	buddy.flash(Pet.Mood.HELD, 0.0) # drop any wave or cheer in progress
	buddy.mood = Pet.Mood.HELD # the "wheee" face while it flies
	if _wild:
		say(["Wheee!", "Woooah!", "Weee!"].pick_random(), 1.2)
	_flying = true


## The range of window positions that keep the pet itself on screen.
func _toss_box() -> Rect2:
	var body := buddy.hit_box()
	body.position += buddy.position
	var lo := Vector2(_usable.position.x - body.position.x, _usable.position.y - body.position.y)
	var hi := Vector2(_usable.end.x - body.end.x, _floor_y)
	return Rect2(lo, hi - lo)


func _fly(delta: float) -> void:
	var r := Toss.advance(_pos, _vel, delta, _toss_box())
	_pos = r.pos
	_vel = r.vel
	get_window().position = Vector2i(_pos.round())
	buddy.velocity = _vel
	buddy.in_air = _pos.y < _toss_box().end.y - 2.0
	if absf(_vel.x) > 80.0:
		buddy.facing = signf(_vel.x)
	if r.floor > 0.0:
		buddy.land(clampf(r.floor / 2500.0, 0.35, 1.0))
	if r.wall > 120.0:
		var box := _toss_box()
		var side := -1.0 if _pos.x <= box.get_center().x else 1.0
		buddy.hit_wall(clampf(r.wall / 2500.0, 0.3, 1.0), side)
	if r.resting:
		_flying = false
		_wx = _pos.x
		buddy.velocity = Vector2.ZERO
		buddy.in_air = false
		buddy.mood = Pet.Mood.IDLE
		if _wild:
			buddy.flash(Pet.Mood.HAPPY, 1.4)


func _wake() -> void:
	_idle_time = 0.0
	if buddy.mood == Pet.Mood.SLEEP:
		buddy.mood = Pet.Mood.IDLE


func open_chat() -> void:
	note.visible = false
	panel.visible = true
	_bring_on_screen()
	panel.set_model(model)
	buddy.facing = 1.0
	buddy.flash(Pet.Mood.WAVE, 1.2)
	_layout()
	if not _args.has("shot"): # screenshots mustn't steal the keyboard from whatever you're typing in
		get_window().grab_focus()
		panel.focus_input()
	if model.is_empty():
		ollama.list_models()


## A throw can leave the window hanging off a screen edge; slide it back so the bubble fits.
func _bring_on_screen() -> void:
	_flying = false
	var win := get_window()
	var x := clampi(win.position.x, _usable.position.x, _usable.end.x - win.size.x)
	if x != win.position.x:
		_wx = x
		create_tween().tween_property(win, "position", Vector2i(x, _floor_y), 0.25) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func close_chat() -> void:
	panel.visible = false
	buddy.mood = Pet.Mood.IDLE
	_idle_time = 0.0
	_layout()


func say(text: String, seconds: float) -> void:
	note_label.text = text
	note.size = Vector2.ZERO
	note.visible = true
	_note_timer = seconds
	_layout()


# --- chat -------------------------------------------------------------------

func _send(text: String) -> void:
	_wake()
	if ollama.is_busy():
		return
	panel.add_user(text)
	if model.is_empty():
		panel.show_error("No model yet. Pull one with `ollama pull qwen2.5:3b`, then right-click me.")
		ollama.list_models()
		return
	history.append({"role": "user", "content": text})
	history.append({"role": "assistant", "content": ""})
	_reply_open = true
	panel.start_reply()
	buddy.mood = Pet.Mood.THINK
	ollama.chat(model, history.slice(0, history.size() - 1), Conversation.system_prompt(buddy.pet_name, buddy.description))


func _on_token(piece: String) -> void:
	history[-1].content += piece
	buddy.mood = Pet.Mood.TALK
	panel.append_reply(piece)


func _on_finished() -> void:
	_reply_open = false
	panel.end_reply()
	buddy.mood = Pet.Mood.LISTEN if panel.visible else Pet.Mood.IDLE
	buddy.flash(Pet.Mood.HAPPY, 1.6)
	if String(history[-1].content).strip_edges().is_empty():
		history.resize(history.size() - 2)
	elif not panel.visible:
		say("I answered you, click me to read it.", 4.0)


func _on_failed(message: String) -> void:
	_reply_open = false
	panel.show_error(message)
	buddy.mood = Pet.Mood.IDLE
	if history.size() >= 2 and history[-1].role == "assistant":
		history.resize(history.size() - 2)


func _on_models(tags: Array) -> void:
	models = Models.chat_models(tags)
	model = Models.pick(tags, model)
	panel.set_model(model)
	_rebuild_menu()


# --- menu, note, settings ---------------------------------------------------

func _build_note() -> void:
	note = PanelContainer.new()
	_note_box.bg_color = ChatPanel.BG
	_note_box.shadow_color = Color(0, 0, 0, 0.18)
	note.add_theme_stylebox_override("panel", _note_box)
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note_label = Label.new()
	note_label.add_theme_color_override("font_color", ChatPanel.INK)
	note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_child(note_label)
	note.visible = false
	add_child(note)


func _build_menu() -> void:
	menu = PopupMenu.new()
	add_child(menu)
	menu.id_pressed.connect(_on_menu)
	menu.popup_hide.connect(_update_passthrough.call_deferred)
	_rebuild_menu()


func _rebuild_menu() -> void:
	menu.clear()
	if models.is_empty():
		menu.add_item("No models found (refresh)", 999)
	for i in models.size():
		var name: String = models[i].name
		menu.add_radio_check_item(name + ("  ☁" if Models.is_cloud(models[i]) else ""), i)
		menu.set_item_checked(menu.get_item_index(i), name == model)
	if PETS.size() > 1: # a choice only once there's more than one pet
		menu.add_separator("Pet")
		var kinds := PETS.keys()
		for i in kinds.size():
			menu.add_radio_check_item(kinds[i], MENU_KIND + i)
			menu.set_item_checked(menu.get_item_index(MENU_KIND + i), kinds[i] == _pet_kind)
	menu.add_separator("Pet size")
	for i in SIZE_NAMES.size():
		menu.add_radio_check_item(SIZE_NAMES[i], MENU_PET + i)
		menu.set_item_checked(menu.get_item_index(MENU_PET + i), i == _pet_size)
	menu.add_separator("Text size")
	for i in SIZE_NAMES.size():
		menu.add_radio_check_item(SIZE_NAMES[i], MENU_TEXT + i)
		menu.set_item_checked(menu.get_item_index(MENU_TEXT + i), i == _text_size)
	menu.add_separator()
	menu.add_item("Clear chat", MENU_CLEAR)
	menu.add_item("Quit Perch", MENU_QUIT)


func _open_menu(at: Vector2) -> void:
	_wake()
	ollama.list_models()
	_rebuild_menu()
	menu.reset_size()
	var size := get_viewport_rect().size
	var pos := at - Vector2(0, menu.size.y)
	pos.x = clampf(pos.x, 0, size.x - menu.size.x)
	pos.y = clampf(pos.y, 0, size.y - menu.size.y)
	menu.position = Vector2i(pos)
	menu.popup()
	_update_passthrough()


func _on_menu(id: int) -> void:
	match id:
		MENU_QUIT:
			get_tree().quit()
		MENU_CLEAR:
			ollama.cancel()
			_reply_open = false
			history.clear()
			panel.clear()
		999:
			ollama.list_models()
		_ when id >= MENU_TEXT and id < MENU_TEXT + SIZE_NAMES.size():
			_text_size = id - MENU_TEXT
			_save_setting("text_size", _text_size)
			_apply_sizes()
		_ when id >= MENU_KIND and id < MENU_KIND + PETS.size():
			_pet_kind = PETS.keys()[id - MENU_KIND]
			_save_setting("pet", _pet_kind)
			_make_pet()
			_apply_sizes()
			buddy.flash(Pet.Mood.HAPPY, 1.5)
			# A new pet is a new character: start its chat fresh.
			ollama.cancel()
			_reply_open = false
			history.clear()
			panel.clear()
			say("Hi, I'm %s!" % buddy.pet_name, 2.5)
		_ when id >= MENU_PET and id < MENU_PET + SIZE_NAMES.size():
			_pet_size = id - MENU_PET
			_save_setting("pet_size", _pet_size)
			_apply_sizes()
		_:
			if id >= 0 and id < models.size():
				model = models[id].name
				_save_setting("model", model)
				panel.set_model(model)
				say("Switched to %s." % model, 2.5)
	_update_passthrough.call_deferred()


func _load_setting(key: String, fallback: Variant) -> Variant:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return fallback
	return cfg.get_value("perch", key, fallback)


func _save_setting(key: String, value: Variant) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("perch", key, value)
	cfg.save(SETTINGS_PATH)


# --- debug ------------------------------------------------------------------

func _parse_args() -> Dictionary:
	var out := {}
	for a in OS.get_cmdline_user_args():
		var s := a.trim_prefix("--")
		var eq := s.find("=")
		if eq == -1:
			out[s] = true
		else:
			out[s.substr(0, eq)] = s.substr(eq + 1)
	return out


func _demo() -> void:
	model = "qwen2.5:3b"
	open_chat()
	panel.add_user("I've got three hours this arvo. What should I tackle first?")
	panel.start_reply()
	panel.append_reply("Start with the thing that's blocking someone else, then do the deep work while you're fresh. Leave email for the last half hour. Want me to nudge you when it's time to switch?")
	panel.end_reply()
	buddy.mood = Pet.Mood.TALK


func _debug_throw() -> void:
	await get_tree().create_timer(0.5).timeout
	var v: PackedFloat64Array = str(_args.throw).split_floats(",")
	var win := get_window()
	win.position = Vector2i(_usable.get_center()) - win.size / 2
	_drag_samples = [{"t": _now() - 0.05, "p": Vector2.ZERO}, {"t": _now(), "p": Vector2(v[0], v[1]) * 0.05}]
	_vel = Toss.release_velocity(_drag_samples, _now())
	_pos = Vector2(win.position)
	_place_on_floor(false)
	_wild = _vel.length() > 2500.0
	buddy.mood = Pet.Mood.HELD
	buddy.flash(Pet.Mood.HELD, 0.0)
	_flying = true
	_pressed = false
	var t0 := Time.get_ticks_msec()
	while _flying:
		var before := _vel
		await get_tree().process_frame
		if _vel.y < 0.0 and before.y > 0.0 or signf(_vel.x) != signf(before.x) and absf(before.x) > 1.0:
			print("bounce at %s  t=%.2fs  vel=%s" % [win.position, (Time.get_ticks_msec() - t0) / 1000.0, _vel.round()])
	print("rest at %s  t=%.2fs  (window x range %d..%d, floor %d)" % [win.position, (Time.get_ticks_msec() - t0) / 1000.0, _toss_box().position.x, _toss_box().end.x, _floor_y])
	get_tree().quit()


func _take_shot() -> void:
	await get_tree().create_timer(float(_args.get("wait", "1.0"))).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path: String = _args.shot
	if not path.is_absolute_path():
		path = ProjectSettings.globalize_path("res://").path_join(path)
	img.save_png(path)
	print("saved ", path)
	get_tree().quit()
