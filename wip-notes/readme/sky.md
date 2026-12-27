The night sky (Adam's target picture of 27 December 2026; plan, N41). Pictures: `docs/progress/adam-feedback-2026-12-28/n41-night-sky.jpg` (old and new).
- **Stars:** small round ones of many sizes, from bluish to warm, that twinkle a little (`shaders/sky.gdshader`). They were few, large squares.
- **The Milky Way:** a band with dark lanes, bright over the sea to the south-east. It is a picture of our own, worked out by `tools/sky/make_milky_way.py`; no photo is in it. More faint stars where it is bright, fewer in its dark lanes.
- **They turn** slowly from evening to morning, about the same line as the sun: 12 degrees a night, for a night lasts only 25 seconds at 1x. In a pause they stand still.
- **They come out** from about 18:25 to 20:00 and go the same way before dawn. Near the horizon they are fainter; the clouds pass in front of them and are thinner at night than by day.
- **The night sky itself** is a lighter blue than the near-black before, so the far hills stand out against it. The town, the sea and the lamps are lit as before, and the windows stay the brightest thing.
- **Numbers:** `data/night_sky.json` (blue, stars, band, turning, clouds). Rules: `scripts/night_sky.gd`, checked by `tests/night_sky_test.gd`; pictures and times: `tests/qa/night_sky.gd`.
- **Speed:** a frame takes as long as before, within 1 % (cloud machine without a graphics card, two turns each, a view full of sky too). Not timed on a real card.
