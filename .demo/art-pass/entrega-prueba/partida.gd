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
	var chef = game.players[game.my_player_id]
	var guide = game.cafe_guide
	deadline = Time.get_ticks_msec() + 9000
	while guide.target == guide.NO_TILE and Time.get_ticks_msec() < deadline:
		await create_timer(0.15).timeout
	var seat: Vector2i = guide.target
	if seat.y != 7:
		print("QA: unexpected seat ", seat)
		quit(4)
		return
	var lane := 8.62 if seat.x > 6 else 4.34
	await walk_to(chef,Vector2(lane,4.25))
	await walk_to(chef,Vector2(lane,6.65))
	await walk_to(chef,Vector2(seat.x + 0.5,6.7))
	await photograph(game,"pedido")
	var table: Vector2i = guide._serving_table(seat)
	await walk_to(chef,Vector2(lane,6.5))
	await walk_to(chef,Vector2(lane,4.0))
	await walk_to(chef,Vector2(6.5,3.92))
	await walk_to(chef,Vector2(6.5,4.64))
	await photograph(game,"recoger")
	await use_space()
	if chef.hand[0] == null:
		print("QA: pickup failed at ", chef.current_interact_target)
		quit(5)
		return
	await photograph(game,"en_mano")
	await walk_to(chef,Vector2(lane,4.15))
	await walk_to(chef,Vector2(lane,6.32))
	await walk_to(chef,Vector2(table.x + 0.5,6.28))
	await walk_to(chef,Vector2(table.x + 0.5,7.12))
	await photograph(game,"entregar")
	await use_space()
	await create_timer(0.45).timeout
	await photograph(game,"servido")
	print("QA: served ", game.overlay_score.completed, " empty hand ", chef.hand[0] == null)
	quit(0 if game.overlay_score.completed > 0 and chef.hand[0] == null else 6)

func use_space():
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	Input.parse_input_event(key)
	await create_timer(0.25).timeout
	var release := key.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)
	await create_timer(0.35).timeout
