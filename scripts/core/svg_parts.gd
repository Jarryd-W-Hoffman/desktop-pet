class_name SvgParts
## Splits a layered SVG into one standalone SVG per top-level `<g id="...">`, so each
## part can be rasterised and animated on its own. A part's `data-pivot="x,y"` is the
## point it rotates around; `display="none"` marks an alternate pose, hidden by default.


## Returns [{id, pivot: Vector2, hidden: bool, svg: String}] in document (draw) order.
static func split(svg: String) -> Array:
	var open := RegEx.create_from_string("<svg\\b[^>]*>")
	var head := open.search(svg)
	if head == null:
		return []
	var group := RegEx.create_from_string("(?s)<g\\s+id=\"([^\"]+)\"([^>]*)>(.*?)</g>")
	var pivot_re := RegEx.create_from_string("data-pivot=\"\\s*([-\\d.]+)\\s*,\\s*([-\\d.]+)\\s*\"")
	var display_re := RegEx.create_from_string("\\s*display=\"none\"")
	var out: Array = []
	for m in group.search_all(svg, head.get_end()):
		var attrs := m.get_string(2)
		var p := pivot_re.search(attrs)
		out.append({
			"id": m.get_string(1),
			"pivot": Vector2(float(p.get_string(1)), float(p.get_string(2))) if p else Vector2.ZERO,
			"hidden": display_re.search(attrs) != null,
			"svg": head.get_string() + "<g" + display_re.sub(attrs, "", true) + ">" + m.get_string(3) + "</g></svg>",
		})
	return out
