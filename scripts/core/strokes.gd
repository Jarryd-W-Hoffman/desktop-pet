class_name Strokes
extends RefCounted
## Counts back-and-forth strokes of the pointer, to tell petting from tickling.
## Feed it the pointer's x while it's over the pet; a stroke is a change of direction
## after moving at least MIN_TRAVEL px.

const MIN_TRAVEL := 14.0
const WINDOW := 1.2 ## seconds of strokes that count

var _last_x := NAN
var _dir := 0
var _travel := 0.0
var _times: Array[float] = []


func feed(x: float, t: float) -> void:
	if is_nan(_last_x):
		_last_x = x
		return
	var dx := x - _last_x
	_last_x = x
	if dx != 0.0:
		var d := signi(int(signf(dx)))
		if d != _dir:
			if _travel >= MIN_TRAVEL:
				_times.append(t)
			_dir = d
			_travel = 0.0
		_travel += absf(dx)
	_prune(t)


## Strokes in the last WINDOW seconds.
func count(t: float) -> int:
	_prune(t)
	return _times.size()


## Forget the pointer's position (it left the pet), but keep recent strokes.
func lift() -> void:
	_last_x = NAN
	_dir = 0
	_travel = 0.0


func _prune(t: float) -> void:
	while not _times.is_empty() and _times[0] < t - WINDOW:
		_times.pop_front()
