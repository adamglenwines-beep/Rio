The game now writes down how smooth it runs. A published study found that the usual picture says little about that, and the slowest 5% of the pictures nearly all.

- **The counter** in Menu, Graphics shows both: `24 a second · slowest 5%: 18`. The second number is the one you feel. It is good when it is at least four fifths of the first.
- **The freeze log** (`freeze_logs` in the game's folder) writes down every stop from a tenth of a second on; it was a quarter. A stop that comes a few seconds after its cause now says what happened last ("0.3 s after: a building placed").
- Every minute it writes the usual picture, the slowest 5% and the number of stops. When another town is loaded, a new game begins or the game closes, a line `SUM` follows for each speed, and one that says what the stops were made of. So every evening of play becomes a measurement.
- What was "the rest" is now two things: work that had waited for the next picture (people looking for their ways, for one), and what is left.
- Loading is told apart, and pictures with another window in front are not counted. The counting costs two or three thousandths of a millisecond a picture (cloud).
- A fixed round of five and a half minutes for Adam's PC, always the same: `docs/reports/smooth.md` says what is in it.
- Nothing in the game itself changes. The stops are mended in the next step, longest first.
- New check: `tests/smooth_test.gd`.
