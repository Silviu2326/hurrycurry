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
extends Control
class_name DoubleProgressBar

@export var LEFT_COLOR: Color = Color.GREEN
@export var CENTER_COLOR: Color = Color.DIM_GRAY
@export var RIGHT_COLOR: Color = Color.RED

@onready var width = size.x
var height = custom_minimum_size.y

var left: float = 3.
var right: float = 1.
var total: float = 2.

func _draw() -> void:
	var center := total - left - right
	var left_area_width := left/total * size.x
	var center_area_width := center/total * size.x
	var right_area_width := size.x - (left_area_width + center_area_width)
	draw_rect(Rect2(0, 0, left_area_width, height), LEFT_COLOR, true)
	draw_rect(Rect2(left_area_width, 0, center_area_width, height), CENTER_COLOR, true)
	draw_rect(Rect2(left_area_width + center_area_width, 0, right_area_width, height), RIGHT_COLOR, true)
