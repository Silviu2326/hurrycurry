# Hurry Curry! - a game about cooking
# Copyright (C) 2026 Hurry Curry! Contributors
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU Affero General Public License as published by
# the Free Software Foundation, version 3 of the License only.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU Affero General Public License for more details.
#
# You should have received a copy of the GNU Affero General Public License
# along with this program.  If not, see <https://www.gnu.org/licenses/>.
#
class_name Oven
extends CounterLike

var oven: OvenModel = load("res://map/tiles/oven.tscn").instantiate()
var toast_steam: CPUParticles3D

func _init(ctx: TileFactory.TileCC):
	super(ctx)
	base.add_child(oven)
	if Global.current_map_name == "cafe_tostadas":
		var housing := oven.get_node("Base") as MeshInstance3D
		housing.mesh = null
		housing.scale = Vector3.ONE
		housing.add_child(preload("res://map/cafe/models/horno_esmalte.glb").instantiate())
		var door := housing.get_node("Door") as MeshInstance3D
		door.mesh = null
		door.position = Vector3(0, 0.16, 0.46)
		door.add_child(preload("res://map/cafe/models/puerta_horno.glb").instantiate())
		toast_steam = preload("res://map/cafe/toast_steam.tscn").instantiate()
		toast_steam.position = Vector3(0., 0.78, 0.55)
		oven.add_child(toast_steam)

func progress(position_: float, speed: float, warn: bool, acting_players: Array[Player]):
	super(position_, speed, warn, acting_players)
	if toast_steam != null:
		toast_steam.emitting = item != null and speed > 0.
		toast_steam.color = Color(.6, .6, .6, .45) if warn else Color(1., .91, .76, .7)

func finish():
	super()
	_stop_toast_steam()

func set_item(i: Item) -> Item:
	if i != item:
		_stop_toast_steam()
	return super(i)

func put_item(i: Item):
	oven.open()
	super(i)

func take_item() -> Item:
	oven.open()
	_stop_toast_steam()
	return super()

func _stop_toast_steam() -> void:
	if toast_steam != null:
		toast_steam.emitting = false
