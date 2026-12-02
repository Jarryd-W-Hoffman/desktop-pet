class_name XWin
## Reading other windows' positions from xprop/xwininfo output, and choosing one to sit on.
## Only X11 windows are visible this way; on Wayland that means apps running in XWayland.

const MIN_WIDTH := 260 ## px: narrower windows aren't worth sitting on
const HEADROOM := 220 ## px: room above the top edge for the pet


## Window ids from `xprop -root _NET_CLIENT_LIST_STACKING` (bottom to top) or _NET_ACTIVE_WINDOW.
static func parse_ids(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var rx := RegEx.create_from_string("0x[0-9a-fA-F]+")
	for m in rx.search_all(text.get_slice("#", 1) if text.contains("#") else ""):
		if m.get_string() != "0x0":
			out.append(m.get_string())
	return out


## {rect, viewable} from `xwininfo -id <id>`; rect is empty if it can't be read.
static func parse_geometry(text: String) -> Dictionary:
	var vals := {}
	for line in text.split("\n"):
		var kv := line.strip_edges().split(":", true, 1)
		if kv.size() == 2:
			vals[kv[0].strip_edges()] = kv[1].strip_edges()
	var keys := ["Absolute upper-left X", "Absolute upper-left Y", "Width", "Height"]
	for k in keys:
		if not vals.has(k) or not String(vals[k]).is_valid_int():
			return {"rect": Rect2i(), "viewable": false}
	return {
		"rect": Rect2i(int(vals[keys[0]]), int(vals[keys[1]]), int(vals[keys[2]]), int(vals[keys[3]])),
		"viewable": vals.get("Map State", "") == "IsViewable",
	}


## [left, right, top, bottom] from `xprop -id <id> <ATOM>`, or zeros.
static func parse_extents(text: String) -> Array:
	var rhs := text.get_slice("=", 1) if text.contains("=") else ""
	var parts := rhs.split(",")
	if parts.size() != 4:
		return [0, 0, 0, 0]
	var out: Array = []
	for p in parts:
		if not p.strip_edges().is_valid_int():
			return [0, 0, 0, 0]
		out.append(int(p.strip_edges()))
	return out


## What you see of a window: the client area plus the window manager's frame (title bar),
## minus the invisible shadow margins that GTK draws around client-side-decorated windows.
static func visible_rect(client: Rect2i, frame: Array, gtk_shadow: Array) -> Rect2i:
	var l: int = client.position.x - frame[0] + gtk_shadow[0]
	var t: int = client.position.y - frame[2] + gtk_shadow[2]
	var r: int = client.end.x + frame[1] - gtk_shadow[1]
	var b: int = client.end.y + frame[3] - gtk_shadow[3]
	return Rect2i(l, t, maxi(0, r - l), maxi(0, b - t))


## Whether a window's top edge is somewhere the pet could sit: wide enough, on the screen,
## and with room above it.
static func sittable(rect: Rect2i, usable: Rect2i) -> bool:
	var on_screen := rect.position.x >= usable.position.x - 40 and rect.end.x <= usable.end.x + 40
	return rect.size.x >= MIN_WIDTH and on_screen and rect.position.y >= usable.position.y + HEADROOM \
		and rect.position.y < usable.end.y - 60


## The window to sit on from {id, rect, viewable, normal, own}: the active one if it'll do,
## else the topmost that will. -1 for none. `windows` is bottom-to-top.
static func pick(windows: Array, usable: Rect2i, active_id: String) -> int:
	var ok := func(w: Dictionary) -> bool:
		return w.viewable and w.normal and not w.own and sittable(w.rect, usable)
	for i in windows.size():
		if windows[i].id == active_id and ok.call(windows[i]):
			return i
	for i in range(windows.size() - 1, -1, -1):
		if ok.call(windows[i]):
			return i
	return -1
