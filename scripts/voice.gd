class_name Voice
extends Node
## Speaking replies and listening to the microphone, with local tools (see core/speech.gd).
## Recording and speaking run as separate processes; transcribing runs on a thread, so the
## pet never stops moving while whisper.cpp works.

signal heard(text: String) ## what you said, as text ("" if nothing was heard)
signal failed(message: String)
signal state_changed ## listening/transcribing started or stopped

var found := {}
var _rec_pid := -1
var _rec_time := 0.0
## Speaking is a little pipeline: sentences wait in _queue, Piper turns the next one into a
## WAV while the one before plays, and the finished WAVs wait in _ready to be played.
var _queue := PackedStringArray()
var _ready_wavs := PackedStringArray()
var _synth_pid := -1
var _synth_wav := ""
var _play_pid := -1
var _wav_n := 0
var _thread: Thread
var _wav := ""


func _ready() -> void:
	refresh()
	_wav = OS.get_user_data_dir().path_join("heard.wav")


## Looks for the speech tools again (after you've run tools/get_voice.sh, say).
func refresh() -> void:
	var dir := Speech.voice_dir(OS.get_environment("XDG_DATA_HOME"), OS.get_environment("HOME"))
	found = Speech.detect(dir, func(p: String) -> bool: return FileAccess.file_exists(p), _which)


static func _which(cmd: String) -> String:
	for dir in OS.get_environment("PATH").split(":"):
		if dir != "" and FileAccess.file_exists(dir.path_join(cmd)):
			return dir.path_join(cmd)
	return ""


func can_speak() -> bool:
	return found.get("tts", "") != ""


func can_listen() -> bool:
	return found.get("stt", "") != ""


func listening() -> bool:
	return _rec_pid > 0


func transcribing() -> bool:
	return _thread != null


# --- speaking ---------------------------------------------------------------


## Says a whole reply (cleaned up and cut short if it's long).
func speak(text: String) -> void:
	stop_speaking()
	say(Speech.speakable(text))


## Adds one already-cleaned sentence to what's being said.
func say(sentence: String) -> void:
	if sentence.is_empty() or not can_speak():
		return
	if found.tts == "piper":
		_queue.append(sentence)
		_pump()
	else:
		OS.create_process("spd-say", PackedStringArray(["--", sentence])) # speech-dispatcher queues it


func speaking() -> bool:
	return _synth_pid > 0 or _play_pid > 0 or not _queue.is_empty() or not _ready_wavs.is_empty()


func stop_speaking() -> void:
	_queue.clear()
	_ready_wavs.clear()
	for pid in [_synth_pid, _play_pid]:
		if pid > 0:
			OS.execute("pkill", PackedStringArray(["-P", str(pid)])) # piper under its shell
			if OS.is_process_running(pid):
				OS.kill(pid)
	_synth_pid = -1
	_play_pid = -1
	if found.get("tts", "") == "spd-say":
		OS.execute("spd-say", PackedStringArray(["-C"]))


## Moves the pipeline along: start making the next WAV, play the next one that's ready.
func _pump() -> void:
	if _synth_pid > 0 and not OS.is_process_running(_synth_pid):
		_synth_pid = -1
		if FileAccess.file_exists(_synth_wav):
			_ready_wavs.append(_synth_wav)
	if _synth_pid < 0 and not _queue.is_empty() and _ready_wavs.size() < 2:
		_wav_n = (_wav_n + 1) % 4
		_synth_wav = OS.get_user_data_dir().path_join("said-%d.wav" % _wav_n)
		DirAccess.remove_absolute(_synth_wav)
		var cmd := Speech.synth_command(found.piper, found.piper_model, _queue[0], _synth_wav)
		_queue.remove_at(0)
		_synth_pid = OS.create_process(cmd[0], cmd[1])
	if _play_pid > 0 and not OS.is_process_running(_play_pid):
		_play_pid = -1
	if _play_pid < 0 and not _ready_wavs.is_empty():
		_play_pid = OS.create_process(found.player, PackedStringArray([_ready_wavs[0]]))
		_ready_wavs.remove_at(0)


# --- listening --------------------------------------------------------------


func start_listening() -> void:
	if listening() or transcribing():
		return
	if not can_listen():
		failed.emit(Speech.setup_hint(found))
		return
	stop_speaking()
	DirAccess.remove_absolute(_wav)
	var cmd := Speech.record_command(found.recorder, _wav)
	_rec_pid = OS.create_process(cmd[0], cmd[1])
	_rec_time = 0.0
	if _rec_pid <= 0:
		_rec_pid = -1
		failed.emit("I couldn't open the microphone.")
	state_changed.emit()


## Stops recording and starts working out what was said; `heard` follows.
func stop_listening() -> void:
	if not listening():
		return
	OS.execute("kill", PackedStringArray(["-INT", str(_rec_pid)])) # lets it finish the file
	var pid := _rec_pid
	_rec_pid = -1
	_thread = Thread.new()
	_thread.start(_transcribe.bind(pid, found.whisper, found.whisper_model, _wav))
	state_changed.emit()


func cancel_listening() -> void:
	if listening():
		if OS.is_process_running(_rec_pid):
			OS.kill(_rec_pid)
		_rec_pid = -1
		state_changed.emit()


func _transcribe(pid: int, whisper: String, model: String, wav: String) -> String:
	for i in 40: # wait (up to 2 s) for the recorder to finish writing
		if not OS.is_process_running(pid):
			break
		OS.delay_msec(50)
	if not FileAccess.file_exists(wav) or FileAccess.open(wav, FileAccess.READ).get_length() < 16000:
		return "" # under half a second of audio
	var out: Array = []
	OS.execute(whisper, Speech.whisper_args(model, wav, OS.get_processor_count() / 2), out)
	return Speech.clean_transcript(out[0] if not out.is_empty() else "")


func _process(delta: float) -> void:
	if _synth_pid > 0 or _play_pid > 0 or not _queue.is_empty() or not _ready_wavs.is_empty():
		_pump()
	if listening():
		_rec_time += delta
		if _rec_time > Speech.MAX_RECORD:
			stop_listening()
	if _thread != null and not _thread.is_alive():
		var text: String = _thread.wait_to_finish()
		_thread = null
		state_changed.emit()
		heard.emit(text)


func _exit_tree() -> void:
	cancel_listening()
	stop_speaking()
	if _thread != null:
		_thread.wait_to_finish()
