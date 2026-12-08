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
class_name Counter
extends CounterLike

func _init(ctx: TileFactory.TileCC):
	super(ctx)
	if ctx.game and Global.current_map_name == "cafe_tostadas":
		# Three adjacent counter tiles share one continuous butcher's block.
		if ctx.position.y == 5 and ctx.position.x in [5, 6, 7]:
			if ctx.position.x == 6:
				var island := preload("res://map/cafe/models/mesa_de_preparacion.glb").instantiate() as Node3D
				island.position = Vector3(0.5, 0, 0.5)
				add_child(island)
		else:
			base.add_child(preload("res://map/cafe/models/mostrador.glb").instantiate())
		return
	match kind:
		CounterKind.OUTER_CORNER:
			base.add_child(load("res://map/tiles/counter_outer_corner.tscn").instantiate())
		CounterKind.STRAIGHT:
			base.add_child(load("res://map/tiles/counter_straight.tscn").instantiate())
		CounterKind.STRAIGHT_BACKSPLASH:
			base.add_child(load("res://map/tiles/counter_straight_backsplash.tscn").instantiate())
