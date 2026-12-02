class_name SystemWatch
extends Node
## Keeps an eye on the computer every few seconds, on a thread: music playing (via gdbus and
## MPRIS), the battery and the CPU load. Emits `changed(before, now)` when anything changes.
## See core/system_state.gd for the parsing and what counts as a change.

signal changed(before: Dictionary, now: Dictionary)

const EVERY := 5.0 ## seconds between looks

var state := SystemState.empty()
## Tests and screenshots: a state to report instead of the real one.
var fake := {}
var _thread: Thread
var _wait := 0.5


func _process(delta: float) -> void:
	if _thread != null and not _thread.is_alive():
		var now: Dictionary = _thread.wait_to_finish()
		_thread = null
		_report(now)
	_wait -= delta
	if _wait <= 0.0 and _thread == null:
		_wait = EVERY
		if not fake.is_empty():
			var now := SystemState.empty()
			now.merge(fake, true)
			_report(now)
		else:
			_thread = Thread.new()
			_thread.start(_look.bind(state.busy))


func _report(now: Dictionary) -> void:
	if now != state:
		var before := state
		state = now
		changed.emit(before, now)


func _exit_tree() -> void:
	if _thread != null:
		_thread.wait_to_finish()


## Runs on the thread.
static func _look(was_busy: bool) -> Dictionary:
	var now := SystemState.empty()
	# Music: the first MPRIS player that's playing.
	var names := SystemState.mpris_names(_sh("gdbus", ["call", "--session", "--dest", "org.freedesktop.DBus",
		"--object-path", "/org/freedesktop/DBus", "--method", "org.freedesktop.DBus.ListNames"]))
	for name in names:
		var get := ["call", "--session", "--dest", name, "--object-path", "/org/mpris/MediaPlayer2",
			"--method", "org.freedesktop.DBus.Properties.Get", "org.mpris.MediaPlayer2.Player"]
		if SystemState.playback(_sh("gdbus", get + ["PlaybackStatus"])) == "Playing":
			now.music = true
			now.track = SystemState.track(_sh("gdbus", get + ["Metadata"]))
			break
	# Battery.
	var entries: Array = []
	var dir := "/sys/class/power_supply"
	for name in Array(DirAccess.get_directories_at(dir)) + Array(DirAccess.get_files_at(dir)): # symlinks
		var e := {"name": name}
		for key in ["type", "scope", "capacity", "status"]:
			e[key] = FileAccess.get_file_as_string(dir.path_join(name).path_join(key)).strip_edges()
		entries.append(e)
	var bat := SystemState.battery(entries)
	if not bat.is_empty():
		now.battery = bat.percent
		now.charging = bat.charging
	# CPU.
	var per_core := SystemState.load_per_core(FileAccess.get_file_as_string("/proc/loadavg"), OS.get_processor_count())
	now.busy = SystemState.busy(was_busy, per_core)
	return now


static func _sh(cmd: String, args: Array) -> String:
	var out: Array = []
	if OS.execute(cmd, PackedStringArray(args), out, true) != 0 or out.is_empty():
		return ""
	return out[0]
