extends SceneTree

func _initialize():
	call_deferred("review")

func review():
	if not current_scene: change_scene_to_file("res://gui/menus/entry.tscn")
	var game
	var deadline = Time.get_ticks_msec() + 48000
	while Time.get_ticks_msec() < deadline:
		await create_timer(0.18).timeout
		game = root.find_child("Game", true, false)
		if game and game.map and game.map.cafe_interior and game.players.size() >= 2:
			if game.players.get(game.my_player_id) and game.players.get(game.my_player_id).is_input_enabled(): break
	if not game or not game.map or not game.map.cafe_interior:
		printerr("QA no se ha cargado el cafe")
		quit(3)
		return
	var start = Time.get_ticks_msec()
	var directory = OS.get_environment("CAFE_RENDER")
	print("QA: mapa ", game.map.cafe_interior.name, " jugadores ", game.players.size())
	var i := 0
	for delay in [5, 10, 16, 24]:
		while Time.get_ticks_msec() < start + delay*1000: await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png(directory.path_join("vista_%d.png" % i))
		i += 1
		print("QA: fotograma ", i, " camara ", game.follow_camera.position, " jugadores ", game.players.size())
	quit()
