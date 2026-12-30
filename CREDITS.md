# Credits and third-party notices

Everything here must also appear in the game's own credits (Adam, 10 Dec 2026). The list the
game reads is `godot/data/credits.json`; the full licence texts are in `godot/licences/`.
Textures, models and other assets are listed in `ASSETS.md`.

## Code adapted from other projects

### Emil Jerkovic: godot-water-shader (MIT licence)
- Source: https://github.com/emilje/godot-water-shader (read at commit `41816f5`, 26 Nov 2026).
- Licence: MIT, copyright 2026 Emil Jerkovic. Full text, unchanged:
  `godot/licences/emilje-godot-water-shader-LICENSE.txt`.
- **State on 10 Dec 2026: none of his code is in the game yet.** The rolling sea
  (`godot/scripts/sea.gd`, `godot/shaders/water.gdshader`) was written for Borgo using the same
  well-known method (Gerstner waves) that his tutorials teach. Adam has agreed to adapting his
  lingering-foam method next.
- **Rule for whoever adapts it:** the MIT licence requires his copyright notice and the licence
  text to stay with any copy or substantial part of his code. So: keep the licence file above;
  put a comment naming him, the repository and the licence at the top of every file that holds
  adapted code; list those files here; and keep his entry in `godot/data/credits.json` so the
  in-game credits show it.
- **Do not copy his image files** without checking each one. `textures/sea_foam.png` has no stated
  source in his repository. The sky picture there is named like a Poly Haven sky; Borgo does
  not need either.

## The ground of Vernazza, Manarola and Riomaggiore (godot/data/islands/vernazza*, manarola*, riomaggiore*)
- Made from **Regione Liguria, "DTM - Modello Digitale del Terreno - Liguria ed. 2023"** (r_liguri:D.2056, heights every 5 m).
  https://geoportal.regione.liguria.it Licence: Creative Commons Attribution 4.0 (CC BY 4.0), https://creativecommons.org/licenses/by/4.0/ .
  It allows use in a game that is sold; it asks that the source and the licence are named and that changes are said.
- Changed: pieces of about 380 m cut out (Riomaggiore: about 540 m, shrunk to 70%), the 5 m squares smoothed, the shore of the harbours and the springs levelled a little, the back of the land and
  the sea floor invented. How: `tools/island/VERNAZZA.md`.

## Letters (godot/ui/seachart/font/)
- The old letters of the sea chart and of the town's book: **Igino Marini**, "IM FELL DW Pica" (upright and italic), after the types Dr John Fell left to
  Oxford. https://iginomarini.com/fell/ Licence: SIL Open Font License 1.1, `godot/licences/im-fell-dw-pica-OFL.txt`. It allows the letters to be packed into a
  document; the book the game writes to print (BOOK3) does so. The font files themselves are unchanged.

## Leaf, flower and vegetable pictures (godot/kit/props/plants/plants_atlas.png)
- The 36 leaves, flowers and vegetables were made with Gemini by Adam (28 Dec 2026) and cut out by `tools/kit/props/plants_tex.py`. The clay, soil, bark, iron and cactus skin in the same
  picture are painted by that script.

## Music (godot/music/, each file with its licence beside it)
The game only plays them, turned up or down and faded in and out. Where a file was made smaller or cleaned, it says so here and in the text beside the file.
- Antonio Vivaldi, "Winter", Largo. **John Harrison with the Wichita State University Chamber Players.** Creative Commons
  Attribution-ShareAlike 3.0 (https://creativecommons.org/licenses/by-sa/3.0/); the recording stays under that licence.
  https://archive.org/details/The_Four_Seasons_Vivaldi-10361
- Gaetano Braga, "Angel's Serenade", a record of 1905. **Valentine Abt**, mandolin, with orchestra. Public Domain Mark.
  https://commons.wikimedia.org/wiki/File:Valentine_Abt_-_AngelsSerenade1905.ogg (file from the source named there,
  https://archive.org/details/AngelsSerenadeByValentineAbt1905).
- Ernesto De Curtis (1875-1937), "Torna a Surriento", published by 1905. **the Neapolitan Trio: Clement Barone, flute; Howard Rattay, violin; Francis J. Lapitino, harp. Victor record B-19625, 7 June 1917.** Public Domain Mark. https://archive.org/details/loc-jukebox-23023-torna-a-surriento
  Changed: nothing, the file is as published.
- Niccolo Paganini (1782-1840), Caprice No. 9, as "Dans les bois" for violin and piano by Max Vogrich (1852-1916), published 1912. **Mischa Elman, violin; Percy B. Kahn, piano. Recorded 8 April 1914 (Victor matrix C-14685; this copy: His Master's Voice).** Public domain (record of 1914). https://archive.org/details/78_dans-le-bois_mischa-elman-paganini-vogrich_gbia7004596a
  Changed: A gentle clean-up: the pops bridged, the hiss above the music and the rumble below it taken off, then made an mp3 (128 kbit/s) from the lossless file published there.
- Tomaso Albinoni (1671-1751), Concerto in F for two oboes, Op. 9 No. 3, second movement (Adagio). Not the "Albinoni Adagio" of 1958, which is by Giazotto. **the Advent Chamber Orchestra; Humbert Lucarelli and Edino Biaggi, oboes; Roxanna Pavel Goldstein, musical director. Concert of November 2006.** CC BY-SA 3.0 US. https://archive.org/details/Selections_from_the_November_2006_Concert-12521
  Changed: only made smaller (mp3, 160 kbit/s, from the mp3 published there). Not cut, not mixed, nothing else.
- "Nina" ("Tre giorni son che Nina"), an Italian song of about 1749, on the label by G. B. Pergolesi (1710-1736); others give it to Vincenzo Ciampi (1719-1762). **Hans Kindler, cello, with orchestra; Josef Pasternack, conductor. Recorded 30 December 1920, Victor 64932.** Public domain (record of 1920). https://archive.org/details/78_nina_hans-kindler-g-b-pergolesi_gbia0055100a
  Changed: A gentle clean-up: the pops bridged, the hiss above the music and the rumble below it taken off, then made an mp3 (128 kbit/s) from the lossless file published there.
- Ferdinando Carulli (1770-1841), Divertissement, Op. 317 No. 1. **Aitua, guitar. From the album "Carnaval des Animaux", 2017.** CC BY-SA 4.0. https://freemusicarchive.org/music/Aitua/Carnaval_des_Animaux/Aitua_-_02_Ferdinando_Carulli_-_Op_317_Divertissement_no_1/
  Changed: only made smaller (mp3, 128 kbit/s, from the mp3 published there). Not cut, not mixed, nothing else.
- Riccardo Drigo (1846-1930), Serenade from the ballet "Les millions d'Arlequin", 1900. **the Florentine Quartet of the Victor company: Clement Barone, flute; Howard Rattay, violin; Rosario Bourdon and Alfred Lennartz, cello (which of them on this take is not known); Francis J. Lapitino, harp. Victor record B-14513, 25 February 1914.** Public Domain Mark. https://archive.org/details/loc-jukebox-134659-serenade
  Changed: nothing, the file is as published.
- Arcangelo Corelli (1653-1713), Concerto grosso in D, Op. 6 No. 4, first movement (Adagio, Allegro). **the Advent Chamber Orchestra; Roxanna Pavel Goldstein, musical director. Season 2005-2006.** CC BY-SA 3.0 US. https://archive.org/details/Selections_from_the_2005-2006_Season-12519
  Changed: only made smaller (mp3, 160 kbit/s, from the mp3 published there). Not cut, not mixed, nothing else.
- Alessandro Morelli (1875-1918), "Speranze perdute", waltz. **Cibelli's Neapolitan Orchestra ("Orchestrina Napoletana"), a small group: Alfredo Cibelli, S. Lucatorto (mandolins), S. Cibelli (violin), J. Caldarelli (guitar), J. F. Fonzo; the instruments as noted for the group's other record of that day. Victor record, 17 April 1919.** Public Domain Mark. https://archive.org/details/loc-jukebox-30685-speranze-perdute
  Changed: only made smaller and one-channel (mp3, 128 kbit/s, 5 dB softer so that nothing is cut off; the file published there has 256 kbit/s). Not cut.

## The sound of the place (godot/sounds/)
Recordings from freesound.org. Each maker gave the recording to everybody (**CC0 1.0**, https://creativecommons.org/publicdomain/zero/1.0/;
looked up on each page on 29 December 2026). No credit is asked for; they are named all the same. What each maker says it is, and which
seconds of it are used: `godot/sounds/licences.txt`. Cut and joined by `tools/sound/make_place_sounds.py`.
- Small waves in a cove: **Iman.Media**, "Adriatic Sea, Split, Croatia", April 8th, 2026. https://freesound.org/people/Iman.Media/sounds/849876/ (cove_1)
- Small waves on gravel: **eneahead**, "Sea shore Porto Koufo Greece 22min.aif", August 24th, 2019. https://freesound.org/people/eneahead/sounds/482052/ (cove_2)
- Waves under a cliff: **emainta**, "Sea Waves Against Rocks", September 3rd, 2022. https://freesound.org/people/emainta/sounds/648860/ (open_1)
- The open sea: **JORDI77RS**, "Ambience Stereo_Mediterranean Sea_Intense Waves", December 23rd, 2025. https://freesound.org/people/JORDI77RS/sounds/839941/ (open_2, far_1)
- Wind in pines: **nicotep**, "GAVDOS_Another_Dry_Wind_Pine_Trees", February 2nd, 2026. https://freesound.org/people/nicotep/sounds/843926/ (wind_1)
- Wind in pines, stronger: **nicotep**, "GAVDOS_Dry_Wind_Pine_Trees_ORTF", February 2nd, 2026. https://freesound.org/people/nicotep/sounds/843928/ (wind_2)
- Cicadas: **SamuelGremaud**, "CICADAS - 8", November 11th, 2020. https://freesound.org/people/SamuelGremaud/sounds/543958/ (cicadas_1)
- Cicadas: **nicolo.ciuffi**, "Cicale Bolano 08-08-21.WAV", August 20th, 2021. https://freesound.org/people/nicolo.ciuffi/sounds/584218/ (cicadas_2)
- Crickets on a hill at night: **roberto_passuti**, "night on the hills of Bologna in August", August 13th, 2025. https://freesound.org/people/roberto_passuti/sounds/819558/ (crickets_1)
- A cricket: **nicola_ariutti**, "cricket.wav", August 22nd, 2023. https://freesound.org/people/nicola_ariutti/sounds/700046/ (crickets_2)
- A piazza: **bassimat**, "People Chatting in the Square of Scorrano, Puglia, Italy", July 7th, 2026. https://freesound.org/people/bassimat/sounds/861594/ (people_1)
- Many people talking: **KikeVilaplana**, "Medium Crowd Ambience Outdoor Talking Background Spanish STR_Zoom_H4nPro", April 7th, 2021. https://freesound.org/people/KikeVilaplana/sounds/566891/ (people_2)
- Two stonemasons at work: **mondofred**, "Stone construction work", September 8th, 2015. https://freesound.org/people/mondofred/sounds/321571/ (stone_1, stone_2)
- A chisel in a quarry: **Artiom_Constantinov**, "chisel in the quarry", January 5th, 2026. https://freesound.org/people/Artiom_Constantinov/sounds/841053/ (stone_3, stone_4)
- A stonemason: **achats57**, "Stonemason", June 14th, 2025. https://freesound.org/people/achats57/sounds/812116/ (stone_5)
- A hammer on wood: **rodrigocswm**, "hammer on wood - Martelo em madeira", November 27th, 2018. https://freesound.org/people/rodrigocswm/sounds/449427/ (wood_1, wood_2)
- A hammer on a beam: **lucaslara**, "Hammering on Wood_1-2.aif", May 3rd, 2012. https://freesound.org/people/lucaslara/sounds/154465/ (wood_3)
- A hand saw: **SoundsLikeYukon**, "Hand saw", October 20th, 2024. https://freesound.org/people/SoundsLikeYukon/sounds/760611/ (saw_1, saw_2)
- Hooves going downhill: **swiftoid**, "Horse Clip Clopping Downhill (stereo)", March 30th, 2013. https://freesound.org/people/swiftoid/sounds/182504/ (hooves_1)
- Hooves on hard ground: **Luisa_Sanchez**, "Horse steps on concrete", June 26th, 2025. https://freesound.org/people/Luisa_Sanchez/sounds/813382/ (hooves_2)
- Gulls: **plantmonkey**, "Gulls on The isles of Scilly", January 19th, 2017. https://freesound.org/people/plantmonkey/sounds/377107/ (gulls_1, gulls_2)
- A herring gull: **Canardo55**, "Herring Gull 2.wav", October 5th, 2020. https://freesound.org/people/Canardo55/sounds/538015/ (gulls_3)
- The bell of a small chapel: **unxpctd**, "Chapel bells Pistoia Italy", July 12th, 2025. https://freesound.org/people/unxpctd/sounds/815855/ (bell_chapel)
- The bell of a church at noon: **unxpctd**, "Noon on the Piazza del Popolo, Montalcino, Italy", July 14th, 2025. https://freesound.org/people/unxpctd/sounds/816058/ (bell_church)
- A ship's bell, two strokes (AHOY1): **craigsmith**, "S29-12 Ship's time bells.wav", February 15th, 2023. https://freesound.org/people/craigsmith/sounds/675694/ (bell_ship)

## Models

### The MakeHuman project: the townspeople's bodies (CC0)
- The new man and woman (`godot/kit/people/people.res`, v1.335) are built on the MakeHuman base mesh, its shapes and bone weights,
  taken from the Python package `anny` 0.6.2 (`anny/data/mpfb2`), whose own LICENSE.md says CC0. http://www.makehumancommunity.org
- CC0 asks for no credit; it is given all the same. How they were made: `tools/kit/people/new/README.md`.
- Their walk is the game's own, from Quaternius' Universal Animation Library (CC0).

## Methods learned from, no code copied
- Antz, "Endless Ocean with Buoyancy" (Godot forum, itch.io): no licence stated and no source
  published, so nothing is copied; the ideas (one endless sea, boats floated by script, works in
  every renderer) are common methods built afresh here.
- Jerry Tessendorf, "Simulating Ocean Water" (SIGGRAPH course notes): the foam-where-waves-pinch idea.
