class_name GrowthBar
extends HBoxContainer
## GROW1 (30 Dec 2026): how far his trees or vines have grown, as a picture: a bar with a piece for each year, filled up to today, the fruit at the end of each year as big as what is picked then, and beside it a
## sun with the sunrises that are still to go until the next of them. Drawing only; the numbers come from Terraces.growth. Used on the terrace's card and on the house card of who waits for it.

const HIGH := 40.0
const BAR := 9.0

var G := {}
var _crop := ""
var _icon: Texture2D = null


## `g` = Terraces.growth() of it. `wide` = of the whole picture.
static func make(parent: Node, crop: String, g: Dictionary, wide := 280.0) -> GrowthBar:
	var b := GrowthBar.new()
	b.name = "Growth"
	b.G = g
	b._crop = crop
	b._icon = load(str(Terraces.crop_of(crop).icon))
	b.add_theme_constant_override("separation", 6)
	b.tooltip_text = GameUI.wrap_tip(TerraceTool.grow_words(crop, g))
	parent.add_child(b)
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(wide - 78.0, HIGH)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(b._bar.bind(bar))
	b.add_child(bar)
	var sun := Control.new()
	sun.custom_minimum_size = Vector2(26, HIGH)
	sun.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sun.draw.connect(b._sun.bind(sun))
	b.add_child(sun)
	var n := CardKit.label(b, str(int(g.left)), 24, "800", "gold")
	n.name = "Sunrises"
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _bar(c: Control) -> void:
	var B: Array = Terraces.bears_of(_crop)
	var years := B.size() - 1
	var room := 15.0                                           # (half a fruit sticks out at the end)
	var all := c.size.x - room
	var y := HIGH * 0.5 - BAR * 0.5
	var done := float(G.age) / maxf(1.0, float(Terraces.grows_for(_crop)))
	var one := all / years
	for i in years:
		var r := Rect2(i * one + (1.5 if i > 0 else 0.0), y, one - (1.5 if i > 0 else 0.0), BAR)
		c.draw_rect(r, Color(1, 1, 1, 0.14))
		var part := clampf(done * years - i, 0.0, 1.0)
		if part > 0.0:
			c.draw_rect(Rect2(r.position, Vector2(r.size.x * part, BAR)), CardKit.col("good"))
	for i in range(1, years + 1):
		if float(B[i]) <= 0.0:
			continue
		var s := lerpf(13.0, 30.0, float(B[i]))                 # (as big as what is picked)
		var got := float(G.age) >= i * Terraces.year()
		c.draw_circle(Vector2(i * one, HIGH * 0.5), s * 0.58, CardKit.col("box"))
		c.draw_texture_rect(_icon, Rect2(Vector2(i * one, HIGH * 0.5) - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, 1.0 if got else 0.8))


func _sun(c: Control) -> void:
	var m := c.size * 0.5
	var gold := CardKit.col("gold")
	for i in 8:
		var a := Vector2.from_angle(TAU * i / 8.0)
		c.draw_line(m + a * 8.5, m + a * 12.5, gold, 2.0, true)
	c.draw_circle(m, 6.0, gold)
