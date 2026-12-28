extends RefCounted
## O13: every button of the layer once, by its own functions: what shows, and no error.
func run(m) -> void:
	var V = m.field.fertility_view
	V.toggle()
	for k in Fertility.kinds():
		if V.shown != k:
			V.choose(k)
		await m.get_tree().process_frame
		print("FertUI %s: column %s high %d, half shown %s, words %s" % [V.shown, V._column.visible, V._column.size.y, V._legend[1].visible, V._legend.map(func(l) -> String: return l.tooltip_text)])
	V.put_away()
	V.toggle()
	print("FertUI again on salt: ", V.shown, " working ", V.is_processing())
	V.choose("salt")
	print("FertUI lit icon: on ", V.layer)
	m.get_tree().quit()
