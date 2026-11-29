class_name Buddy
extends Node2D
## The giraffe, animated from the poses in art/giraffe (cut from the sprite sheet
## by tools/extract_sprites.py). The node's origin is the point between its feet.

enum Mood { IDLE, WALK, LISTEN, THINK, TALK, SLEEP, HELD, WAVE, HAPPY }

const FRAMES_DIR := "res://art/giraffe/"
const WALK_CYCLE := ["walk1", "walk2", "walk3", "walk2"]
const WALK_FPS := 7.0

var mood := Mood.IDLE
var facing := 1.0 ## 1 = right, -1 = left
## Where the mouse is, in this node's local space (kept for callers; unused by the sprites).
var look_at_point := Vector2.ZERO
## Overall size. 1.0 = the sheet's pixels.
var pet_scale := 1.15:
	set(v):
		pet_scale = v
		queue_redraw()

var _frames := {} ## name -> {texture, anchor: Vector2, facing: float}
var _sprite: Sprite2D
var _t := 0.0
var _blink := 0.0
var _next_blink := 3.0
var _sway := 0.0
var _squash := 0.0
var _flash_mood := Mood.IDLE
var _flash_time := 0.0


func _init() -> void:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FRAMES_DIR + "frames.json"))
	for name: String in meta:
		var m: Dictionary = meta[name]
		_frames[name] = {
			"texture": load(FRAMES_DIR + name + ".png"),
			"anchor": Vector2(m.anchor[0], m.anchor[1]),
			"facing": float(m.facing),
		}
	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_sprite)


## Shows `m` for `seconds`, then goes back to whatever `mood` is.
func flash(m: Mood, seconds: float) -> void:
	_flash_mood = m
	_flash_time = seconds


func land() -> void:
	_squash = 1.0


## The area the giraffe covers, in this node's local space (for clicks and passthrough).
func local_bounds() -> Rect2:
	var w := 112.0 * pet_scale
	var h := 150.0 * pet_scale
	return Rect2(-w * 0.5, -h, w, h + 4)


func shown_mood() -> Mood:
	return _flash_mood if _flash_time > 0.0 else mood


func _process(delta: float) -> void:
	_t += delta
	_flash_time = maxf(0.0, _flash_time - delta)
	_squash = move_toward(_squash, 0.0, delta * 3.5)
	_blink = maxf(0.0, _blink - delta)
	_sway = maxf(0.0, _sway - delta)
	_next_blink -= delta
	if _next_blink <= 0.0:
		_next_blink = randf_range(2.5, 6.0)
		if randf() < 0.25:
			_sway = 1.6
		else:
			_blink = 0.18

	var frame := "idle"
	var bob := 0.0
	var sx := 1.0
	var sy := 1.0
	var tilt := 0.0
	match shown_mood():
		Mood.IDLE, Mood.LISTEN:
			frame = "blink" if _blink > 0.0 else ("sway" if _sway > 0.0 else "idle")
			sy += sin(_t * 2.0) * 0.012
		Mood.WALK:
			frame = WALK_CYCLE[int(_t * WALK_FPS) % WALK_CYCLE.size()]
			bob = -absf(sin(_t * WALK_FPS * PI * 0.5)) * 2.0
		Mood.THINK:
			frame = "typing"
		Mood.TALK:
			frame = "typing"
			bob = -absf(sin(_t * 9.0)) * 2.0
		Mood.SLEEP:
			frame = "sleep"
			sy += sin(_t * 1.3) * 0.02
		Mood.HELD:
			frame = "happy"
			tilt = sin(_t * 10.0) * 0.08
		Mood.WAVE:
			frame = "wave"
		Mood.HAPPY:
			frame = "happy"
			bob = -absf(sin(_t * 6.0)) * 5.0

	sx += _squash * 0.12
	sy -= _squash * 0.14
	var f: Dictionary = _frames[frame]
	# Never mirror the sleep pose: its "Zzz" would read backwards.
	var flip: bool = frame != "sleep" and signf(facing) != f.facing
	_sprite.texture = f.texture
	_sprite.flip_h = flip
	var anchor: Vector2 = f.anchor
	if flip:
		anchor.x = f.texture.get_width() - anchor.x
	_sprite.offset = -anchor
	_sprite.position = Vector2(0, bob)
	_sprite.rotation = tilt
	_sprite.scale = Vector2(sx, sy) * pet_scale
