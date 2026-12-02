class_name ChatPanel
extends PanelContainer
## The speech bubble: a scrolling transcript and an input line.

signal submitted(text: String)
signal close_requested
signal mic_pressed

const WIDTH := 340.0 ## at ui_scale 1.0
const MAX_LOG_HEIGHT := 290.0 ## at ui_scale 1.0
const BG := Color("fffaf0")
const INK := Color("2e2418")
const MUTED := Color("8a7a66")
const ACCENT := Color("c7772a")
const FIELD := Color("f6ecd9")

var ui_scale := 1.5

var _log: RichTextLabel
var _scroll: ScrollContainer
var _input: LineEdit
var _model_label: Label
var _close: Button
var _mic: Button
var _mic_idle := StyleBoxFlat.new()
var _mic_live := StyleBoxFlat.new()
var _col: VBoxContainer
var _box := StyleBoxFlat.new()
var _field := StyleBoxFlat.new()
var _focused := StyleBoxFlat.new()
var _thinking := false
var _dots := 0.0
var _transcript := "" ## bbcode of finished messages
var _live := "" ## the reply being streamed, plain text


func _init() -> void:
	_box.bg_color = BG
	_box.shadow_color = Color(0, 0, 0, 0.2)
	_box.border_color = Color(ACCENT, 0.4)
	add_theme_stylebox_override("panel", _box)

	_col = VBoxContainer.new()
	add_child(_col)

	var header := HBoxContainer.new()
	_col.add_child(header)
	_model_label = Label.new()
	_model_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_model_label.add_theme_color_override("font_color", MUTED)
	_model_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	header.add_child(_model_label)
	_close = Button.new()
	_close.text = "×"
	_close.flat = true
	_close.focus_mode = Control.FOCUS_NONE
	_close.add_theme_color_override("font_color", MUTED)
	_close.add_theme_color_override("font_hover_color", INK)
	_close.pressed.connect(func() -> void: close_requested.emit())
	header.add_child(_close)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_col.add_child(_scroll)
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["DejaVu Sans Mono", "Noto Sans Mono", "Liberation Mono", "monospace"])
	_log.add_theme_font_override("mono_font", mono)
	_log.fit_content = true
	_log.selection_enabled = true
	_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log.add_theme_color_override("default_color", INK)
	_log.add_theme_color_override("selection_color", Color(ACCENT, 0.3))
	_scroll.add_child(_log)
	# The text's height depends on its final width, so measure again after layout.
	_log.resized.connect(func() -> void: _fit.call_deferred())

	_input = LineEdit.new()
	_input.placeholder_text = "Ask me anything…"
	_input.add_theme_color_override("font_color", INK)
	_input.add_theme_color_override("font_placeholder_color", MUTED)
	_input.add_theme_color_override("caret_color", ACCENT)
	_field.bg_color = FIELD
	_focused.bg_color = FIELD
	_focused.border_color = Color(ACCENT, 0.7)
	_input.add_theme_stylebox_override("normal", _field)
	_input.add_theme_stylebox_override("focus", _focused)
	_input.text_submitted.connect(_on_submit)
	_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	_col.add_child(row)
	row.add_child(_input)
	_mic = Button.new()
	_mic.focus_mode = Control.FOCUS_NONE
	_mic.tooltip_text = "Talk to me"
	_mic_idle.bg_color = FIELD
	_mic_live.bg_color = Color("e2574c")
	_mic.pressed.connect(func() -> void: mic_pressed.emit())
	row.add_child(_mic)
	set_mic("idle")
	set_ui_scale(ui_scale)


## Resizes the whole bubble: width, fonts, padding, corners.
func set_ui_scale(f: float) -> void:
	ui_scale = f
	custom_minimum_size = Vector2(WIDTH * f, 0)
	_box.set_corner_radius_all(int(18 * f))
	_box.set_content_margin_all(14 * f)
	_box.shadow_size = int(8 * f)
	_box.shadow_offset = Vector2(0, 3 * f)
	_box.set_border_width_all(maxi(1, int(f)))
	_col.add_theme_constant_override("separation", int(8 * f))
	_model_label.add_theme_font_size_override("font_size", int(11 * f))
	_close.add_theme_font_size_override("font_size", int(18 * f))
	for k: String in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size"]:
		_log.add_theme_font_size_override(k, int(14 * f))
	_log.add_theme_font_size_override("mono_font_size", int(13 * f))
	_log.add_theme_constant_override("line_separation", int(3 * f))
	_input.add_theme_font_size_override("font_size", int(14 * f))
	_mic.add_theme_font_size_override("font_size", int(15 * f))
	_mic.custom_minimum_size = Vector2(38 * f, 0)
	for box: StyleBoxFlat in [_mic_idle, _mic_live]:
		box.set_corner_radius_all(int(10 * f))
		box.set_content_margin_all(5 * f)
	for box: StyleBoxFlat in [_field, _focused]:
		box.set_corner_radius_all(int(10 * f))
		box.content_margin_left = 10 * f
		box.content_margin_right = 10 * f
		box.content_margin_top = 7 * f
		box.content_margin_bottom = 7 * f
	_focused.set_border_width_all(maxi(1, int(f)))
	_render()


## The mic button: "idle" (press to talk), "listening" (press to stop) or "busy"
## (working out what you said).
func set_mic(state: String) -> void:
	_mic.text = {"idle": "🎤", "listening": "■", "busy": "…"}.get(state, "🎤")
	_mic.disabled = state == "busy"
	var box := _mic_live if state == "listening" else _mic_idle
	for style in ["normal", "hover", "pressed", "disabled", "focus"]:
		_mic.add_theme_stylebox_override(style, box)
	var ink := Color.WHITE if state == "listening" else INK
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		_mic.add_theme_color_override(c, ink)
	_input.placeholder_text = "Listening… press ■ to stop" if state == "listening" else ("Working out what you said…" if state == "busy" else "Ask me anything…")


## Tallest the bubble can get (plus its tail), for sizing the window.
func max_height() -> float:
	return (MAX_LOG_HEIGHT + 130.0) * ui_scale


func _process(delta: float) -> void:
	if _thinking:
		_dots += delta * 3.0
		_render()


func _draw() -> void:
	# Tail pointing down at the pet.
	var x := size.x * 0.5
	var y := size.y - 1
	var f := ui_scale
	draw_colored_polygon(PackedVector2Array([Vector2(x - 11 * f, y), Vector2(x + 11 * f, y), Vector2(x + 2 * f, y + 14 * f)]), BG)


var _pet_name := "Pet"
var _model := ""


## The header reads "<pet> · <model>" and the input "Ask <pet> anything…".
func set_pet_name(name: String) -> void:
	_pet_name = name
	_input.placeholder_text = "Ask %s anything…" % name
	set_model(_model)


func set_model(name: String) -> void:
	_model = name
	_model_label.text = _pet_name + " · " + (name if not name.is_empty() else "no model")


func focus_input() -> void:
	_input.grab_focus()


func add_user(text: String) -> void:
	_commit_live()
	_transcript += "[color=#%s][i]%s[/i][/color]\n" % [ACCENT.to_html(false), _escape(text)]
	_render()


## Adds a finished reply (for restoring a saved chat).
func add_reply(text: String) -> void:
	_commit_live()
	if not text.strip_edges().is_empty():
		_transcript += Markup.reply(text.strip_edges()) + "\n\n"
	_render()


func start_reply() -> void:
	_commit_live()
	_thinking = true
	_dots = 0.0
	_render()


func append_reply(piece: String) -> void:
	_thinking = false
	_live += piece
	_render()


func end_reply() -> void:
	_thinking = false
	_commit_live()
	_render()


## A quiet line from the pet itself (not part of the conversation), like "I'll remember…".
func add_note(text: String) -> void:
	if _thinking or not _live.is_empty():
		return # a reply is on its way; don't cut into it
	_transcript += "[color=#8a8fa8][i]%s[/i][/color]\n\n" % _escape(text)
	_render()


func show_error(message: String) -> void:
	_thinking = false
	_commit_live()
	_transcript += "[color=#c0504d]%s[/color]\n" % _escape(message)
	_render()


func clear() -> void:
	_transcript = ""
	_live = ""
	_thinking = false
	_render()


func is_empty() -> bool:
	return _transcript.is_empty() and _live.is_empty() and not _thinking


func _commit_live() -> void:
	if not _live.strip_edges().is_empty():
		_transcript += Markup.reply(_live.strip_edges()) + "\n\n"
	_live = ""


func _on_submit(text: String) -> void:
	var t := text.strip_edges()
	if t.is_empty():
		return
	_input.clear()
	submitted.emit(t)


func _render() -> void:
	var text := _transcript
	if not _live.is_empty():
		text += Markup.reply(_live)
	elif _thinking:
		text += "[color=#%s]%s[/color]" % [MUTED.to_html(false), ".".repeat(1 + int(_dots) % 3)]
	text = text.strip_edges()
	_log.visible = not text.is_empty()
	_log.text = text
	_fit.call_deferred()


func _fit() -> void:
	var h := minf(_log.get_content_height(), MAX_LOG_HEIGHT * ui_scale) if _log.visible else 0.0
	_scroll.custom_minimum_size.y = h
	_scroll.visible = h > 0.0
	size = get_combined_minimum_size()
	_scroll.scroll_vertical = int(_log.get_content_height())
	queue_redraw()


static func _escape(s: String) -> String:
	return s.replace("[", "[lb]")
