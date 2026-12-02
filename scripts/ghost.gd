class_name Ghost
extends Slime
## A little ghost: Mochi's jelly body reshaped into a dome over a flared hem with a
## scalloped edge that ripples, floating a little off the ground. It reuses the slime's
## face, moods, squish and drag, and only changes its outline, colours and float.

const LIFT := 24.0 ## px it hovers above the ground
const SCALLOPS := 4 ## bumps along the hem
const GW := 52.0 ## half width of the dome: narrower than Mochi, so it reads tall
const FLARE := 1.2 ## how much wider the hem is than the dome
const HEM := 9.0 ## px from the hem's high points down to its scallops
const GHOST_PALETTES := {
	"Moonlight": {"light": Color("ffffff"), "base": Color("f4f5fd"), "deep": Color("bcc2e4"), "blush": Color(1.0, 0.45, 0.62, 0.55), "word": "moonlight-white"},
	"Lavender": {"light": Color("faf5ff"), "base": Color("dccbf7"), "deep": Color("9a7fd1"), "blush": Color(1.0, 0.45, 0.68, 0.55), "word": "lavender"},
	"Seafoam": {"light": Color("f2fffb"), "base": Color("bdf0e2"), "deep": Color("5fb7a2"), "blush": Color(1.0, 0.45, 0.6, 0.55), "word": "seafoam-green"},
	"Pumpkin": {"light": Color("fff6ea"), "base": Color("ffcf9a"), "deep": Color("e08a3c"), "blush": Color(1.0, 0.38, 0.45, 0.55), "word": "pumpkin-orange"},
}
const SEE_THROUGH := 0.93 ## body opacity; ghosts are a little see-through

var _float := 0.0 ## px above the ground right now


func _init() -> void:
	super()
	default_name = "Wisp"
	pet_name = default_name
	color = "Moonlight"


func palettes() -> Dictionary:
	return GHOST_PALETTES


func accessories() -> PackedStringArray:
	return PackedStringArray(["Bow", "Top hat", "Glasses"])


func _describe(word: String) -> String:
	return """a small, friendly, %s ghost who floats a little above the ground.
You drift instead of walking, say "boo!" when you're excited (but never to scare anyone),
and sink down to rest on the floor when you nap.""" % word


func _apply_color() -> void:
	super()
	_light.a = SEE_THROUGH
	_base.a = SEE_THROUGH
	_deep.a = SEE_THROUGH


func local_bounds() -> Rect2:
	var k := pet_scale
	return Rect2(-138 * k, -235 * k, 276 * k, 297 * k) # floats higher, and the hem flares wider


func click_rect() -> Rect2:
	var k := pet_scale
	return Rect2(-74 * k, -138 * k, 148 * k, 132 * k)


func _pose(m: Mood) -> void:
	super(m)
	# Floats, bobbing gently; settles onto the floor to sleep, and can't float while held
	# or falling (it's being carried, or dropped).
	var target := LIFT + sin(_t * 1.8) * 5.0
	if m == Mood.SLEEP:
		target = 2.0
	elif m in [Mood.HELD, Mood.FALL]:
		target = 0.0
	_float = lerpf(_float, target, 0.15)
	_hop -= _float
	_bumps = _bumps.filter(func(b: Array) -> bool: return sin(b[0]) < 0.25) # no feet


func _shadow_radius() -> float:
	return GW * 0.85 * _sx * pet_scale * (1.0 - _float / 90.0)


## The ghost outline in rest space, same layout as the slime's (bottom at y 0, top at
## -H, N points going round from the right through the bottom): a dome on top, sides
## flaring out a little, and a scalloped hem that ripples.
func _outline() -> PackedVector2Array:
	var c := Vector2(0, -H * 0.58)
	var pts := PackedVector2Array()
	var quarter := N / 4
	for i in N:
		var p: Vector2
		if i < quarter: # right side, down to the hem
			var k := float(i) / quarter
			p = Vector2(GW * (1.0 + (FLARE - 1.0) * k * k), lerpf(c.y, -HEM, k))
		elif i < quarter * 2: # the hem, right to left, in scallops
			var k := float(i - quarter) / quarter
			var x := GW * FLARE * (1.0 - 2.0 * k)
			# Scallops hanging down between fixed points, rippling in a wave along the hem.
			var wave := absf(sin(k * PI * SCALLOPS)) * (0.75 + 0.25 * sin(_t * 3.2 - k * 7.0))
			p = Vector2(x, -HEM + wave * HEM)
		elif i < quarter * 3: # left side, back up
			var k := 1.0 - float(i - quarter * 2) / quarter
			p = Vector2(-GW * (1.0 + (FLARE - 1.0) * k * k), lerpf(c.y, -HEM, k))
		else: # the dome over the top
			var a := PI + PI * float(i - quarter * 3) / quarter
			p = c + Vector2(cos(a) * GW, sin(a) * (H + c.y))
		var a2 := (p - c).angle()
		var d := (p - c).normalized()
		var top := clampf(-p.y / H, 0.0, 1.0)
		p += d * (sin(a2 * 3.0 + _t * 2.3) + 0.5 * sin(a2 * 5.0 - _t * 3.1)) * _wob * top * 0.7
		for bump: Array in _bumps:
			var off := absf(angle_difference(a2, bump[0]))
			if off < bump[2]:
				p += d * bump[1] * pow(cos(off / bump[2] * PI * 0.5), 0.7)
		pts.append(p)
	return pts
