class_name TradeCard
extends Control
## TRADE1 (29 Dec 2026): the trading post's card, in the store house card's style (store_card.gd): pictures and numbers, hardly a word. At the top the ship: when it calls, how full its hold will be with what is asked for,
## and what that costs of the town's purse. Below, a line for each good: its picture with how many the town has, the button that sells it with the ship's price, and the - and + that ask for it with its price. A good is
## sold or asked for, never both (TradePost). It lives in the field's pop-up (picker), is made when it opens and gone when it closes.

var f
var s: Dictionary
var D := {}
var _next := 0.0
var _said := ""
var _list: VBoxContainer
var _strip: Control
var _coming: HBoxContainer


static func open(field, parent: Control, sv: Dictionary) -> TradeCard:
	CardKit.ready()
	TradePost.ready()
	var c := TradeCard.new()
	c.name = "TradeCard"
	c.f = field
	c.s = sv
	c.set_meta(&"hover_host", true)
	parent.add_child(c)
	c._build()
	return c


## What the card says: {"days": until the ship calls (0 = today), "hold", "purse", "cost", "n": units it will bring, "goods": [{"good", "name", "have", "sell" (price or -1), "on" (sold), "buy" (price or -1), "ask", "brings"}]}.
static func facts(field, tid: int) -> Dictionary:
	TradePost.ready()
	var book := Towns.book(tid)
	var post := TradePost.of(book)
	var T: Dictionary = LiveFish.towns.get(tid, {})
	var there: Dictionary = LiveFish.there(T) if not T.is_empty() else {}
	var B: Dictionary = field.ship_brings(tid)
	var out := {"days": maxi(0, int(TradePost.cfg.ship.every_days) - 1 - int(post.days)), "boat": "", "hold": int(TradePost.cfg.ship.hold), "purse": int(book.purse), "cost": 0, "n": 0, "goods": []}
	out.boat = str(TradePost.ship_of(post).boat)              # SHIP1
	if T.get("plan", {}).has("ship"):
		out.days = maxi(0, int(T.plan.ship.day) - int(T.day))
	for g in order():
		var G: Dictionary = TradePost.cfg.goods[g]
		var n := int(B.get(g, 0))
		out.n += n
		out.cost += n * int(G.get("buy", 0))
		out.goods.append({"good": g, "name": StoreFacts.good_name(g), "have": int(book.stock.get(g, 0)) if TradePost.stored(g) else int(there.get(GoodsLive.key_of(g), 0)), "sell": float(G.get("sell", -1)),
			"on": (post.export as Dictionary).has(g), "buy": int(G.get("buy", -1)), "ask": int((post.import as Dictionary).get(g, 0)), "brings": n, "comes": TradePost.brings(post, g), "with": TradePost.cfg.ships.kinds[TradePost.ship_with(g)]})
	return out


## What the families want first, then what the makers work with, then what can only be sold.
static func order() -> Array:
	var G: Dictionary = TradePost.cfg.goods
	var buy: Array = TradePost.cfg.import_order
	return buy.filter(func(g): return not TradePost.stored(g)) + buy.filter(func(g): return TradePost.stored(g)) + G.keys().filter(func(g): return not buy.has(g))


func C() -> Dictionary:
	return CardKit.cfg.trade


func _build() -> void:
	var wide := float(C().width)
	var tid := int(s.get("town", 0))
	D = facts(f, tid)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", CardKit.box_style("glass", "", 0, 0))
	p.custom_minimum_size.x = wide
	add_child(p)
	var v := CardKit.column(p, 0)
	CardKit.head_two(v, StoreFacts.kind_name("trade_post"), str(Towns.book(tid).name), "", f.close_picker, wide)
	_strip = Control.new()
	_strip.custom_minimum_size = Vector2(wide, float(C().picture))
	_strip.clip_contents = true
	v.add_child(_strip)
	_strip.draw.connect(_draw_strip)
	var bin := CardKit.square(_strip, "DeleteThis", "bin", func() -> void: f.ask_remove(s.at, s, f.close_picker), true, 34, "quiet")
	bin.position = Vector2(wide - 46.0, 8.0)
	CardKit.tip(bin, CardKit.say("store.delete"))
	var m := MarginContainer.new()
	for k in ["left", "right"]:
		m.add_theme_constant_override("margin_" + k, 14)
	m.add_theme_constant_override("margin_top", 8)
	m.add_theme_constant_override("margin_bottom", 14)
	v.add_child(m)
	var b := CardKit.column(m, 6)
	_coming = CardKit.row(b, 9)
	_coming.name = "Coming"
	_coming.custom_minimum_size.y = 46
	var h := CardKit.row(b, 0)
	h.name = "Heads"
	for x in [["", 58], [CardKit.say("trade.sell"), 104], [CardKit.say("trade.buy"), 200]]:
		var l := CardKit.label(h, x[0], 17, "700", "gold")
		l.custom_minimum_size.x = x[1]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size.y = float(C().rows) * 56.0
	b.add_child(sc)
	_list = CardKit.column(sc, 4)
	_list.name = "Goods"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_show()


## SHIP1: the picture of a kind of boat.
static func boat_pic(boat: String) -> Texture2D:
	return CardKit.pic(boat)


func _draw_strip() -> void:
	var z := _strip.size
	_strip.draw_rect(Rect2(Vector2.ZERO, z), CardKit.col("veil"))
	_strip.draw_texture_rect(boat_pic(str(D.boat)), Rect2(10.0, 0.0, z.y - 4.0, z.y - 4.0), false)
	var x := z.y + 14.0
	var when := CardKit.say("trade.today") if int(D.days) <= 0 else CardKit.say("trade.day") if int(D.days) == 1 else CardKit.say("trade.days") % int(D.days)
	_strip.draw_string(CardKit.font("700"), Vector2(x, 28), when, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, CardKit.col("ink"))
	var r := Rect2(x, 46.0, z.x - x - 14.0, 24.0)
	_strip.draw_rect(r, CardKit.col("glass"))
	_strip.draw_rect(Rect2(r.position, Vector2(r.size.x * minf(1.0, float(D.n) / float(D.hold)), r.size.y)), CardKit.col("store_bar"))
	_strip.draw_rect(r, CardKit.col("gold"), false, 2.0)
	var t := "%d / %d" % [int(D.n), int(D.hold)]
	_strip.draw_string_outline(CardKit.font("800"), r.position + Vector2(0, 18), t, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, 6, Color(0, 0, 0, 0.7))
	_strip.draw_string(CardKit.font("800"), r.position + Vector2(0, 18), t, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, CardKit.col("ink"))
	_strip.draw_texture_rect(CardKit.pic("coin"), Rect2(x - 2.0, 72.0, 24, 24), false)
	_strip.draw_string(CardKit.font("800"), Vector2(x + 28.0, 90.0), "%d / %d" % [int(D.cost), int(D.purse)], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, CardKit.col("bad" if short_of_coin() else "ink"))


## Does the purse reach for less than was asked for and is needed?
func short_of_coin() -> bool:
	var post := TradePost.of(Towns.book(int(s.get("town", 0))))
	var all := TradePost.basket(post, 1 << 30, BoatsLive.not_needed(int(s.get("town", 0)), f.trade_by.get(int(s.get("town", 0)), {})))
	return all.keys().any(func(g): return int(all[g]) > int(f.ship_brings(int(s.get("town", 0))).get(g, 0)))


func _line(o: Dictionary) -> void:
	var g := str(o.good)
	var tid := int(s.get("town", 0))
	var post := TradePost.of(Towns.book(tid))
	var r := CardKit.row(_list, 0)
	r.custom_minimum_size.y = 52
	var a := CardKit.round_pic(r, "Good_" + g, g, "met" if o.on or int(o.ask) > 0 else "plain", Callable(), str(int(o.have)), 46)
	CardKit.tip(a, "%s: %s" % [o.name, CardKit.say("trade.have") % int(o.have)])
	_gap(r, 12)
	if float(o.sell) >= 0.0:
		var b := CardKit.bare(r, "Export_" + g, func() -> void:
			TradePost.toggle_export(post, g)
			changed(), CardKit.box_style("go" if o.on else "well", "go_edge" if o.on else "edge"), CardKit.box_style("go_over" if o.on else "over", "gold"))
		b.custom_minimum_size = Vector2(92, 40)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_price(b, TradePost.price_words(float(o.sell)), Vector2(10, 8), bool(o.on))
		CardKit.tip(b, CardKit.say("trade.selling" if o.on else "trade.sell_it") % o.name)
	else:
		_gap(r, 92)
	_gap(r, 16)
	if int(o.buy) >= 0 and not bool(o.comes):                 # SHIP1: grey: the ship that would bring it, and the families it wants
		var w := CardKit.row(r, 8)
		w.name = "Later_" + g
		var ship := CardKit.picture(w, boat_pic(str(o.with.boat)), 44, 0.5)
		ship.name = "Ship"
		CardKit.picture(w, "families", 28, 0.6)
		CardKit.label(w, str(int(o.with.families)), 19, "700", "quiet").size_flags_vertical = Control.SIZE_SHRINK_CENTER
		w.mouse_filter = Control.MOUSE_FILTER_STOP
		CardKit.tip(w, CardKit.say("trade.later") % [o.name, str(Routes.cfg.boats[str(o.with.boat)].name), int(o.with.families)])
	elif int(o.buy) >= 0:
		var step := int(TradePost.cfg.import_step)
		var less := CardKit.square(r, "ImportLess_" + g, "minus", func() -> void:
			TradePost.change_import(post, g, -1)
			changed(), int(o.ask) > 0, 38)
		CardKit.tip(less, "-%d" % step)
		var n := CardKit.label(r, str(int(o.ask)), 21, "800", "ink" if int(o.ask) > 0 else "off")
		n.name = "Ask_" + g
		n.custom_minimum_size.x = 44
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var more := CardKit.square(r, "ImportMore_" + g, "plus", func() -> void:
			TradePost.change_import(post, g, 1)
			changed(), int(o.ask) < int(TradePost.cfg.import_most), 38)
		CardKit.tip(more, "+%d" % step)
		_gap(r, 12)
		var c := Control.new()
		c.custom_minimum_size = Vector2(66, 40)
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(c)
		_price(c, str(int(o.buy)), Vector2(0, 8), true)


func _gap(r: Control, px: float) -> void:
	var c := Control.new()
	c.custom_minimum_size.x = px
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(c)


func _price(on: Control, t: String, at: Vector2, lit: bool) -> void:
	var p := CardKit.picture(on, "coin", 24, 1.0 if lit else 0.6)
	p.position = at
	var l := CardKit.label(on, t, 19, "700", "ink" if lit else "quiet")
	l.position = at + Vector2(29, 1)


func changed() -> void:
	f.live_replan(int(s.get("town", 0)))
	_look()


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0.0 or not is_visible_in_tree() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	_next = float(C().look_s)
	if not f.services.any(func(o): return is_same(o, s)):
		f.close_picker()
		return
	_look()


func _look() -> void:
	D = facts(f, int(s.get("town", 0)))
	_show()


func _show() -> void:
	_strip.queue_redraw()
	if str(D.goods) != _said:
		_said = str(D.goods)
		DockCard.clear(_list)
		DockCard.clear(_coming)
		for o in D.goods:
			_line(o)
		for o in D.goods:                                      # what the next call will bring
			if int(o.brings) > 0:
				CardKit.tip(CardKit.round_pic(_coming, "Brings_" + str(o.good), str(o.good), "met", Callable(), str(int(o.brings)), 44), CardKit.say("trade.brings") % [int(o.brings), o.name])
	custom_minimum_size = (get_child(0) as Control).get_combined_minimum_size()
