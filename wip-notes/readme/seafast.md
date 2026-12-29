The sea costs the graphics card less at High, and looks the same (SEA5).

- The surface of the sea was made of very small triangles, down to a few dots wide on the screen. A graphics card works out every dot along their edges two or three times. From about 55 m up the triangles now grow with the distance, as fast as the waves allow, and from about 640 m, where no wave is raised any more, the sea is a few big flat squares.
- Every dot of the sea asked up to 32 boats whether it lies under one of them. Now each triangle knows which boats are near, and that is almost always none.
- The land is painted before the sea, so the water under the island is hidden and not worked out. This was built on 25 December and measured on Adam's PC, but had been left switched off (`data/less_painting.json`, `order`).
- Close to the camera the sea is also worked out only once now, not twice.
- Waves too short to be seen from where the camera is are skipped, white caps read a smaller copy of their picture, the look down to the sea floor takes only as many steps as the floor's map has squares, and the floor is worked out down to 17 m of water, where the last of it fades out, not to 20.
- Pulling the camera back used to give the sea a small jolt at about 220 m. That is gone.
- The numbers are in `data/water.json`, `rolling`, `mesh`: `near_at`, `even_at`, `flat`.
- Measured on Adam's PC at High in the made town `late` (tests 046 and 050), the whole picture, before and after: usual height 43.4 to 41.1 ms, close by 36.4 to 32.1, beside the water 37.7 to 36.0, from 120 m 50.2 to 44.4, over open water 46.1 to 39.4, zoomed right out without the sea chart 53.8 to 26.3.
