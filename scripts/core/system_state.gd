class_name SystemState
## What's going on with the computer, worked out from text: music playing (MPRIS over D-Bus,
## read with gdbus), the battery (/sys/class/power_supply) and how busy the CPU is
## (/proc/loadavg). And which of those changes are worth the pet reacting to.
##
## A state is {music: bool, track: String, battery: int (-1 = none), charging: bool, busy: bool}.

const LOW := 20 ## battery percent: tired, and asks to be plugged in
const CRITICAL := 10
const BUSY_ON := 0.9 ## 1-minute load per core: sweating
const BUSY_OFF := 0.6 ## and back to calm (lower, so it doesn't flicker)


static func empty() -> Dictionary:
	return {"music": false, "track": "", "battery": -1, "charging": false, "busy": false}


## MPRIS players from `gdbus call ... org.freedesktop.DBus.ListNames`.
static func mpris_names(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for m in RegEx.create_from_string("'(org\\.mpris\\.MediaPlayer2\\.[^']+)'").search_all(text):
		out.append(m.get_string(1))
	return out


## "Playing", "Paused" or "Stopped" from a PlaybackStatus Get: `(<'Playing'>,)`.
static func playback(text: String) -> String:
	var m := RegEx.create_from_string("<['\"](\\w+)['\"]>").search(text)
	return m.get_string(1) if m else ""


## "Artist – Title" (or just the title) from a Metadata Get. gdbus quotes strings with '
## unless they contain one, then with ".
static func track(text: String) -> String:
	var title := _field(text, "xesam:title", false)
	var artist := _field(text, "xesam:artist", true)
	if title.is_empty():
		return ""
	return title if artist.is_empty() else "%s – %s" % [artist, title]


static func _field(text: String, key: String, is_list: bool) -> String:
	var q := "(?:'((?:[^'\\\\]|\\\\.)*)'|\"((?:[^\"\\\\]|\\\\.)*)\")"
	var rx := RegEx.create_from_string("'%s': <%s%s" % [key.replace(".", "\\."), "\\[" if is_list else "", q])
	var m := rx.search(text)
	if m == null:
		return ""
	return (m.get_string(1) if m.get_string(1) != "" else m.get_string(2)).replace("\\'", "'").replace("\\\"", "\"")


## The laptop's own battery from power_supply entries {name, type, scope, capacity, status}:
## {percent, charging}, or {} if there isn't one. Device batteries (a mouse, a stylus) don't count.
static func battery(entries: Array) -> Dictionary:
	for e: Dictionary in entries:
		if e.get("type", "") != "Battery" or e.get("scope", "") == "Device" or str(e.get("capacity", "")).strip_edges() == "":
			continue
		var status := str(e.get("status", "")).strip_edges()
		return {"percent": int(e.capacity), "charging": status in ["Charging", "Full", "Not charging"]}
	return {}


## The 1-minute load average per core, from /proc/loadavg.
static func load_per_core(loadavg: String, cores: int) -> float:
	var first := loadavg.strip_edges().get_slice(" ", 0)
	return first.to_float() / maxi(1, cores) if first.is_valid_float() else 0.0


## Busy, with a gap between turning on and off so it doesn't flicker.
static func busy(was_busy: bool, per_core: float) -> bool:
	return per_core > BUSY_OFF if was_busy else per_core > BUSY_ON


## What changed between two states that the pet should react to, in order.
static func events(before: Dictionary, now: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if now.music and not before.music:
		out.append("music_on")
	elif before.music and not now.music:
		out.append("music_off")
	elif now.music and now.track != before.track and now.track != "":
		out.append("track_changed")
	if now.battery >= 0 and not now.charging:
		var was: int = before.battery if before.battery >= 0 and not before.charging else 100
		if now.battery <= CRITICAL and was > CRITICAL:
			out.append("battery_critical")
		elif now.battery <= LOW and was > LOW:
			out.append("battery_low")
	if now.charging and not before.charging and before.battery >= 0 and before.battery <= LOW:
		out.append("plugged_in")
	if now.busy and not before.busy:
		out.append("busy_on")
	elif before.busy and not now.busy:
		out.append("busy_off")
	return out


## Whether the pet should look tired: low battery, not charging.
static func tired(now: Dictionary) -> bool:
	return now.battery >= 0 and now.battery <= LOW and not now.charging


## A line for the system prompt about what's going on, or "".
static func describe(now: Dictionary) -> String:
	var parts := PackedStringArray()
	if now.music:
		parts.append("music is playing" + (" (%s)" % now.track if now.track != "" else ""))
	if now.battery >= 0:
		parts.append("the battery is at %d%% and %s" % [now.battery, "charging" if now.charging else "draining"])
	if now.busy:
		parts.append("the computer is working hard")
	return "" if parts.is_empty() else "On the user's computer right now: %s." % ", ".join(parts)
