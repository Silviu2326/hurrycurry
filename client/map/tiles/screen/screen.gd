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
class_name Screen
extends Tile

var screen_model: ScreenModel = preload("res://map/tiles/screen/screen.tscn").instantiate()
var game: Game

func _init(ctx: TileFactory.TileCC):
	super(ctx)
	base.add_child(screen_model)
	game = ctx.game

func _ready():
	screen_model.setup(game)
