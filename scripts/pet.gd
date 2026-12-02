class_name Pet
extends Node2D
## What every pet shares: moods, blinking, landing squash, hearts, the sleepy "z"s and
## the ground shadow. Subclasses draw the creature itself into `_body` and pose it in
## `_pose()`. The node's origin is the ground point under the pet.

enum Mood { IDLE, WALK, LISTEN, THINK, TALK, SLEEP, HELD, WAVE, HAPPY, FALL, PETTED, GIGGLE, YAWN, DANCE, TIRED }

const HEART := Color("f0627a")
const INK := Color("2e1727")

## Who the pet is. Set these in the subclass's _init: the name shows in the chat and the
## description tells the model what it is ("You are <name>, <description>").
var pet_name := "Pet"
var description := "a small creature."
## Something it wears: one of accessories(), or "" for nothing.
var accessory := "":
	set(v):
		accessory = v if accessories().has(v) else ""
		_body.queue_redraw()
## The name it has until the user renames it.
var default_name := "Pet"
## One of colors(), or any "#rrggbb" for a pet with colours. Setting it recolours the pet;
## anything else picks the default.
var color := "":
	set(v):
		var names := colors()
		var custom := not names.is_empty() and v.begins_with("#") and v.length() == 7 and v.is_valid_html_color()
		color = v if names.has(v) or custom else (names[0] if not names.is_empty() else "")
		_apply_color()
var mood := Mood.IDLE
## A sweat drop runs down its head (the computer's working hard). Shown whatever the mood.
var sweating := false
var facing := 1.0 ## 1 = right, -1 = left
## Where the mouse is, in this node's local space. The eyes follow it.
var look_at_point := Vector2.ZERO
var pet_scale := 1.15:
	set(v):
		if not is_equal_approx(v, pet_scale):
			pet_scale = v
			_rescale()

# Built in initialisers (which run before any _init) so subclasses can use them in theirs.
var _shadow := Node2D.new()
var _body := Node2D.new() ## the subclass's own drawing goes in here
var _fx := Node2D.new()
var _t := 0.0
var _blink := 0.0
var _next_blink := 3.0
var _sway := 0.0
## The squish spring: 1 = squashed flat into a puddle, 0 = rest, negative = stretched tall.
var _squish := 0.0
var _squish_v := 0.0
var _squish_depth := 0.0 ## how flat to hold it while _squish_hold runs
var _squish_hold := 0.0
var _pressed_down := false
## Jelly drag: while held, the body lags behind the grab point on a wobbly spring.
## `_lag` is where the body's mass is relative to rest, in local px.
const LAG_STIFFNESS := 230.0
const LAG_DAMPING := 0.3 ## fraction of critical damping: low = wobbly
const LAG_MAX := 62.0 ## px at pet_scale 1, so a fast flick can't tear it apart
const SAG := 10.0 ## px it droops under its own weight while held still
var _lag := Vector2.ZERO
var _lag_v := Vector2.ZERO
var _grab := Vector2.ZERO ## the held point, in local space
var _held := false
## A jump (double-click): height above the ground in px (negative = up) and its speed.
const JUMP_HEIGHT := 56.0
const JUMP_GRAVITY := 2200.0
var _jump := 0.0
var _jump_v := 0.0
var _mood_t := 0.0 ## seconds the shown mood has been showing
var _last_shown := Mood.IDLE
var _flash_mood := Mood.IDLE
var _flash_time := 0.0
var _hearts: Array = [] ## {pos, vel, life, size}
var _heart_timer := 0.0


func _init() -> void:
	_shadow.draw.connect(_draw_shadow)
	add_child(_shadow)
	add_child(_body)
	_fx.draw.connect(_draw_fx)
	add_child(_fx)


## Shows `m` for `seconds`, then goes back to whatever `mood` is.
func flash(m: Mood, seconds: float) -> void:
	_flash_mood = m
	_flash_time = seconds


## Squashes flat (`strength` 1 = a full puddle), holds for a beat, then springs back up
## past its normal height and wobbles to a stop.
func squish(strength := 1.0) -> void:
	strength = clampf(strength, 0.0, 1.0)
	_squish_depth = maxf(strength, _squish_depth if _squish_hold > 0.0 else 0.0)
	_squish_hold = maxf(_squish_hold, 0.05 + 0.3 * maxf(0.0, strength - 0.3))
	_squish_v = maxf(_squish_v, 16.0 * strength) # slams down, rather than easing in


## Hit the floor; `strength` 0..1 is how hard. Hard landings splat into a puddle.
func land(strength := 1.0) -> void:
	squish(strength)


## Held down by the mouse: squishes a little like pressed jelly, springs back on release.
func press(down: bool) -> void:
	_pressed_down = down
	if down:
		_squish_v = maxf(_squish_v, 4.0)


## Jumps straight up and lands with a squish.
func bounce() -> void:
	if _jump == 0.0:
		_jump_v = -sqrt(2.0 * JUMP_GRAVITY * JUMP_HEIGHT)


func _update_jump(delta: float) -> void:
	if _jump == 0.0 and _jump_v == 0.0:
		return
	_jump_v += JUMP_GRAVITY * delta
	_jump += _jump_v * delta
	if _jump >= 0.0:
		_jump = 0.0
		_jump_v = 0.0
		squish(0.55)


func _update_squish(delta: float) -> void:
	_squish_hold = maxf(0.0, _squish_hold - delta)
	var target := 0.0
	if _pressed_down:
		target = 0.35
	if _squish_hold > 0.0:
		target = maxf(target, _squish_depth)
	# Stiff and well damped going down (a splat), soft and bouncy coming back (a spring).
	var k := 480.0 if target > 0.0 else 210.0
	var c := 2.0 * sqrt(k) * (0.8 if target > 0.0 else 0.2)
	var steps := maxi(1, ceili(delta * 240.0))
	var dt := delta / steps
	for i in steps:
		_squish_v += (-k * (_squish - target) - c * _squish_v) * dt
		_squish += _squish_v * dt
	if target == 0.0 and absf(_squish) < 0.002 and absf(_squish_v) < 0.02:
		_squish = 0.0
		_squish_v = 0.0


func shown_mood() -> Mood:
	return _flash_mood if _flash_time > 0.0 else mood


## The area the pet covers, in this node's local space (for clicks and passthrough).
func local_bounds() -> Rect2:
	return Rect2()


## The part that catches clicks (and that the chat bubble sits above). Usually the body at
## rest, tighter than local_bounds(), which also covers stretches, hops and the drag.
func click_rect() -> Rect2:
	return local_bounds()


## Picked up by the mouse at `at` (local space).
func grab(at: Vector2) -> void:
	_grab = at
	_held = true


func let_go() -> void:
	_held = false


## The window moved by `d` px while held: the body's mass stays behind for a moment.
func drag_moved(d: Vector2) -> void:
	_lag -= d
	_clamp_lag()


func _clamp_lag() -> void:
	var limit := LAG_MAX * pet_scale
	if _lag.length() > limit:
		var dir := _lag.normalized()
		_lag = dir * limit
		var out := _lag_v.dot(dir)
		if out > 0.0:
			_lag_v -= dir * out


func _update_lag(delta: float) -> void:
	var target := Vector2(0, SAG * pet_scale) if _held else Vector2.ZERO
	var c := 2.0 * sqrt(LAG_STIFFNESS) * LAG_DAMPING
	var steps := maxi(1, ceili(delta * 240.0))
	var dt := delta / steps
	for i in steps:
		_lag_v += (-LAG_STIFFNESS * (_lag - target) - c * _lag_v) * dt
		_lag += _lag_v * dt
	_clamp_lag()
	if not _held and _lag.length() < 0.05 and _lag_v.length() < 0.5:
		_lag = Vector2.ZERO
		_lag_v = Vector2.ZERO


## The colours this pet comes in, by name. The first is its default.
func colors() -> PackedStringArray:
	return PackedStringArray()


## Things this pet can wear, by name.
func accessories() -> PackedStringArray:
	return PackedStringArray()


## Every point of the drawing's edge (and anything it wears), in this node's local space.
## Tests check these all stay inside local_bounds() whatever the pet is doing.
func outline_points() -> PackedVector2Array:
	return PackedVector2Array()


## Called when `color` changes: update the palette (and the description, if it mentions it).
func _apply_color() -> void:
	pass


## Called when pet_scale changes.
func _rescale() -> void:
	pass


## Sets the creature's pose for this frame.
func _pose(_m: Mood) -> void:
	pass


## Where hearts and "z"s come from, in this node's local space.
func _head_pos() -> Vector2:
	return Vector2.ZERO


## Ground shadow radius in screen pixels at the current size.
func _shadow_radius() -> float:
	return 40.0 * pet_scale


func _process(delta: float) -> void:
	_t += delta
	_flash_time = maxf(0.0, _flash_time - delta)
	_mood_t += delta
	if shown_mood() != _last_shown:
		_last_shown = shown_mood()
		_mood_t = 0.0
	_update_squish(delta)
	_update_lag(delta)
	_update_jump(delta)
	_blink = maxf(0.0, _blink - delta)
	_sway = maxf(0.0, _sway - delta)
	_next_blink -= delta
	if _next_blink <= 0.0:
		_next_blink = randf_range(2.5, 6.0)
		if randf() < 0.25:
			_sway = 2.0
		else:
			_blink = 0.16
	_pose(shown_mood())
	_update_hearts(delta)
	_shadow.queue_redraw()
	_fx.queue_redraw()


func _update_hearts(delta: float) -> void:
	if shown_mood() in [Mood.HAPPY, Mood.PETTED]:
		_heart_timer -= delta
		if _heart_timer <= 0.0:
			_heart_timer = 0.18 if shown_mood() == Mood.HAPPY else 0.45
			_hearts.append({
				"pos": _head_pos() + Vector2(randf_range(-45, 45), randf_range(-45, -5)) * pet_scale,
				"vel": Vector2(randf_range(-15, 15), randf_range(-60, -35)) * pet_scale,
				"life": 1.0,
				"size": randf_range(5.0, 9.0) * pet_scale,
			})
	for h: Dictionary in _hearts:
		h.pos += h.vel * delta
		h.life -= delta * 0.9
	_hearts = _hearts.filter(func(h: Dictionary) -> bool: return h.life > 0.0)


func _draw_shadow() -> void:
	if shown_mood() in [Mood.FALL, Mood.HELD]:
		return # off the ground: a shadow at its feet would float in mid-air
	_shadow.draw_set_transform(Vector2(0, -1), 0, Vector2(1, 0.16))
	_shadow.draw_circle(Vector2.ZERO, _shadow_radius(), Color(0.3, 0.3, 0.45, 0.28))


func _draw_fx() -> void:
	for h: Dictionary in _hearts:
		_draw_heart(h.pos, h.size, Color(HEART, clampf(h.life * 1.5, 0.0, 1.0)))
	if sweating and not shown_mood() in [Mood.SLEEP, Mood.FALL]:
		_draw_sweat()
	if shown_mood() == Mood.SLEEP:
		var font := ThemeDB.fallback_font
		var at := _head_pos() + Vector2(facing * 20, 0) * pet_scale
		for i in 3:
			var phase := fmod(_t * 0.5 + i / 3.0, 1.0)
			var pos := at + Vector2(facing * phase * 30, -phase * 50) * pet_scale
			var size := int((14 + i * 4) * pet_scale)
			var alpha := sin(phase * PI)
			_fx.draw_string_outline(font, pos, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, size, int(4 * pet_scale), Color(1, 1, 1, alpha * 0.8))
			_fx.draw_string(font, pos, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(INK, alpha))


## A drop that forms beside the head, runs down and fades, over and over.
func _draw_sweat() -> void:
	var phase := fmod(_t * 0.7, 1.0)
	var k := pet_scale
	var at := _head_pos() + Vector2(-facing * 62.0, 14.0 + phase * 30.0) * k # just off the side of its head
	var r := (4.5 + 3.0 * minf(1.0, phase * 4.0)) * k
	var col := Color(0.55, 0.8, 1.0, 0.9 * (1.0 - smoothstep(0.7, 1.0, phase)))
	var drop := PackedVector2Array([at + Vector2(0, -r * 2.2)])
	for i in 13:
		var a := lerpf(-0.25, PI + 0.25, i / 12.0)
		drop.append(at + Vector2(cos(a), sin(a)) * r)
	_fx.draw_colored_polygon(drop, col)
	drop.append(drop[0])
	_fx.draw_polyline(drop, Color(INK, col.a * 0.8), 1.6 * k, true)
	_fx.draw_circle(at + Vector2(-r * 0.35, -r * 0.1), r * 0.3, Color(1, 1, 1, col.a))


func _draw_heart(at: Vector2, s: float, c: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := i / 24.0 * TAU
		# The classic heart curve, roughly 2s wide.
		var x := 16.0 * pow(sin(a), 3)
		var y := -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))
		pts.append(at + Vector2(x, y) * s / 16.0)
	_fx.draw_colored_polygon(pts, c)
