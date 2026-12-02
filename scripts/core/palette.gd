class_name Palette
## A whole jelly palette worked out from one colour, and a rough name for it.


## {light, base, deep, blush, word} for a body colour `c`.
static func from_color(c: Color) -> Dictionary:
	var base := Color.from_hsv(c.h, clampf(c.s, 0.12, 0.85), clampf(c.v, 0.45, 1.0))
	var light := Color.from_hsv(base.h, base.s * 0.18, minf(1.0, base.v * 0.25 + 0.78))
	var deep := Color.from_hsv(fposmod(base.h + 0.015, 1.0), minf(1.0, base.s * 1.1 + 0.15), base.v * 0.66)
	# Pink cheeks, unless the jelly is pink itself: then a deeper rose so they still show.
	var pinkish := _hue_name(base.h) in ["pink", "red"]
	var blush := Color(0.88, 0.2, 0.42, 0.55) if pinkish else Color(1.0, 0.42, 0.6, 0.6)
	return {"light": light, "base": base, "deep": deep, "blush": blush, "word": word(c)}


## "pale blue", "deep purple", "bright orange"…
static func word(c: Color) -> String:
	if c.s < 0.12:
		return "silvery-white" if c.v > 0.75 else ("grey" if c.v > 0.35 else "charcoal-grey")
	var hue := _hue_name(c.h)
	if c.v < 0.45:
		return "deep " + hue
	if c.s < 0.4:
		return ("pale " if c.v > 0.8 else "dusky ") + hue
	if c.s > 0.75 and c.v > 0.85:
		return "bright " + hue
	return hue


static func _hue_name(h: float) -> String:
	var deg := h * 360.0
	for stop: Array in [[15, "red"], [40, "orange"], [65, "yellow"], [150, "green"], [190, "teal"],
			[250, "blue"], [290, "purple"], [335, "pink"], [361, "red"]]:
		if deg < stop[0]:
			return stop[1]
	return "red"
