# Published studies the game builds on

Started 30 December 2026. Adam, after the light had been set from a real, published paper: "The light paper that you found was revelatory. I loved it because it was an actual published paper and data." Each entry says what was measured, the numbers we use, what they mean here and how far to trust them.

**Two rules.** A number from here goes into a data file with the study's name beside it, so that one can always tell what was measured from what was picked. And a study is a start, not an order: Adam's eye and Adam's word count above it.

## Part 1. In jobs that are a go

### 1. Help at the moment it is needed (job HELP1)
Andersen and others: *The Impact of Tutorials on Games of Varying Complexity*, CHI 2012. https://grail.cs.washington.edu/projects/game-abtesting/chi2012/chi2012.pdf
- Over 45,000 players of three free games, put into groups by chance.
- **In the hardest game,** help that came when it was first needed beat the same help as a manual at the start: 7 levels against 5, 660 seconds of play against 570. Without any help: 4 levels, 510 seconds.
- **In the two simpler games** help did nothing for play time or levels, and in one of them fewer players came back (18.0% against 21.6% without help).
- **Forcing players through steps** brought nothing worth having in any game.
- **A help button by itself is a gamble:** 12% more play in the hardest game, 15% less in one of the simple ones.
- The hints were short, stood beside the thing they spoke of, and could be ignored; one kind could be switched off for good.
- *How far to trust it:* puzzle games, none of them sold. Only text and pictures were tried. It shows what players did, not what they felt.

### 2. Choosing a look by tapping pictures (job PICK1)
Koyama and others: *Sequential Gallery for Interactive Visual Design Optimization*, SIGGRAPH 2020. https://arxiv.org/abs/2005.04107 (the authors' page: https://www.koyama.xyz/project/sequential_gallery/)
- A grid of pictures. The person taps the best one, and the next grid is laid through that one and the place where the method expects something better.
- With **12 sliders for the look of a photograph** people were content after 5.4 rounds on average, about 15 seconds a round.
- It gets weak above about 20 sliders.
- *How far to trust it:* only six people.

### 3. How people use a square (job SQUARE1)
Salazar-Miranda and others: *Exploring the Social Life of Urban Spaces through AI*, NBER working paper 33185. https://nber.org/system/files/working_papers/w33185/w33185.pdf
- Films of public places in American cities, measured by a program. **Take the films of 1979 and 1980:** they are nearest to our time.
- **43% of the people in the picture linger** (slower than 0.5 m/s for more than 5 seconds). The others pass through, at 1.25 m/s on average.
- **67% are alone, 28% in pairs, 3.5% in threes, 1.4% in fours or more.** 5.5% of those who came joined others.
- **Broad steps change it:** on the steps of a museum only 48% were alone, and more people lingered there than anywhere else.
- *How far to trust it:* big American cities. On a Ligurian piazza more people know each other, so pairs and small groups may be raised.

### 4. When the tuna come (job TUNA1)
Cattaneo-Vietti and others, *Marine Ecology*, on the fixed net at Camogli in Liguria. https://iris.unige.it/bitstream/11567/794403/1/Cattaneo_Vietti_et_al-2014-Marine_Ecology.pdf
- **April to June brought 80 to 98% of the year's catch** in ten of the eleven years listed, 65.5% in 2011, about 87% on average.
- *How far to trust it:* one net, and it stands in the sea from April to September only. It says nothing about winter or about other ways of fishing.

## Part 2. Speed, graphics and the sea: compared with the game

Looked for on 30 December, because he asked for "similar data" on "performance, graphics, and the ocean, in both performance and graphics for the ocean". **Four are jobs since 30 December, 11:24 am, and a go: BRUSH1 and MIRROR1 (his priorities), SMOOTH1 and COLOUR1.** They are marked below. The others are not a job until he says so. "Here" is measured in v1.568 unless it says otherwise.

### The sea: what people look at in water (job MIRROR1)
Bojrab, Abdul-Massih, Benes: *Perceptual Importance of Lighting Phenomena in Rendering of Animated Water*, ACM Transactions on Applied Perception, 2013. https://www.cs.purdue.edu/homes/bbenes/papers/Bojrab13TaP.pdf
- 100 people put eight versions of the same water in order, 1 the best. Average place:

| what was taken away | deep water in the sun | shallow water (glass / box) |
|---|---|---|
| nothing | 2.6 | 2.3 / 2.4 |
| all shadows | 2.4 (no difference) | 2.4 / 2.3 (no difference) |
| the net of light on the floor | 2.7 (no difference) | **3.4 / 4.0** |
| the mirror on the surface | **6.7** | **4.6 / 4.9** |
| the look through the water (plain grey) | **6.9** | worst of all |

- *How far to trust it:* small films (480 x 360), five scenes, one after another taken away, never two together. Foam was not tried.
- **Here:**
  - The net of light fades out between 4 and 12 m of depth. That fits.
  - Shadows on the water: nobody missed them. So they are the first thing to leave out of the sea when time is short.
  - **The mirror is where our sea has most to gain.** It shows the sky and streaks of sun, but no boat, pier or house. So the water of a harbour is bright blue where it should show the houses.
  - *Tried in a copy of the game (30 Dec, `trials.gd` beside this page):* the water follows the look on after the surface through the finished picture, and mirrors as much as calm water really does from that side. From low down, in the morning, red and pink houses and the white boats lie broken on the water. **From his usual height hardly anything of it shows,** as in reality: looked at from 38 degrees above, water mirrors about 4% of the light, from 8 degrees above about 40%.
  - *Before building:* it was made for a still picture, with 64 looks a dot. For his card: only where the look is low, only in calm water near land, some 20 looks, and time it first. Reading the finished picture also puts the sea behind everything else in the order of painting: check nets, smoke and glass over the water. Godot's own screen mirror (SSR) showed nothing here when it was switched on, most likely because the first painting of the sea gives it a rough, flat face.

### The sea: one number for the wind
Three measurements that belong together, each by the speed of the wind:
- **White caps.** Monahan, *Oceanic Whitecaps*, 1971. https://scilit.com/publications/60c5baa6043610da17910fa897df16eb Under 4 m/s of wind less than 0.1% of the sea is white. From 4 to 10 m/s it is at most 0.00135 x wind^3.4 per cent: 0.3% at 5 m/s, 0.6% at 6, 1.0% at 7, 1.6% at 8, 3.4% at 10.
- **How long foam lasts.** Callaghan and others, *Observed variation in the decay time of oceanic whitecap foam*, 2012. https://data-ww3.ifremer.fr/BIB/Callaghan_etal_JGR2012.pdf 552 breaking waves: 0.2 to 10.4 seconds; on average 1.4 to 4.8, depending on the day. **Big patches last longer than small ones.**
- **How steep the water lies.** Cox and Munk, 1954. https://escholarship.org/uc/item/1p202179 The square of the slope grows in step with the wind; at 14 m/s the water is tilted by 16 degrees on average (root mean square). In numbers: 0.003 + 0.0051 x wind.
- **Here:**
  - Looked at from straight above in six places of the open sea, 0.8% of it is white (between 0.04% and 2.1%). Our waves (about 1.2 m from dip to crest) fit a wind of some 6 to 7 m/s (Claude's estimate), for which the formula allows 0.6 to 1.0%. **So this is right.**
  - Our foam is gone after 6 seconds and down to a third after 3.2. **Right too.** But a small fleck lasts as long as a big patch.
  - The foam out at sea looks a little cream (216, 211, 189 where it is brightest, at eleven in the morning), most likely since the new light. It should be white.
- **What for:** Adam wants boats to wait for "both smooth seas AND daylight" one day. Then the sea needs a calm, an ordinary and a rough state. With these three tables one number, the wind, sets waves, white caps, foam and glitter together, and they fit each other without being tuned by hand.

### The sea far off
Bruneton, Neyret, Holzschuch: *Real-time Realistic Ocean Lighting using Seamless Transitions from Geometry to BRDF*, 2010. https://hal.archives-ouvertes.fr/inria-00443630v3
- With distance a wave goes from shape (triangles) to tilt (light) to roughness (how blurred the mirror is). So nothing far off flickers, and little of it has to be worked out.
- **Here:** the first half is in since SEA5 (right out, a picture went from 54 to 26 ms). The second is not: the mirror is equally blurred everywhere. It belongs into a job about the mirror.

### Graphics: what makes a picture look real (job BRUSH1)
Rademacher: *Measuring the Perceived Visual Realism of Images*, 2002. https://techreports.cs.unc.edu/papers/03-031.pdf
- People saw pictures of simple blocks and said "photograph" or "not". Computer pictures were taken for real:
  - **with a rough, brushed surface 77% of the time, with a smooth one 27%.** With real photographs it was 71% against 39%;
  - **with slightly soft shadow edges 72%, with hard ones 38%.** Softer still brought nothing more.
- More things, more kinds of shapes and more lamps made no clear difference (tried with photographs only).
- *How far to trust it:* seven people for the computer pictures, 18 for the photographs of surfaces and shadows.
- **Here:** our shadows are soft: good, and more softness is not worth its time. **Our painted walls have no relief at all** (`plaster.gdshader`: "flat: no bumps"), only stains and wear. Stone walls have it.
  - *Tried in the same copy:* strokes of a broad brush laid criss-cross, 7 mm at the most, and a wall that is not quite flat. No picture, no triangles: a few more looks into the noise that is there already. Close by it changes the walls more than anything else tried. Far off it is gone by itself.

### Graphics and speed: shadows from simple shapes
Sattler and others: *Exploitation of human shadow perception for fast shadow rendering*, 2005. https://www.sciweavers.org/node/117118
- Something cut down to **1% of its triangles still threw soft shadows that 90% of people were content with.**
- **Here:** people, loads and stone walls do this already; houses only from high up (V4). All shadows together cost his card about 4 ms of a picture in the big town, so the gain is a part of that. Time it before building it.

### Graphics: a crowd made of two figures
McDonnell and others: *Eye-catching Crowds*, SIGGRAPH 2009. https://edepositireland.ie/handle/2262/31386
- Eyes go to the **head and the upper body**. New colours there alone hide that people are copies as well as new colours all over. Things on the head, patterns on tops and other faces help about equally; other face shapes help less.
- **Here:** two figures, with their own set of colours for tops and for caps and kerchiefs. That is the right place already. If he ever wants more variety: other hats, shawls and patterns, not other bodies.

### Speed: what feels smooth (job SMOOTH1)
- Liu and others: *The Effects of Frame Rate Variation on Game Player Quality of Experience*, CHI 2023. https://web.cs.wpi.edu/~claypool/papers/frame-variation-chi-23/paper.pdf 33 people, three games: the average number of pictures a second says little about how good a game feels; **the slowest 5% of them says nearly all.**
- *Impact of Graphical Fidelity and Frame-Time Stutter*, I3D 2026. https://research.nvidia.com/index.php/publication/2026-05_impact-graphical-fidelity-and-frame-time-stutter-first-person-shooter-game.md 21 people: better graphics change how good a game looks, stops of 0.2 and 0.7 seconds change how smooth it feels.
- People were content (4 of 5 points) when the slowest 5% ran at about 80% of the pace aimed at, and still put up with it at about 42%.
- *How far to trust it:* fast games, and from 60 pictures a second up. No study of a slow town builder at 25 was found.
- **Here:** steer by the slowest 5% on his PC, not by the usual picture. And a stop (after a load, or in the middle of a day at 1x) is worth more work than a few ms off the usual picture.

### What keeps people playing
Andersen and others, two studies of 2011, the same group as HELP1's. https://grail.cs.washington.edu/projects/game-abtesting/chi2011 and https://grail.cs.washington.edu/projects/game-abtesting/fdg2011
- **Movement on the screen made people play longer.** Music and sounds did hardly anything. Rewards one could pick up by the way made them play less.
- Over 27,000 players: side goals that do not serve the main goal drive many away; those that do serve it are fine.
- *How far to trust it:* small free web games.
- **Here:** people in the piazza, gulls and boats are money well spent. Be careful with badges and side goals.

### Hills, from the first search: waiting for his word
*Walking speed from 88,000 km of walks*: https://arxiv.org/abs/2303.16065. At a slope of 10 degrees people take about 1.4 to 1.5 times as long going up and 1.2 times coming down. **Here** it is 2.4 times, up and down alike.

### House colours, from the first search (jobs COLOUR1 and PAINT1)
**The game starts with its own Borgo colours; these are a set that the player can choose** (Adam, 30 December, 11:57 am).
Grandin and Centauro, 2010: https://flore.unifi.it/retrieve/e398c378-b2c5-179a-e053-3705fe0a4cff/Arkos_23_centauro.pdf The colours measured on the houses of the Cinque Terre: 8 of the oldest and 16 of today. Measured from the printed pictures, with the light of the photographs taken out: `house-colours.json` beside this page, with one colour for each trade, ready for `godot/data/trades.json`.
