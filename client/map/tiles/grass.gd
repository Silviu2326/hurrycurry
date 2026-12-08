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
class_name Grass
extends FloorLike

func _init(ctx: TileFactory.TileCC):
	super(ctx)
	if not base_mesh:
		var grass_mesher: GrassMesher = ctx.floor_meshers[fm_id()]
		var use_no_grass: bool = ctx.above_tile_names.any(func (s: String):
			return ["chair", "table", "conveyor", "trash"].has(s) or s.begins_with("crate"))
		grass_mesher.add_tile(ctx.position, use_no_grass)

static func fm_id() -> String:
	return "grass"

func get_base_mesh():
	return null

static func floor_mesh() -> MeshInstance3D:
	var node = super()
	node.material_override = preload("res://map/tiles/grass_material.tres")
	return node
