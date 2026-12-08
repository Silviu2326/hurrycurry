extends SceneTree

var sound := AudioEffectRecord.new()
var sound_index := 0

func _initialize():
	call_deferred("review")

func photograph(game, label):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("CAFE_RENDER").path_join(label + ".png"))
	print("QA: ", label, " chef ", game.players[game.my_player_id].position_, " clientes ", game.players.size())
	print("QA: guía ", game.cafe_guide.visible, " ", game.cafe_guide.instruction.text, " · ", game.cafe_guide.keycap.text, " · ", game.cafe_guide.target, " · pedido ", game.overlay_score.cafe_hud.order_panel.size)

func walk_to(chef, destination: Vector2):
	var deadline := Time.get_ticks_msec()+4500
	var actions = ["left","right","forwards","backwards"]
	while Time.get_ticks_msec() < deadline:
		var offset: Vector2 = destination-chef.position_
		if offset.length() < 0.18: break
		var v := (offset.normalized()*clampf(offset.length()*2.0,0.76,1.0)).rotated(-chef.input_rotation)
		for action in actions: Input.action_release(action)
		if abs(v.x)>0.08: Input.action_press("right" if v.x>0 else "left", abs(v.x))
		if abs(v.y)>0.08: Input.action_press("backwards" if v.y>0 else "forwards", abs(v.y))
		await physics_frame
	for action in actions: Input.action_release(action)
	await create_timer(0.2).timeout

func review():
	if not current_scene: change_scene_to_file("res://gui/menus/entry.tscn")
	var game
	var deadline := Time.get_ticks_msec()+48000
	while Time.get_ticks_msec()<deadline:
		await create_timer(0.15).timeout
		game=root.find_child("Game",true,false)
		if game and game.map and game.map.cafe_interior and game.players.size()>=2 and game.players.get(game.my_player_id):
			if game.players[game.my_player_id].is_input_enabled(): break
	if not game or not game.map or not game.map.cafe_interior:
		quit(3)
		return
	var sun = game.get_node("Environment/DirectionalLight3D")
	print("QA: luz ",sun.light_energy," sombras ",sun.shadow_enabled," rot ",sun.rotation_degrees)
	var chef = game.players[game.my_player_id]
	sound_index = AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0, sound)
	sound.set_recording_active(true)
	film()
	await create_timer(2.2).timeout
	await photograph(game, "apertura")
	var customer
	deadline = Time.get_ticks_msec()+6500
	while not customer and game.overlay_score.cafe_hud.tickets.is_empty() and Time.get_ticks_msec()<deadline:
		for player in game.players.values():
			if player.is_customer and player.current_item_message == "unknown-order":
				customer=player
				break
		if not customer: await create_timer(0.1).timeout
	if customer:
		var lane := 8.71 if customer.position_.x > 6 else 4.32
		await walk_to(chef,Vector2(lane,4.25))
		await walk_to(chef,Vector2(lane,6.62))
		await walk_to(chef,Vector2(customer.position_.x,6.75))
		await create_timer(0.65).timeout
		await photograph(game,"pedido")
	if chef.position_.y > 5.6:
		var lane := 8.72 if chef.position_.x > 6 else 4.35
		await walk_to(chef,Vector2(lane,6.53))
		await walk_to(chef,Vector2(lane,4.22))
	await walk_to(chef,Vector2(5.78,3.90))
	await walk_to(chef,Vector2(5.78,4.46))
	await create_timer(0.9).timeout
	await photograph(game,"portada")
	await walk_to(chef,Vector2(6.48,4.60))
	game.mp.send_tile_interact(game.my_player_id,Vector2i(6,5),true,0)
	await create_timer(0.28).timeout
	game.mp.send_tile_interact(game.my_player_id,Vector2i(6,5),false,0)
	await create_timer(0.45).timeout
	print("QA: plato en mano ",is_instance_valid(chef.hand[0]))
	await walk_to(chef,Vector2(5.71,3.9))
	await walk_to(chef,Vector2(5.71,4.56))
	await create_timer(0.85).timeout
	await photograph(game,"servicio")
	await walk_to(chef,Vector2(6.37,4.52))
	game.mp.send_tile_interact(game.my_player_id,Vector2i(6,5),true,0)
	await create_timer(0.28).timeout
	game.mp.send_tile_interact(game.my_player_id,Vector2i(6,5),false,0)
	await create_timer(0.55).timeout
	print("QA: mano libre ",not is_instance_valid(chef.hand[0]))
	await photograph(game,"emplatado")
	print("QA: pedidos visibles ", game.overlay_score.cafe_hud.tickets.size())
	sound.set_recording_active(false)
	var mix := sound.get_recording()
	if mix:
		mix.save_to_wav(OS.get_environment("CAFE_RENDER").path_join("partida.wav"))
	AudioServer.remove_bus_effect(0,sound_index)
	quit()

func film():
	var directory := OS.get_environment("CAFE_RENDER").path_join("frames")
	DirAccess.make_dir_recursive_absolute(directory)
	var started := Time.get_ticks_msec()
	var sample := started
	while Time.get_ticks_msec() < started + 42500:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_msec()
		if now < sample: continue
		var img := root.get_texture().get_image()
		img.resize(1152,648,Image.INTERPOLATE_BILINEAR)
		img.save_jpg(directory.path_join("%08d.jpg" % (now-started)),0.90)
		sample = now + 47
