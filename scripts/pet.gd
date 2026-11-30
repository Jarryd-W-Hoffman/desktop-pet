class_name Pet
extends Node2D
## What every pet shares: moods, blinking, landing squash, hearts, the sleepy "z"s and
## the ground shadow. Subclasses draw the creature itself into `_body` and pose it in
## `_pose()`. The node's origin is the ground point under the pet.

enum Mood { IDLE, WALK, LISTEN, THINK, TALK, SLEEP, HELD, WAVE, HAPPY }

const HEART := Color("f0627a")
const INK := Color("2e1727")

## Who the pet is. Set these in the subclass's _init: the name shows in the chat and the
## description tells the model what it is ("You are <name>, <description>").
var pet_name := "Pet"
var description := "a small creature."
var mood := Mood.IDLE
var facing := 1.0 ## 1 = right, -1 = left
## Where the mouse is, in this node's local space. The eyes follow it.
var look_at_point := Vector2.ZERO
## How fast the pet is being dragged or flying, in screen px/s. Pets can stretch with it.
var velocity := Vector2.ZERO
## Off the floor (held or flying): no ground shadow under it.
var in_air := false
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
var _wall_squash := 0.0
var _wall_side := 1.0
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


## Hit a screen edge; `strength` 0..1 is how hard, `side` -1 = left edge, 1 = right.
func hit_wall(strength := 1.0, side := 1.0) -> void:
	_wall_squash = maxf(_wall_squash, clampf(strength, 0.0, 1.0))
	_wall_side = signf(side)


func shown_mood() -> Mood:
	return _flash_mood if _flash_time > 0.0 else mood


## The area the pet covers, in this node's local space (for clicks and passthrough).
func local_bounds() -> Rect2:
	return Rect2()


## The pet's solid body at rest, in local space: what hits the screen edges when it's
## thrown. Tighter than local_bounds(), which leaves room for arms, hops and squash.
func hit_box() -> Rect2:
	return local_bounds()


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
	_update_squish(delta)
	_wall_squash = move_toward(_wall_squash, 0.0, delta * 3.5)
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
	if shown_mood() == Mood.HAPPY:
		_heart_timer -= delta
		if _heart_timer <= 0.0:
			_heart_timer = 0.18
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
	if in_air:
		return
	_shadow.draw_set_transform(Vector2(0, -1), 0, Vector2(1, 0.16))
	_shadow.draw_circle(Vector2.ZERO, _shadow_radius(), Color(0.3, 0.3, 0.45, 0.28))


func _draw_fx() -> void:
	for h: Dictionary in _hearts:
		_draw_heart(h.pos, h.size, Color(HEART, clampf(h.life * 1.5, 0.0, 1.0)))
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


func _draw_heart(at: Vector2, s: float, c: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := i / 24.0 * TAU
		# The classic heart curve, roughly 2s wide.
		var x := 16.0 * pow(sin(a), 3)
		var y := -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))
		pts.append(at + Vector2(x, y) * s / 16.0)
	_fx.draw_colored_polygon(pts, c)
