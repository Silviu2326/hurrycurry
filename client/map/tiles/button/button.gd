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
class_name Button_
extends Tile

var button: ButtonModel = load("res://map/tiles/button/button.tscn").instantiate()

func _init(ctx: TileFactory.TileCC):
	super(ctx)
	base.add_child(button)
	var variants: PackedStringArray = ctx.tile_name.variant.split(",")
	var type_accept := variants.has("accept")
	var disabled := variants.has("disabled")
	button.set_up(type_accept, disabled)

func interact():
	button.press()
