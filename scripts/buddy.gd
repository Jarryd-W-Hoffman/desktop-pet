class_name Buddy
extends Node2D
## Perch the giraffe: a rig built from the layers of art/giraffe.svg. Each layer is
## rasterised at the current size (so it stays sharp at any scale) and animated by
## rotating it around its pivot. The node's origin is the ground point under the body.

enum Mood { IDLE, WALK, LISTEN, THINK, TALK, SLEEP, HELD, WAVE, HAPPY }

const SVG_PATH := "res://art/giraffe.svg"
## The SVG faces right; this is the ground point under its body, in SVG units.
const FOOT := Vector2(106, 250)
## Screen pixels per SVG unit at pet_scale 1.0.
const UNIT := 0.62
## Rig hierarchy: a part moves with its parent. Everything else hangs off the root.
const PARENTS := {
	"tail": "body", "neck": "body", "head": "neck",
	"eyes_open": "head", "eyes_closed": "head", "eyes_happy": "head",
	"mouth": "head", "mouth_open": "head",
}
const LEGS := ["leg_far_back", "leg_far_front", "leg_back", "leg_front"]
const HEART := Color("f0627a")
const INK := Color("2e1727")

var mood := Mood.IDLE
var facing := 1.0 ## 1 = right, -1 = left
## Where the mouse is, in this node's local space. The eyes follow it.
var look_at_point := Vector2.ZERO
var pet_scale := 1.15:
	set(v):
		if not is_equal_approx(v, pet_scale):
			pet_scale = v
			_rasterise()

var _rig: Node2D
var _parts := {} ## id -> {node, sprite, pivot, base, svg}
var _shadow: Node2D
var _fx: Node2D
var _t := 0.0
var _blink := 0.0
var _next_blink := 3.0
var _sway := 0.0
var _squash := 0.0
var _flash_mood := Mood.IDLE
var _flash_time := 0.0
var _hearts: Array = [] ## {pos, vel, life, size}
var _heart_timer := 0.0


func _init() -> void:
	_shadow = Node2D.new()
	_shadow.draw.connect(_draw_shadow)
	add_child(_shadow)
	_rig = Node2D.new()
	add_child(_rig)
	_fx = Node2D.new()
	_fx.draw.connect(_draw_fx)
	add_child(_fx)

	var parts := SvgParts.split(FileAccess.get_file_as_string(SVG_PATH))
	for p: Dictionary in parts:
		var node := Node2D.new()
		node.name = p.id
		var sprite := Sprite2D.new()
		sprite.centered = false
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		node.add_child(sprite)
		node.visible = not p.hidden
		_parts[p.id] = {"node": node, "sprite": sprite, "pivot": p.pivot, "svg": p.svg}
	# Attach in document order so siblings keep the SVG's back-to-front order.
	for p: Dictionary in parts:
		var part: Dictionary = _parts[p.id]
		var parent_id: String = PARENTS.get(p.id, "")
		var parent: Node2D = _parts[parent_id].node if _parts.has(parent_id) else _rig
		var parent_pivot: Vector2 = _parts[parent_id].pivot if _parts.has(parent_id) else Vector2.ZERO
		part.base = part.pivot - parent_pivot
		part.node.position = part.base
		parent.add_child(part.node)
	if _parts.has("tail"):
		_parts.tail.node.show_behind_parent = true # hangs off the body but sits behind it
	_rasterise()


## Shows `m` for `seconds`, then goes back to whatever `mood` is.
func flash(m: Mood, seconds: float) -> void:
	_flash_mood = m
	_flash_time = seconds


func land() -> void:
	_squash = 1.0


func shown_mood() -> Mood:
	return _flash_mood if _flash_time > 0.0 else mood


## The area the giraffe covers, in this node's local space (for clicks and passthrough).
func local_bounds() -> Rect2:
	var k := UNIT * pet_scale
	return Rect2(-92 * k, -246 * k, 184 * k, 250 * k)


func _rasterise() -> void:
	var k := UNIT * pet_scale
	for id: String in _parts:
		var part: Dictionary = _parts[id]
		var img := Image.new()
		if img.load_svg_from_string(part.svg, k) != OK:
			push_error("couldn't render giraffe part " + id)
			continue
		var sprite: Sprite2D = part.sprite
		sprite.texture = ImageTexture.create_from_image(img)
		# Texture pixels -> SVG units, with the part's pivot at its node's origin.
		sprite.scale = Vector2.ONE / k
		sprite.offset = -part.pivot * k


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
			_sway = 2.0
		else:
			_blink = 0.16
	_pose(shown_mood())
	_update_hearts(delta)
	_shadow.queue_redraw()
	_fx.queue_redraw()


## Sets every part's transform for this frame.
func _pose(m: Mood) -> void:
	var rot := {} # id -> radians
	var leg_tuck := 1.0
	var leg_drop := 0.0
	var body_y := 0.0
	var hop := 0.0
	var eyes := "open"
	var talk := false
	var look := Vector2.ZERO
	var breathe := sin(_t * 2.0) * 0.012

	rot.tail = sin(_t * 2.2) * 0.14
	rot.neck = sin(_t * 1.3) * 0.03
	rot.head = sin(_t * 1.1 + 1.0) * 0.04

	match m:
		Mood.IDLE, Mood.LISTEN:
			if _sway > 0.0:
				rot.neck += sin(_t * 4.0) * 0.07
				rot.head -= sin(_t * 4.0) * 0.05
			if m == Mood.LISTEN:
				rot.head += 0.1 # curious tilt
		Mood.WALK:
			var p := _t * 7.0
			rot.leg_front = sin(p) * 0.34
			rot.leg_far_back = sin(p) * 0.34
			rot.leg_far_front = -sin(p) * 0.34
			rot.leg_back = -sin(p) * 0.34
			body_y = -absf(sin(p)) * 2.5
			rot.neck += sin(p * 2.0) * 0.035
			rot.tail = sin(p) * 0.3
		Mood.THINK:
			rot.head += -0.14
			rot.tail = sin(_t * 1.2) * 0.1
			look = Vector2(0.3, -1.0)
		Mood.TALK:
			talk = true
			rot.head += sin(_t * 9.0) * 0.04
		Mood.SLEEP:
			# Lies down and rests its head on its back, like a real sleeping giraffe.
			body_y = 44.0
			leg_drop = 44.0
			leg_tuck = 0.3
			rot.neck = -0.95 + sin(_t * 1.2) * 0.02
			rot.head = 0.55
			rot.tail = 0.6
			eyes = "closed"
			breathe = sin(_t * 1.2) * 0.025
		Mood.HELD:
			eyes = "happy"
			talk = true
			for i in LEGS.size():
				rot[LEGS[i]] = sin(_t * 7.0 + i * 1.3) * 0.3
			rot.tail = sin(_t * 12.0) * 0.4
		Mood.WAVE:
			rot.leg_front = -2.2 + sin(_t * 11.0) * 0.35
			rot.head += 0.1
			talk = true
		Mood.HAPPY:
			hop = -absf(sin(_t * 6.5)) * 16.0
			eyes = "happy"
			talk = true
			rot.tail = sin(_t * 12.0) * 0.4
			rot.leg_front = -0.5 + sin(_t * 13.0) * 0.2
			rot.leg_back = 0.4

	if eyes == "open" and _blink > 0.0:
		eyes = "closed"
	if look == Vector2.ZERO and _parts.has("head"):
		var head_pos := to_local(_parts.head.node.global_position)
		look = (look_at_point - head_pos) / 120.0
		look.x *= signf(facing) # the rig is mirrored when facing left
		look = look.limit_length(1.0)

	for id: String in _parts:
		var part: Dictionary = _parts[id]
		var node: Node2D = part.node
		node.rotation = rot.get(id, 0.0)
		node.position = part.base
	for id: String in LEGS:
		if _parts.has(id):
			_parts[id].node.position.y += leg_drop
			_parts[id].node.scale = Vector2(1.0, leg_tuck)
	if _parts.has("body"):
		_parts.body.node.position.y += body_y
		_parts.body.node.scale = Vector2(1.0 - breathe * 0.5, 1.0 + breathe)
	_set_visible("eyes_open", eyes == "open")
	_set_visible("eyes_closed", eyes == "closed")
	_set_visible("eyes_happy", eyes == "happy")
	var mouth_open := talk and sin(_t * 15.0) > -0.2
	_set_visible("mouth", not mouth_open)
	_set_visible("mouth_open", mouth_open)
	if _parts.has("eyes_open"):
		_parts.eyes_open.node.position += look * 1.8

	var k := UNIT * pet_scale
	var sq := Vector2(1.0 + _squash * 0.1, 1.0 - _squash * 0.12)
	_rig.scale = Vector2(k * signf(facing), k) * sq
	_rig.position = -FOOT * _rig.scale + Vector2(0, hop * k)


func _set_visible(id: String, on: bool) -> void:
	if _parts.has(id):
		_parts[id].node.visible = on


func _update_hearts(delta: float) -> void:
	if shown_mood() == Mood.HAPPY:
		_heart_timer -= delta
		if _heart_timer <= 0.0 and _parts.has("head"):
			_heart_timer = 0.18
			var at := to_local(_parts.head.node.global_position)
			_hearts.append({
				"pos": at + Vector2(randf_range(-40, 40), randf_range(-70, -30)) * pet_scale,
				"vel": Vector2(randf_range(-15, 15), randf_range(-60, -35)) * pet_scale,
				"life": 1.0,
				"size": randf_range(5.0, 9.0) * pet_scale,
			})
	for h: Dictionary in _hearts:
		h.pos += h.vel * delta
		h.life -= delta * 0.9
	_hearts = _hearts.filter(func(h: Dictionary) -> bool: return h.life > 0.0)


func _draw_shadow() -> void:
	var k := UNIT * pet_scale
	var lying := shown_mood() == Mood.SLEEP
	_shadow.draw_set_transform(Vector2(0, -2 * k), 0, Vector2(1, 0.16))
	_shadow.draw_circle(Vector2.ZERO, (70.0 if lying else 58.0) * k, Color(0.1, 0.05, 0.1, 0.16))


func _draw_fx() -> void:
	for h: Dictionary in _hearts:
		_draw_heart(h.pos, h.size, Color(HEART, clampf(h.life * 1.5, 0.0, 1.0)))
	if shown_mood() == Mood.SLEEP and _parts.has("head"):
		var font := ThemeDB.fallback_font
		var at := to_local(_parts.head.node.global_position) + Vector2(facing * 20, -60) * pet_scale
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
