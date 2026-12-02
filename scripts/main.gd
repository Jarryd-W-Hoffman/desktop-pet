extends Node2D
## Desktop Pet's window: a transparent, borderless, always-on-top window that walks
## along the bottom of the screen. Only the pet (and the chat bubble, when
## open) catch the mouse; everything else is click-through.
##
## Debug flags (after `--`): --shot=file.png --wait=S  --demo  --no-wander
##   --mood=sleep|think|talk|wave|happy|walk|fall|held|listen  --pet-size=0..2  --text-size=0..2  --pet=slime  --squish (big squish 0.5 s in)  --drop[=px] (lift and drop 0.5 s in)
##   --drag=vx,vy  (grab it by the top and move it at that speed for 0.4 s, then hold still)
##   --menu[=Colour] (open the right-click menu, and a submenu)  --personality=calm  --press[=s] (press and hold it)
##   --remind="text" --remind-in=S (a reminder S seconds from now)
##   --clipboard="text" (ask about it as if copied)  --drop-file=path (pretend a file was dropped on it)  --hour=23 (pretend it's that hour)  --stroke=slow|fast (pet or tickle it)  --bounce (double-click jump)
##   --color=#ff8800 (any colour)  --pick-color (open the colour wheel)
##   --fake-system=music,low,busy (pretend music's playing, the battery's low, the CPU's busy)
##   --memories="a|b" (pretend it remembers these)
##   --listen-demo (the chat while listening; records nothing)
##   --perch=x,y,w,h (pretend a window is there and hop onto it)
##   --accessory=bow|leaf|top-hat|glasses
##   --color=strawberry  --name=Bubbles (this run only)  --rename (open the rename box)
##   --wireframe (show how the pet is drawn)  --show-hitbox (show the window, click area and passthrough)

const SETTINGS_PATH := "user://settings.cfg"
const SETTINGS_SECTION := "settings"
## Where settings lived when the app was called Perch; copied over once.
const OLD_SETTINGS := ["Perch", "perch.cfg", "perch"]
const GRAVITY := 2600.0
const WALK_SPEED := 70.0
const SLEEP_AFTER := 120.0 ## seconds without interaction
const DRAG_THRESHOLD := 5.0
const DOUBLE_CLICK := 0.25 ## seconds a click waits, in case it's the first of a double-click
const PET_STROKES := 2 ## strokes within Strokes.WINDOW that count as petting…
const TICKLE_STROKES := 5 ## …and as tickling
const MENU_CLEAR := 1000
const MENU_QUIT := 1001
const MENU_PET := 2000 ## + size index
const MENU_TEXT := 2100 ## + size index
const MENU_KIND := 2200 ## + index into PETS
const MENU_COLOR := 2300 ## + index into buddy.colors()
const MENU_PERSONALITY := 2400 ## + index into Personality.NAMES
const MENU_ACCESSORY := 2700 ## 0 = none, then + 1 + index into buddy.accessories()
const MENU_RENAME := 1002
const MENU_AUTOSTART := 1003
const MENU_CLIPBOARD := 1004
const MENU_NEW_CHAT := 1005
const MENU_RECENT := 2500 ## + index into _recent
const CHATS_PATH := "user://chats.json"
const REMINDERS_PATH := "user://reminders.json"
const MEMORIES_PATH := "user://memories.json"
const MENU_FOCUS := 1006
const MENU_CUSTOM_COLOR := 1007
const MENU_SIT := 1008
const MENU_SPEAK := 1009
const MENU_TALK := 1010
const MENU_VOICE_LOOK := 1011
const MENU_REACT := 1012
const MENU_FORGET_ALL := 1013
const MENU_LEARN := 1014
const MENU_MEMORY := 2800 ## + index into memories (forgets it)
const MENU_REMINDER := 2600 ## + index into reminders (cancels it)
const MAX_TOOL_ROUNDS := 3
const ALARM_SECONDS := 60.0
## Menu name -> pet script. The first is the default.
## Add a pet: subclass Pet (see scripts/pet.gd) and list it here.
const PETS := {"Slime": "res://scripts/slime.gd", "Ghost": "res://scripts/ghost.gd"}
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
## Submenus of `menu`, by title.
var _submenus := {}
var _personality := "Cheerful"
## The "what should I be called?" box that Rename opens above the pet.
var rename_box: PanelContainer
var _rename_title: Label
var _rename_input: LineEdit
var _rename_field := StyleBoxFlat.new()
## The colour wheel that Colour ▸ Custom… opens above the pet.
var color_box: PanelContainer
var _picker: ColorPicker
var _color_before := "" ## to put back if you cancel
var ollama: Ollama

var model := ""
var models: Array = []
var history: Array = []

var _args := {}
var _feet := Vector2.ZERO ## where the pet's feet are, in screen space
var _pet_y := -1.0 ## the pet's feet inside the window (window y), see _place_pet()
var _usable := Rect2i()
## Sitting on another window's top edge: its X11 id and visible rect ("" = on the floor).
var _perch_id := ""
var _perch := Rect2i()
var _perch_check := 0.0 ## seconds until we look where that window went
var _hop := {} ## a hop up onto a window: {from, to, t, time, peak}
var spy: WindowSpy
var voice: Voice
var watch: SystemWatch
var _said_at := {} ## event -> when the pet last remarked on it (Time.get_ticks_msec)
var _speech_stream := SentenceStream.new() ## the reply being read aloud, sentence by sentence
const PERCH_CHANCE := 0.25 ## of a wander turning into a hop onto a window
const PERCH_MARGIN := 50.0 ## px it keeps from a window's corners
var _target_x := -1.0
var _wander_timer := 3.0
var _idle_time := 0.0
var _fall_v := 0.0
var _falling := false
var _pressed := false
var _dragging := false
var _press_mouse := Vector2i.ZERO
var _press_window := Vector2i.ZERO
var _press_feet := Vector2.ZERO
var _wx := 0.0 ## sub-pixel window x while walking
var _note_timer := 0.0
var _hitbox: Node2D ## --show-hitbox overlay
var _strokes := Strokes.new()
var _click_wait := 0.0 ## > 0: a click is waiting to see if a second one follows
var _giggle_quiet := 0.0 ## seconds until it says "that tickles" again
var _yawn_timer := 30.0
var _chase_time := 0.0 ## > 0 while chasing the pointer
var _chase_cool := 10.0 ## seconds before it'll chase again
var _last_mouse := Vector2i.ZERO
var _mouse_speed := 0.0 ## px/s, smoothed
var reminders: Array = [] ## see Reminders; soonest first
var memories: Array = [] ## see Memories; oldest first
var _learn_from := "" ## the message to pick lasting facts out of once the reply's done
var _learning_from := "" ## the message an extract() call is about
var _pending_calls: Array = []
var _tool_rounds := 0
var _alarm := 0.0 ## > 0 while a reminder is going off
var _alarm_hop := 0.0
var _chat_id := ""
var _recent: Array = [] ## saved chats you can go back to, newest first
var _model_caps: Array = [] ## what the current model can do ("vision", "tools"…)
var fake_pointer = null
var fake_screens = null ## tests: an Array of Rect2i usable areas to use instead of the real screens ## tests: a screen position to use instead of the real pointer
var _last_passthrough := PackedVector2Array()
var _reply_open := false ## streaming a reply right now
var _pet_size := 1
var _text_size := 1
var _pet_kind := ""


func _ready() -> void:
	_args = _parse_args()
	_migrate_settings()
	var win := get_window()
	win.transparent_bg = true
	win.title = "Desktop Pet"
	_add_emoji_fallback(win)

	ollama = Ollama.new()
	add_child(ollama)
	ollama.models_listed.connect(_on_models)
	ollama.token.connect(_on_token)
	ollama.finished.connect(_on_finished)
	ollama.failed.connect(_on_failed)
	ollama.tool_calls.connect(func(calls: Array) -> void: _pending_calls.append_array(calls))
	ollama.capabilities_listed.connect(func(m: String, caps: Array) -> void:
		if m == model:
			_model_caps = caps)
	win.files_dropped.connect(_on_files_dropped)
	watch = SystemWatch.new()
	add_child(watch)
	watch.changed.connect(_on_system_changed)
	if _args.has("fake-system"): # --fake-system=music,low,busy: pretend, for tests and screenshots
		var f := {"music": false, "battery": 80, "charging": false, "busy": false}
		for what in str(_args["fake-system"]).split(","):
			match what:
				"music":
					f.music = true
					f.track = "Lo-fi Beats – Rainy Afternoon"
				"low":
					f.battery = 15
				"busy":
					f.busy = true
		watch.fake = f
	spy = WindowSpy.new()
	add_child(spy)
	spy.found.connect(_on_window_found)

	_pet_kind = str(_args.get("pet", _load_setting("pet", PETS.keys()[0]))).capitalize()
	_make_pet()

	panel = ChatPanel.new()
	panel.visible = false
	add_child(panel)
	panel.submitted.connect(_send)
	panel.close_requested.connect(close_chat)
	panel.mic_pressed.connect(_toggle_listening)
	voice = Voice.new()
	add_child(voice)
	voice.heard.connect(_on_heard)
	voice.failed.connect(func(msg: String) -> void:
		if panel.visible:
			panel.show_error(msg)
		else:
			say(msg, 6.0))
	voice.state_changed.connect(_on_voice_state)
	panel.set_pet_name(buddy.pet_name)
	panel.resized.connect(_layout)

	_build_note()
	_build_rename()
	_build_color_box()
	_build_menu()

	_pet_size = int(_args.get("pet-size", _load_setting("pet_size", 1)))
	_text_size = int(_args.get("text-size", _load_setting("text_size", 1)))
	win.size_changed.connect(_layout)
	_apply_sizes(true)
	model = _load_setting("model", "")
	panel.set_model(model)
	_load_chats()
	_load_reminders()
	ollama.extracted.connect(_on_extracted)
	if not _args.has("shot"):
		memories = Memories.parse(FileAccess.get_file_as_string(MEMORIES_PATH))
	elif _args.has("memories"): # --memories="a|b": pretend, for screenshots
		for m in str(_args.memories).split("|"):
			memories = Memories.add(memories, m, 0)[0]
	if not _args.has("demo"):
		ollama.list_models()

	if _args.has("demo"):
		_demo()
	elif _args.has("mood"):
		buddy.mood = {
			"sleep": Pet.Mood.SLEEP, "think": Pet.Mood.THINK, "talk": Pet.Mood.TALK,
			"wave": Pet.Mood.WAVE, "happy": Pet.Mood.HAPPY, "walk": Pet.Mood.WALK,
			"fall": Pet.Mood.FALL, "held": Pet.Mood.HELD, "listen": Pet.Mood.LISTEN,
			"petted": Pet.Mood.PETTED, "giggle": Pet.Mood.GIGGLE, "yawn": Pet.Mood.YAWN,
			"dance": Pet.Mood.DANCE, "tired": Pet.Mood.TIRED,
		}.get(_args.mood, Pet.Mood.IDLE)
	else:
		buddy.flash(Pet.Mood.WAVE, 3.0)
		say("%s %s\nClick me to chat. Right-click for options." % [DayTime.greeting(_hour()), Personality.hello(_personality, buddy.pet_name)], 5.0)
		_save_setting("greeted", Time.get_date_string_from_system())
	if _args.get("facing", "") == "left":
		buddy.facing = -1.0

	if _args.has("shot"):
		_take_shot.call_deferred()
	if _args.has("drop"):
		get_tree().create_timer(0.5).timeout.connect(func() -> void:
			_place_pet(get_window().position.x, _feet.y - (int(_args.drop) if str(_args.drop).is_valid_int() else 700))
			_drop())
	if _args.has("drag"):
		_debug_drag.call_deferred()
	if _args.has("menu"):
		get_tree().create_timer(0.8).timeout.connect(func() -> void:
			_open_menu(_body_rect().get_center())
			if _submenus.has(str(_args.menu)): # --menu=Colour: open that submenu too
				await get_tree().process_frame
				var i := _submenu_index(str(_args.menu))
				menu.set_focused_item(i)
				var sub: PopupMenu = _submenus[str(_args.menu)]
				# Plain separators are about a quarter of an item's height; labelled ones a full row.
				var units := func(upto: int) -> float:
					var n := 0.0
					for k in upto:
						n += 0.25 if menu.is_item_separator(k) and menu.get_item_text(k).is_empty() else 1.0
					return n
				var row := float(menu.size.y) / maxf(1.0, units.call(menu.item_count))
				sub.reset_size()
				sub.position = menu.position + Vector2i(menu.size.x - 4, int(row * units.call(i)))
				if sub.position.x + sub.size.x > get_viewport_rect().size.x: # no room: open to the left
					sub.position.x = menu.position.x - sub.size.x + 4
				if sub.position.x < 0: # no room either side: just under its row
					sub.position = menu.position + Vector2i(28, int(row * (units.call(i) + 1.0)) + 6)
				sub.popup())
	if _args.has("press"):
		get_tree().create_timer(0.5).timeout.connect(func() -> void:
			buddy.press(true)
			await get_tree().create_timer(float(_args.press) if str(_args.press).is_valid_float() else 0.6).timeout
			buddy.press(false))
	if _args.has("remind"): # --remind="Stretch!" --remind-in=3 (seconds)
		_add_reminder(Time.get_unix_time_from_system() + float(_args.get("remind-in", "2")), str(_args.remind))
	if _args.has("clipboard"): # pretend this text was copied, then ask about it
		get_tree().create_timer(0.6).timeout.connect(func() -> void: _help_with_text(str(_args.clipboard), "copied"))
	if _args.has("drop-file"): # pretend a file was dragged onto it
		get_tree().create_timer(0.6).timeout.connect(func() -> void: _on_files_dropped(PackedStringArray([str(_args["drop-file"])])))
	if _args.has("bounce"):
		get_tree().create_timer(0.5).timeout.connect(_on_double_click)
	if _args.has("perch"): # pretend there's a window at x,y,w,h and hop onto it
		var n := str(_args.perch).split_floats(",")
		if n.size() == 4:
			spy.fake = Rect2i(int(n[0]), int(n[1]), int(n[2]), int(n[3]))
		elif _args.perch == "demo": # screenshots: a pretend app window beside the pet, drawn in
			spy.fake = Rect2i(int(_feet.x) - 200, int(_feet.y) - 300, 560, 420)
			var mock := Node2D.new()
			mock.draw.connect(_draw_mock_window.bind(mock))
			add_child(mock)
			move_child(mock, 0)
			mock.set_process(true)
			get_tree().process_frame.connect(mock.queue_redraw)
		get_tree().create_timer(0.3).timeout.connect(func() -> void: spy.find_perch(_usable))
	if _args.has("pick-color"):
		get_tree().create_timer(0.6).timeout.connect(open_color_box)
	if _args.has("listen-demo"): # screenshots: the chat as it looks while listening (records nothing)
		get_tree().create_timer(0.5).timeout.connect(func() -> void:
			open_chat()
			panel.add_reply("Hi! Press the microphone and tell me what you need.")
			panel.set_mic("listening")
			buddy.mood = Pet.Mood.LISTEN)
	if _args.has("rename"):
		get_tree().create_timer(0.6).timeout.connect(open_rename)
	if _args.has("wireframe"):
		buddy.set("wireframe", true)
	if _args.has("show-hitbox"):
		_hitbox = Node2D.new()
		_hitbox.draw.connect(_draw_hitbox)
		add_child(_hitbox)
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
	_apply_customisation()
	if old != null:
		buddy.facing = old.facing
		buddy.mood = old.mood
		buddy.pet_scale = old.pet_scale
		buddy.position = old.position
		old.queue_free()
	if panel != null:
		panel.set_pet_name(buddy.pet_name)


## The saved colour and name for this kind of pet (or --color / --name for this run).
func _apply_customisation() -> void:
	var kind := _pet_kind.to_lower()
	var c := str(_args.get("color", _load_setting(kind + "_color", "")))
	buddy.color = c if c.begins_with("#") else c.capitalize()
	var wear := str(_args.get("accessory", _load_setting(kind + "_accessory", ""))).replace("-", " ").capitalize()
	buddy.accessory = wear.replace("Top Hat", "Top hat")
	var name := PetName.clean(str(_args.get("name", _load_setting(kind + "_name", ""))))
	buddy.pet_name = name if not name.is_empty() else buddy.default_name
	_personality = Personality.pick(str(_args.get("personality", _load_setting(kind + "_personality", ""))).capitalize())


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
	_rename_title.add_theme_font_size_override("font_size", int(13 * ui))
	_picker.add_theme_constant_override("sv_width", int(150 * ui))
	_picker.add_theme_constant_override("sv_height", int(150 * ui))
	_picker.add_theme_constant_override("h_width", int(24 * ui))
	_picker.add_theme_font_size_override("font_size", int(12 * ui))
	for b in _picker.find_children("*", "Control", true, false):
		(b as Control).add_theme_font_size_override("font_size", int(12 * ui))
	_rename_input.add_theme_font_size_override("font_size", int(14 * ui))
	_rename_input.custom_minimum_size = Vector2(220 * ui, 0)
	_rename_field.set_corner_radius_all(int(8 * ui))
	_rename_field.set_content_margin_all(7 * ui)
	for m: PopupMenu in [menu] + _submenus.values():
		m.add_theme_font_size_override("font_size", int(13 * ui))
		m.add_theme_constant_override("v_separation", int(6 * ui))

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
	_place_pet(x, _ground_y())
	_wx = x

func _layout() -> void:
	var size := get_viewport_rect().size
	if _pet_y < 0.0 or _pet_y > size.y - 6.0:
		_pet_y = size.y - 6.0
	buddy.position = Vector2(size.x * 0.5, _pet_y)
	var body := _body_rect()
	if panel.visible:
		panel.position = Vector2((size.x - panel.size.x) * 0.5, body.position.y - panel.size.y - 14.0 * panel.ui_scale)
	if note.visible:
		note.size = note.get_combined_minimum_size()
		var lift := Pet.JUMP_HEIGHT * buddy.pet_scale if _alarm > 0.0 else 0.0 # clear of its jumps
		note.position = Vector2((size.x - note.size.x) * 0.5, body.position.y - note.size.y - 2 - lift)
	if color_box.visible:
		color_box.size = color_box.get_combined_minimum_size()
		color_box.position = Vector2((size.x - color_box.size.x) * 0.5, maxf(0.0, body.position.y - color_box.size.y - 8))
	if rename_box.visible:
		rename_box.size = rename_box.get_combined_minimum_size()
		rename_box.position = Vector2((size.x - rename_box.size.x) * 0.5, body.position.y - rename_box.size.y - 8)
	_update_passthrough()


## How far below its feet the pet can stretch (when dragged upward).
func _hang() -> float:
	return maxf(0.0, buddy.local_bounds().end.y - 4.0)


## Where the feet rest on the floor (screen y).
func _ground_y() -> float:
	return (_perch.position.y if _perch_id != "" else _usable.end.y) - 6.0


## Puts the pet's feet at screen (window x, feet_y). The window keeps room under the feet
## for stretching when it can, but never goes below the screen (window managers refuse
## that): near the floor the pet just sits lower inside the window instead.
func _place_pet(win_x: int, feet_y: float) -> void:
	var win := get_window()
	var wy := int(roundf(feet_y)) - int(win.size.y - 6.0 - _hang())
	wy = mini(wy, _usable.end.y - win.size.y)
	win.position = Vector2i(win_x, wy)
	_feet = Vector2(win_x + win.size.x * 0.5, feet_y)
	var pet_y := feet_y - wy
	if not is_equal_approx(pet_y, _pet_y):
		_pet_y = pet_y
		_layout()


func _body_rect() -> Rect2:
	var r := buddy.click_rect()
	r.position += buddy.position
	return r


## Every screen's usable area (without panels and docks).
func _screens() -> Array:
	if fake_screens != null:
		return fake_screens
	var out: Array = []
	for i in DisplayServer.get_screen_count():
		out.append(DisplayServer.screen_get_usable_rect(i))
	return out


## Makes the screen under `point` (desktop px) the one whose floor the pet stands on.
func _use_screen_at(point: Vector2) -> void:
	var screens := _screens()
	var i := Screens.at(screens, point)
	if i >= 0:
		_usable = screens[i]


func _place_on_floor(center: bool) -> void:
	var win := get_window()
	if center or _feet == Vector2.ZERO:
		var screen := DisplayServer.window_get_current_screen()
		_usable = DisplayServer.screen_get_usable_rect(screen) if fake_screens == null else fake_screens[0]
	else:
		_use_screen_at(_feet)
	if center:
		_place_pet(_usable.end.x - win.size.x - 80, _ground_y())
	_wx = win.position.x


func _update_passthrough() -> void:
	var poly: PackedVector2Array
	if menu != null and menu.visible:
		poly = PackedVector2Array() # whole window catches the mouse while the menu is open
	elif color_box.visible:
		poly = Passthrough.panel_and_body(Rect2(color_box.position, color_box.size), _body_rect())
	elif rename_box.visible:
		poly = Passthrough.panel_and_body(Rect2(rename_box.position, rename_box.size), _body_rect())
	elif panel.visible:
		poly = Passthrough.panel_and_body(Rect2(panel.position, panel.size + Vector2(0, 16)), _body_rect())
	else:
		poly = Passthrough.around(_body_rect())
	if poly != _last_passthrough:
		_last_passthrough = poly
		DisplayServer.window_set_mouse_passthrough(poly)


# --- behaviour --------------------------------------------------------------

## --show-hitbox: the window's edge, the click area, and the shape that catches the mouse
## (everything outside it is click-through).
func _draw_hitbox() -> void:
	var size := get_viewport_rect().size
	var edge := Color("6366f1")
	var corners := [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
	for i in 4:
		_hitbox.draw_dashed_line(corners[i], corners[(i + 1) % 4], edge, 3.0, 12.0)
	if _last_passthrough.size() >= 3:
		_hitbox.draw_colored_polygon(_last_passthrough, Color(0.95, 0.45, 0.2, 0.16))
		var loop := _last_passthrough.duplicate()
		loop.append(loop[0])
		_hitbox.draw_polyline(loop, Color("e8742a"), 3.0, true)
	var body := _body_rect()
	_hitbox.draw_rect(body, Color("16a34a"), false, 2.0)
	var feet := buddy.position
	_hitbox.draw_line(feet - Vector2(14, 0), feet + Vector2(14, 0), Color("dc2626"), 3.0)
	_hitbox.draw_line(feet - Vector2(0, 14), feet + Vector2(0, 14), Color("dc2626"), 3.0)


func _process(delta: float) -> void:
	if _hitbox != null:
		_hitbox.queue_redraw()
	# 30 fps is plenty for a pet sitting still and saves power; holding it moves the whole
	# window and stretches the jelly, which needs to be smooth.
	Engine.max_fps = 60 if _pressed or _falling else 30
	var win := get_window()
	var mouse: Vector2i = DisplayServer.mouse_get_position() if fake_pointer == null else fake_pointer
	buddy.look_at_point = Vector2(mouse - win.position) - buddy.position
	if _click_wait > 0.0:
		_click_wait -= delta
		if _click_wait <= 0.0:
			_on_click()
	_update_petting(delta, Vector2(mouse - win.position))
	_update_reminders(delta)
	if delta > 0.0:
		var v := Vector2(mouse - _last_mouse).length() / delta
		_mouse_speed = lerpf(_mouse_speed, v, minf(1.0, delta * 12.0))
	_last_mouse = mouse
	_chase_cool = maxf(0.0, _chase_cool - delta)

	if _note_timer > 0.0:
		_note_timer -= delta
		if _note_timer <= 0.0:
			note.visible = false
			_update_passthrough()

	if _dragging:
		var before := _feet
		var moved := Vector2(mouse - _press_mouse)
		_use_screen_at(Vector2(mouse)) # dragged onto another screen: its floor and edges
		_place_pet(_press_window.x + int(moved.x), _press_feet.y + moved.y)
		buddy.drag_moved(_feet - before)
		return

	if not _hop.is_empty():
		_update_hop(delta)
		return
	if _perch_id != "":
		_perch_check -= delta
		if _perch_check <= 0.0:
			_perch_check = 0.5
			spy.follow(_perch_id)

	if _falling:
		_fall_v += GRAVITY * delta
		var y := _feet.y + _fall_v * delta
		if y >= _ground_y():
			y = _ground_y()
			_falling = false
			buddy.land(clampf(_fall_v / 2000.0, 0.25, 1.0)) # the further it fell, the bigger the splat
			buddy.mood = Pet.Mood.IDLE
		_place_pet(win.position.x, y)
		return

	_idle_time += delta
	if panel.visible:
		_target_x = -1.0
		if not _reply_open and buddy.mood != Pet.Mood.TALK:
			buddy.mood = Pet.Mood.LISTEN
		return

	if buddy.mood == Pet.Mood.SLEEP:
		return
	if DayTime.sleepy(_hour()) and _target_x < 0.0:
		_yawn_timer -= delta
		if _yawn_timer <= 0.0:
			_yawn_timer = randf_range(35.0, 80.0)
			buddy.flash(Pet.Mood.YAWN, 1.8)
	if _idle_time > DayTime.sleep_after(_hour()) and _target_x < 0.0:
		buddy.mood = Pet.Mood.SLEEP
		return

	if _chase_time > 0.0:
		_chase(delta, mouse)
		return
	var pointer_dx := float(mouse.x) - _feet.x
	if _perch_id == "" and _chase_cool <= 0.0 and not _args.has("no-wander") and not _body_rect().has_point(Vector2(mouse - win.position)) \
			and Chase.tempting(pointer_dx, _ground_y() - mouse.y, _mouse_speed) and randf() < Chase.CHANCE * delta:
		_chase_time = Chase.GIVE_UP
		_target_x = -1.0

	if _target_x < 0.0 and buddy.mood in [Pet.Mood.IDLE, Pet.Mood.DANCE, Pet.Mood.TIRED]:
		buddy.mood = _resting_mood()
		if buddy.mood == Pet.Mood.DANCE:
			_idle_time = 0.0 # nobody naps through a good song
			return # and it dances where it is

	if _target_x >= 0.0:
		var dx := _target_x - _wx
		if absf(dx) < 2.0:
			_target_x = -1.0
			buddy.mood = Pet.Mood.IDLE
		else:
			buddy.facing = signf(dx)
			buddy.mood = Pet.Mood.WALK
			_wx += signf(dx) * minf(WALK_SPEED * delta, absf(dx))
			var feet_x := _wx + win.size.x * 0.5
			if _perch_id != "" and (feet_x < _perch.position.x + 10 or feet_x > _perch.end.x - 10):
				_get_off(true) # walked off the end of the window
				return
			if not Rect2(_usable).has_point(Vector2(feet_x, _usable.end.y - 1)):
				_cross_screens(feet_x) # walked over the edge onto the next screen
				return
			_place_pet(int(_wx), _ground_y())
		return

	if _args.has("no-wander") or _args.has("shot"):
		return
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander_timer = randf_range(6.0, 16.0)
		var dir := -1 if randf() < 0.5 else 1
		var next := Screens.beside(_screens(), Screens.at(_screens(), _feet), dir)
		if _perch_id != "":
			if randf() < 0.3: # wander off the end and drop down
				_target_x = (_perch.position.x if dir < 0 else _perch.end.x) - win.size.x * 0.5
			else:
				_target_x = randf_range(_perch.position.x + PERCH_MARGIN, _perch.end.x - PERCH_MARGIN) - win.size.x * 0.5
		elif _sit_on_windows() and randf() < PERCH_CHANCE:
			spy.find_perch(_usable)
		elif next >= 0 and randf() < 0.2:
			# Off to visit the screen next door.
			var r: Rect2i = _screens()[next]
			_target_x = (r.position.x + 150.0 if dir > 0 else r.end.x - 150.0 - win.size.x)
		elif randf() < 0.6:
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
				buddy.grab(mb.position - buddy.position)
				_pressed = true
				_dragging = false
				_press_mouse = DisplayServer.mouse_get_position()
				_press_window = get_window().position
				_press_feet = _feet
				get_viewport().set_input_as_handled()
			elif not mb.pressed and _pressed:
				_pressed = false
				buddy.press(false)
				buddy.let_go()
				if _dragging:
					_dragging = false
					_drop()
				elif _click_wait > 0.0: # the second click of a double-click
					_click_wait = 0.0
					_on_double_click()
				else:
					_click_wait = DOUBLE_CLICK
				get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_MIDDLE and mb.pressed and on_body:
			# The X11 habit: middle-click pastes what you've highlighted.
			_help_with_text(DisplayServer.clipboard_get_primary(), "highlighted")
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and on_body:
			_open_menu(mb.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _pressed and not _dragging:
		if Vector2(DisplayServer.mouse_get_position() - _press_mouse).length() > DRAG_THRESHOLD:
			_dragging = true
			buddy.press(false) # lifted: it springs out of the squish
			_wake()
			buddy.mood = Pet.Mood.HELD
			_target_x = -1.0
	elif event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		if color_box.visible:
			close_color_box(false)
			get_viewport().set_input_as_handled()
		elif rename_box.visible:
			close_rename()
			get_viewport().set_input_as_handled()
		elif panel.visible:
			close_chat()
			get_viewport().set_input_as_handled()


## The pretend window for --perch=demo screenshots: a title bar and a few lines of "text".
func _draw_mock_window(mock: Node2D) -> void:
	var r := Rect2(Vector2(spy.fake.position - get_window().position), Vector2(spy.fake.size))
	mock.draw_rect(Rect2(r.position + Vector2(0, 6), r.size), Color(0, 0, 0, 0.12))
	mock.draw_rect(r, Color("fbfbfd"))
	mock.draw_rect(Rect2(r.position, Vector2(r.size.x, 34)), Color("e6e7ee"))
	for i in 3:
		mock.draw_circle(r.position + Vector2(r.size.x - 22 - i * 22, 17), 6, Color("c4c6d2"))
	for i in 6:
		var w := r.size.x * (0.82 if i % 3 != 2 else 0.5)
		mock.draw_rect(Rect2(r.position + Vector2(22, 60 + i * 30), Vector2(w - 22, 10)), Color("e3e5ec"))
	mock.draw_rect(r, Color("c9cbd6"), false, 1.5)


# --- reacting to the computer -------------------------------------------------


func _reacting() -> bool:
	return bool(_load_setting("react_to_computer", true))


## What it does when it's not doing anything else: dance to music, droop on low battery.
func _resting_mood() -> Pet.Mood:
	if not _reacting():
		return Pet.Mood.IDLE
	if watch.state.music:
		return Pet.Mood.DANCE
	if SystemState.tired(watch.state):
		return Pet.Mood.TIRED
	return Pet.Mood.IDLE


func _on_system_changed(before: Dictionary, now: Dictionary) -> void:
	buddy.sweating = _reacting() and now.busy
	if not _reacting():
		return
	for event in SystemState.events(before, now):
		match event:
			"music_on", "track_changed":
				if buddy.mood != Pet.Mood.SLEEP:
					_remark(event, "♪ Ooh, %s!" % now.track if now.track != "" else "♪ Ooh, music!", 10.0)
			"battery_low":
				_remark(event, "I'm getting tired… %d%% battery. Could you plug me in?" % now.battery, 0.0)
			"battery_critical":
				_remark(event, "Only %d%% battery left! Plug me in soon?" % now.battery, 0.0)
				if not _args.has("shot"):
					OS.create_process("notify-send", ["--app-name=Desktop Pet", "-u", "critical", buddy.pet_name, "Battery at %d%%" % now.battery])
			"plugged_in":
				buddy.flash(Pet.Mood.HAPPY, 1.6)
				_remark(event, "Ahh, that's better!", 0.0)
			"busy_on":
				_remark(event, "Phew, your computer's working hard!", 30.0)


## Says `text` about `event`, unless it said something about that in the last `minutes`.
func _remark(event: String, text: String, minutes: float) -> void:
	var now := Time.get_ticks_msec()
	if _said_at.has(event) and now - int(_said_at[event]) < minutes * 60000.0:
		return
	_said_at[event] = now
	if panel.visible or buddy.mood == Pet.Mood.SLEEP:
		return
	say(text, 3.5)


func _sit_on_windows() -> bool:
	return bool(_load_setting("sit_on_windows", true))


## WindowSpy answered: a window to hop onto, or where the one we're sitting on is now.
func _on_window_found(id: String, rect: Rect2i) -> void:
	if _dragging or _pressed or panel.visible or rename_box.visible or color_box.visible:
		return
	if _perch_id != "":
		if id != _perch_id or not _hop.is_empty():
			return
		if rect.size == Vector2i.ZERO or not XWin.sittable(rect, _usable):
			_get_off(false) # closed, minimised or moved somewhere it can't sit
		elif rect != _perch:
			# The window moved: ride along with it.
			var win := get_window()
			var dx := float(rect.position.x - _perch.position.x)
			_perch = rect
			_wx = clampf(_wx + dx, _perch.position.x + 10 - win.size.x * 0.5, _perch.end.x - 10 - win.size.x * 0.5)
			if _target_x >= 0.0:
				_target_x += dx
			_place_pet(int(_wx), _ground_y())
		return
	if id == "" or rect.size == Vector2i.ZERO or buddy.mood == Pet.Mood.SLEEP or _falling:
		return
	_hop_onto(id, rect)


## Jumps in an arc from where it stands up onto the top edge of window `rect`.
func _hop_onto(id: String, rect: Rect2i) -> void:
	var to_x := clampf(_feet.x, rect.position.x + PERCH_MARGIN, rect.end.x - PERCH_MARGIN)
	var to := Vector2(to_x, rect.position.y - 6.0)
	var dist := _feet.distance_to(to)
	_hop = {"from": _feet, "to": to, "t": 0.0, "time": clampf(0.35 + dist / 1400.0, 0.45, 1.1), "peak": maxf(0.0, _feet.y - to.y) * 0.5 + 60.0} # clears the edge, then drops onto it
	_perch_id = id
	_perch = rect
	_target_x = -1.0
	if absf(to.x - _feet.x) > 4.0:
		buddy.facing = signf(to.x - _feet.x)
	buddy.squish(0.4) # crouch for the jump
	buddy.mood = Pet.Mood.HAPPY


func _update_hop(delta: float) -> void:
	_hop.t += delta
	var k := clampf(_hop.t / _hop.time, 0.0, 1.0)
	var p: Vector2 = (_hop.from as Vector2).lerp(_hop.to, k)
	p.y -= 4.0 * float(_hop.peak) * k * (1.0 - k)
	_wx = p.x - get_window().size.x * 0.5
	_place_pet(int(_wx), p.y)
	if k >= 1.0:
		_hop = {}
		buddy.land(0.45)
		buddy.mood = Pet.Mood.IDLE
		_wander_timer = randf_range(4.0, 10.0)


## Leaves the window it's sitting on and falls to the floor; `hop` gives it a little jump off.
func _get_off(hop: bool) -> void:
	_perch_id = ""
	_perch = Rect2i()
	_hop = {}
	_target_x = -1.0
	_fall_v = -420.0 if hop else 0.0
	_falling = _feet.y < _ground_y() - 0.5
	buddy.mood = Pet.Mood.FALL if _falling else Pet.Mood.IDLE


# --- voice -------------------------------------------------------------------


func _speak_replies() -> bool:
	return bool(_load_setting("speak_replies", false))


func _fill_voice_menu() -> void:
	var sub: PopupMenu = _submenus["Voice"]
	sub.clear()
	sub.add_item("Talk to me" if not voice.listening() else "Stop listening", MENU_TALK)
	sub.add_check_item("Read replies aloud", MENU_SPEAK)
	sub.set_item_checked(sub.item_count - 1, _speak_replies() and voice.can_speak())
	sub.set_item_disabled(sub.item_count - 1, not voice.can_speak())
	var out: String = {"piper": "Piper", "spd-say": "speech-dispatcher"}.get(voice.found.tts, "not found")
	sub.add_separator("Speech out: %s" % out)
	sub.add_separator("Speech in: %s" % ("whisper.cpp" if voice.can_listen() else "not set up"))
	sub.add_item("Look for speech tools again", MENU_VOICE_LOOK)
	menu.add_submenu_node_item("Voice", sub)


func _toggle_listening() -> void:
	if voice.listening():
		voice.stop_listening()
	else:
		voice.start_listening()


func _on_voice_state() -> void:
	if voice.listening():
		panel.set_mic("listening")
		buddy.mood = Pet.Mood.LISTEN
	elif voice.transcribing():
		panel.set_mic("busy")
		buddy.mood = Pet.Mood.THINK
	else:
		panel.set_mic("idle")
		if buddy.mood in [Pet.Mood.LISTEN, Pet.Mood.THINK] and not ollama.is_busy():
			buddy.mood = Pet.Mood.LISTEN if panel.visible else Pet.Mood.IDLE


func _on_heard(text: String) -> void:
	if text.is_empty():
		if panel.visible:
			panel.show_error("I didn't catch that. Try again?")
		else:
			say("I didn't catch that.", 3.0)
		return
	if not panel.visible:
		open_chat()
	_send(text)


## Its feet have walked past the edge of the screen: carry on onto the next one, falling
## if its floor is lower, hopping up if it's higher.
func _cross_screens(feet_x: float) -> void:
	var old_floor := _ground_y()
	_use_screen_at(Vector2(feet_x, _feet.y))
	var new_floor := _ground_y()
	if new_floor > old_floor + 1.0:
		_place_pet(int(_wx), _feet.y)
		_target_x = -1.0
		_fall_v = 0.0
		_falling = true
		buddy.mood = Pet.Mood.FALL
	else:
		if new_floor < old_floor - 1.0:
			buddy.bounce()
		_place_pet(int(_wx), new_floor)


## Hops after the pointer; pounces if it catches it, gives up if it can't.
func _chase(delta: float, mouse: Vector2i) -> void:
	_chase_time -= delta
	var win := get_window()
	var dx := float(mouse.x) - _feet.x
	if absf(dx) < Chase.CATCH * buddy.pet_scale:
		_end_chase()
		buddy.bounce()
		buddy.flash(Pet.Mood.HAPPY, 1.2)
		return
	if _chase_time <= 0.0:
		_end_chase()
		buddy.facing = -signf(dx) # bored: turns its back on it
		return
	buddy.facing = signf(dx)
	buddy.mood = Pet.Mood.WALK
	_wx = clampf(_wx + signf(dx) * minf(Chase.SPEED * delta, absf(dx)), _usable.position.x, _usable.end.x - win.size.x)
	_place_pet(int(_wx), _ground_y())


func _end_chase() -> void:
	_chase_time = 0.0
	_chase_cool = randf_range(25.0, 50.0)
	buddy.mood = Pet.Mood.IDLE
	_idle_time = 0.0


## Files dragged onto the pet: it gulps the first one up and reads it.
func _on_files_dropped(files: PackedStringArray) -> void:
	if files.is_empty():
		return
	_wake()
	if ollama.is_busy():
		say("Hang on, I'm still answering!", 2.5)
		return
	var path := files[0]
	var name := path.get_file()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		say("I couldn't open %s." % name, 3.0)
		return
	var bytes := f.get_buffer(min(f.get_length(), 512 * 1024))
	f.close()
	var ask := "Summarise it in a few sentences."
	var kind := Attachment.kind(path, bytes.slice(0, 4096))
	var message := {}
	match kind:
		Attachment.TEXT:
			message = {"role": "user", "content": Attachment.prompt(name, bytes.get_string_from_utf8(), ask)}
		Attachment.PDF:
			var out: Array = []
			if OS.execute("pdftotext", ["-l", "20", path, "-"], out) != 0 or out.is_empty() or String(out[0]).strip_edges().is_empty():
				say("I can't read %s. (PDFs need pdftotext.)" % name, 3.5)
				return
			message = {"role": "user", "content": Attachment.prompt(name, out[0], ask)}
		Attachment.IMAGE:
			if not _model_caps.has("vision"):
				say("I can't see pictures with %s. A vision model like qwen2.5vl or llava can!" % (model if not model.is_empty() else "this model"), 4.5)
				return
			ask = "What's in this picture? Keep it short."
			message = {"role": "user", "content": ask, "images": [Marshalls.raw_to_base64(bytes)]}
		_:
			say("I can't read %s, sorry. Text files, PDFs and pictures work." % name, 3.5)
			return
	buddy.squish(0.5) # gulp
	buddy.flash(Pet.Mood.HAPPY, 1.0)
	if not panel.visible:
		open_chat()
	_ask(Attachment.label(name, ask), message)


## Asks the model about some text you copied or highlighted.
func _help_with_text(text: String, how: String) -> void:
	_wake()
	if text.strip_edges().is_empty():
		say("You haven't %s anything yet!" % how, 2.5)
		return
	if ollama.is_busy():
		say("Hang on, I'm still answering!", 2.5)
		return
	buddy.squish(0.4)
	if not panel.visible:
		open_chat()
	_ask("\"%s\" · What's this?" % Attachment.snippet(text), {"role": "user", "content": Attachment.clipboard_prompt(text)})


func _on_double_click() -> void:
	_wake()
	buddy.bounce()
	buddy.flash(Pet.Mood.HAPPY, 1.0)


## Stroking the pointer back and forth over the pet pets it; doing it fast tickles it.
func _update_petting(delta: float, pointer: Vector2) -> void:
	_giggle_quiet = maxf(0.0, _giggle_quiet - delta)
	var t := Time.get_ticks_msec() / 1000.0
	if _args.has("stroke"): # debug: a pretend hand stroking it, slowly or fast
		var hz := 4.0 if _args.stroke == "fast" else 1.0
		pointer = _body_rect().get_center() + Vector2(sin(t * TAU * hz) * 40.0, 0)
	if _pressed or _falling or rename_box.visible or not _body_rect().has_point(pointer):
		_strokes.lift()
	else:
		_strokes.feed(pointer.x, t)
	var n := _strokes.count(t)
	if n >= TICKLE_STROKES:
		_wake()
		buddy.flash(Pet.Mood.GIGGLE, 0.5)
		if _giggle_quiet <= 0.0 and not panel.visible:
			_giggle_quiet = 8.0
			say("Hehe, that tickles!", 1.8)
	elif n >= PET_STROKES and buddy.mood != Pet.Mood.SLEEP:
		_idle_time = 0.0
		buddy.flash(Pet.Mood.PETTED, 0.6)


func _on_click() -> void:
	if _alarm > 0.0: # a click silences a reminder
		_stop_alarm()
		buddy.flash(Pet.Mood.HAPPY, 1.2)
		return
	if rename_box.visible:
		close_rename()
		return
	if color_box.visible:
		close_color_box(true)
		return
	var was_asleep := buddy.mood == Pet.Mood.SLEEP
	_wake()
	if was_asleep:
		buddy.flash(Pet.Mood.WAVE, 2.0)
		var today := Time.get_date_string_from_system()
		if DayTime.period(_hour()) == DayTime.MORNING and _load_setting("greeted", "") != today:
			_save_setting("greeted", today)
			say("Good morning! Did you sleep well?", 3.0)
		else:
			say("Oh! Hi there.", 2.5)
		return
	if panel.visible:
		close_chat()
	else:
		open_chat()


func _drop() -> void:
	_perch_id = ""
	_perch = Rect2i()
	_hop = {}
	_place_on_floor(false)
	var win := get_window()
	var x := clampi(win.position.x, _usable.position.x, _usable.end.x - win.size.x)
	_place_pet(x, minf(_feet.y, _ground_y()))
	_wx = x
	_fall_v = 0.0
	_falling = _feet.y < _ground_y() - 0.5
	if _falling:
		buddy.mood = Pet.Mood.FALL
	if not _falling:
		buddy.land(0.25)
		buddy.mood = Pet.Mood.IDLE


func _wake() -> void:
	_idle_time = 0.0
	if buddy.mood == Pet.Mood.SLEEP:
		buddy.mood = Pet.Mood.IDLE


func open_chat() -> void:
	note.visible = false
	panel.visible = true
	panel.set_model(model)
	buddy.facing = 1.0
	buddy.flash(Pet.Mood.WAVE, 1.2)
	_layout()
	if not _args.has("shot"): # screenshots mustn't steal the keyboard from whatever you're typing in
		get_window().grab_focus()
		panel.focus_input()
	if model.is_empty():
		ollama.list_models()


func close_chat() -> void:
	voice.cancel_listening()
	voice.stop_speaking()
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
	_ask(text, {"role": "user", "content": text})
	if _reply_open and history.size() >= 2 and history[-2].content == text:
		_learn_from = text # typed or spoken (not a dropped file): may say something about you


## Shows `shown` in the bubble and sends `message` (which may carry a file or images).
func _ask(shown: String, message: Dictionary) -> void:
	_wake()
	if ollama.is_busy():
		return
	voice.stop_speaking()
	_speech_stream = SentenceStream.new()
	panel.add_user(shown)
	if model.is_empty():
		panel.show_error("No model yet. Pull one with `ollama pull qwen2.5:3b`, then right-click me.")
		ollama.list_models()
		return
	_tool_rounds = 0
	_pending_calls.clear()
	_learn_from = ""
	if shown != message.content:
		message.shown = shown
	history.append(message)
	history.append({"role": "assistant", "content": ""})
	_reply_open = true
	panel.start_reply()
	buddy.mood = Pet.Mood.THINK
	ollama.chat(model, history.slice(0, history.size() - 1), _system_prompt(), _tools(message))


func _on_token(piece: String) -> void:
	history[-1].content += piece
	buddy.mood = Pet.Mood.TALK
	panel.append_reply(piece)
	if _speak_replies() and panel.visible:
		for sentence in _speech_stream.feed(piece): # start talking at the first full stop
			voice.say(sentence)


func _on_finished() -> void:
	if not _pending_calls.is_empty() and _tool_rounds < MAX_TOOL_ROUNDS:
		_run_tools() # the model asked for tools: run them, then let it answer
		return
	_pending_calls.clear()
	_reply_open = false
	panel.end_reply()
	buddy.mood = Pet.Mood.LISTEN if panel.visible else Pet.Mood.IDLE
	buddy.flash(Pet.Mood.HAPPY, 1.6)
	if String(history[-1].content).strip_edges().is_empty():
		_drop_last_turn()
	elif not panel.visible:
		say("I answered you, click me to read it.", 4.0)
	elif _speak_replies():
		for sentence in _speech_stream.flush():
			voice.say(sentence)
	_save_chats()
	_learn()


# --- memories ---------------------------------------------------------------


func _learning() -> bool:
	return bool(_load_setting("learn_about_me", true))


## Asks the model, separately, whether the last message said anything lasting about you.
## Small models rarely think to call `remember` mid-chat, but are good at this one question.
func _learn() -> void:
	var text := _learn_from
	_learn_from = ""
	if text.is_empty() or not _learning() or not Memories.mentions_self(text) or model.is_empty():
		return
	_learning_from = text
	ollama.extract(model, Memories.extract_messages(text), Memories.EXTRACT_SCHEMA)


func _on_extracted(data: Variant) -> void:
	var saved := PackedStringArray()
	for fact in Memories.extracted_facts(data, _learning_from):
		var res := Memories.add(memories, fact, int(Time.get_unix_time_from_system()))
		memories = res[0]
		if res[1] == "saved":
			saved.append(fact)
	if saved.is_empty():
		return
	_save_memories()
	panel.add_note("💭 I'll remember: " + "; ".join(Array(saved).map(Memories.shown)))


func _on_failed(message: String) -> void:
	_reply_open = false
	panel.show_error(message)
	buddy.mood = Pet.Mood.IDLE
	if history.size() >= 2 and history[-1].role == "assistant":
		_drop_last_turn()


## Models love emoji; the default font has none, so fall back to the system's emoji font.
func _add_emoji_fallback(win: Window) -> void:
	var emoji := SystemFont.new()
	emoji.font_names = PackedStringArray(["Noto Color Emoji", "Apple Color Emoji", "Twemoji", "Symbola"])
	var font := ThemeDB.fallback_font.duplicate() as Font
	font.fallbacks = [emoji]
	var theme := Theme.new()
	theme.default_font = font
	win.theme = theme


# --- saved chats ------------------------------------------------------------

func _new_chat_id() -> String:
	return "%d-%d" % [Time.get_unix_time_from_system(), randi() % 100000]


## Saved chats aren't touched by screenshots and demos.
func _chats_enabled() -> bool:
	return not _args.has("shot") and not _args.has("demo")


func _current_chat() -> Dictionary:
	if _chat_id.is_empty():
		_chat_id = _new_chat_id()
	return ChatStore.make(_chat_id, _pet_kind, history, Time.get_datetime_string_from_system())


func _save_chats() -> void:
	if not _chats_enabled():
		return
	var f := FileAccess.open(CHATS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"current": _current_chat(), "recent": _recent}, "\t"))


func _load_chats() -> void:
	if not _chats_enabled():
		return
	var data := ChatStore.parse(FileAccess.get_file_as_string(CHATS_PATH))
	_recent = data.recent
	var cur: Dictionary = data.current
	if not cur.is_empty() and cur.get("pet", _pet_kind) == _pet_kind:
		_restore_chat(cur)
	elif not cur.is_empty():
		_recent = ChatStore.remember(_recent, cur) # a chat with another pet


## Files the chat you're in under Recent chats.
func _archive_current() -> void:
	if not history.is_empty():
		_recent = ChatStore.remember(_recent, _current_chat())


func _new_chat() -> void:
	ollama.cancel()
	_reply_open = false
	_archive_current()
	history.clear()
	panel.clear()
	_chat_id = _new_chat_id()
	_save_chats()


func _restore_chat(chat: Dictionary) -> void:
	ollama.cancel()
	_reply_open = false
	_chat_id = chat.get("id", _new_chat_id())
	history = (chat.get("messages", []) as Array).duplicate(true)
	panel.clear()
	for m: Dictionary in history:
		if m.role == "user":
			panel.add_user(m.get("shown", m.content))
		else:
			panel.add_reply(m.content)


## Removes the last exchange (back to and including your message), when it went nowhere.
func _drop_last_turn() -> void:
	while not history.is_empty() and history[-1].role != "user":
		history.pop_back()
	if not history.is_empty():
		history.pop_back()


# --- reminders --------------------------------------------------------------

## Tools for this message: reminders, if the model can call tools (and it's not a picture).
func _tools(message: Dictionary) -> Array:
	return _all_tools() if _model_caps.has("tools") and not message.has("images") else []


func _all_tools() -> Array:
	return Reminders.tools() + Memories.tools()


func _run_tools() -> void:
	_tool_rounds += 1
	var calls := Conversation.clean_tool_calls(_pending_calls)
	var results: Array = []
	for c: Dictionary in calls:
		results.append({"role": "tool", "tool_name": c.function.name, "content": _run_tool(c.function.name, c.function.arguments)})
	_pending_calls.clear()
	history[-1].tool_calls = calls
	history.append_array(results)
	history.append({"role": "assistant", "content": ""})
	ollama.chat(model, history.slice(0, history.size() - 1), _system_prompt(), _all_tools())


func _run_tool(name: String, args: Dictionary) -> String:
	var now_unix := Time.get_unix_time_from_system()
	match name:
		"set_reminder":
			var due := Reminders.due_from(args, now_unix, Time.get_datetime_dict_from_system())
			var text := str(args.get("message", "")).strip_edges()
			if due < 0.0 or text.is_empty():
				return "Not set: give a message and either in_minutes (a number) or at (a time like 15:30)."
			var r := _add_reminder(due, text)
			return "Reminder set %s: %s" % [Reminders.describe(r, now_unix), text]
		"list_reminders":
			if reminders.is_empty():
				return "No reminders are set."
			return "\n".join(reminders.map(func(r: Dictionary) -> String: return "- %s (%s)" % [r.text, Reminders.describe(r, now_unix)]))
		"cancel_reminder":
			var res := Reminders.cancel(reminders, str(args.get("message", "")))
			if res[0].is_empty():
				return "No reminder matched that."
			reminders = res[1]
			_save_reminders()
			return "Cancelled: " + ", ".join(res[0].map(func(r: Dictionary) -> String: return r.text))
		"remember":
			var saved := PackedStringArray()
			var notes := PackedStringArray()
			for fact in Memories.facts_from(args):
				var res := Memories.add(memories, fact, int(now_unix))
				memories = res[0]
				if res[1] == "saved":
					saved.append(fact)
				else:
					notes.append("%s: %s" % [res[1], fact])
			if saved.is_empty() and notes.is_empty():
				return "Not saved: give the facts to remember."
			if not saved.is_empty():
				_save_memories()
				buddy.flash(Pet.Mood.HAPPY, 1.0)
			return "\n".join((["Remembered: " + "; ".join(saved)] if not saved.is_empty() else []) + Array(notes))
		"forget":
			var res := Memories.forget(memories, str(args.get("words", "")))
			if res[0].is_empty():
				var known := "\n".join(memories.map(func(m: Dictionary) -> String: return "- " + m.text))
				return "Nothing remembered matched that. What you remember:\n" + (known if known != "" else "(nothing)")
			memories = res[1]
			_save_memories()
			return "Forgot: " + "; ".join(res[0].map(func(m: Dictionary) -> String: return m.text))
	return "Unknown tool: " + name


func _save_memories() -> void:
	if _args.has("shot"):
		return
	var f := FileAccess.open(MEMORIES_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(memories, "\t"))


func _add_reminder(due: float, text: String) -> Dictionary:
	var id := "%d-%d" % [int(due), randi() % 100000]
	reminders = Reminders.add(reminders, id, due, text)
	_save_reminders()
	for r: Dictionary in reminders:
		if r.id == id:
			return r
	return {}


func _save_reminders() -> void:
	if _args.has("shot"):
		return
	var f := FileAccess.open(REMINDERS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(reminders, "\t"))


func _load_reminders() -> void:
	if not _args.has("shot"):
		reminders = Reminders.parse(FileAccess.get_file_as_string(REMINDERS_PATH))


## Every frame: sets off reminders that are due, and keeps a ringing one bouncing.
func _update_reminders(delta: float) -> void:
	if not reminders.is_empty() and reminders[0].due <= Time.get_unix_time_from_system():
		var parts := Reminders.split_due(reminders, Time.get_unix_time_from_system())
		reminders = parts[1]
		_save_reminders()
		var late: bool = Time.get_unix_time_from_system() - parts[0][-1].due > 120.0
		_ring(("While I was away: " if late else "") + "\n".join(parts[0].map(func(r: Dictionary) -> String: return r.text)))
	if _alarm > 0.0:
		_alarm -= delta
		_alarm_hop -= delta
		if _alarm_hop <= 0.0 and not _pressed:
			_alarm_hop = 1.1
			buddy.bounce()
			buddy.flash(Pet.Mood.WAVE, 1.0)
		if _alarm <= 0.0:
			_stop_alarm()


func _ring(text: String) -> void:
	_wake()
	_alarm = ALARM_SECONDS
	_alarm_hop = 0.0
	say("%s\n(click me)" % text, ALARM_SECONDS)
	if not _args.has("shot"):
		OS.create_process("notify-send", ["--app-name=Desktop Pet", buddy.pet_name, text])
		OS.create_process("canberra-gtk-play", ["-i", "complete"])


func _stop_alarm() -> void:
	_alarm = 0.0
	note.visible = false
	_note_timer = 0.0
	_update_passthrough()


func _system_prompt() -> String:
	var now := Time.get_datetime_dict_from_system()
	if _args.has("hour"):
		now.hour = int(_args.hour)
	var prompt := Conversation.system_prompt(buddy.pet_name, buddy.description, Personality.line(_personality)) + "\n" + DayTime.describe(now)
	if buddy.accessory != "":
		prompt += "\n" + Conversation.wearing(buddy.accessory)
	var system := SystemState.describe(watch.state) if _reacting() else ""
	if system != "":
		prompt += "\n" + system
	if _model_caps.has("tools"):
		prompt += "\nYou can set, list and cancel reminders and timers with your tools. Only set one when the user asks you to remind them or time something."
		prompt += "\nWhen the user mentions something lasting about themselves (their name, people and pets in their life, hobbies, work, likes and dislikes), save it with remember. Use forget when they ask you to, or something stops being true."
	var known := Memories.describe(memories)
	if known != "":
		prompt += "\n" + known
	return prompt


## The local hour (or --hour=H for testing).
func _hour() -> int:
	return int(_args.get("hour", Time.get_datetime_dict_from_system().hour))


func _on_models(tags: Array) -> void:
	models = Models.chat_models(tags)
	model = Models.pick(tags, model)
	if not model.is_empty():
		ollama.show_capabilities(model)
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


func _build_rename() -> void:
	rename_box = PanelContainer.new()
	rename_box.add_theme_stylebox_override("panel", _note_box)
	var col := VBoxContainer.new()
	rename_box.add_child(col)
	_rename_title = Label.new()
	_rename_title.add_theme_color_override("font_color", ChatPanel.MUTED)
	_rename_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_rename_title)
	_rename_input = LineEdit.new()
	_rename_input.max_length = PetName.MAX_LENGTH
	_rename_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rename_input.select_all_on_focus = true
	_rename_field.bg_color = ChatPanel.FIELD
	for style in ["normal", "focus"]:
		_rename_input.add_theme_stylebox_override(style, _rename_field)
	_rename_input.add_theme_color_override("font_color", ChatPanel.INK)
	_rename_input.add_theme_color_override("font_placeholder_color", ChatPanel.MUTED)
	_rename_input.add_theme_color_override("caret_color", ChatPanel.ACCENT)
	_rename_input.add_theme_color_override("selection_color", Color(ChatPanel.ACCENT, 0.3))
	_rename_input.text_submitted.connect(_finish_rename)
	col.add_child(_rename_input)
	rename_box.visible = false
	add_child(rename_box)


func _build_color_box() -> void:
	color_box = PanelContainer.new()
	color_box.add_theme_stylebox_override("panel", _note_box)
	var col := VBoxContainer.new()
	color_box.add_child(col)
	_picker = ColorPicker.new()
	_picker.edit_alpha = false
	_picker.presets_visible = false
	_picker.color_modes_visible = false
	_picker.sliders_visible = false
	_picker.sampler_visible = false
	_picker.can_add_swatches = false
	_picker.hex_visible = true
	_picker.picker_shape = ColorPicker.SHAPE_OKHSL_CIRCLE
	_picker.color_changed.connect(func(c: Color) -> void: buddy.color = "#" + c.to_html(false)) # live preview
	col.add_child(_picker)
	var done := Button.new()
	done.text = "Done"
	done.pressed.connect(close_color_box.bind(true))
	col.add_child(done)
	# Match the cream bubble rather than Godot's dark theme.
	var button := StyleBoxFlat.new()
	button.bg_color = ChatPanel.ACCENT
	button.set_corner_radius_all(8)
	button.set_content_margin_all(6)
	var hover := button.duplicate() as StyleBoxFlat
	hover.bg_color = ChatPanel.ACCENT.lightened(0.12)
	for c: Control in _picker.find_children("*", "Control", true, false) + [done]:
		if c is Label:
			c.add_theme_color_override("font_color", ChatPanel.MUTED)
		elif c is LineEdit:
			for style in ["normal", "focus"]:
				c.add_theme_stylebox_override(style, _rename_field)
			c.add_theme_color_override("font_color", ChatPanel.INK)
		elif c is Button:
			for style in ["normal", "focus"]:
				c.add_theme_stylebox_override(style, button)
			c.add_theme_stylebox_override("hover", hover)
			c.add_theme_stylebox_override("pressed", hover)
			c.add_theme_color_override("font_color", Color.WHITE)
			c.add_theme_color_override("font_hover_color", Color.WHITE)
			c.add_theme_color_override("icon_normal_color", Color.WHITE)
	color_box.visible = false
	add_child(color_box)


## Opens the colour wheel above the pet, starting from its current colour.
func open_color_box() -> void:
	panel.visible = false
	note.visible = false
	rename_box.visible = false
	_color_before = buddy.color
	_picker.color = buddy.get("_base") if buddy.get("_base") is Color else Color.WHITE
	color_box.visible = true
	buddy.mood = Pet.Mood.LISTEN
	_layout()


## Keeps the new colour (saving it), or puts the old one back.
func close_color_box(keep: bool) -> void:
	color_box.visible = false
	buddy.mood = Pet.Mood.IDLE
	if keep:
		buddy.color = "#" + _picker.color.to_html(false)
		_save_setting(_pet_kind.to_lower() + "_color", buddy.color)
		buddy.flash(Pet.Mood.HAPPY, 1.2)
	else:
		buddy.color = _color_before
	_layout()


## Opens the rename box above the pet, with its current name ready to type over.
func open_rename() -> void:
	panel.visible = false
	note.visible = false
	_rename_title.text = "What should I be called?"
	_rename_input.text = buddy.pet_name
	_rename_input.placeholder_text = buddy.default_name
	rename_box.visible = true
	buddy.facing = 1.0
	buddy.mood = Pet.Mood.LISTEN
	_layout()
	if not _args.has("shot"):
		get_window().grab_focus()
		_rename_input.grab_focus()
		_rename_input.select_all()


func close_rename() -> void:
	rename_box.visible = false
	buddy.mood = Pet.Mood.IDLE
	_idle_time = 0.0
	_layout()


## Saves the new name (an empty one goes back to the pet's own name).
func _finish_rename(text: String) -> void:
	var name := PetName.clean(text)
	if name.is_empty():
		name = buddy.default_name
	close_rename()
	var changed := name != buddy.pet_name
	buddy.pet_name = name
	panel.set_pet_name(name)
	_save_setting(_pet_kind.to_lower() + "_name", "" if name == buddy.default_name else name)
	if changed:
		buddy.flash(Pet.Mood.HAPPY, 1.6)
		say("I'm %s now!" % name, 2.5)


func _build_menu() -> void:
	menu = PopupMenu.new()
	add_child(menu)
	menu.id_pressed.connect(_on_menu)
	menu.popup_hide.connect(_update_passthrough.call_deferred)
	for title in ["Model", "Pet", "Colour", "Personality", "Pet size", "Text size", "Recent chats", "Reminders", "Memories", "Accessory", "Voice"]:
		var sub := PopupMenu.new()
		sub.id_pressed.connect(_on_menu)
		menu.add_child(sub)
		_submenus[title] = sub
	_rebuild_menu()


## Fills a submenu with radio items `ids[i]` labelled `labels[i]`, ticking `ticked`.
func _fill_choices(title: String, labels: Array, first_id: int, ticked: int) -> void:
	var sub: PopupMenu = _submenus[title]
	sub.clear()
	for i in labels.size():
		sub.add_radio_check_item(labels[i], first_id + i)
		sub.set_item_checked(i, i == ticked)
	menu.add_submenu_node_item(title, sub)


func _submenu_index(title: String) -> int:
	for i in menu.item_count:
		if menu.get_item_submenu_node(i) == _submenus[title]:
			return i
	return -1


func _rebuild_menu() -> void:
	menu.clear()
	var sub: PopupMenu = _submenus["Model"]
	sub.clear()
	if models.is_empty():
		sub.add_item("No models found (refresh)", 999)
	for i in models.size():
		var name: String = models[i].name
		sub.add_radio_check_item(name + ("  ☁" if Models.is_cloud(models[i]) else ""), i)
		sub.set_item_checked(i, name == model)
	menu.add_submenu_node_item("Model", sub)
	if PETS.size() > 1: # a choice only once there's more than one pet
		_fill_choices("Pet", PETS.keys(), MENU_KIND, PETS.keys().find(_pet_kind))
	menu.add_separator(buddy.pet_name)
	var colors := buddy.colors()
	if not colors.is_empty():
		_fill_choices("Colour", Array(colors), MENU_COLOR, colors.find(buddy.color))
		var sub_c: PopupMenu = _submenus["Colour"]
		sub_c.add_separator()
		sub_c.add_radio_check_item("Custom…", MENU_CUSTOM_COLOR)
		sub_c.set_item_checked(sub_c.item_count - 1, buddy.color.begins_with("#"))
	var wear := buddy.accessories()
	if not wear.is_empty():
		_fill_choices("Accessory", ["None"] + Array(wear), MENU_ACCESSORY, wear.find(buddy.accessory) + 1)
	_fill_choices("Personality", Personality.NAMES, MENU_PERSONALITY, Personality.NAMES.find(_personality))
	menu.add_item("Rename %s…" % buddy.pet_name, MENU_RENAME)
	menu.add_separator()
	menu.add_item("Help with copied text", MENU_CLIPBOARD)
	var rem: PopupMenu = _submenus["Reminders"]
	rem.clear()
	var now := Time.get_unix_time_from_system()
	if not reminders.is_empty():
		rem.add_separator("Click one to cancel it")
	for i in reminders.size():
		var r: Dictionary = reminders[i]
		rem.add_item("%s, %s" % [Attachment.snippet(r.text, 22), Reminders.describe(r, now)], MENU_REMINDER + i)
	if not reminders.is_empty():
		rem.add_separator()
	rem.add_item("Focus for %d minutes" % Reminders.FOCUS_MINUTES, MENU_FOCUS)
	menu.add_submenu_node_item("Reminders" + (" (%d)" % reminders.size() if not reminders.is_empty() else ""), rem)
	var mem: PopupMenu = _submenus["Memories"]
	mem.clear()
	if memories.is_empty():
		mem.add_item("Nothing yet: tell %s about yourself" % buddy.pet_name, MENU_MEMORY - 1)
		mem.set_item_disabled(0, true)
	else:
		mem.add_separator("Click one to forget it")
		for i in memories.size():
			mem.add_item(Attachment.snippet(Memories.shown(memories[i].text), 40), MENU_MEMORY + i)
		mem.add_separator()
		mem.add_item("Forget everything", MENU_FORGET_ALL)
	mem.add_separator()
	mem.add_check_item("Pick up things I mention", MENU_LEARN)
	mem.set_item_checked(mem.get_item_index(MENU_LEARN), _learning())
	menu.add_submenu_node_item("Memories" + (" (%d)" % memories.size() if not memories.is_empty() else ""), mem)
	_fill_voice_menu()
	menu.add_separator()
	_fill_choices("Pet size", SIZE_NAMES, MENU_PET, _pet_size)
	_fill_choices("Text size", SIZE_NAMES, MENU_TEXT, _text_size)
	menu.add_check_item("React to my computer", MENU_REACT)
	menu.set_item_checked(menu.get_item_index(MENU_REACT), _reacting())
	menu.add_check_item("Sit on windows", MENU_SIT)
	menu.set_item_checked(menu.get_item_index(MENU_SIT), _sit_on_windows())
	menu.add_check_item("Start on login", MENU_AUTOSTART)
	menu.set_item_checked(menu.get_item_index(MENU_AUTOSTART), FileAccess.file_exists(_autostart_path()))
	menu.add_separator()
	menu.add_item("New chat", MENU_NEW_CHAT)
	if not _recent.is_empty():
		var recent: PopupMenu = _submenus["Recent chats"]
		recent.clear()
		for i in _recent.size():
			var c: Dictionary = _recent[i]
			recent.add_item("%s · %s" % [c.get("title", "Chat"), ChatStore.short_date(c.get("updated", ""))], MENU_RECENT + i)
		menu.add_submenu_node_item("Recent chats", recent)
	menu.add_item("Forget this chat", MENU_CLEAR)
	menu.add_item("Quit Desktop Pet", MENU_QUIT)


func _open_menu(at: Vector2) -> void:
	_wake()
	ollama.list_models()
	_rebuild_menu()
	menu.reset_size()
	var size := get_viewport_rect().size
	# Up and to the left of the pointer, so submenus have room to open to the right.
	var pos := at - Vector2(menu.size)
	pos.x = clampf(pos.x, 0, size.x - menu.size.x)
	pos.y = clampf(pos.y, 0, size.y - menu.size.y)
	menu.position = Vector2i(pos)
	menu.popup()
	_update_passthrough()


func _on_menu(id: int) -> void:
	match id:
		MENU_QUIT:
			get_tree().quit()
		MENU_RENAME:
			open_rename()
		MENU_CLIPBOARD:
			var text := DisplayServer.clipboard_get()
			_help_with_text(text if not text.strip_edges().is_empty() else DisplayServer.clipboard_get_primary(), "copied")
		MENU_SPEAK:
			_save_setting("speak_replies", not _speak_replies())
			if not _speak_replies():
				voice.stop_speaking()
		MENU_TALK:
			if not panel.visible:
				open_chat()
			_toggle_listening()
		MENU_VOICE_LOOK:
			voice.refresh()
			var hint := Speech.setup_hint(voice.found)
			say(hint if hint != "" else "Found everything! I can talk and listen now.", 5.0)
		MENU_REACT:
			_save_setting("react_to_computer", not _reacting())
			buddy.sweating = _reacting() and watch.state.busy
			if buddy.mood in [Pet.Mood.DANCE, Pet.Mood.TIRED]:
				buddy.mood = _resting_mood()
		MENU_SIT:
			_save_setting("sit_on_windows", not _sit_on_windows())
			if not _sit_on_windows() and _perch_id != "":
				_get_off(true)
		MENU_AUTOSTART:
			_set_autostart(not FileAccess.file_exists(_autostart_path()))
		MENU_CLEAR:
			ollama.cancel()
			_reply_open = false
			history.clear()
			panel.clear()
			_chat_id = _new_chat_id()
			_save_chats()
		MENU_CUSTOM_COLOR:
			open_color_box()
		MENU_FOCUS:
			_add_reminder(Time.get_unix_time_from_system() + Reminders.FOCUS_MINUTES * 60.0, "Focus time's up! Stretch and take a break.")
			say("Focus time! I'll tell you in %d minutes." % Reminders.FOCUS_MINUTES, 3.0)
		MENU_NEW_CHAT:
			_new_chat()
			open_chat()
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
			# A new pet is a new character: start its chat fresh (the old one is kept).
			_new_chat()
			say(Personality.hello(_personality, buddy.pet_name), 2.5)
		_ when id >= MENU_COLOR and id < MENU_COLOR + buddy.colors().size():
			buddy.color = buddy.colors()[id - MENU_COLOR]
			_save_setting(_pet_kind.to_lower() + "_color", buddy.color)
			buddy.flash(Pet.Mood.HAPPY, 1.2)
		MENU_LEARN:
			_save_setting("learn_about_me", not _learning())
		MENU_FORGET_ALL:
			memories.clear()
			_save_memories()
			say("All forgotten. Nice to meet you!", 2.5)
		_ when id >= MENU_MEMORY and id < MENU_MEMORY + memories.size():
			var m: Dictionary = memories[id - MENU_MEMORY]
			memories.remove_at(id - MENU_MEMORY)
			_save_memories()
			say("Forgot: %s" % Attachment.snippet(Memories.shown(m.text)), 2.5)
		_ when id >= MENU_REMINDER and id < MENU_REMINDER + reminders.size():
			var r: Dictionary = reminders[id - MENU_REMINDER]
			reminders.remove_at(id - MENU_REMINDER)
			_save_reminders()
			say("Cancelled: %s" % Attachment.snippet(r.text), 2.5)
		_ when id >= MENU_RECENT and id < MENU_RECENT + _recent.size():
			var chat: Dictionary = _recent[id - MENU_RECENT]
			_recent.remove_at(id - MENU_RECENT)
			_archive_current()
			_restore_chat(chat)
			_save_chats()
			open_chat()
		_ when id >= MENU_ACCESSORY and id <= MENU_ACCESSORY + buddy.accessories().size():
			var i := id - MENU_ACCESSORY
			buddy.accessory = "" if i == 0 else buddy.accessories()[i - 1]
			_save_setting(_pet_kind.to_lower() + "_accessory", buddy.accessory)
			buddy.squish(0.35)
			buddy.flash(Pet.Mood.HAPPY, 1.2)
		_ when id >= MENU_PERSONALITY and id < MENU_PERSONALITY + Personality.NAMES.size():
			_personality = Personality.NAMES[id - MENU_PERSONALITY]
			_save_setting(_pet_kind.to_lower() + "_personality", _personality)
			buddy.flash(Pet.Mood.WAVE, 1.2)
			say(Personality.hello(_personality, buddy.pet_name), 2.5)
		_ when id >= MENU_PET and id < MENU_PET + SIZE_NAMES.size():
			_pet_size = id - MENU_PET
			_save_setting("pet_size", _pet_size)
			_apply_sizes()
		_:
			if id >= 0 and id < models.size():
				model = models[id].name
				_model_caps = []
				ollama.show_capabilities(model)
				_save_setting("model", model)
				panel.set_model(model)
				say("Switched to %s." % model, 2.5)
	_update_passthrough.call_deferred()


## Copies the settings saved under the app's old name (Perch), if there are no new ones yet.
func _migrate_settings() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		return
	var old_path := OS.get_user_data_dir().get_base_dir().path_join(OLD_SETTINGS[0]).path_join(OLD_SETTINGS[1])
	var old := ConfigFile.new()
	if old.load(old_path) != OK or not old.has_section(OLD_SETTINGS[2]):
		return
	var cfg := ConfigFile.new()
	for key in old.get_section_keys(OLD_SETTINGS[2]):
		cfg.set_value(SETTINGS_SECTION, key, old.get_value(OLD_SETTINGS[2], key))
	cfg.save(SETTINGS_PATH)


func _autostart_path() -> String:
	return Autostart.path(OS.get_environment("XDG_CONFIG_HOME"), OS.get_environment("HOME"))


## Adds or removes the login entry. It starts the app the way it's running now: the same
## Godot binary, project folder and OLLAMA_HOST.
func _set_autostart(on: bool) -> void:
	var path := _autostart_path()
	if not on:
		DirAccess.remove_absolute(path)
		say("I won't start when you log in.", 2.5)
		return
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var project := "" if OS.has_feature("template") else ProjectSettings.globalize_path("res://").trim_suffix("/")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		say("Couldn't write %s." % path, 4.0)
		return
	f.store_string(Autostart.entry(OS.get_executable_path(), project, OS.get_environment("OLLAMA_HOST")))
	f.close()
	say("I'll start when you log in!", 2.5)


func _load_setting(key: String, fallback: Variant) -> Variant:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return fallback
	return cfg.get_value(SETTINGS_SECTION, key, fallback)


func _save_setting(key: String, value: Variant) -> void:
	if _args.has("shot"):
		return # screenshots never change your settings
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value(SETTINGS_SECTION, key, value)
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


func _debug_drag() -> void:
	await get_tree().create_timer(0.5).timeout
	var v: PackedFloat64Array = str(_args.drag).split_floats(",")
	var win := get_window()
	var at := _feet - Vector2(0, 160) # picked up first, so there's room to hang below
	_place_pet(int(at.x - win.size.x * 0.5), at.y)
	buddy.grab(_body_rect().position + Vector2(_body_rect().size.x * 0.5, 12.0) - buddy.position)
	buddy.mood = Pet.Mood.HELD
	buddy.flash(Pet.Mood.HELD, 0.0)
	_pressed = true # smooth frame rate, and no wandering
	var t := 0.0
	while t < 0.4:
		var dt := get_process_delta_time()
		t += dt
		var before := _feet
		at += Vector2(v[0], v[1]) * dt
		_place_pet(int(at.x - win.size.x * 0.5), at.y)
		buddy.drag_moved(_feet - before)
		await get_tree().process_frame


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
