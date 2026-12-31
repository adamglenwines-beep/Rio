extends RefCounted
## v1.603: for tests/lands_test.gd: a game that was started as F5 starts it goes to another land; the one that is opened then says where it stands.
func run(m) -> void:
	var file := FileAccess.open("user://lands_f5.txt", FileAccess.READ_WRITE if FileAccess.file_exists("user://lands_f5.txt") else FileAccess.WRITE)
	file.seek_end()
	var first: bool = Lands.home == "capraia"
	file.store_line("%s: %s, by F5 %s, %s" % ["first" if first else "second", Lands.home, str(EngineDebugger.is_active()), str(OS.get_cmdline_user_args())])
	file.close()
	for i in 20:
		await m.get_tree().process_frame
	if first:
		Lands.go(m.get_tree(), "manarola", "", GameStart.card("calm"))
	else:
		m.get_tree().quit()
