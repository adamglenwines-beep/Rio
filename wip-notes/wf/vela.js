export const meta = {
  name: 't4-sailing-gozzo-new-hull',
  description: 'T4: the sailing gozzo of the trade routes gets the hull of the new gozzo, with mast, long yard, sail, rudder and tiller in the same wood, colours like the fishing boats, under 10,000 triangles. One builder, then a fresh judge with pictures, up to three tries',
  phases: [
    { title: 'Build', detail: 'the parts, the rig on the new hull, the colours, the switch' },
    { title: 'Judge', detail: 'before and after, close, 40 m, usual height; beside the rowing gozzo' },
  ],
}
const S = '/tmp/claude-0/s/327723596098/scratchpad'
const WT = '/home/user/wt/vela'
const PLAN = '/home/user/Rio/claude/plots-checks-and-cliffs-plan.md'
const OUT = {
  type: 'object',
  properties: {
    ready: { type: 'boolean' }, commit: { type: 'string' }, what: { type: 'string', description: 'what was built, plainly' },
    points: { type: 'array', items: { type: 'object', properties: { point: { type: 'string' }, state: { type: 'string', enum: ['good', 'nearly', 'no'] }, why: { type: 'string' } }, required: ['point', 'state', 'why'] }, description: 'every point of T4 in the plan' },
    triangles: { type: 'string', description: 'old and new, by part, and the lighter versions' }, tartana_m: { type: 'number', description: 'the length the tartana comes out at' },
    speed: { type: 'string' }, tests: { type: 'string' }, how: { type: 'string' }, falls_short: { type: 'array', items: { type: 'string' } }, picks: { type: 'array', items: { type: 'string' } }, pictures: { type: 'array', items: { type: 'string' } },
  },
  required: ['ready', 'commit', 'what', 'points', 'triangles', 'tartana_m', 'speed', 'tests', 'how', 'falls_short', 'picks', 'pictures'],
}
const V = {
  type: 'object',
  properties: {
    pass: { type: 'boolean' }, percent: { type: 'integer', description: 'how close to the ideal, honestly' },
    faults: { type: 'array', items: { type: 'object', properties: { fault: { type: 'string' }, where: { type: 'string' }, size: { type: 'string', enum: ['big', 'middle', 'small'] }, mend: { type: 'string' } }, required: ['fault', 'where', 'size', 'mend'] } },
    words: { type: 'string' }, checked: { type: 'string', description: 'what you measured yourself' }, pictures: { type: 'array', items: { type: 'string' } },
  },
  required: ['pass', 'percent', 'faults', 'words', 'checked', 'pictures'],
}
const TASK = `Chunk T4 of a Godot 4.7.2 city builder on a Ligurian island ("Borgo"): **the sailing gozzo gets the new gozzo's hull.** Read ${S}/ENV.md first (rules for this machine; the last part is the newest), then T4 in ${PLAN} word for word (and the paragraph "For all four" after it), and look at /home/user/Rio/docs/mockups/sailing-gozzo/1-new-and-old-side-by-side.jpg (left: the new rowing gozzo, approved; right: the sailing gozzo on its old hull).
Checkout ${WT} (branch wt-vela, from T1's branch wt-boats: the new tartana and leudo are in it), save folder export XDG_DATA_HOME=${S}/xdg-vela (slot "late"), scratch and NOTES.md ${S}/vela/.
What is there already (use it, do not invent another):
- The new gozzo: godot/kit/props/gozzo/gozzo.res (meta "gozzo": boat, oars_in, ...), scripts/gozzo_new.gd (make() gives the boat for PropKit, colours as instance uniforms, hull_key, hull_skin), shaders/gozzo.gdshader, made by tools/kit/props/gozzo_new/ (Blender 5 as a Python module: ${S}/bpyenv/bin/python; read that folder's README.md; gmats.py = the wood and paint, bake.py, pack.py).
- The new big boats of T1: scripts/big_boats.gd (one hull mesh + one rig, colours, hull_key, cargo, switch), scripts/big_rig.gd + shaders/big_rig.gdshader (mast-to-yard gear, sail that opens and rolls up, ropes never thinner on screen than a dot and faded with distance, all in one mesh, driven by a "rig" block in data/big_boats.json), tools/kit/props/big_boats/ (hull, timber, sheet; rig/canvas.py paints the sail; README.md there and ${S}/boats/NOTES-*.md). **Put the gozzo's sail on that same rig**, so that T2's moving sail can come on it later; but the sail keeps the shape it has now (he likes it): measure it in the old model (tools/kit/props/boats_sail.py gozzo_vela(), rig numbers there: mast 3.6 m, yard 7.0 m, tack, clew, billow) and compare the two outlines laid over each other.
- What goes by the model: PropKit.add variants "Afloat", "Sailing", "Beached" (routes.json, boats.json, outposts.json, founding trips, moored boats, outposts), Sea.hull_shape (hull_key, hull_skin), main.gd _hull_half (hull only), data/cargo.json "gozzo_vela" (loads must sit on the new floor and seats, clear of mast, rudder and tiller), kit_boats.json size_m.d of gozzo_vela, from which boat_sizes.gd works out the tartana: **the tartana must still come out 13.1 m**, icons, night lamp, mooring ropes, the beached lean and rollers as the rowing gozzo has them.
- Colours: hulls and trim in data/trades.json, picked by the boat (its owner and number, or its route), the same whatever its state.`

phase('Build')
let built = await agent(`${TASK}
Build it. First the before pictures (the old boat: sail up at sea, rolled up at a berth, beached; close, 40 m, usual height; from places you can come back to). Then mast, yard, rudder and tiller as real wood in the same finish as the hull (their own small sheet or a corner of the gozzo's own; worn, with grain, iron where iron belongs), the mast through the forward seat (z = -0.44 of the half length) with its step and a clamp, the rudder hung on pintles on the new sternpost, the tiller over it. No oars crossing the mast: lay them so that they fit. Under 10,000 triangles with the rig, lighter versions for far off, at most three parts. Switch on by default: Test tools "New sailing gozzo", flag --oldsailgozzo. No sea inside the hull. Rule tests (the tartana's length, colours the same in every state, loads inside the boat, triangles). Speed old against new taking turns with ten of them in view.
Pictures for the repo in docs/progress/plots-checks-cliffs/ (jpg, under 700 KB each): t4-sailing-gozzo.jpg (before | now: at sea, at a berth, on the beach; close and 40 m), t4-side-by-side.jpg (the rowing and the sailing gozzo on the beach as in his picture), t4-colours.jpg (three colours).
Commit often on wt-vela, never push. About two hours. Your final text is data for the lead.`, { label: 'T4: new hull for the sailing gozzo', phase: 'Build', schema: OUT, effort: 'high' })
if (!built) return { built }
let v = null
for (let t = 1; t <= 3; t++) {
  phase('Judge')
  v = await agent(`You are a fresh judge of a boat in a Godot 4.7.2 city builder: the sailing gozzo on its new hull. Read ${S}/ENV.md (rules for this machine), T4 in ${PLAN} word for word, look at the owner's picture (/home/user/Rio/docs/mockups/sailing-gozzo/1-new-and-old-side-by-side.jpg). Checkout ${WT}, save folder ${S}/xdg-vela. You change nothing; scratch ${S}/vela/judge${t}/.
The builder says: ${JSON.stringify(built).slice(0, 6000)}
Take pictures of your own in the PC renderer (one run, many views): sail up at sea, rolled up at a berth, on the beach, from close (where the mast meets the seat; the rudder on the stern; the tiller; the ropes' ends; the load), 40 m and his usual height, and beside the rowing gozzo. Compare with the old one: is the sail's shape kept? Is everything of one piece, as if one boatbuilder had made it? Does anything float, stick through, or stop short? Sea inside the hull? The colour the same with the sail up, rolled up and tied up (follow one boat)? Count the triangles and measure the tartana yourself. Worst first, with a mend for each. Pass only if Adam would nod.
${t > 1 ? 'Try ' + t + '. Last faults: ' + JSON.stringify(v && v.faults).slice(0, 3000) : ''}
Your final text is data for the lead.`, { label: 'judge T4, try ' + t, phase: 'Judge', schema: V, effort: 'high' })
  if (!v) break
  log('Try ' + t + ': ' + v.percent + '%, ' + (v.pass ? 'good' : 'not yet') + ', faults ' + v.faults.length)
  if (v.pass && !v.faults.some(f => f.size === 'big')) break
  if (t === 3) break
  phase('Build')
  const m = await agent(`${TASK}
A first go is in; notes: ${S}/vela/NOTES.md. How it stands: ${JSON.stringify(built).slice(0, 4500)}
A fresh judge says (${v.percent}%): ${v.words.slice(0, 1200)}
Faults, worst first: ${JSON.stringify(v.faults)}
This is try ${t + 1} of three. Mend them, renew the pictures, run the rule tests, commit. Your final text is data for the lead.`, { label: 'T4, try ' + (t + 1), phase: 'Build', schema: OUT, effort: 'high' })
  if (m) built = m
}
return { built, judge: v }
