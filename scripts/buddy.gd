class_name Buddy
extends Node2D
## Perch, drawn with plain shapes. The node's origin is the point between its feet.

enum Mood { IDLE, WALK, LISTEN, THINK, TALK, SLEEP, HELD }

const BODY := Color("4fb3a9")
const BODY_DARK := Color("3a8f87")
const BELLY := Color("e8f5f1")
const BEAK := Color("f2a541")
const LEAF := Color("7bc96f")
const INK := Color("23303a")
const CHEEK := Color(1.0, 0.5, 0.55, 0.55)

const RADIUS := 42.0

var mood := Mood.IDLE
var facing := 1.0 ## 1 = right, -1 = left
## Where the eyes look, in this node's local space.
var look_at_point := Vector2.ZERO

var _t := 0.0
var _blink := 0.0
var _next_blink := 2.5
var _squash := 0.0 ## brief landing squash, decays to 0


func _process(delta: float) -> void:
	_t += delta
	_next_blink -= delta
	if _next_blink <= 0.0:
		_blink = 0.14
		_next_blink = randf_range(2.0, 5.5)
	_blink = maxf(0.0, _blink - delta)
	_squash = move_toward(_squash, 0.0, delta * 3.0)
	queue_redraw()


func land() -> void:
	_squash = 1.0


## The area the body covers, in this node's local space (for clicks and passthrough).
func local_bounds() -> Rect2:
	return Rect2(-RADIUS - 6, -RADIUS * 2.0 - 30, RADIUS * 2.0 + 12, RADIUS * 2.0 + 34)


func _draw() -> void:
	var bob := 0.0
	var stretch := 0.0
	match mood:
		Mood.WALK:
			bob = -absf(sin(_t * 9.0)) * 5.0
		Mood.IDLE, Mood.LISTEN:
			stretch = sin(_t * 2.2) * 0.025
		Mood.THINK:
			stretch = sin(_t * 5.0) * 0.03
		Mood.TALK:
			bob = -absf(sin(_t * 7.0)) * 2.0
		Mood.SLEEP:
			stretch = sin(_t * 1.2) * 0.04
		Mood.HELD:
			stretch = 0.08
	var sx := 1.0 + _squash * 0.18 - stretch
	var sy := 1.0 - _squash * 0.2 + stretch
	var center := Vector2(0, -RADIUS * sy - 6 + bob)

	# Shadow and feet stay on the ground.
	draw_set_transform(Vector2(0, -1), 0, Vector2(1, 0.22))
	draw_circle(Vector2.ZERO, RADIUS * 0.85, Color(0, 0, 0, 0.18))
	draw_set_transform(Vector2.ZERO)
	_draw_feet(bob)

	# Body.
	draw_set_transform(center, 0, Vector2(sx, sy))
	draw_circle(Vector2.ZERO, RADIUS, BODY)
	draw_circle(Vector2(0, RADIUS * 0.3), RADIUS * 0.62, BELLY)
	# Wing on the back side.
	var flap := sin(_t * 18.0) * 0.35 if mood == Mood.HELD else sin(_t * 2.0) * 0.06
	draw_set_transform(center + Vector2(-facing * RADIUS * 0.62 * sx, 4), -facing * (0.35 + flap), Vector2(sx * 0.5, sy * 0.78))
	draw_circle(Vector2.ZERO, RADIUS * 0.55, BODY_DARK)
	draw_set_transform(Vector2.ZERO)

	# Leaf tuft.
	var tip := center + Vector2(facing * 6, -RADIUS * sy - 18)
	var base := center + Vector2(0, -RADIUS * sy + 4)
	draw_colored_polygon(_leaf(base, tip, 9.0), LEAF)

	# Face.
	var face := center + Vector2(facing * 7, -4)
	var gaze := (look_at_point - face).limit_length(60.0) / 60.0
	for side: float in [-1.0, 1.0]:
		var eye := face + Vector2(side * 15, -6)
		if mood == Mood.SLEEP or _blink > 0.0:
			draw_arc(eye + Vector2(0, 1), 6, 0.2, PI - 0.2, 8, INK, 2.5, true)
		else:
			draw_circle(eye, 9.0, Color.WHITE)
			var pupil := eye + gaze * 3.5
			draw_circle(pupil, 4.6 if mood != Mood.THINK else 3.6, INK)
			draw_circle(pupil + Vector2(-1.5, -1.7), 1.4, Color.WHITE)
		draw_circle(face + Vector2(side * 24, 9), 5.5, CHEEK)

	var beak_open := 0.0
	if mood == Mood.TALK:
		beak_open = (sin(_t * 16.0) * 0.5 + 0.5) * 4.0
	var bk := face + Vector2(0, 7)
	draw_colored_polygon(PackedVector2Array([bk + Vector2(-7, 0), bk + Vector2(7, 0), bk + Vector2(facing * 2, 7)]), BEAK)
	if beak_open > 0.5:
		draw_colored_polygon(PackedVector2Array([bk + Vector2(-5, 2), bk + Vector2(5, 2), bk + Vector2(facing * 2, 4 + beak_open)]), BEAK.darkened(0.25))

	if mood == Mood.SLEEP:
		_draw_zzz(center + Vector2(facing * 34, -RADIUS - 12))


func _draw_feet(bob: float) -> void:
	for side: float in [-1.0, 1.0]:
		var lift := 0.0
		if mood == Mood.WALK:
			lift = maxf(0.0, sin(_t * 9.0 + (0.0 if side < 0 else PI))) * 4.0
		var foot := Vector2(side * 13, -2 - lift)
		draw_line(foot + Vector2(0, -6 + bob * 0.5), foot, BEAK.darkened(0.15), 3.0, true)
		for toe: float in [-1.0, 0.0, 1.0]:
			draw_line(foot, foot + Vector2(toe * 5 + facing * 2, 2), BEAK.darkened(0.15), 2.5, true)


func _draw_zzz(at: Vector2) -> void:
	var font := ThemeDB.fallback_font
	for i in 3:
		var phase := fmod(_t * 0.6 + i / 3.0, 1.0)
		var pos := at + Vector2(facing * phase * 18, -phase * 34)
		draw_string(font, pos, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(12 + i * 3), Color(INK, 1.0 - phase))


static func _leaf(base: Vector2, tip: Vector2, width: float) -> PackedVector2Array:
	var dir := (tip - base)
	var n := dir.orthogonal().normalized() * width
	var pts := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		pts.append(base + dir * t + n * sin(t * PI))
	for i in range(7, 0, -1):
		var t := i / 8.0
		pts.append(base + dir * t - n * sin(t * PI) * 0.4)
	return pts
