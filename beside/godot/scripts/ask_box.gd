class_name AskBox
extends CanvasLayer
## N32 (Part N, Adam's feedback on v1.455): one question in the middle of the screen, before something that cannot be undone: deleting a pier, loading a
## save, a new game. While it is open nothing behind it takes a click or a key; Esc and a click beside it mean the last answer, which always changes
## nothing. Drawing and the answer only: what is asked, and what an answer does, is for whoever asks. Words: data/ui.json `ask`.

var _done := Callable()                  # called with the number of the answer
var _n := 0
var _down := false                       # a press beside the box began while it was open


## `answers`: [{"words", "tip"}], the last one changes nothing. `done` is called with the number of the one chosen.
static func open(parent: Node, title: String, words: String, answers: Array, done: Callable) -> AskBox:
	var old := parent.get_node_or_null("AskBox")
	if old != null:
		parent.remove_child(old)
		old.queue_free()
	var a := AskBox.new()
	a.name = "AskBox"
	a.layer = 60                                               # over every panel of the game
	a._done = done
	a._n = answers.size()
	parent.add_child(a)
	var dark := ColorRect.new()
	dark.color = Color(0, 0, 0, 0.45)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	a.add_child(dark)
	dark.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				a._down = true
			elif a._down:
				a.answer(a._n - 1))
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.add_child(mid)
	var box := PanelContainer.new()
	box.name = "Box"
	var sb := GameUI.panel_style(true)
	sb.bg_color.a = 1.0
	sb.set_content_margin_all(22)
	box.add_theme_stylebox_override("panel", sb)
	mid.add_child(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	box.add_child(col)
	var head := GameUI.style_label(Label.new(), "heading")
	head.name = "Title"
	head.text = title
	head.add_theme_font_size_override("font_size", int(GameUI.cfg.ask.title_size))
	col.add_child(head)
	var body := GameUI.style_label(Label.new(), "text")
	body.name = "Words"
	body.text = words
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = float(GameUI.cfg.ask.width)
	col.add_child(body)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	for i in answers.size():
		var b := GameUI.style_button(Button.new(), false)
		b.name = "Answer%d" % i
		b.text = " %s " % str(answers[i].words)
		b.tooltip_text = str(answers[i].get("tip", ""))
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 38
		b.pressed.connect(func(): a.answer(i))
		row.add_child(b)
	return a


## An answer: the box goes first, then what was asked for happens.
func answer(i: int) -> void:
	if is_queued_for_deletion():
		return
	var done := _done
	get_parent().remove_child(self)
	queue_free()
	if done.is_valid():
		done.call(i)


## No key goes past an open question.
func _input(e: InputEvent) -> void:
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
			answer(_n - 1)
