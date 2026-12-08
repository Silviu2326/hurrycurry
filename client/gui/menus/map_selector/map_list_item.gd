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
class_name MapListItem
extends PanelContainer

@onready var button: Button = $Button

@onready var name_label: Label = $MarginContainer/VBoxContainer/Name
@onready var difficulty_label: Label = $MarginContainer/VBoxContainer/HBoxContainer/Difficulty
@onready var recommended_players_label: Label = $MarginContainer/VBoxContainer/HBoxContainer/RecommendedPlayers

var players: int

func setup(map_id: String, name_: String, difficulty: int, recommended_players: int):
	players = recommended_players
	name_label.text = name_
	button.tooltip_text = name_
	%Food.texture = food_icon(map_id)
	difficulty_label.text = tr("c.map.difficulty.%d" % (difficulty - 1))
	recommended_players_label.text = tr("c.map.players_recommended").format([recommended_players])

static func food_icon(map_id: String) -> Texture2D:
	match map_id:
		"cafe_tostadas", "desayuno_ventanilla": return preload("res://gui/menus/map_selector/food/croissant.png")
		"huerto", "salad": return preload("res://gui/menus/map_selector/food/salad.png")
		"pizza_minuto", "pizza_expres": return preload("res://gui/menus/map_selector/food/pizza.png")
		"barra_maki", "cinta_maki", "auto_sushi", "sushibar": return preload("res://gui/menus/map_selector/food/maki-salmon.png")
		"parrilla_mercado", "mercado_pasante", "burgers_inc", "bbq": return preload("res://gui/menus/map_selector/food/burger.png")
		"horchateria_chubasco", "obrador_dulce": return preload("res://gui/menus/map_selector/food/ice-cream-cup.png")
		"pasta_montaplatos", "muelle_expres", "souping": return preload("res://gui/menus/map_selector/food/bowl-soup.png")
		"curry_dos_patios": return preload("res://gui/menus/map_selector/food/pot-stew.png")
	return preload("res://gui/menus/map_selector/food/plate-dinner.png")
