class_name FitScroll
extends ScrollContainer
## FIT1 (31 Dec 2026): the inside of a panel that is never higher than the room there is: as high as what is in it while that fits; else it stops at the room and the wheel moves it.
## While all of it fits it cuts nothing off either (cards let signs and shadows stick out).

var room := INF


## Put it between a panel and its box (which may stand in the panel already).
static func between(panel: Container, box: Control) -> FitScroll:
	var s := FitScroll.new()
	s.name = "Fit"
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if box.get_parent() != null:
		box.get_parent().remove_child(box)
	panel.add_child(s)
	s.add_child(box)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.fit()
	return s


## Asked in every picture while the panel is open (GameUI._fit_panels, _place_popup): it does something only when the height is another. Not by the box's own signal: words that wrap answer it, without end.
func fit(new_room := room) -> void:
	room = new_room
	var box := get_child(0) as Control if get_child_count() > 0 else null
	if box == null:
		return
	var want := box.get_combined_minimum_size().y
	var most := maxf(room, 60.0)
	var cut := want > most + 0.5
	var how := ScrollContainer.SCROLL_MODE_AUTO if cut else ScrollContainer.SCROLL_MODE_DISABLED      # (switched off while all of it fits: a bar that comes makes lines wrap, and they would send it away again)
	if vertical_scroll_mode != how or clip_contents != cut:
		vertical_scroll_mode = how
		clip_contents = cut
		mouse_filter = Control.MOUSE_FILTER_PASS if cut else Control.MOUSE_FILTER_IGNORE
	var least := most if cut else 0.0
	if absf(custom_minimum_size.y - least) > 0.5:
		custom_minimum_size.y = least
