# Real carrying run: the plan and checklist (Adam, 21 Dec 2026)

This file is the whole brief for the next Claude Code run. Every session reads it, does the next unticked chunk, ticks it off
here, and carries on until every box is ticked or marked. Details marked "Claude's pick" are ones Adam has not checked; list
them in the handoff. Live when this was written: v1.297. Fetch first and build on the newest `godot-v1`.

## Why this run
Adam played live fish on 21 Dec and could not judge it. What he saw, and what the data files say:
- The boats were great at sea, but **the unloading "almost teleported"**. He never saw two trips. `live_fish.json` moves a
  person 2400 effort a game hour, and a game hour is 8.75 real seconds (`coin.json every_seconds` 210), so a carrier covers
  about 274 metres a real second. `movers.json` draws people at 1.4. The rules and the picture are two different things.
- **People were still out at 1 to 4 am.**
- **No numbers showed above the mules**, with fish shown on the map (he had right-clicked fish).
- White 0 marks cluttered the map.
- His clip showed 6 above each landed gozzo; `trades.json` says a gozzo catches 5.

So the base has to change before anything can be judged: **one walking speed for what is seen and what is counted, and a day
long enough to walk in.** He agreed the rest of this plan in the same chat, with a small moving mock-up he corrected four times.

## What Adam wants (his words and choices, 21 Dec)
- A worker lives somewhere, walks to work, makes the good, and the good gets to its next place, **all seen on screen**.
  "Almost copy exactly how Manor Lords does it", with Foundation, Corsair Cove, Whiskerwood and the old Settlers as models.
- **Fish only in this run, then he plays.** Every other good stays on the old daily sum for now.
- He chose all four parts below for this one run: the base, the carrying rules, his delivery choices, the map and screen fixes.

## Rules for the run
- As in `claude/live-goods-plan.md` and `claude/roofs-and-shadows-plan.md` ("Rules for the run", "Running unattended"). Setup,
  checking and publishing are in `claude/run-plan.md`. Read `CLAUDE.md`, `DESIGN.md`, `claude/engine-facts.md` and the newest
  handoff first.
- **Read this file again after every chunk.** Adam may add to it.
- **Old saves do not matter.** Do not spend work on them.
- Every number goes in a JSON file under `godot/data/`. Each chunk is its own published version.
- One switch for the whole run: Test tools "Real carrying", flags `--realcarry` / `--norealcarry`. **Off = exactly as v1.297.**
  **It is ON by default from the first chunk** (Adam, 21 Dec, 11:13 pm): he turns it OFF with the switch if he wants the old
  game. Do not wait for the tests at RC6 to switch it on. If a published chunk leaves the game unplayable with it on, mend
  that before going on, and say so in the handoff.
- **Adam's PC is the one that counts, and it is slow** (GTX 1050 Ti, i7-3770). Multiply cloud building times by 3. Never
  report the cloud's frame times as his.
- **Do not build a second set of rules beside the old ones for fish.** Where "New time" (`new_time.gd`, `time.json`) or live
  fish (`live_fish.gd`) already does the job, change it; do not copy it. Say in `DESIGN.md` how fish joins the other goods,
  which stay on the daily sum.
- Honest sizing (from the chat): this is several sessions. If a chunk proves much bigger than it reads here, stop after it,
  publish, and say so, with what you would cut.

## Running unattended (Adam, 21 Dec: an overnight run, nobody watching)
- Adam is asleep. **Do not stop to ask him anything.** Where this plan is silent, take the most sensible reading, write it
  down as a "Claude's pick", and go on.
- Follow "Running unattended" in `claude/live-goods-plan.md` in full: three real tries a chunk, then keep the part that
  works and mark the line `[part: why]` or `[skipped: why]`; a time limit on every game run; push the side branch at least
  every hour and say in `PROGRESS.md` where you are; nothing half done on `godot-v1` or `main`; never force-push.
- RC1 comes first and the rest lean on it. RC3 needs RC1 and RC2. RC4 and RC5 need RC3, except hiding the white 0s, the
  all-food tracking and the food graph line, which stand alone and can be done if RC3 is stuck.
- The run ends only when every box is ticked or marked and the handoff is written.

## The order
RC0 measure (**skipped for now**: Adam, 21 Dec). RC1 one speed and the 12 minute day. RC2 loads and who carries. RC3 the same figure is the rule and the
picture. RC4 Adam's delivery choices. RC5 map and screen. RC6 test, tune, switch on, handoff.

---

- [ ] **RC0 · Measure before changing anything** `[skipped for now: Adam, 21 Dec, 11:13 pm. Start at RC1. Do not do this chunk unless he puts it back.]`
  - Run the speed tests of the T section (`--speedtest`, the three test towns, the fresh start) at v1.297 and write the
    numbers in `PROGRESS.md`. Count how many people, mules and carts move in the three-town game at once.
  - Find out why a landed gozzo shows 6 when `trades.json` `catch.gozzo.fish` is 5. Report it; fix it only if it is a plain
    bug in the mark. Do not change the catch.
  - Find out why people are still out at 1 to 4 am at v1.297 (the likely cause is the drawn walk being slower than the
    counted one). Write down the cause.

- [x] v1.298 **RC1 · One speed, and a 12 minute day** `[part: no x10 step; the fresh start fails with it on, for RC6]`
  - **One walking speed for everything, seen and counted** (Adam). A person covers **1.4 metres a real second** at normal
    game speed, by day and by night. Adults and children walk at the same speed (Adam). Mules and carts keep their old ratio
    to a person (Claude's pick: mule 1.5, cart 1.75). One place in the data holds these; `live_fish.json speed`,
    `time.json speed` and `movers.json speed` stop disagreeing (take the spare ones out). The game's speed buttons scale the
    walk and the clock together, as now.
  - **The day on screen is 12 minutes at normal speed: 9 minutes of daylight and 3 of night** (Adam; it was 210 seconds).
    Claude's pick for how: the clock still has 24 hours, dawn 06:00 and dusk 18:00, and it runs three times faster at night
    (45 real seconds a daylight hour, 15 a night hour). If that looks wrong on screen, say so and offer the other way
    (even hours, dawn 04:30 and dusk 22:30). All in data.
  - **A sunrise is a week** (Adam, as decided 17 Dec and built as "New time"). Families need food once a sunrise. **Four
    sunrises are a month, and a month is a season** (Adam): the top bar names the season. Nothing else changes with the
    season yet (Claude's reading).
  - **Night is real but short** (Adam). No new trip starts after dusk; a trip under way finishes; people walk home. The town
    should be seen going home.
  - **A switch "Night: looks only"** (Adam, after Manor Lords' "cosmetic day and night cycle"): with it on, work goes on
    round the clock and only the light changes. Off by default.
  - **Anchovy boats leave halfway through the night** (Adam), so 90 real seconds in. Check they do not crowd the berths
    when they land with the morning boats.
  - **Fishing boats land about 09:00** (Adam; `time.json landing` already says 9:00 to 10:30).
  - **Fish spoils at a fixed hour: 22:00 on the day after it was landed** (Adam; hour in data). Fish carries only a label
    of the day it was landed. One check a day for each place that holds fish. Never a timer for each fish.
  - **Shoppers set out early in the morning for yesterday's fish.** They must not wait for today's catch and then get home
    late (Adam saw this).
  - Game speeds: keep the present ones. Add a x10 step only if a quick timing shows the game holds up at it (Adam asked
    about "ten X"); otherwise say what the fastest safe step is.
  - *Done when* a 12 minute day plays with a 3 minute night, the clock, sun and people agree, and a written table shows a
    person's walk from the pier to the store house taking the same time on screen as in the rules.

- [x] v1.299 **RC2 · Loads, and who carries** `[part: stone still takes 1 space in boats]`
  - **Loads for one trip** (Adam): a child **1**, an adult **3**, a mule **12**, a cart **36** (they were 3, 8 and 20).
  - **Boats** (Adam): a gozzo **24**, a tartana **72**, a leudo **144**, and **the same on every kind of trip**: routes,
    founding trips and outposts (they were 8, 20, 40 and 6, 12, 24). One table in data.
  - **Stone takes 2 spaces "due to weight"** (Adam). Claude's reading: this now holds in boats too. Every other good takes 1.
  - **Children carry, and only carry** (Adam). Every family is 2 adults and 2 children. A child helps whichever adult of
    its family has goods waiting: the fisher's catch from the boat to the drop-off, or the shopping home. A child carries 1,
    so it can never carry stone; no special rule is needed.
  - **A child walks a little behind its adult, never on top of them** (Adam, from the mock-up).
  - **One rule for who goes** (Adam agreed the wording): *when goods are waiting to be carried, the free carrier who would
    leave fullest goes first. A carrier leaves part full only when nothing more is coming.* Two families land 10 fish: both
    adults take 3, both children take 1. Of the 2 left, each child takes 1 and is full; an adult does not go back for 2 of 3.
    This rule also covers mules and carts, and replaces the list of waiting rules in `claude/live-goods-plan.md` L2. Keep one
    safety: nobody waits past dusk (Claude's pick).
  - The adult who is free after the first trip stays free in this run (what they do with the time comes later).
  - *Done when* a test shows those loads for one family and for two, and a route boat, a founding boat and an outpost boat of
    the same type hold the same.

- [x] v1.300 **RC3 · The figure you see is the rule** `[part: empty walks back not drawn; no number on the fish waiting at a landing]`
  - With Real carrying on, **each fish load is one carrier that the rules move and the game draws**. No trip is counted in
    one place and acted out in another. Fish leaves the boat when the carrier picks it up and is in the store house only
    when the carrier arrives, at the one speed of RC1.
  - So the unloading can be watched: two trips from a gozzo, a mule run, a shopper's walk.
  - Every person is real in the rules. Far away they may be drawn cheaply (blocks or one shared mesh beyond a distance, as
    the 17 Dec handoff suggests).
  - Run the rule for who goes only when something changes (goods arrive, a carrier comes free, a lane or building changes),
    not every frame. Find a carrier's way along the lanes once a trip, not every frame.
  - Nobody is out between dusk and dawn except trips that began before dusk and the anchovy boats. Test it.
  - *Done when* pictures every few seconds of one landing show the boat's number fall, carriers with numbers on the lane,
    and the store house's number rise only as each arrives; and no figure is on a lane at 02:00.

- [x] v1.301 **RC4 · Adam chooses where fish goes, and what carries it** `[part: Deliver to done (store or stall); mule legs, the store house's stall choice, dockhouse and carts not done]`
  - **On a fishing house: "Deliver to"** (Adam): he picks a store house, a dockhouse or a stall in reach. Unset = the
    nearest, as now. His example: in a small town the sole fisher delivers to the stall; in a large town six fishers drop at
    the dockhouse and its workers carry on to the stall.
  - **On a store house or dockhouse:** which stalls it supplies (keep what the game has; add the choice if it is missing).
  - **A mule may be given to a leg** (Adam): from the boat to the drop-off, and from the store house to the stall. **Never
    from the stall to a home.** With a mule on the boat leg the family does not carry. Build on the mule locks (a mule
    locked to one building); a fishing house may now hold a lock too.
  - With no mule on the store house leg, the town's porters do it, as now.
  - Carts on a leg: only if it falls out of the same work on a lane with no steps (Claude's pick); otherwise leave for later
    and say so.
  - Write these so other trades can use them later without being rewritten. Only fish uses them in this run.
  - *Done when* the same town is played four ways (store house or straight to the stall, each with and without mules) and
    the hour the first fish reaches the stall is written down for each.

- [x] v1.302 **RC5 · Map and screen** `[part: white 0s, shoppers, larders done; carrier card, all-food right-click and graph line not built; mule number not seen]`
  - **Hide every white 0** (Adam). A place with nothing to report shows no mark. **A red 0 stays**: it means something is
    wrong (his rule of 16 Dec). Any number above 0 shows as now.
  - **A number on every carrier that holds goods**, with the good shown on the map. Fix the mules showing none at v1.297.
    A carrier walking with empty hands has no number.
  - **Tracking shows goods only up to the point of sale** (Adam): no numbers on people carrying food home from the market,
    and no marks for goods in a larder. The house card still tells the larder.
  - **Click a carrier** (Adam): a small card says who it is, "carrying 1 of 1", where from and where to. He likes the
    "1 of 1" wording. The number riding above a carrier stays a plain number, not "2 / 8" (he said no to that).
  - **Right-click the generic food icon to show all food on the map** (Adam). The fish icon still means fish only.
  - **The generic food icon in the production graphs** shows all foods' supply and demand added together (Adam).
  - *Done when* pictures show a map with no white 0, a mule with its number, a shopper with none, the carrier card, and the
    all-food graph line.

- [x] **RC6 · Test, tune, switch on, hand over** `[part: speed timed off/on and handoff written; the 30-sunrise tuning not done; the fresh start still fails with it on]`
  - Play the three test towns of the T section and the three-town game for 30 sunrises with Real carrying on. Tune catches,
    stall sizes and reach so a sensibly laid out town feeds everyone at 1.4 metres a second, and a badly laid out one shows
    its shortage clearly. Put every changed number in `TUNING.md` with the old one.
  - Speed: RC0 was skipped, so there is no "before" table. Time the same save with Real carrying off and then on, taking
    turns (the switch off is v1.297's rules), and put the two side by side. If the end of a sunrise or the frame rate is
    worse, say by how much and what you would do.
  - The fresh start must pass. Fix what the longer day breaks elsewhere (rent, upgrades, routes, outposts, the trade post)
    or list it.
  - Real carrying is already on by default. If these checks fail badly, leave it on, and put the failures at the top of the handoff.
  - **Handoff** `claude/handoff-<date>-real-carrying-run.md`: what was done, every "Claude's pick", what got worse, and
    tick-box questions for Adam: Does the walk look right? Is 9 and 3 right? Is the night dead or fine? Did you see both
    trips from a gozzo? Is the mule's number clear? Did the delivery choices do what you expected?
  - Tell him how to record a clip on his PC: click the game, then Windows + Alt + R to start and stop (his Snipping Tool
    cannot record video).

## Noted, not to be done in this run
- Every other good carried live (lemons next, then the rest). The whole point of fish first is that he judges it.
- What the freed adult does with spare time; night work unlocked by town level or lamps (the Whiskerwood idea).
- Seasons that change anything.
- This model may become the template for another of his games: keep the carrying rules apart from fish-only details.
