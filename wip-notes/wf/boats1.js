export const meta = {
  name: 'big-boats-t1',
  description: 'T1: a new tartana and a new leudo, lighter and better looking. A shipwright (models and paint), a rigger (sail, ropes and the game side) and a crew maker work side by side; a fresh judge looks at pictures, up to three rounds; then a doubting check with speed and pictures',
  phases: [
    { title: 'Build', detail: 'hulls and paint; sail, ropes and the game; the men who sail' },
    { title: 'Look', detail: 'a fresh judge with pictures from the game, up to three rounds' },
    { title: 'Check', detail: 'every rule the same, speed, pictures for the repo' },
  ],
}

const S = '/tmp/claude-0/s/327723596098/scratchpad'
const WT = '/home/user/wt/boats'
const PLAN = '/home/user/Rio/claude/plots-checks-and-cliffs-plan.md'

const COMMON = `You are one of three makers of chunk T1 of a Godot 4.7.2 city builder on a Ligurian island ("Borgo"): a new tartana (fishing boat) and a new leudo (coastal trader), lighter and better looking than today's.

READ FIRST, in this order: ${S}/ENV.md (how to work on this machine: rules you must keep), then **Part T in ${PLAN} word for word** (T1 is yours now; T2 and T3 tell you what the models must be ready for), then /home/user/Rio/tools/kit/props/gozzo_new/README.md (how the approved gozzo was made and brought into the game). The owner, Adam, said of that gozzo: "Looks great, gozzo approved". These two must look like boats of the same family: same painted planks with worn paint, same wood grain, stained waterline, real rope and iron. Look at its pictures: /home/user/Rio/docs/progress/plots-checks-cliffs/h1-new-gozzo.jpg and tools/kit/props/gozzo_new/pictures/.

THE CHECKOUT is ${WT} (branch wt-boats), SHARED by the three of you, so keep to your own files:
- **Shipwright**: tools/kit/props/big_boats/ (shapes, paint, bake, pack, README.md), godot/kit/props/bigboats/{tartana,leudo}*, godot/tools/bake_big_boats.gd.
- **Rigger**: everything under godot/scripts, godot/shaders, godot/data, godot/tests, godot/ui, and tools/kit/props/big_boats/rig/, godot/kit/props/bigboats/{sail,rig}*.
- **Crew maker**: tools/kit/props/big_boats/crew/, godot/kit/props/bigboats/crew*, godot/tools/bake_big_crew.gd.
Commit only your own paths (\`git add <your paths>; git commit -m ... -- <your paths>\`; if git says index.lock exists, wait a few seconds and try again), often, at least every half hour. Never push. An import (\`flock ${S}/boats/import.lock timeout 900 godot --headless --path godot --import\`) is needed after a new picture or class; one at a time.
THE WORKSHOP is ${S}/boats: \`run.sh script.py\` is a Python with Blender 5.3.1 as a module, OpenCV and scipy (low priority); w/ holds the game's people tools (tools/kit/people/new with gozzo_new/people over it), g/ the gozzo's tools (their paths say /home/claude/...: change them in your own copies). Keep your notes in ${S}/boats/NOTES-<your role>.md (done, half done, next, commands): if you are cut off, somebody else goes on from them.
There are only 4 slow cores for everybody: one heavy job at a time each, no Blender render bigger than you need, and never wait idle.

THE FRAME both boats use (the game's): metres, y up, the water at y = 0, **bow at +Z**, port at +X, starboard at -X.
THE AGREEMENT between you is one file, ${WT}/godot/data/big_boats.json, block "rig" for each boat, in that frame: length, beam, mast foot and mast head (the leudo's leans forward), where the yard hangs, yard length and thickness, where its fore end is made fast, where the sheet comes down on either side, the shrouds' ends, bowsprit, the tiller's pivot, length and height, the rudder's axis, the helmsman's seat, the rope man's place and the point his rope comes down at, the hatch (centre, size, height), the deck's height at the places of the load, the rail's height. **The shipwright writes it within the first 25 minutes** (numbers first, from the sizes in the plan and the old boats measured; the shape follows them), commits it and tells the others by that commit; the others wait for it with something else to do, and nobody but the shipwright changes that block (ask by a line in ${S}/boats/ASK.md, looked at now and then by all three).
You may read on the web what such boats looked like (leudo "Nuovo Aiuto di Dio", Ligurian and Provencal tartane, how a lateen sail is hung). Photos are for your eyes only: nothing of them goes into the repo.
Adam is not a developer and is away: never ask, decide, and list what you decided as "picks". Your final text is data for the lead.`

const PART = {
  type: 'object',
  properties: {
    done: { type: 'boolean' },
    commit: { type: 'string', description: 'last commit on wt-boats with your work' },
    what: { type: 'string', description: 'what stands now, plainly, with numbers (triangles, parts, sheet sizes, megabytes)' },
    how_to_use: { type: 'string', description: 'for whoever goes on: files, formats, names, functions, commands' },
    checked: { type: 'string', description: 'what you looked at or ran, and what it said' },
    falls_short: { type: 'array', items: { type: 'string' } },
    picks: { type: 'array', items: { type: 'string' } },
  },
  required: ['done', 'commit', 'what', 'how_to_use', 'checked', 'falls_short', 'picks'],
}

phase('Build')
const [ship, rig, crew] = await parallel([
  () => agent(`${COMMON}

YOU ARE THE SHIPWRIGHT. Make both hulls with everything fixed to them, and their painted sheets.
1. The rig block first (25 minutes), then rough but complete shapes in the game's format within the first hour and a half, so that the rigger can put them in the game; then the beauty.
2. Shape: write it as gozzo.py does (light meshes from code, hard numbers, uv in metres, one sheet, mirrored sides share the paint), not as the old boats_sail.py does (31,000 triangles, flat colours, no pictures). **Sizes are fixed**: the leudo as its model today, 19.2 m over all with bowsprit (15.1 m hull, 5.3 m beam); the tartana 13.1 m over all with bowsprit, at TRUE size: people, rail, hatch, windlass and tiller must be right for a man of 1.7 m on it (today the whole model is shrunk to 0.72, gear and all). Length, beam and draught as they are drawn today to within a few centimetres; berths and depths must not change.
3. **They must be told apart at a glance from the height Adam plays at (about 150 m up and away, looking down at a slant).** Tartana: slim, low, a fast fishing boat, upright mast, open working deck with nets and empty crates' place; leudo: broad and full, strongly rounded deck, high bow and stern posts, the mast leaning forward, a big hatch. The shape seen from above must differ, and the paint too (the hull's colours are chosen by the game for each boat, see below; decks, hatch covers, rails and gear are yours).
4. What is on them: planked cambered deck with scuppers and worn paths, rail and bulwark with stanchions, wales, stem and sternpost, windlass, bitts, hatch with cover and wedges, a small companionway or cuddy, pump, anchor, coils of rope, a water barrel lashed down, fenders of rope, rowlocks if you find they had them; on the tartana the nets heaped aft and the two poles for T3's net lashed along the rail. **No goods**: no barrels of cargo, no sacks, no fish. Clear flat places for the load (their heights in the rig block).
5. The rudder and the tiller are in the boat's own mesh but must turn (T2): give their corners a tag (as the gozzo's mesh carries its "trim" tag in UV2) so that the shader can turn them about the rudder's axis. Also tag what takes the hull's colour, what takes the trim's colour (one sheet; a mask channel says how much paint), and hand over the planking under water to well above it as "skin" for the hole in the sea (see tools/bake_gozzo.gd and Sea.hull_shape).
6. Mast fixed to the hull: in your mesh. Yard, sail and every rope: the rigger's.
7. **Under about 6,500 triangles for each boat's hull with its gear** (the whole boat with rig and sail must stay under 10,000), one surface, one sheet for each boat (2048 is enough; colour, normal with roughness, mask with shade), lighter versions for far off by Godot's own reduction as bake_gozzo.gd does. Check that the far versions keep the silhouette (posts, rail, mast).
8. A beached version is the same mesh, tipped and put on rollers by the game: say how it lies (angle, height).
9. A light, honest half-built tartana for the boatyard (keel, posts, ribs, a few planks, on stocks) is welcome if it costs you little: the boatyard's model shows one today (godot/data/households.json "about_z", buildings pack 10). Last of all.
Judge your own work hard with renders in Blender (or a tiny Godot scene with the boat alone, see ${S}/gozzo/mini.gd) beside the approved gozzo at the same scale: close, from 40 m, from 150 m. Fix what looks like a toy. Hand in by about 15:15 UTC (\`date -u\`).`, { label: 'shipwright', phase: 'Build', schema: PART, effort: 'high' }),

  () => agent(`${COMMON}

YOU ARE THE RIGGER, and the game's side is yours. Until the hulls come (rough ones within about an hour and a half), use the old models' sizes and the rig block.
A. **The game side** (follow how the gozzo came in: scripts/gozzo_new.gd, prop_kit.gd "newer", stone_run.json switches, sea.gd hull_shape, shaders/gozzo.gdshader):
 1. One switch, on by default: Test tools "New big boats", start flag \`--oldbigboats\` (the old boats exactly as today). A class of its own (say BigBoats, godot/scripts/big_boats.gd), numbers in godot/data/big_boats.json with an "about" in plain words for every block.
 2. PropKit.add puts the new boat in wherever a tartana or a leudo is drawn: fishing tartane at berths and buoys, route boats, founding boats, outposts, the trading ship, moored visitors, beached ones. grep for "tartana" and "leudo" in scripts and data for all of them (field_harbour.gd _sail_route_boats, _sail_trade_ships, the voyages and outposts, _moor_boat, main.gd's boat views and _hull_half, mooring.gd size_of, boat_ways.gd, boat_sizes.gd, sea.gd, icons.json, cargo.json, boatyard).
 3. **No rule may change by one digit**: berths, room, depth, courses, hours, prices read the same sizes as today with the switch on or off. The new tartana is drawn at its true size (scale 1). A rule test that shows it (godot/tests/big_boats_test.gd), and the scripted game must end with the same words (his way: \`b6e431e5e8c3fbc2e639d7dad8855342\`, houses \`2bde04a47f37ef44a3f0027436722583\`: bash tools/run/fresh_start.sh LOG).
 4. The hole in the sea fits the new hull at every height (hull_skin); _hull_half measures the hull only, not yard, sail or bowsprit; the boat rides the waves as now; ropes to the pier or buoy (mooring.gd, shaders/rope.gdshader) start at a real bitt on the new boat.
 5. **Only the real load on deck**: places in cargo.json measured again on the new decks (between the hatch and the rail, the fish crates aft of the mast on the tartana), for the new boats only (the old ones keep theirs behind the switch). Empty when empty. The fishing tartana's catch: look how live_fish/live_view shows what is aboard today and make the crates on deck go with it if that is already there to be read; else leave it to T3 and say so.
 6. Hull colours: each boat has its own (as today and as the gozzo: instance uniforms on one material for all).
 7. The little pictures of both boats (data/icons.json, tools/kit/props/icons.py, icon_models.py) made again from the new models, in the same style and size.
B. **The rig**, made ready for T2, where sails go up, fill, swing over and flutter ON THE GRAPHICS CARD:
 1. One mesh and one material for each boat's yard (two spars lashed together), sail(s) and ALL ropes (shrouds, halyard, sheet, tacks, vangs, forestay). Mast and bowsprit are in the hull's mesh.
 2. The sail is a grid of cloth (triangular lateen; a jib on the bowsprit) whose place is worked out in the vertex shader from a few numbers for each boat (instance uniforms): how far it is set (0 rolled up along the yard, 1 open), which side it lies on (-1..1), how full it is, how much its free edge flutters, how high the yard hangs, how far the sheet is let out. T1 only shows it still: rolled up at a berth, set and full at sea (on the side the old model had). But build and try the shader for all of it now, so that T2 only has to feed the numbers. Normals must follow the bend. A rolled-up sail must look like cloth gathered and tied along the yard, not like a tube.
 3. Canvas: seams between narrow cloths, bolt rope at the edges, reef points, patches, stains and weather, sun shining through it a little from behind (backlight). **Pale canvas on the leudo, tan (ochre red-brown, sun-bleached) on the tartana** (a pick that helps to tell them apart).
 4. **Ropes: never thinner on the screen than about one dot, and faded out with distance**, so that they neither shimmer nor vanish suddenly from the height Adam plays at (each rope corner knows its middle line and its thickness; the shader widens it to a dot and fades it by how much it was widened). The same for the yard's thin ends if needed.
 5. **Triangles: rig and sail under 3,500 for each boat**; lighter versions far off.
 6. The wind that T2 will use blows the way the big waves run: find where data/water.json has that direction, and write it down in how_to_use.
C. A picture script godot/tests/qa/big_boats.gd in the manner of tests/qa/gozzo.gd: a small new town with a dock (no save needed), a tartana and a leudo each under sail and at a berth, and gozzo, tartana and leudo side by side; views close, from 40 m, and from Adam's usual height (about 150 m); old (--oldbigboats) and new from the same place in one run; plus --list (headless numbers: triangles, parts, draw calls) and --time (old and new taking turns).
Run the rule tests you touch and all of them once at the end (J=2), a parse check of every script you changed, and a PC-renderer run without shader or script errors. Hand in by about 15:30 UTC (\`date -u\`).`, { label: 'rigger and game side', phase: 'Build', schema: PART, effort: 'high' }),

  () => agent(`${COMMON}

YOU ARE THE CREW MAKER. T2 (the next chunk) needs men aboard: **a man at the tiller who turns it, and a second man who handles the ropes.** T3 will need men who haul a net over the rail and a man at a hoisting rope. You make the figures and their movements now, while the boats are built, so that T2 only has to place them. You touch no game script.
How it was done before, use it: the rower of the approved gozzo (tools/kit/props/gozzo_new/people, row.py, pack.py, godot/tools/bake_gozzo.gd: 16 moments, each blended into the next on the graphics card with CUSTOM0 and CUSTOM1), and the man who throws a net, being made now by another helper (READ ONLY: /home/user/wt/net/tools/kit/props/gozzo_new/net/*.py: fig.py the figure and its joints, cast.py the choreography, dress.py the clothes, moments.py, check.py the numbers, look.py quick films; its notes ${S}/net/NOTES.md; its workshop ${S}/net/run.sh shows how things are called). Copy what you need into tools/kit/props/big_boats/crew/ and change the copy.
The man is the game's own villager (w/man.pkl, w/man_low.pkl; the pictures kit/people/man_*.webp), 7,700 triangles close by, with lighter versions for far off made by Godot's reduction, the same triangles in every moment. His clothes and skin colour are chosen by the game (shaders/crew.gdshader): keep the marks it needs.
Movements, for BOTH boats (deck, seat, tiller height and rope places from the rig block; if a pose fits only one boat, make it for each):
 1. **Steering**: he sits (or stands, if the tiller is that high: decide from what is natural) by the tiller with his hand round it, other hand at rest; from hard over to one side to hard over to the other in about 9 moments that blend; his hand really holds the tiller at every moment, his feet stay on the deck, his back and head turn a little with it. A little life while the tiller stands still (breathing, a look about) if it costs little.
 2. **Hauling a rope down, hand over hand** (the yard goes up): a loop of about 2 seconds, knees and back working, hands closed on the rope at the place where the rope comes down (rig block), letting go and reaching up in turn; 16 moments.
 3. **Gathering the sail** (it comes down): he pulls armfuls of cloth or a brail rope towards him; a loop of 2 to 3 seconds; 16 moments. If it cannot be made to look right, a second use of 2 in a lower stance is better than something odd.
 4. **At rest**: sitting on the hatch or standing with a hand on a shroud; 1 or 2 moments; and the way from rest to 2 and 3 and back without a jump (a few moments between).
 If you are done early: 5. hauling a net in over the rail, hand over hand, two men side by side (T3), and 6. lowering a rope hand under hand at the mast with the eyes on the load (T3).
No hand leaves its rope or tiller by more than about 1 cm while it holds it, no foot slides more than 1 cm, nothing goes through a body or the deck, no elbow or knee bends the wrong way, clothes lie naturally: a script that checks these numbers over the whole loop (as net's check.py does), and quick films from two sides that you look at as rows of pictures.
Output: godot/kit/props/bigboats/crew.res (made by godot/tools/bake_big_crew.gd from a file your pack script writes), in the gozzo's manner (a mesh for each moment with the way to the next one in it) or, if better for memory and speed, positions in textures; a README.md in your folder that says what is in it, in which frame, how to blend, how long each loop is, and how the hands' places follow from the rig block; and a tiny test scene script that shows each movement in Godot. Keep it under about 12 MB. Hand in by about 15:30 UTC (\`date -u\`).`, { label: 'crew maker', phase: 'Build', schema: PART, effort: 'high' }),
])
log('Build: ship ' + !!ship + ', rig ' + !!rig + ', crew ' + !!crew)
if (!ship || !rig) return { ship, rig, crew }

const VERDICT = {
  type: 'object',
  properties: {
    pass: { type: 'boolean', description: 'true only if every point below is good enough that Adam would say yes, as he did to the gozzo' },
    score: { type: 'number', description: '0 to 100: share of the ideal the plan describes' },
    points: { type: 'array', items: { type: 'object', properties: { point: { type: 'string' }, ok: { type: 'boolean' }, seen: { type: 'string' } }, required: ['point', 'ok', 'seen'] } },
    faults: { type: 'array', description: 'worst first; each so concrete that it can be mended without asking', items: { type: 'object', properties: { fault: { type: 'string' }, where: { type: 'string', description: 'picture, boat, part' }, whose: { type: 'string', enum: ['hull and paint', 'rig and game'] }, size: { type: 'string', enum: ['big', 'middle', 'small'] }, mend: { type: 'string' } }, required: ['fault', 'where', 'whose', 'size', 'mend'] } },
    pictures: { type: 'array', items: { type: 'string' } },
  },
  required: ['pass', 'score', 'points', 'faults', 'pictures'],
}

phase('Look')
let last = null
let mended = []
for (let t = 1; t <= 3; t++) {
  last = await agent(`You are a fresh, strict pair of eyes for chunk T1 of a city builder: a new tartana and a new leudo. You did not make them. Read ${S}/ENV.md (rules for this machine) and chunk T1 in ${PLAN} word for word; look at the approved gozzo in /home/user/Rio/docs/progress/plots-checks-cliffs/h1-new-gozzo.jpg: the same quality is the bar. The checkout is ${WT} (branch wt-boats). Do not change the game; you only look (scratch files in ${S}/boats/look${t}/).
Make the pictures yourself in the PC renderer (through ${S}/pl.sh, a small new town): \`--qa=res://tests/qa/big_boats.gd\`. The makers say how: ${JSON.stringify(rig.how_to_use).slice(0, 2500)}
From the same places old (--oldbigboats) and new: each boat under sail and at a berth, close (6 to 12 m), from 40 m, from Adam's usual height (about 150 m); gozzo, tartana and leudo side by side; one beached if there is such a place; one loaded and one empty. Lay them on a few sheets and look at them at full size, corner by corner.
Judge, one by one: same family as the gozzo (planks, worn paint, grain, waterline, rope, iron); a man could work on this deck, everything the right size; told apart at a glance from the usual height; the tartana slim with nets and an upright mast, the leudo broad with a rounded deck, forward mast and big hatch; the sails (cloth with seams, patches, weather; the right curve of a lateen sail filled by wind; the yard's bend; colours); the rolled-up sail; ropes that lead somewhere, neither shimmer nor vanish suddenly nor look like wire; no painted-in goods; the load standing on the deck and not in it; no water inside the hull and no gap around it; no holes, flipped faces, stretched paint, seams in the shade, parts hanging in the air; far versions that do not change the outline; the light on them as on the houses beside them.
${t > 1 ? 'This is round ' + t + '. The last round found these faults, said to be mended: ' + JSON.stringify(last && last.faults).slice(0, 3500) + '. Mended: ' + JSON.stringify(mended).slice(0, 2500) + '. Look whether they are, and for new ones.' : ''}
Your final text is data for the lead.`, { label: 'look at T1, round ' + t, phase: 'Look', schema: VERDICT, effort: 'high' })
  if (!last) break
  log('Look ' + t + ': ' + (last.pass ? 'good' : 'not yet') + ', ' + last.score + '; faults ' + last.faults.length)
  const todo = last.faults.filter(f => f.size !== 'small' || t < 3)
  if (last.pass && !todo.filter(f => f.size !== 'small').length) break
  if (t === 3) break
  const by = who => todo.filter(f => f.whose === who)
  const jobs = []
  const mend = (who, part, notes, files) => () => agent(`You mend faults in chunk T1 of a city builder: a new tartana and a new leudo. Read ${S}/ENV.md first, chunk T1 in ${PLAN}, then the notes of whoever made it: ${notes} and tools/kit/props/big_boats/README.md. Checkout ${WT} (branch wt-boats), shared with one other helper: change only ${files}; commit only your own paths; never push. Workshop: ${S}/boats (run.sh = Python with Blender).
How it is made and used: ${JSON.stringify(part.how_to_use).slice(0, 3000)}
A strict pair of eyes looked at pictures from the game and found, worst first: ${JSON.stringify(by(who))}
The pictures: ${JSON.stringify(last.pictures).slice(0, 1200)}. Look at them yourself first. Mend all of them, the big ones for certain; look at your own result in the same views (a small scene or ${S}/pl.sh) before you hand in. Keep the sizes, the rig block's numbers and every rule as they are. Triangles: hull with gear under 6,500, rig with sail under 3,500 for each boat. About an hour. Keep the notes up to date. Your final text is data for the lead.`, { label: 'mend ' + who + ', round ' + t, phase: 'Look', schema: PART, effort: 'high' })
  if (by('hull and paint').length) jobs.push(mend('hull and paint', ship, S + '/boats/NOTES-shipwright.md', 'tools/kit/props/big_boats/ (not rig/ or crew/), godot/kit/props/bigboats/{tartana,leudo}*, godot/tools/bake_big_boats.gd'))
  if (by('rig and game').length) jobs.push(mend('rig and game', rig, S + '/boats/NOTES-rigger.md', 'godot/scripts, godot/shaders, godot/data, godot/tests, godot/ui, tools/kit/props/big_boats/rig/, godot/kit/props/bigboats/{sail,rig}*'))
  const got = await parallel(jobs)
  mended = got.filter(Boolean).map(g => g.what)
}

phase('Check')
const check = await agent(`Check and finish chunk T1 (a new tartana and a new leudo) of a Godot 4.7.2 city builder. Read ${S}/ENV.md first (rules for this machine), Part T in ${PLAN} word for word, then ${S}/boats/NOTES-*.md. Checkout ${WT} (branch wt-boats); another helper is already building T2 on top of it in another checkout, so mend with small, safe commits. Save folder ${S}/xdg-boats (slot "late" is a late town of three islands). You did not build this: check it as somebody who doubts it.
The last look at the pictures said: ${JSON.stringify(last && { pass: last.pass, score: last.score, points: last.points, faults: last.faults }).slice(0, 5000)}
1. Read the diff (git diff godot-v1 wt-boats -- godot/scripts godot/data godot/shaders godot/tests) for mistakes: a boat made while the game runs, switched off and on in Test tools, saved and loaded, a new town after an old one (tests/qa/new_game.gd), the old test town's own boats, the island view, beached and half-built ones, the hole in the sea, moorings and ropes, the load, the little pictures.
2. **No rule has changed**: all rule tests (J=2), the scripted game his way ends with the same two words (\`b6e431e5e8c3fbc2e639d7dad8855342\`, \`2bde04a47f37ef44a3f0027436722583\`), the picture check on the late save (bash tools/run/redraw_check.sh late, through ${S}/room.sh 3600) and tests/qa/new_game.gd as the other chunks did.
3. Speed, PC renderer, new against --oldbigboats taking turns, at least four turns each: the late save (${S}/pc.sh), and a town with a tartana and a leudo at sea near the camera (${S}/pl.sh): frame time, draw calls, triangles, memory. More than 5% longer: make it cheaper and measure again. Numbers of triangles and parts, old and new, for each boat at rest and under sail.
4. Pictures for the repo in docs/progress/plots-checks-cliffs/ (PC renderer, 1600x900, plain headings, "before | now", each under 700 KB): t1-tartana.jpg and t1-leudo.jpg (under sail and at a berth; close, 40 m, usual height), t1-three-boats.jpg (gozzo, tartana, leudo side by side).
5. A short text for the version notes in ${S}/boats/README-T1.md: what he sees, the switch, the numbers, the picks, what was checked, what still falls short, in plain words for somebody who is not a programmer.
6. For the repo: tools/kit/props/big_boats/README.md says how to make it all again; nothing in the scripts depends on a cloud folder without saying so.
Commit. Return data for the lead.`, { label: 'check T1', phase: 'Check', effort: 'high', schema: {
  type: 'object',
  properties: { ready: { type: 'boolean' }, commit: { type: 'string' }, numbers: { type: 'string' }, speed: { type: 'string' }, tests: { type: 'string' }, mended: { type: 'array', items: { type: 'string' } }, falls_short: { type: 'array', items: { type: 'string' } }, picks: { type: 'array', items: { type: 'string' } }, pictures: { type: 'array', items: { type: 'string' } } },
  required: ['ready', 'commit', 'numbers', 'speed', 'tests', 'mended', 'falls_short', 'picks', 'pictures'],
} })
return { ship, rig, crew, look: last, check }
