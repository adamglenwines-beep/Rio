extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## DEMO-MUSIC1: pictures of the music's name at the bottom left and of the Menu's music list.
##   --play --qa=res://tests/qa/music_screen.gd --out=<dir>
var m


func run(m_) -> void:
	m = m_
	var ui: GameUI = m.field.game_ui
	for i in 20:
		await m.get_tree().process_frame
	var music: Music = ui.get_node("Music")
	var screen: MusicScreen = ui.get_node("MusicScreen")
	music.remove(3)                                          # so that the list shows one taken out
	music.play(1)
	await m.get_tree().create_timer(1.5).timeout             # faded in
	await _snap("name")
	ui.open_menu()
	for b in ui.menu.find_children("MusicListButton", "Button", true, false):
		(b as Button).pressed.emit()
	await _snap("list")
	print("MusicScreen: name '%s' / '%s', shown %s, list %s, rows %d" % [screen.title_lbl.text, screen.composer_lbl.text, screen.now.visible, screen.library.visible, screen.rows.get_child_count()])
	music.put_back(3)
	m.get_tree().quit()


func _snap(name: String, frames := 12) -> void:
	for i in frames:
		await m.get_tree().process_frame
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [QA.arg("out"), name], 0.85)
