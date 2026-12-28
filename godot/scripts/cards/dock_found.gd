class_name DockFound
extends RefCounted
## The New town page of the dock card. UI1 left it as it was: the old rows, in the new card's left column (field_screens._boat_panel).
## UI6 builds the new page here, after docs/mockups/new-cards/new-town-*.png: `card` has the list, the chart, the strip under it and the big button.

var card: DockCard


func _init(c: DockCard) -> void:
	card = c


func fill() -> void:
	var f = card.f
	if bool(Founding.cfg().on) and bool(Towns.book(card.tid).founded):
		f._boat_panel(card.dock, card.list)
	else:
		CardKit.label(card.list, "Founding towns is switched off." if not bool(Founding.cfg().on) else "This town is not yet founded itself.", 20, "500", "quiet")
	card.chart.towns = card.towns()
	card.set_sea(card.chart.towns)
	card.chart.show_these()


func look() -> void:
	pass
