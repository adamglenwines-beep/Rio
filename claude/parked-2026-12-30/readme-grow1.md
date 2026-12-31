## Trees that take years (GROW1)

What you plant on a terrace now has to grow. A year is 16 sunrises.

- **Lemons** bear after 1 year, **olives** after 2. **Vines** give nothing in their first year, a third in the second, two thirds in the third and all after that (about 3, 5 and 8 wine a day from one family).
- The plants start small and grow in steps. A vine's stake stands at its full height from the first day.
- Click the terrace, or the house that lives of it: a green bar fills up year by year, with the fruit at the end of each, and beside the little sun stands how many sunrises are still to go.
- Until then the family carries for the town, like one without a trade. The lines about what is missing say "First harvest in 9 sunrises" and offer to buy it from the trading ship.
- The age belongs to the ground. A wall made longer: the old piece bears on, the new one has to grow. Another height keeps the trees. Another crop starts from nothing, unless you put the old one back before the next sunrise. Pulled down and laid again starts from nothing; Ctrl+Z brings the old trees back.
- Terraces in older saves are full grown.
- Numbers: `godot/data/terraces.json`, under `crops`: `bears` of each crop has one number for each year (0 = nothing, 1 = all). Rules: `scripts/terraces.gd`; the bar: `scripts/growth_bar.gd`; check: `tests/grow_test.gd`.
