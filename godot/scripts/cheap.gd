class_name Cheap
extends RefCounted
## O15, A TRIAL (28 Dec 2026): four places where the scripts asked the same thing again and again, each mended in a few lines. --nocheap: as before (to time both in turns).
static var on := not OS.get_cmdline_user_args().has("--nocheap")
