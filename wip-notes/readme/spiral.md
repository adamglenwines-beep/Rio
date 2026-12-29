Spiral stone stairs, and how steep any stairs are (ST3, and the steepness from ST4).

- **Two more ways to go beside the green stairs: round a stone post, turning left or turning right.** A level landing at the edge, a post of round stones, and worn blocks from the post outwards. Sides open, a low stone wall or an iron rail, all bent to the curve.
- **How far round follows from the height.** People need room for their heads under the upper turn, so low walls get part of a turn (0.7 to 2.5 m: a third to two thirds round) and from about 2.7 m it is a whole turn or more (4.7 m: about one and a half).
- **Little ground.** The usual width takes 7 m², however high; straight stairs of 18 steps take 10. Under the buttons it says so: "Ground: 7 m² (straight: 10)". For a low wall the straight ones take less.
- **People really walk round on the steps**, down and up, never through the post, and with the upper turn over their heads. It is slow: each metre counts double, for the way they choose, the time a trip takes and what you see: about a third more effort than straight stairs of the same height, so where both lead to the same place people take the straight ones. On foot only, and no ramp fits ("Stairs round a post: no ramp fits.").
- **Steepness: steep, usual, gentle**: three more buttons, for all stairs. Steep takes less ground, gentle more. It changes looks and ground only: people walk by metres and height, not by slope, so gentle stairs are a slightly longer walk and never a quicker one.
- Half built, change, Ctrl+Z, saving, New game and other terrace heights work as for the other shapes.
- Paths from the piers no longer run through your stairs to reach their foot: they go round.
- A click on an edge now tries every steepness before it says there is no room.
- Numbers: `data/stairs.json`, `shape`, `round` and `steep`. Rules: `scripts/stair_round.gd`; stones: `scripts/round_stone.gd`.
- With pots, a lamp, a shrine and an arch (v1.541): the arch fits over steep, usual and gentle steps, always with 2.3 m or more for people's heads; around a post none of the four has room, and their pictures say so.
