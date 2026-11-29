class_name ChatPanel
extends PanelContainer
## The speech bubble: a scrolling transcript and an input line.

signal submitted(text: String)
signal close_requested

const WIDTH := 340.0
const MAX_LOG_HEIGHT := 290.0
const BG := Color("fdfcf8")
const INK := Color("23303a")
const MUTED := Color("6b7a85")
const ACCENT := Color("3a8f87")

var _log: RichTextLabel
var _scroll: ScrollContainer
var _input: LineEdit
var _model_label: Label
var _thinking := false
var _dots := 0.0
var _transcript := "" ## bbcode of finished messages
var _live := "" ## the reply being streamed, plain text


func _init() -> void:
	custom_minimum_size = Vector2(WIDTH, 0)
	var box := StyleBoxFlat.new()
	box.bg_color = BG
	box.set_corner_radius_all(18)
	box.set_content_margin_all(14)
	box.shadow_color = Color(0, 0, 0, 0.18)
	box.shadow_size = 8
	box.shadow_offset = Vector2(0, 3)
	box.border_color = Color(ACCENT, 0.35)
	box.set_border_width_all(1)
	add_theme_stylebox_override("panel", box)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	add_child(col)

	var header := HBoxContainer.new()
	col.add_child(header)
	_model_label = Label.new()
	_model_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_model_label.add_theme_color_override("font_color", MUTED)
	_model_label.add_theme_font_size_override("font_size", 11)
	_model_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	header.add_child(_model_label)
	var close := Button.new()
	close.text = "×"
	close.flat = true
	close.focus_mode = Control.FOCUS_NONE
	close.add_theme_color_override("font_color", MUTED)
	close.add_theme_color_override("font_hover_color", INK)
	close.add_theme_font_size_override("font_size", 18)
	close.pressed.connect(func() -> void: close_requested.emit())
	header.add_child(close)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.fit_content = true
	_log.selection_enabled = true
	_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log.add_theme_color_override("default_color", INK)
	_log.add_theme_color_override("selection_color", Color(ACCENT, 0.3))
	_log.add_theme_font_size_override("normal_font_size", 14)
	_log.add_theme_constant_override("line_separation", 3)
	_scroll.add_child(_log)

	_input = LineEdit.new()
	_input.placeholder_text = "Ask Perch anything…"
	_input.add_theme_color_override("font_color", INK)
	_input.add_theme_color_override("font_placeholder_color", MUTED)
	_input.add_theme_color_override("caret_color", ACCENT)
	var field := StyleBoxFlat.new()
	field.bg_color = Color("eef4f2")
	field.set_corner_radius_all(10)
	field.content_margin_left = 10
	field.content_margin_right = 10
	field.content_margin_top = 7
	field.content_margin_bottom = 7
	_input.add_theme_stylebox_override("normal", field)
	var focused := field.duplicate()
	focused.border_color = Color(ACCENT, 0.6)
	focused.set_border_width_all(1)
	_input.add_theme_stylebox_override("focus", focused)
	_input.text_submitted.connect(_on_submit)
	col.add_child(_input)


func _process(delta: float) -> void:
	if _thinking:
		_dots += delta * 3.0
		_render()


func _draw() -> void:
	# Tail pointing down at the bird.
	var x := size.x * 0.5
	var y := size.y - 1
	draw_colored_polygon(PackedVector2Array([Vector2(x - 11, y), Vector2(x + 11, y), Vector2(x + 2, y + 14)]), BG)


func set_model(name: String) -> void:
	_model_label.text = ("Perch · " + name) if not name.is_empty() else "Perch · no model"


func focus_input() -> void:
	_input.grab_focus()


func add_user(text: String) -> void:
	_commit_live()
	_transcript += "[color=#%s][i]%s[/i][/color]\n" % [ACCENT.to_html(false), _escape(text)]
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
		_transcript += _escape(_live.strip_edges()) + "\n\n"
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
		text += _escape(_live)
	elif _thinking:
		text += "[color=#%s]%s[/color]" % [MUTED.to_html(false), ".".repeat(1 + int(_dots) % 3)]
	text = text.strip_edges()
	_log.visible = not text.is_empty()
	_log.text = text
	_fit.call_deferred()


func _fit() -> void:
	var h := minf(_log.get_content_height(), MAX_LOG_HEIGHT) if _log.visible else 0.0
	_scroll.custom_minimum_size.y = h
	_scroll.visible = h > 0.0
	size = get_combined_minimum_size()
	_scroll.scroll_vertical = int(_log.get_content_height())
	queue_redraw()


static func _escape(s: String) -> String:
	return s.replace("[", "[lb]")
