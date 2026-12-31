# FLAT1: Flat cobbles, a fourth choice in "Fill a gap"

The wish, in the user's words:

"currently when I click fill in, I get 3 options. I want to add a 4th option to that, which is just a completely flat cobblestone area with nothing else in it. But I can place decorations in there. I'd love it if I could place stairs through it as well."

## What was made (31 Dec 2026, branch claude/flat-cobbles)

- `flat` in data/gaps.json: always the last picture, for every gap, inland and by the shore. The price of the cobbled court.
- One floor (gap_ground.gd `_one_level`), as high as most of its lane and door sides, else the ground's middle.
- The steepest it takes: the ground may fall 4.5 m from its highest to its lowest part (`ground.one_level`), and no wall is meant to be higher than 2.5 m (`one_level_wall`). Steeper: the picture is grey and says why.
- From another filling to flat cobbles and back, the ground is laid out anew.
- Stairs: his own stairs may come down from a road or terrace onto the cobbles without the cobbles giving way, and no low wall stands across their head.
- What is in the way of stairs THROUGH it: the stairs tool starts only at the edge of a piazza, a quay, a road or a terrace
  (stairs_tool.gd `_edges`). The cobbles' own edges are not among these, so no flight can start at them and go down from the cobbles.
  They would need to be a fifth kind of edge, also in what is saved of a flight and in how it finds its edge again.
- The picture on the card is made from the paving's own texture, not taken in the game.
- Checked in a test village: 22 of its 28 gaps take the flat cobbles, a lamp post stands on 21 of them, and stairs from a road come down onto them.
