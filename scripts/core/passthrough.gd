class_name Passthrough
## Builds the window's click region. Mouse events outside it fall through to the
## apps underneath, so the transparent parts of the window never get in the way.


## An octagon hugging `body`, so the corners of its bounding box stay click-through.
static func around(body: Rect2) -> PackedVector2Array:
	var c := minf(body.size.x, body.size.y) * 0.29
	var p := body.position
	var e := body.end
	return PackedVector2Array([
		Vector2(p.x + c, p.y), Vector2(e.x - c, p.y),
		Vector2(e.x, p.y + c), Vector2(e.x, e.y - c),
		Vector2(e.x - c, e.y), Vector2(p.x + c, e.y),
		Vector2(p.x, e.y - c), Vector2(p.x, p.y + c),
	])


## The panel stacked on top of the body, as one outline: the panel's rectangle,
## then the body hanging below it. Assumes `panel` sits above `body`; the body
## is clamped to the panel's width so the outline never crosses itself.
static func panel_and_body(panel: Rect2, body: Rect2) -> PackedVector2Array:
	var bl := clampf(body.position.x, panel.position.x, panel.end.x)
	var br := clampf(body.end.x, panel.position.x, panel.end.x)
	var bottom := maxf(body.end.y, panel.end.y)
	return PackedVector2Array([
		panel.position, Vector2(panel.end.x, panel.position.y),
		panel.end, Vector2(br, panel.end.y),
		Vector2(br, bottom), Vector2(bl, bottom),
		Vector2(bl, panel.end.y), Vector2(panel.position.x, panel.end.y),
	])
