
- Borgo can now be started with a double click, without Godot: a folder `Borgo` with `Borgo.exe` in it, for Windows 10 and 11. About 480 MB as a zip, 700 MB unpacked.
- **Your towns are the same ones.** The program reads and writes the very folder the game uses today, so you can go back and forth between it and Godot.
- **Where it comes from:** the Releases page on GitHub, <https://github.com/adamglenwines-beep/Rio/releases/latest>. Download the zip, right-click it, "Extract All...", open the folder `Borgo`, double-click `Borgo`.
- The first time, Windows says "Windows protected your PC", because the maker is not registered with Microsoft: click "More info", then "Run anyway".
- **To make it again from any version:** on GitHub press Actions, Program, "Run workflow". Or without that: double-click `make-borgo.cmd` in the Rio folder. It uses the Godot on the PC (or fetches it) and puts a link "Borgo" on the desktop.
- The window is called Borgo and has the game's own house as its picture. F1, the diary of freezes, the music and the settings work as before; reports and diary say when they come from the program.
- Nothing in the game itself changes: the scripted game played inside the exported program ends with exactly the same coin, goods, families and houses.
- A little quicker than from the editor, measured on a GitHub machine without a picture: an empty island is up in 9.5 seconds instead of 14, and playing two days of the late town took about 13% less computing. Not yet timed on your PC, where the graphics card decides most.
- For whoever works on it: `tools/program/make_program.sh` (Linux, GitHub), `make_program.ps1` (Windows), `check_pack.py` (is every file the game reads in the pack?), `.github/workflows/program.yml`. The project's name `Borgo Godot Test` must stay: the folder of the saves is called after it.
