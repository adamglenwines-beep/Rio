class_name StoneRun
extends RefCounted
## The stone and quay run's switches in one place (data/stone_run.json): StoneRun.on("walls"). Rules and drawing both ask
## here. Each is a button in Test tools and has a flag that starts the game with it off.

static var cfg := {}
static var _on := {}


static func ready() -> void:
	if not cfg.is_empty():
		return
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/stone_run.json"))
	for k in cfg.switches:
		_on[k] = (bool(cfg.switches[k].on) or OS.get_cmdline_user_args().has(str(cfg.switches[k].get("start", "-")))) and not OS.get_cmdline_user_args().has(str(cfg.switches[k].off))


static func on(what: String) -> bool:
	if cfg.is_empty():
		ready()
	return bool(_on.get(what, false))


static func set_on(what: String, yes: bool) -> void:
	on(what)
	_on[what] = yes


## The buttons for Test tools. changed: called with the switch's name after each press.
static func buttons(row: Node, changed: Callable) -> void:
	ready()
	for k in cfg.switches:
		if bool(cfg.switches[k].get("no_button", false)):     # DEMO-TEST1: always as set, only its flag is left
			continue
		var b := Button.new()
		var words := str(cfg.switches[k].button)
		b.text = " %s: %s " % [words, "on" if on(k) else "off"]
		b.tooltip_text = str(cfg.switches[k].tip)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func():
			set_on(k, not on(k))
			b.text = " %s: %s " % [words, "on" if on(k) else "off"]
			changed.call(k))
		row.add_child(b)
