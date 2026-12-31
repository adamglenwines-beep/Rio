# VEG1 notes
- Rules: godot/scripts/gardens.gd + data/gardens.json. trades.gd extra pass `garden`; field_live.gd landings; own_food.gd full larder; card in field_cards.gd (open_garden, garden_lines), click in plot_field.gd.
- Icon: tools/kit/props/icons.py "vegetables", made on GitHub by $S/veg1/icon.sh (Blender); still to do: godot/ui/cards/pics/vegetables.png (as tools/cards/make_art.py does it, from the master).
- Market stall: not in the Build menu any more (play.json services), so only the lemon stall sells them.
- Pesto left out (waits for GOAT1).
- To do: import + parse, unit test tests/gardens_test.gd, QA measuring share in late/town270 with every gap filled, pictures, whole check, readme/VEG1.md.
- 30 Dec 04:55: merged godot-v1 (v1.583). Fixed: with "sell at the door" on, a garden's spare crate rotted at its door: gardens skip the door (trades.gd). Icon made here (blender.org refused GitHub's machine), colours of plants_atlas.png hung on in icons.py leafy().
- Shares with every gap filled: late 5% / 5%, town270 6% / 7% / 4% (summer). Yield left as asked.
- Whole check: words the same as godot-v1's.
