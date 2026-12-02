class_name Speech
## Voice, worked out without touching the system: which speech tools are available, the
## command lines to run them, and the text cleaning on the way in and out.
##
## Speech out: Piper (a natural voice, set up by tools/get_voice.sh) or speech-dispatcher
## (spd-say, on most Linux desktops). Speech in: record with pw-record or arecord, then
## whisper.cpp turns it into text. Everything runs on this computer.

const MAX_SPOKEN := 700 ## characters read aloud from one reply
const MAX_RECORD := 30.0 ## seconds: stop listening after this, whatever happens


## Where tools/get_voice.sh puts Piper, whisper.cpp and their models.
static func voice_dir(data_home: String, home: String) -> String:
	var base := data_home if not data_home.is_empty() else home.path_join(".local/share")
	return base.path_join("desktop-pet/voice")


## What's available. `exists` says whether a file exists; `on_path` finds a command on
## PATH ("" if it's not there). Returns {tts, piper, piper_model, stt, whisper,
## whisper_model, recorder, player}: tts is "piper", "spd-say" or ""; stt "whisper" or "".
static func detect(dir: String, exists: Callable, on_path: Callable) -> Dictionary:
	var found := {"tts": "", "piper": "", "piper_model": "", "stt": "", "whisper": "", "whisper_model": "", "recorder": "", "player": ""}
	var piper := _first([dir.path_join("piper/piper"), on_path.call("piper")], exists)
	var voice := _first([dir.path_join("voice.onnx")], exists)
	found.player = _first([on_path.call("pw-play"), on_path.call("aplay")], exists)
	if piper != "" and voice != "" and found.player != "":
		found.tts = "piper"
		found.piper = piper
		found.piper_model = voice
	elif on_path.call("spd-say") != "":
		found.tts = "spd-say"
	found.recorder = _first([on_path.call("pw-record"), on_path.call("arecord")], exists)
	var whisper := _first([dir.path_join("whisper-cli"), on_path.call("whisper-cli")], exists)
	var model := _first([dir.path_join("whisper.bin")], exists)
	if whisper != "" and model != "" and found.recorder != "":
		found.stt = "whisper"
		found.whisper = whisper
		found.whisper_model = model
	return found


static func _first(paths: Array, exists: Callable) -> String:
	for p: String in paths:
		if p != "" and exists.call(p):
			return p
	return ""


## A reply as it should sound: no code, markdown, links or emoji, and not too long.
static func speakable(text: String) -> String:
	var out := clean(text)
	if out.length() > MAX_SPOKEN:
		var cut := out.substr(0, MAX_SPOKEN)
		var stop := maxi(cut.rfind(". "), maxi(cut.rfind("! "), cut.rfind("? ")))
		out = (cut.substr(0, stop + 1) if stop > MAX_SPOKEN / 2 else cut + "…") + " The rest is in the chat."
	return out


## Text as it should sound, without the length limit.
static func clean(text: String) -> String:
	var s := text
	var fence := RegEx.create_from_string("```[\\s\\S]*?(```|$)")
	s = fence.sub(s, " (there's some code in the chat) ", true)
	s = RegEx.create_from_string("`([^`]*)`").sub(s, "$1", true)
	s = RegEx.create_from_string("\\[([^\\]]+)\\]\\([^)]*\\)").sub(s, "$1", true) # [text](url)
	s = RegEx.create_from_string("https?://\\S+").sub(s, "a link", true)
	s = RegEx.create_from_string("(\\*\\*|__|\\*|_|#+ |^> |^- )").sub(s, "", true)
	var out := ""
	for ch in s:
		var c := ch.unicode_at(0)
		# Drop emoji and pictographs (and the joiners and variation selectors that glue them).
		if (c >= 0x1F000 and c <= 0x1FAFF) or (c >= 0x2600 and c <= 0x27BF) or c == 0x200D or (c >= 0xFE00 and c <= 0xFE0F):
			continue
		out += ch
	out = RegEx.create_from_string("\\s+").sub(out, " ", true).strip_edges()
	return RegEx.create_from_string(" +([.,!?;:])").sub(out, "$1", true) # "files ." once the emoji's gone


## [command, args] that records 16 kHz mono 16-bit WAV (what whisper.cpp wants) to `wav`.
## Stop it with SIGINT so the file is finished properly.
static func record_command(recorder: String, wav: String) -> Array:
	if recorder.get_file() == "arecord":
		return [recorder, PackedStringArray(["-q", "-f", "S16_LE", "-r", "16000", "-c", "1", "-d", str(int(MAX_RECORD)), wav])]
	return [recorder, PackedStringArray(["--rate", "16000", "--channels", "1", "--format", "s16", wav])]


## whisper.cpp arguments: text only, no timestamps or progress, English.
static func whisper_args(model: String, wav: String, threads: int) -> PackedStringArray:
	return PackedStringArray(["-m", model, "-f", wav, "-nt", "-np", "-l", "en", "-t", str(clampi(threads, 1, 8))])


## [command, args] that turns `text` into a WAV with Piper: a shell pipeline, with the text
## and paths passed as arguments (never pasted into the script).
static func synth_command(piper: String, model: String, text: String, wav: String) -> Array:
	var script := "printf '%s' \"$1\" | \"$2\" --model \"$3\" --output_file \"$4\" >/dev/null 2>&1"
	return ["sh", PackedStringArray(["-c", script, "sh", text, piper, model, wav])]


## What whisper heard, tidied: no [BLANK_AUDIO], (music) or other notes, one line.
static func clean_transcript(raw: String) -> String:
	var s := RegEx.create_from_string("\\[[^\\]]*\\]|\\([^)]*\\)").sub(raw, " ", true)
	return RegEx.create_from_string("\\s+").sub(s, " ", true).strip_edges()


## How to set voice up, for when it isn't.
static func setup_hint(found: Dictionary) -> String:
	if found.stt == "" and found.recorder == "":
		return "I can't find a way to record from your microphone (pw-record or arecord)."
	if found.stt == "":
		return "To talk to me, set up speech first: run tools/get_voice.sh (it downloads Piper and builds whisper.cpp, about 250 MB)."
	return ""
