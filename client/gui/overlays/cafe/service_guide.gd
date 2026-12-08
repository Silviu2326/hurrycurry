extends Control

@onready var game: Game = $"../../Game"
@onready var instruction: Label = $Dock/Card/Row/Action
@onready var keycap: Label = $Dock/Card/Row/Key

const NO_TILE := Vector2i(-999, -999)
const FOOD_NAMES := {
	"bun": "el pan", "sliced-bun": "el pan cortado", "baked-sliced-bun": "el pan tostado",
	"tomato": "el tomate", "cheese": "el queso", "avocado": "el aguacate",
	"mushroom": "el champiñón", "carrot": "la zanahoria", "egg": "el huevo",
	"bacon": "el beicon", "plate": "un plato limpio", "dirty-plate": "el plato sucio",
	"pot": "la olla", "pan": "la sartén",
	"sliced-tomato": "el tomate cortado", "sliced-cheese": "el queso cortado",
	"sliced-avocado": "el aguacate cortado", "sliced-mushroom": "el champiñón cortado",
	"sliced-carrot": "la zanahoria cortada", "cooked-egg": "el huevo cocido", "seared-bacon": "el beicon dorado",
}
var enabled := false
var next_update := 0.0
var target := NO_TILE
var target_height := 0.65
var hint_key := ""
var hint_tile := NO_TILE
var hint_food := ""

func set_cafe_mode(state: bool) -> void:
	enabled = state
	clear_hint()
	hide()
	next_update = 0.0
	set_process(state)

func clear_hint() -> void:
	hint_key = ""
	hint_tile = NO_TILE
	hint_food = ""

# Consume only the cooking tutorial. Other server notices use their normal overlay.
func handle_hint(message, position_) -> bool:
	if not enabled: return false
	var pos := NO_TILE if position_ == null else Vector2i(int(position_[0]), int(position_[1]))
	if message == null:
		if pos == hint_tile: clear_hint()
		return false
	var translation: Dictionary = message.get("translation", {})
	var id := str(translation.get("id", ""))
	if not id.begins_with("s.tutorial.") or id in ["s.tutorial.trash", "s.tutorial.book", "s.tutorial.map_selector"]: return false
	hint_key = id.trim_prefix("s.tutorial.")
	hint_tile = pos
	hint_food = ""
	for param in translation.get("params", []):
		if param.has("item"): hint_food = game.item_names[param.item]
	next_update = 0.0
	return true

func _process(delta: float) -> void:
	var chef := game.players.get(game.my_player_id) as ControllablePlayer
	visible = enabled and chef != null and game.overlay_score.game_active and not game.in_lobby and not game.menu.covered and not Global.game_paused and not Settings.read("gameplay.tutorial_disabled")
	if not visible: return
	next_update -= delta
	if next_update <= 0.0:
		next_update = 0.16
		_choose_step(chef)
	queue_redraw()

func _choose_step(chef: ControllablePlayer) -> void:
	var orders := {}
	var waiting := NO_TILE
	for player: Player in game.players.values():
		if not player.is_customer or player.current_item_message == null: continue
		var chair := Vector2i(player.position_.floor())
		if player.current_item_message == "unknown-order":
			waiting = chair
		else:
			orders[chair] = str(player.current_item_message)

	var free_counter := _counter(chef.position_)
	var free_hand := chef.hand.find(null)
	for hand in range(chef.hand.size()):
		var item := chef.hand[hand] as Item
		if item == null: continue
		if item.item_name == "dirty-plate":
			_step("Mantén pulsado para lavar el plato.", _find_station("sink"), _hand_key(hand), 0.65, "Lleva el plato usado al fregadero.")
			return
		for chair: Vector2i in orders:
			if item.item_name == orders[chair]:
				var table := _serving_table(chair)
				if table == NO_TILE: continue
				if game.map.get_tile_item(table) == null:
					_step("Deja la tostada en esta mesa para servirla.", table, _hand_key(hand), 0.65, "Lleva la tostada a la mesa marcada.")
					return
				if free_hand < 0 and free_counter != NO_TILE:
					_step("Deja la tostada aquí para poder despejar la mesa.", free_counter, _hand_key(hand), 0.65, "La mesa está ocupada. Lleva la tostada a la encimera.")
					return

	for hand in range(chef.hand.size()):
		var item := chef.hand[hand] as Item
		if item == null or not item.item_name.begins_with("plate:") or orders.is_empty(): continue
		var contents := ItemFactory.ItemName.new(item.item_name).contents
		var useful := false
		for order: String in orders.values():
			if Global.array_has_all(Array(ItemFactory.ItemName.new(order).contents), Array(contents)): useful = true
		if not useful and free_counter != NO_TILE:
			_step("El pedido es otro. Deja esa tostada aquí.", free_counter, _hand_key(hand), 0.65, "El pedido es otro. Lleva esa tostada a la encimera marcada.")
			return

	if free_hand >= 0:
		for chair: Vector2i in orders:
			var table := _serving_table(chair)
			var on_table := game.map.get_tile_item(table) as Item
			if on_table != null and on_table.item_name == "dirty-plate":
				_step("Recoge el plato usado para despejar la mesa.", table, _hand_key(free_hand), 0.65, "Acércate al plato usado de la mesa marcada.")
				return
		for pos: Vector2i in game.map.tile_by_pos:
			var plate := game.map.get_tile_item(pos) as Item
			if plate == null or not orders.values().has(plate.item_name): continue
			if game.map.get_tiles_at(pos).has("table"): continue
			_step("Recoge la tostada lista para servirla.", pos, _hand_key(free_hand), 0.65, "El pedido está listo. Acércate a la tostada marcada.")
			return

	if waiting != NO_TILE and (orders.is_empty() or hint_key in ["", "error", "wait_finish"]):
		_step("Acércate al cliente de la campana para tomar su pedido.", waiting, _move_keys(), 1.0)
		return
	if orders.is_empty():
		_step("Acércate cuando veas una campana sobre un cliente.", NO_TILE, _move_keys())
		return

	var active_hand := 1 if chef.hand.size() > 1 and chef.hand[0] == null and chef.hand[1] != null else 0
	var key := _hand_key(active_hand)
	var station_info: Map.TileInfo = game.map.tile_by_pos.get(hint_tile)
	var tile_names: Array = station_info.tiles if station_info else []
	match hint_key:
		"take", "pickup":
			var name_ := hint_food
			var item := game.map.get_tile_item(hint_tile) as Item
			if name_.is_empty() and item != null: name_ = item.item_name
			var food: String = FOOD_NAMES.get(name_, "el ingrediente")
			_step("Coge %s." % food, hint_tile, _hand_key(maxi(free_hand, 0)), 0.65, "Ve al punto marcado para recoger %s." % food)
		"hold_interact", "active_cutting_board", "active":
			var action := "Mantén pulsado para cortar en la tabla." if tile_names.has("cutting-board") else "Mantén pulsado para preparar el ingrediente."
			var approach := "Ve a la tabla de cortar marcada." if tile_names.has("cutting-board") else "Ve a la estación marcada para preparar el ingrediente."
			_step(action, hint_tile, key, 0.65, approach)
		"put_on":
			var station := "el horno" if tile_names.has("oven") else "el fogón"
			_step("Pon el ingrediente en %s." % station, hint_tile, key, 0.65, "Lleva el ingrediente hasta %s." % station)
		"interact_plate", "interact":
			_step("Añade el ingrediente al plato." if hint_key == "interact_plate" else "Combina aquí los ingredientes.", hint_tile, key, 0.65, "Lleva el ingrediente al punto marcado.")
		"put_away", "interact_empty":
			_step("Deja aquí lo que llevas.", free_counter, key, 0.65, "Ve a la encimera marcada para dejar lo que llevas.")
		"wait_finish":
			_step("Espera a que termine de cocinarse el ingrediente.", NO_TILE, "")
		"take_now", "prevent_burning":
			_step("Retira la comida antes de que se queme.", hint_tile, key, 0.65, "Ve a la estación marcada antes de que se queme la comida.")
		"clear_tile":
			_step("Despeja la estación marcada.", hint_tile, key)
		_:
			var book := _find_station("book")
			_step("Abre el recetario para consultar el pedido.", book, key, 0.65, "Consulta el recetario junto al fregadero.")

func _serving_table(chair: Vector2i) -> Vector2i:
	for offset in Map.NEIGHBOR_OFFSETS:
		var tiles = game.map.get_tiles_at(chair + offset)
		if tiles != null and tiles.has("table"): return chair + offset
	return NO_TILE

func _counter(from: Vector2) -> Vector2i:
	var closest := NO_TILE
	var best := INF
	for pos: Vector2i in game.map.tile_by_pos:
		var tiles: Array = game.map.get_tiles_at(pos)
		if tiles.back() != "counter" or game.map.get_tile_item(pos) != null: continue
		var distance := from.distance_squared_to(Vector2(pos) + Vector2(0.5, 0.5))
		if distance < best:
			closest = pos
			best = distance
	return closest

func _find_station(station: String) -> Vector2i:
	for pos: Vector2i in game.map.tile_by_pos:
		if game.map.get_tiles_at(pos).has(station): return pos
	return NO_TILE

func _hand_key(hand: int) -> String:
	if Global.using_touch: return "Mano derecha" if hand == 1 else "Mano izquierda"
	var action := "interact_right" if hand == 1 else "interact_left"
	for event in InputMap.action_get_events(action):
		if Global.using_joypad and event is InputEventJoypadButton:
			return event.as_text().get_slice(" (", 0).replace("Joypad Button ", "Botón ")
		if not Global.using_joypad and event is InputEventKey:
			return _key_text(event)
	return "Interactuar"

func _key_text(event: InputEventKey) -> String:
	var code := event.keycode
	if event.physical_keycode != 0: code = DisplayServer.keyboard_get_keycode_from_physical(event.physical_keycode)
	var key := "Espacio" if code == KEY_SPACE else OS.get_keycode_string(code)
	return "Mayús + " + key if event.shift_pressed else key

func _move_keys() -> String:
	if Global.using_touch: return "Palanca"
	if Global.using_joypad: return "Stick izquierdo"
	var keys := PackedStringArray()
	for action in ["forwards", "left", "backwards", "right"]:
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				keys.append(_key_text(event))
				break
	return " ".join(keys)

func _step(text: String, tile: Vector2i, binding: String, height := 0.65, approach := "") -> void:
	target = tile
	target_height = height
	if tile != NO_TILE and not approach.is_empty():
		var chef: ControllablePlayer = game.players[game.my_player_id]
		var focus := chef.current_interact_target as ControllablePlayer.TileTarget
		if focus == null or focus.pos != tile:
			text = approach
			binding = _move_keys()
	instruction.text = text
	keycap.text = binding
	keycap.visible = not binding.is_empty()

func _draw() -> void:
	if target == NO_TILE: return
	var camera := get_viewport().get_camera_3d()
	if camera == null: return
	var world := Vector3(target.x + 0.5, target_height, target.y + 0.5)
	if camera.is_position_behind(world): return
	var center := get_global_transform_with_canvas().affine_inverse() * camera.unproject_position(world)
	var bob := 2.0 * sin(Time.get_ticks_msec() * 0.004)
	var tip := center + Vector2(0, -18 + bob)
	var arrow := PackedVector2Array([tip + Vector2(-9, -8), tip + Vector2(9, -8), tip + Vector2(0, 3)])
	draw_colored_polygon(arrow, Color("#256345"))
	arrow.append(arrow[0])
	draw_polyline(arrow, Color("#fff1cc"), 2.0, true)
	draw_set_transform(center, 0.0, Vector2(1.0, 0.52))
	draw_arc(Vector2.ZERO, 21.0, 0, TAU, 36, Color("#286344"), 6, true)
	draw_arc(Vector2.ZERO, 21.0, 0, TAU, 36, Color("#fff1cc"), 2.5, true)
