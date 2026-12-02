class_name WindowSpy
extends Node
## Asks X11 where other windows are, on a background thread so the pet never stutters
## waiting for xprop/xwininfo. `find_perch()` looks for a window to sit on; `follow(id)`
## re-reads one window. Both answer through `found(id, rect)` (an empty id/rect = nothing).

signal found(id: String, rect: Rect2i)

var own_title := "Desktop Pet"
## Tests and screenshots: a pretend window to sit on (and nothing real is asked).
var fake := Rect2i()
var _thread: Thread


func busy() -> bool:
	return _thread != null


func find_perch(usable: Rect2i) -> void:
	_run(_find.bind(usable))


func follow(id: String) -> void:
	_run(_follow.bind(id))


func _run(job: Callable) -> void:
	if busy():
		return
	if fake.size != Vector2i.ZERO:
		found.emit.call_deferred("fake", fake)
		return
	_thread = Thread.new()
	_thread.start(job)


func _process(_delta: float) -> void:
	if _thread != null and not _thread.is_alive():
		var r: Array = _thread.wait_to_finish()
		_thread = null
		found.emit(r[0], r[1])


func _exit_tree() -> void:
	if _thread != null:
		_thread.wait_to_finish()


static func _sh(cmd: String, args: PackedStringArray) -> String:
	var out: Array = []
	if OS.execute(cmd, args, out, false) != 0 or out.is_empty():
		return ""
	return out[0]


func _find(usable: Rect2i) -> Array:
	var ids := XWin.parse_ids(_sh("xprop", ["-root", "_NET_CLIENT_LIST_STACKING"]))
	var active := XWin.parse_ids(_sh("xprop", ["-root", "_NET_ACTIVE_WINDOW"]))
	var windows: Array = []
	for id in ids:
		var props := _sh("xprop", ["-id", id, "WM_NAME", "_NET_WM_WINDOW_TYPE"])
		var w := _window(id)
		w.normal = props.contains("_NET_WM_WINDOW_TYPE_NORMAL") or not props.contains("_NET_WM_WINDOW_TYPE")
		w.own = props.contains("\"%s" % own_title)
		windows.append(w)
	var i := XWin.pick(windows, usable, active[0] if not active.is_empty() else "")
	return [windows[i].id, windows[i].rect] if i >= 0 else ["", Rect2i()]


func _follow(id: String) -> Array:
	var w := _window(id)
	return [id, w.rect] if w.viewable else [id, Rect2i()]


func _window(id: String) -> Dictionary:
	var geo := XWin.parse_geometry(_sh("xwininfo", ["-id", id]))
	var frame := XWin.parse_extents(_sh("xprop", ["-id", id, "_NET_FRAME_EXTENTS"]))
	var shadow := XWin.parse_extents(_sh("xprop", ["-id", id, "_GTK_FRAME_EXTENTS"]))
	return {"id": id, "rect": XWin.visible_rect(geo.rect, frame, shadow), "viewable": geo.viewable}
