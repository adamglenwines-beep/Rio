export const meta = {
  name: 'new-gozzo-models',
  description: 'H1, first half: the new gozzo, its man and child as proper game files, drawn wherever the rowing gozzo is drawn, with a rowing stroke. A builder, a fresh look at the pictures, then mends',
  phases: [
    { title: 'Models', detail: 'game files, boat in place, stroke' },
    { title: 'Fresh look', detail: 'somebody who only sees pictures' },
    { title: 'Mend', detail: 'what the fresh look found' },
  ],
}

const S = '/tmp/claude-0/s/327723596098/scratchpad'
const WT = '/home/user/wt/gozzo'

const BUILD = {
  type: 'object',
  properties: {
    done: { type: 'boolean' },
    commit: { type: 'string' },
    what: { type: 'string', description: 'what stands now, plainly, with the numbers (triangles near and far, file sizes, moments of the stroke, draw calls a boat)' },
    api: { type: 'string', description: 'for the next helper, who puts the trips and the crew ashore together: the functions and nodes to use (how to put the crew aboard, how to set the moment of the stroke, how to rest the oars), files and lines' },
    pictures: { type: 'array', items: { type: 'object', properties: { file: { type: 'string' }, shows: { type: 'string' } }, required: ['file', 'shows'] }, description: 'absolute paths of pictures of the NEW boat only' },
    old_pictures: { type: 'array', items: { type: 'object', properties: { file: { type: 'string' }, shows: { type: 'string' } }, required: ['file', 'shows'] } },
    cost: { type: 'string', description: 'triangles, draw calls, memory, frame time old and new, or why not timed yet' },
    tests: { type: 'string' },
    falls_short: { type: 'array', items: { type: 'string' } },
    picks: { type: 'array', items: { type: 'string' }, description: 'decisions you took where the plan is silent' },
  },
  required: ['done', 'commit', 'what', 'api', 'pictures', 'old_pictures', 'cost', 'tests', 'falls_short', 'picks'],
}

const JUDGE = {
  type: 'object',
  properties: {
    first_words: { type: 'string', description: 'in one sentence: what the first picture shows' },
    like_mockup: { type: 'integer', description: '0 to 10: how close the game pictures come to the mock-up the owner has seen' },
    rowing_natural: { type: 'string', description: 'does the man look as if he rows? hands on the oars, blades in the water when he pulls, body and arms' },
    faults: { type: 'array', items: { type: 'object', properties: { what: { type: 'string' }, where: { type: 'string' }, how_much: { type: 'string', enum: ['big', 'middle', 'small'] } }, required: ['what', 'where', 'how_much'] } },
    good: { type: 'array', items: { type: 'string' } },
  },
  required: ['first_words', 'like_mockup', 'rowing_natural', 'faults', 'good'],
}

phase('Models')
const built = await agent(`You are putting a new fishing boat, with a man and a child aboard, into a Godot 4.7.2 city builder. This is the FIRST HALF of chunk H1: the game files and the drawing. The second half (the trips' timing, who is ashore when) follows later, by another helper, after another chunk about the boats' ways (E3) is in; so do NOT change when or where boats sail, nor anything in boat_routes.gd, sea_lanes.gd or the carriers.

FIRST read ${S}/ENV.md (how to work on this machine: rules you must keep). Your checkout is ${WT} (branch wt-gozzo, at the newest version v1.354); your scratch folder is ${S}/gozzo; your save folder is ${S}/xdg-gozzo (export XDG_DATA_HOME; it holds a late town as slot "late"). Read chunk H1 in ${WT}/claude/plots-checks-and-cliffs-plan.md word for word, and the plan's rules. Then the mock-up: branch gozzo-new, folder tools/kit/props/gozzo_new/ (git show origin/gozzo-new:tools/kit/props/gozzo_new/README.md; take the folder over into your branch with: git checkout origin/gozzo-new -- tools/kit/props/gozzo_new). Read its README.md first, look at every picture in pictures/ (Read tool; cut the big ones smaller first) and at some frames of gozzo-rowing-clip.mp4 (ffmpeg, a contact sheet), then new_gozzo.gd.txt, game_test.patch, export.py and export_row.py. The mock-up code reads files from a folder that is not here: use it to see how the parts fit, then build it properly, as the walkers are.

How the walkers are made: tools/kit/people/new/README.md and pack.py, godot/tools/bake_people.gd, godot/kit/people/people.res, godot/shaders/people.gdshader, godot/scripts/movers_view.gd (_ready, _put, _moment, _drawn). Boats: godot/scripts/prop_kit.gd, godot/data/kit_props.json, godot/kit/props/boat/gozzo.glb, plot_field.gd (_draw_boats, _draw_boats_moored, _sail_boats, _pose_ramp_boat, _beach_boat, _rig_lampara), mooring.gd, sea.gd (hull_shape), main.gd (_hull_half, float_boat, move_boat, dry_boat). There is no Blender here; numpy, scipy, cv2 and PIL are (pip may work through the proxy, see /root/.ccr/README.md). Read claude/engine-facts.md: Godot makes its own lighter versions of an imported .glb and swaps them by distance.

Build:
1. **The game files**, under godot/kit/: the new boat (one painted sheet, hull and trim colours multiplied in by the mask, as in the mock-up), the two oars, the man rowing in about 16 moments that are blended into each other (as the walkers' moments are; the oars follow the same moments), the child, and light versions of boat, man and child for far off (by Godot's own reductions where that works, else as the walkers have them). Pictures as .webp with mipmaps, sizes no larger than they need to be on a GTX 1050 Ti. A bake script in godot/tools/ or tools/kit/props/gozzo_new/ that makes them again from the data in that folder, with the commands in its README.
2. **The boat in place** of the rowing gozzo wherever that is drawn: out fishing, moored, at a pier, dock or quay, on the beach, on a boat ramp, at the night anchovy fishing with its lamp. Same size and waterline; each boat keeps its colours; the cargo, nets, lamp, mooring line and floats that hang on the old model still sit right. The sailing model of routes, founding trips and outposts stays as it is. The sea stays out of the hull (hull_shape goes by material names), the oars do not count in _hull_half.
3. **At rest** the boat is empty with its oars laid inside. **On a trip** (whenever the boat is not at its mooring or on the beach) the man and the child are aboard; he rows while the boat moves, in time with the boat's own speed (metres a stroke in data; the blades are in the water while he pulls); while it lies fishing the oars rest and he sits still. Not all boats in step (a start moment seeded from the boat's place). At faster game speeds the stroke is held to a pace that still looks natural (data); on pause he stops. The boat's way over the water may carry a hint of the stroke only if it costs nothing and never moves the boat off its course.
4. **One switch, on by default**: Test tools "New gozzo", start flag --oldgozzo (the old boat, no crew, exactly as before). Look how the other switches of that menu are made and grouped (data/ui.json) and at tests/layer groups or ui tests that count them.
5. Every number in data (a block in the right file under godot/data/) with an "about" text in plain words. Rules apart from drawing.
6. A rule test (godot/tests/, small: files are there, the stroke ends where it began, oars and hands stay together at every moment within a few centimetres, a boat at rest is empty, one crew per boat out) and a QA script under godot/tests/qa/ for pictures: --view style views of boats rowing (several moments of the stroke), fishing, moored, on the beach and with the lamp at night, old and new.

Quality: the owner has seen the mock-up and asked for exactly that stroke: hands closed round the handles, wrists straight, back swings first and arms bend last. Do not lose that when you go from 56 moments to about 16: compare the blended moments with the full ones in numbers (greatest error of a hand or an oar blade in centimetres) and in pictures.

Cost: count triangles and draw calls of a late town with all its boats out, old and new. Use shared meshes and materials, no per-frame allocation, no script work for boats that are at rest. If a frame gets more than about 5% longer, make it cheaper first (light versions earlier, fewer moving parts far off). Heavy runs (late save in the PC renderer) go through ${S}/pc.sh with its lock, and there is a queue: do most of your work in a small scene or a new town, which goes through ${S}/pl.sh, and gather many views in one run.

Pictures to finish with, PC renderer, 1600x900, midday unless said, the same views old and new: close from the side and from astern while rowing (two moments), close from above; from 40 m; from the owner's usual height (about 140 m); fishing; moored at a pier with its oars inside; on the beach; a night boat with its lamp. Look at every one yourself beside the mock-up pictures before you finish.

Commit often on wt-gozzo (never push). Keep ${S}/gozzo/NOTES.md up to date: what is done, half done, next, commands. Your final text is data for the lead, not a message to a person.`, { label: 'gozzo: models and drawing', phase: 'Models', schema: BUILD, effort: 'high' })

if (!built) return { built: null }
log('Gozzo: ' + built.what.slice(0, 180))

phase('Fresh look')
const j = await agent(`Look at pictures of small fishing boats from a computer game, beside mock-up pictures that the owner of the game has seen and liked, and say honestly how they compare. You do not know how they were made and need not; do not read code or notes, only look (Read tool; big pictures may be cut or made smaller with python3 and PIL into ${S}/gozzo/look/).

The mock-up: /home/user/wt/gozzo/tools/kit/props/gozzo_new/pictures/ (gozzo-mockup-before-and-after.jpg: the right-hand column is the new boat; gozzo-mockup-crew.jpg; gozzo-mockup-game-height.jpg; gozzo-mockup-grip.jpg: the right half is the grip he asked for; gozzo-rowing-clip.mp4: make a contact sheet with ffmpeg).
The game now: ${built.pictures.map(p => `\n- ${p.file} (${p.shows})`).join('')}
The game before: ${built.old_pictures.map(p => `\n- ${p.file} (${p.shows})`).join('')}

Judge: is it the same boat, man and child as in the mock-up? Do his hands hold the oars, are the blades in the water when he pulls and out when he swings back, does he sit on the seat, does anything pass through anything (oars through the hull, hands off the handle, legs through a seat, water inside the boat, the child floating)? Do the boats at rest look right: empty, oars inside, right depth in the water, tied up as before? Does anything look wrong at 40 m and from high up: too dark, flickering, a boat without its colour, crew too big or too small? Is something worse than before? Biggest faults first, each with where it is seen. Be strict but fair.`, { label: 'gozzo: fresh look', phase: 'Fresh look', schema: JUDGE, effort: 'high' })
if (j) log('Fresh look: "' + j.first_words + '" ' + j.like_mockup + '/10')

let mended = null
if (j && j.faults.some(f => f.how_much !== 'small')) {
  phase('Mend')
  mended = await agent(`Mend what a fresh look found on the new fishing boat of a Godot 4.7.2 city builder. Read ${S}/ENV.md (rules for this machine), chunk H1 in ${WT}/claude/plots-checks-and-cliffs-plan.md, and ${S}/gozzo/NOTES.md (what the builder did, his commands). Checkout ${WT} (branch wt-gozzo), scratch ${S}/gozzo, save folder ${S}/xdg-gozzo.
The builder said: ${built.what}
What he knew to fall short: ${JSON.stringify(built.falls_short)}
Somebody who only saw the pictures said: like the mock-up ${j.like_mockup} of 10; rowing: ${j.rowing_natural}; good: ${JSON.stringify(j.good)}; faults: ${JSON.stringify(j.faults)}
Look at the pictures yourself first (a fault may be the picture's, not the boat's). Mend the big and middle ones, keep what is good, take the same views again, run the boat's rule test and the tests that touch boats (docks, berths, quay_berth, mooring, fleet, boatyard, anchovy, ui). Do not change when or where boats sail. Commit on wt-gozzo, never push; bring NOTES.md up to date. Your final text is data for the lead.`, { label: 'gozzo: mend', phase: 'Mend', schema: BUILD, effort: 'high' })
}
return { built, judged: j, mended }
