class_name Slime
extends Pet
## A jelly blob, drawn procedurally each frame. Its whole body is one outline (a
## mochi shape: round dome, flat bottom) that squashes, stretches and wobbles. Arms
## and the little drip on top are bumps pushed out of that same outline, so they
## melt into the body with no seams. Shapes are worked out facing right, in pixels
## at pet_scale 1, then mirrored and scaled in `_xf()`.

const W := 64.0 ## half width at rest
const H := 90.0 ## height at rest
const N := 96 ## outline points
const FACE_X := 10.0 ## the face sits a little toward the way it's facing
const SHINE := Color(1, 1, 1, 0.92)
## The colours Mochi comes in: the light spot, the body, the deep edge, the blush, and
## how the colour is described to the model. The first is the default.
const PALETTES := {
	"Mint": {"light": Color("e4fdec"), "base": Color("8be3b0"), "deep": Color("38a987"), "blush": Color(1.0, 0.42, 0.6, 0.62), "word": "mint-green"},
	"Strawberry": {"light": Color("ffe9ef"), "base": Color("ffa3bb"), "deep": Color("dc5c82"), "blush": Color(0.9, 0.2, 0.42, 0.55), "word": "strawberry-pink"},
	"Blueberry": {"light": Color("e6f1ff"), "base": Color("94bdf6"), "deep": Color("4d79cc"), "blush": Color(1.0, 0.45, 0.62, 0.6), "word": "blueberry-blue"},
	"Lemon": {"light": Color("fffce6"), "base": Color("fbe27e"), "deep": Color("d9a62b"), "blush": Color(1.0, 0.45, 0.45, 0.55), "word": "lemon-yellow"},
	"Peach": {"light": Color("fff1e4"), "base": Color("ffc093"), "deep": Color("e07c3e"), "blush": Color(1.0, 0.38, 0.45, 0.55), "word": "peachy-orange"},
	"Grape": {"light": Color("f3e9ff"), "base": Color("c3a0f2"), "deep": Color("7c55c6"), "blush": Color(1.0, 0.45, 0.68, 0.6), "word": "grape-purple"},
}
const MOUTH := Color("6b2240")
const TONGUE := Color("f27a90")

var _light: Color
var _base: Color
var _deep: Color
var _blush: Color
var _sx := 1.0
var _sy := 1.0
var _lean := 0.0 ## shear: positive tips the top forward
var _hop := 0.0 ## pixels, negative = up
var _wob := 1.0
var _bumps: Array = [] ## [angle, length, half-width (radians)]
var _eyes := "open"
var _mouth := "smile"
var _open := 0.0
var _look := Vector2.ZERO
var wireframe := false ## debug: draw the triangles and outline points
var _streaks := 0.0 ## speed lines while falling, 0..1


func _init() -> void:
	super()
	default_name = "Mochi"
	pet_name = default_name
	color = "Mint" # sets the palette and the description
	_body.draw.connect(_draw_slime)


func accessories() -> PackedStringArray:
	return PackedStringArray(["Bow", "Leaf", "Top hat", "Glasses"])


func colors() -> PackedStringArray:
	return PackedStringArray(palettes().keys())


## The named palettes, as in PALETTES. Pets built on this body override it.
func palettes() -> Dictionary:
	return PALETTES


## What the model is told it is, given a colour word.
func _describe(word: String) -> String:
	return """a small, squishy, %s jelly slime with a little drip on top.
You hop instead of walking, wobble when you laugh, and melt into a puddle when you nap.""" % word


func outline_points() -> PackedVector2Array:
	var pts := PackedVector2Array()
	for p in _outline():
		pts.append(_xf(p))
	for shape: Dictionary in _accessory_shapes():
		for p: Vector2 in shape.pts:
			pts.append(_xf(p))
	return pts


func _apply_color() -> void:
	var p: Dictionary = palettes()[color] if palettes().has(color) else Palette.from_color(Color(color))
	_light = p.light
	_base = p.base
	_deep = p.deep
	_blush = p.blush
	description = _describe(p.word)
	_body.queue_redraw()


func local_bounds() -> Rect2:
	var k := pet_scale
	return Rect2(-128 * k, -205 * k, 256 * k, 267 * k) # room above for a hat on a jump


func click_rect() -> Rect2:
	var k := pet_scale
	return Rect2(-74 * k, -110 * k, 148 * k, 114 * k)


func _head_pos() -> Vector2:
	return _xf(Vector2(0, -H - 6))


func _shadow_radius() -> float:
	return W * 1.05 * _sx * pet_scale * (1.0 + _hop / 60.0)


func _pose(m: Mood) -> void:
	var b := sin(_t * 2.2) * 0.025
	_sx = 1.0 - b * 0.8
	_sy = 1.0 + b
	_lean = 0.0
	_hop = 0.0
	_wob = 1.0
	_eyes = "open"
	_mouth = "smile"
	_look = Vector2.ZERO
	_streaks = 0.0
	var talk := false
	var drip := [-PI / 2 + sin(_t * 1.7) * 0.22, 9.0, 0.3]
	_bumps = [drip]

	match m:
		Mood.IDLE, Mood.LISTEN:
			if _sway > 0.0:
				_lean = sin(_t * 4.0) * 0.08
			if m == Mood.LISTEN:
				_lean += 0.07
		Mood.WALK:
			# Little hops: stretched in the air, squashed on the ground.
			var s := sin(_t * 7.0)
			if s > 0.0:
				_hop = -s * 12.0
				_sy += s * 0.09
				_sx -= s * 0.06
			else:
				_sy += s * 0.1
				_sx -= s * 0.09
			_lean = 0.09
			_wob = 1.8
		Mood.THINK:
			_lean = -0.05 + sin(_t * 1.3) * 0.02
			_look = Vector2(0.4, -1.0)
			_mouth = "o"
		Mood.TALK:
			talk = true
			_sy += sin(_t * 9.0) * 0.015
		Mood.SLEEP:
			# Melts into a puddle and breathes slowly.
			var s := sin(_t * 1.2)
			_sy = 0.8 + s * 0.03
			_sx = 1.13 - s * 0.02
			_eyes = "closed"
			_mouth = "sleep"
			_wob = 0.5
			drip[1] = 6.0
		Mood.HELD:
			# The drag spring does the stretching; just look delighted.
			_sy = 1.03
			_sx = 0.98
			_eyes = "happy"
			talk = true
			_wob = 1.6
		Mood.WAVE:
			# Pushes a little arm out of its side and waves it.
			_bumps.append([-0.55 + sin(_t * 10.0) * 0.32, 30.0, 0.34])
			_lean = 0.04
			talk = true
		Mood.FALL:
			# Stretches out as it picks up speed, flails its arms, eyes wide, drip
			# streaming upward in the wind.
			var ramp := smoothstep(0.0, 0.35, _mood_t)
			_sy *= 1.0 + 0.16 * ramp
			_sx *= 1.0 - 0.09 * ramp
			_wob = 2.0
			_eyes = "wide"
			_mouth = "O"
			_look = Vector2(0.0, -1.0) # staring back up at where it fell from
			drip[0] = -PI / 2 + sin(_t * 31.0) * 0.16
			drip[1] = 9.0 + 6.0 * ramp
			var flap := sin(_t * 24.0) * 0.3
			_bumps.append([-0.3 - flap, 15.0 * ramp, 0.28])
			_bumps.append([PI + 0.3 + flap, 15.0 * ramp, 0.28])
			_streaks = ramp
		Mood.YAWN:
			# Stretches up tall with a big yawn, arms out, then settles.
			var y := sin(clampf(_mood_t / 1.8, 0.0, 1.0) * PI)
			_sy *= 1.0 + 0.12 * y
			_sx *= 1.0 - 0.06 * y
			_lean = -0.04 * y
			_eyes = "closed"
			_mouth = "O" if y > 0.3 else "smile"
			_bumps.append([-0.35, 16.0 * y, 0.28])
			_bumps.append([PI + 0.35, 16.0 * y, 0.28])
		Mood.PETTED:
			# Melts a little under your hand and leans into it, eyes shut, content.
			_sy = 0.93 + sin(_t * 2.0) * 0.015
			_sx = 1.06
			_lean = clampf(look_at_point.x / 400.0, -0.08, 0.08) * facing
			_eyes = "happy"
			_wob = 0.7
		Mood.GIGGLE:
			# Shivers and bounces with laughter, arms flapping.
			_sx += sin(_t * 38.0) * 0.035
			_sy -= sin(_t * 38.0) * 0.03
			_hop = -absf(sin(_t * 13.0)) * 6.0
			_lean = sin(_t * 9.0) * 0.06
			_eyes = "squeeze"
			talk = true
			_wob = 2.2
			_bumps.append([-0.4 + sin(_t * 20.0) * 0.25, 14.0, 0.28])
			_bumps.append([PI + 0.4 - sin(_t * 20.0) * 0.25, 14.0, 0.28])
		Mood.DANCE:
			# Bops to the beat (about 120 bpm), swaying side to side, arms up in turn.
			var beat := absf(sin(_t * TAU))
			_hop = -beat * 9.0
			_sy += beat * 0.06 - 0.04
			_sx += 0.03 - beat * 0.04
			_lean = sin(_t * PI) * 0.11
			_eyes = "happy"
			_open = 0.0
			_mouth = "smile"
			_wob = 1.6
			var arm := sin(_t * PI)
			_bumps.append([-0.5 - maxf(arm, 0.0) * 0.6, 8.0 + 14.0 * maxf(arm, 0.0), 0.28])
			_bumps.append([PI + 0.5 + maxf(-arm, 0.0) * 0.6, 8.0 + 14.0 * maxf(-arm, 0.0), 0.28])
		Mood.TIRED:
			# Low on battery: slumped, slow breaths, heavy eyelids, the drip drooping over.
			var s := sin(_t * 0.9)
			_sy = 0.9 + s * 0.015
			_sx = 1.06
			_lean = -0.03
			_eyes = "droopy"
			_mouth = "flat"
			_wob = 0.5
			drip[0] = -PI / 2 + 0.75
			drip[1] = 7.0
		Mood.HAPPY:
			var s := absf(sin(_t * 6.5))
			_hop = -s * 14.0
			_sy += s * 0.08 - 0.06
			_sx += 0.05 - s * 0.06
			_eyes = "happy"
			talk = true
			_wob = 1.8
			_bumps.append([-0.45 + sin(_t * 13.0) * 0.18, 20.0, 0.3])
			_bumps.append([PI + 0.45 - sin(_t * 13.0) * 0.18, 20.0, 0.3])

	# The squish spring flattens it into a puddle, then fires it back up tall.
	var q := _squish
	if q > 0.0:
		_sy *= 1.0 - 0.58 * q # flattest ~0.42 tall, so the face still fits
		_sx *= 1.0 + 0.66 * q
		_wob += q * 2.5 # ripples through the puddle
		drip[1] *= 1.0 - q * 0.7
		for i in range(1, _bumps.size()): # arms melt back into the puddle
			_bumps[i][1] *= maxf(0.0, 1.0 - q * 1.6)
		if q > 0.55:
			_eyes = "squeeze"
			_mouth = "o"
			talk = false
	else:
		_sy *= 1.0 - 0.6 * q
		_sx *= 1.0 + 0.45 * q
		_hop += maxf(q * 22.0, -10.0) # the spring pops it off the ground a little
		if q < -0.2 and _eyes == "open":
			_eyes = "happy"
	_wob += absf(_squish_v) * 0.12
	_sx = clampf(_sx, 0.6, 1.75)
	_sy = clampf(_sy, 0.3, 1.38)
	_hop = maxf(_hop, -16.0) # a spring pop and a happy hop don't stack into a launch
	_hop += _jump # a double-click jump goes on top
	drip[0] += _lean * 1.5
	if accessory == "Top hat":
		drip[1] = minf(drip[1], 3.0) # tucked under the hat
	if _eyes == "open" and _blink > 0.0:
		_eyes = "closed"
	if _eyes == "squeeze":
		_look = Vector2(0, 0.001) # no eye tracking while scrunched up
	_open = 0.0
	if talk:
		_open = clampf(0.55 + 0.6 * sin(_t * 15.0), 0.0, 1.0)
	if _look == Vector2.ZERO:
		_look = ((look_at_point - _xf(Vector2(FACE_X, -H * 0.5))) / 120.0).limit_length(1.0)
		_look.x *= facing
	_body.queue_redraw()


## Rest-shape point (facing right, pixels at scale 1) -> this node's local space.
func _xf(p: Vector2) -> Vector2:
	var q := Vector2(p.x * _sx - _lean * p.y, p.y * _sy + _hop)
	var out := Vector2(q.x * facing, q.y) * pet_scale
	if _lag != Vector2.ZERO:
		out = _jelly(out)
	return out


## Drag deformation (local space): the grabbed point stays put, everything else trails
## behind by `_lag`, more the further it is from the grab, and thins across the stretch.
func _jelly(p: Vector2) -> Vector2:
	var rel := p - _grab
	var w := clampf(rel.length() / (1.3 * H * pet_scale), 0.0, 1.0)
	w = w * w * (3.0 - 2.0 * w)
	var length := _lag.length()
	var dir := _lag / length
	var along := rel.dot(dir)
	var across := rel - dir * along
	var thin := minf(0.3, length / (W * pet_scale) * 0.45) * w
	return _grab + dir * along + across * (1.0 - thin) + _lag * w


## Like _xf, for things lit from the screen's top-left whichever way it faces.
func _xs(p: Vector2) -> Vector2:
	return _xf(Vector2(p.x * facing, p.y))


## The body outline in rest space.
func _outline() -> PackedVector2Array:
	var c := Vector2(0, -H * 0.5)
	var pts := PackedVector2Array()
	for i in N:
		var a := TAU * i / N
		var u := cos(a)
		var v := sin(a)
		# Below the middle it sags into a flat bottom; above it's a slightly narrower dome.
		var y := pow(v, 0.32) if v > 0.0 else v
		var p := Vector2(u * W * (1.0 + 0.07 * minf(v, 0.0)), c.y + y * H * 0.5)
		var d := (p - c).normalized()
		var top := clampf(-p.y / H, 0.0, 1.0) # the bottom stays planted
		p += d * (sin(a * 3.0 + _t * 2.3) + 0.5 * sin(a * 5.0 - _t * 3.1)) * _wob * top
		for bump: Array in _bumps:
			var off := absf(angle_difference(a, bump[0]))
			if off < bump[2]:
				p += d * bump[1] * pow(cos(off / bump[2] * PI * 0.5), 0.7)
		pts.append(p)
	return pts


func _draw_slime() -> void:
	var rest := _outline()
	var pts := PackedVector2Array()
	for p in rest:
		pts.append(_xf(p))

	# Jelly shading: a fan from a light spot up and to the left, through a mid
	# ring, out to edges that get deeper toward the bottom.
	var lc := Vector2(-0.24 * W * facing, -0.62 * H)
	# Built as explicit triangles: a drag can bend a slice into a shape Godot's polygon
	# triangulation rejects, which would leave holes (and log errors).
	var verts := PackedVector2Array([_xf(lc)]) # 0: centre, 1..N: mid ring, N+1..2N: edge
	var cols := PackedColorArray([_light])
	for i in N:
		verts.append(_xf(lc.lerp(rest[i], 0.55)))
		cols.append(_base)
	for i in N:
		verts.append(pts[i])
		cols.append(_edge(rest[i]))
	var tris := PackedInt32Array()
	for i in N:
		var j := (i + 1) % N
		tris.append_array([0, 1 + i, 1 + j, 1 + i, 1 + j, 1 + N + j, 1 + i, 1 + N + j, 1 + N + i])
	RenderingServer.canvas_item_add_triangle_array(_body.get_canvas_item(), tris, verts, cols)
	if wireframe:
		for t in range(0, tris.size(), 3):
			var tri := PackedVector2Array([verts[tris[t]], verts[tris[t + 1]], verts[tris[t + 2]], verts[tris[t]]])
			_body.draw_polyline(tri, Color(0.1, 0.3, 0.35, 0.18), 1.0, true)

	# Shine: a soft streak and a dot on the upper left.
	_fill(_ellipse(Vector2(-0.47 * W, -0.7 * H), 11.0, 5.5, -0.65, true), SHINE)
	_fill(_ellipse(Vector2(-0.27 * W, -0.86 * H), 3.2, 3.2, 0.0, true), SHINE)

	var outline := pts.duplicate()
	outline.append(pts[0])
	_body.draw_polyline(outline, INK, 3.6 * pet_scale, true)
	_draw_face()
	_draw_accessory()
	if wireframe:
		for i in range(0, pts.size(), 2):
			_body.draw_circle(pts[i], 1.8 * pet_scale, Color("e8742a"), true, -1.0, true)
		_body.draw_circle(verts[0], 4.0 * pet_scale, Color("6366f1"), true, -1.0, true)
	if _streaks > 0.0:
		_draw_streaks()


## A point on the rest outline at angle `a`, pushed `out` px further out (no wobble).
func _rest_point(a: float, out := 0.0) -> Vector2:
	var c := Vector2(0, -H * 0.5)
	var v := sin(a)
	var y := pow(v, 0.32) if v > 0.0 else v
	var p := Vector2(cos(a) * W * (1.0 + 0.07 * minf(v, 0.0)), c.y + y * H * 0.5)
	return p + (p - c).normalized() * out


## The accessory as shapes in rest space: {pts, fill, line (px, 0 = none), closed}.
func _accessory_shapes() -> Array:
	var shapes: Array = []
	match accessory:
		"Bow":
			var a := _rest_point(-1.05, 1.0)
			var tilt := 0.5
			for side in [-1.0, 1.0]:
				shapes.append({"pts": _rest_ellipse(a + Vector2(side * 11.5, 0).rotated(tilt), 12.0, 7.5, tilt + side * 0.35), "fill": Color("ff6b9a"), "line": 2.2, "closed": true})
			shapes.append({"pts": _rest_ellipse(a, 5.0, 5.5, tilt), "fill": Color("e2457a"), "line": 2.2, "closed": true})
		"Leaf":
			var drip_a: float = _bumps[0][0] if not _bumps.is_empty() else -PI / 2
			var tip := _rest_point(drip_a, float(_bumps[0][1]) if not _bumps.is_empty() else 9.0)
			var top := tip + Vector2(0, -11).rotated(_lean)
			shapes.append({"pts": PackedVector2Array([tip, top]), "fill": Color.TRANSPARENT, "line": 2.6, "closed": false})
			for side in [-1.0, 1.0]:
				var leaf_rot: float = -PI / 2 + side * 0.95
				shapes.append({"pts": _rest_ellipse(top + Vector2(7.5, 0).rotated(leaf_rot), 8.0, 3.8, leaf_rot), "fill": Color("74c95a"), "line": 2.0, "closed": true})
		"Top hat":
			var base := Vector2(5, -H + 1)
			var tilt := 0.12
			var crown := PackedVector2Array()
			for p in [Vector2(-14, 0), Vector2(14, 0), Vector2(12.5, -27), Vector2(-12.5, -27)]:
				crown.append(base + (p as Vector2).rotated(tilt))
			var band := PackedVector2Array()
			for p in [Vector2(-14, -1), Vector2(14, -1), Vector2(13.7, -6), Vector2(-13.7, -6)]:
				band.append(base + (p as Vector2).rotated(tilt))
			shapes.append({"pts": crown, "fill": Color("3a2a3e"), "line": 2.2, "closed": true})
			shapes.append({"pts": band, "fill": Color("e2457a"), "line": 0.0, "closed": true})
			shapes.append({"pts": _rest_ellipse(base + Vector2(0, 1), 23.0, 4.5, tilt), "fill": Color("3a2a3e"), "line": 2.2, "closed": true})
		"Glasses":
			var ey := -H * 0.43
			for side in [-1.0, 1.0]:
				shapes.append({"pts": _rest_ellipse(Vector2(FACE_X + side * 19.0, ey), 12.0, 12.0, 0.0), "fill": Color(1, 1, 1, 0.16), "line": 2.6, "closed": true})
			shapes.append({"pts": PackedVector2Array([Vector2(FACE_X - 7.5, ey - 2), Vector2(FACE_X + 7.5, ey - 2)]), "fill": Color.TRANSPARENT, "line": 2.6, "closed": false})
	return shapes


func _rest_ellipse(c: Vector2, rx: float, ry: float, rot: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 18:
		var a := TAU * i / 18.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	return pts


## Draws the accessory through _xf, so it squishes, stretches and wobbles with the body.
func _draw_accessory() -> void:
	for shape: Dictionary in _accessory_shapes():
		var pts := PackedVector2Array()
		for p: Vector2 in shape.pts:
			pts.append(_xf(p))
		if shape.fill.a > 0.0 and pts.size() >= 3:
			_fill(pts, shape.fill)
		if shape.line > 0.0:
			if shape.closed:
				pts.append(pts[0])
			_body.draw_polyline(pts, INK, shape.line * pet_scale, true)


## Faint speed lines rushing up past its head while it falls.
func _draw_streaks() -> void:
	var k := pet_scale
	var top := _xf(Vector2(0, -H)).y
	for i in 3:
		var x := (-26.0 + i * 26.0) * k
		var phase := fmod(_t * 3.2 + i * 0.37, 1.0)
		var y0 := top - (8.0 + phase * 22.0) * k
		var length := (10.0 + 6.0 * (1 - absf(i - 1))) * k
		var c := Color(INK, 0.35 * _streaks * sin(phase * PI))
		_body.draw_line(Vector2(x, y0), Vector2(x, y0 - length), c, 2.4 * k, true)


## Fills a shape (roughly convex, any orientation) as a triangle fan from its middle,
## so a squashed or bent shape still draws instead of failing triangulation.
func _fill(points: PackedVector2Array, color: Color) -> void:
	if points.size() < 3:
		return
	var mid := Vector2.ZERO
	for p in points:
		mid += p
	var verts := points.duplicate()
	verts.append(mid / points.size())
	var c := verts.size() - 1
	var tris := PackedInt32Array()
	for i in points.size():
		tris.append_array([c, i, (i + 1) % points.size()])
	var cols := PackedColorArray()
	cols.resize(verts.size())
	cols.fill(color)
	RenderingServer.canvas_item_add_triangle_array(_body.get_canvas_item(), tris, verts, cols)


func _edge(p: Vector2) -> Color:
	return _base.lerp(_deep, clampf((p.y + H * 0.5) / (H * 0.5), 0.0, 1.0) * 0.85)


func _draw_face() -> void:
	var k := pet_scale
	var ey := -H * 0.43
	for side in [-1.0, 1.0]:
		var e := Vector2(FACE_X + side * 19.0, ey)
		_fill(_ellipse(e + Vector2(side * 10.5, 13.0), 8.0, 4.5, 0.0), _blush)
		match _eyes:
			"open":
				var at := e + _look * 2.6
				_fill(_ellipse(at, 7.4, 9.4, 0.0), INK)
				var hl := _xf(at) + Vector2(-2.2, -3.6) * k
				_body.draw_circle(hl, 3.0 * k, Color.WHITE, true, -1.0, true)
				_body.draw_circle(_xf(at) + Vector2(2.4, 3.6) * k, 1.4 * k, Color(1, 1, 1, 0.8), true, -1.0, true)
			"wide": # shocked: white eyes, small pupils
				var at := e + Vector2(0, -1)
				var white := _ellipse(at, 7.8, 9.6, 0.0)
				_fill(white, Color.WHITE)
				white.append(white[0])
				_body.draw_polyline(white, INK, 2.2 * k, true)
				var pupil := _xf(at + _look * 3.2)
				_body.draw_circle(pupil, 3.6 * k, INK, true, -1.0, true)
				_body.draw_circle(pupil + Vector2(-1.2, -1.2) * k, 1.2 * k, Color.WHITE, true, -1.0, true)
			"squeeze": # > <
				var chevron := PackedVector2Array()
				for v in [Vector2(-4.5, -5.5), Vector2(4.5, 0), Vector2(-4.5, 5.5)]:
					chevron.append(_xf(e + Vector2(v.x * -side, v.y)))
				_body.draw_polyline(chevron, INK, 3.0 * k, true)
			"closed":
				_body.draw_polyline(_arc(e + Vector2(0, -1), 7.0, 0.15, PI - 0.15), INK, 2.8 * k, true)
			"happy":
				_body.draw_polyline(_arc(e + Vector2(0, 3), 7.0, PI + 0.2, TAU - 0.2), INK, 2.8 * k, true)
			"droopy": # heavy lids: the bottom half of an open eye under a flat lid
				var at := e + Vector2(0, 2) + Vector2(_look.x, maxf(_look.y, 0.0)) * 1.5
				var half := PackedVector2Array()
				for i in 11:
					var a := PI * i / 10.0
					half.append(_xf(at + Vector2(cos(a) * 7.4, sin(a) * 7.0)))
				_fill(half, INK)
				_body.draw_circle(_xf(at) + Vector2(-2.0, 2.4) * k, 1.6 * k, Color.WHITE, true, -1.0, true)
				_body.draw_polyline(PackedVector2Array([_xf(at + Vector2(-8.6, -0.5)), _xf(at + Vector2(8.6, 0.5))]), INK, 2.8 * k, true)

	var m := Vector2(FACE_X, ey + 14.0)
	if _open > 0.05:
		var rx := 6.5
		var ry := 2.0 + 5.5 * _open
		var mouth := PackedVector2Array()
		for i in 13:
			var a := PI * i / 12.0
			mouth.append(_xf(m + Vector2(-cos(a) * rx, -1 + sin(a) * ry)))
		_fill(mouth, MOUTH)
		_fill(_ellipse(m + Vector2(0, ry * 0.55), rx * 0.55, ry * 0.4, 0.0), TONGUE)
		mouth.append(mouth[0])
		_body.draw_polyline(mouth, INK, 2.4 * k, true)
	else:
		match _mouth:
			"smile":
				_body.draw_polyline(_arc(m + Vector2(0, -4), 6.5, 0.45, PI - 0.45), INK, 2.6 * k, true)
			"sleep":
				_body.draw_polyline(_arc(m + Vector2(0, -2), 4.0, 0.5, PI - 0.5), INK, 2.4 * k, true)
			"O": # a gasp
				var o := _ellipse(m + Vector2(0, -1), 4.4, 5.8, 0.0)
				_fill(o, MOUTH)
				o.append(o[0])
				_body.draw_polyline(o, INK, 2.2 * k, true)
			"o":
				_fill(_ellipse(m + Vector2(2, 0), 3.6, 4.4, 0.0), MOUTH)
			"flat":
				_body.draw_polyline(PackedVector2Array([_xf(m + Vector2(-4.5, -1)), _xf(m + Vector2(4.5, -2))]), INK, 2.6 * k, true)


## Points of an ellipse in rest space, transformed. `lit` = placed in screen space (see _xs).
func _ellipse(c: Vector2, rx: float, ry: float, rot: float, lit := false) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		var p := c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot)
		pts.append(_xs(p) if lit else _xf(p))
	return pts


func _arc(c: Vector2, r: float, from: float, to: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 13:
		var a := lerpf(from, to, i / 12.0)
		pts.append(_xf(c + Vector2(cos(a), sin(a)) * r))
	return pts
