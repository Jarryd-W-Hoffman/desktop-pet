class_name Screens
## Working out which screen the pet is on, and which screens sit beside it.
## Every rect is a screen's usable area (without panels and docks), in desktop pixels.


## The screen holding `point`, or else the nearest one. -1 if there are none.
static func at(rects: Array, point: Vector2) -> int:
	var best := -1
	var best_d := INF
	for i in rects.size():
		var r: Rect2 = Rect2(rects[i])
		if r.has_point(point):
			return i
		var d := point.distance_to(point.clamp(r.position, r.end))
		if d < best_d:
			best_d = d
			best = i
	return best


## The screen directly to the left (dir -1) or right (dir 1) of screen `i`, touching it
## and overlapping it top to bottom, or -1.
static func beside(rects: Array, i: int, dir: int) -> int:
	var me: Rect2 = Rect2(rects[i])
	for j in rects.size():
		if j == i:
			continue
		var r: Rect2 = Rect2(rects[j])
		var touching := absf(r.position.x - me.end.x) <= 4.0 if dir > 0 else absf(r.end.x - me.position.x) <= 4.0
		var overlap := minf(r.end.y, me.end.y) - maxf(r.position.y, me.position.y)
		if touching and overlap > 0.0:
			return j
	return -1
