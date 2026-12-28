class_name DockBoats
extends RefCounted
## The Boats page of the dock card. (UI1: today's lines and buttons, in the new card. UI5 makes it after docs/mockups/new-cards/dock-boats.png.)

var card: DockCard
var _said := ""


func _init(c: DockCard) -> void:
	card = c


func fill() -> void:
	card.f._boats_page(card.dock, card.tid, card.list)
	_said = card.f.town_boat_lines(card.tid)
	card.chart.towns = card.towns()
	card.set_sea(card.chart.towns)
	card.chart.show_these()


func look() -> void:
	if card.f.town_boat_lines(card.tid) != _said:
		DockCard.clear(card.list)
		fill()
