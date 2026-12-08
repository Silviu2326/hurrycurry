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
class_name ItemBubble
extends MeshInstance3D

var item: Item
var timeout_remaining := 0.
var timeout_initial := 0.
var progress_style = preload("res://gui/resources/style/item_bubble_progress_style.tres")

var semi_transparent := false

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var item_message = $SubViewport/ItemMessage
@onready var bounds: MeshInstance3D = $Bounds

func _ready() -> void:
	if Global.current_map_name != "cafe_tostadas": return
	scale = Vector3.ONE * 0.57
	position.y = 1.73
	var billboard := get_surface_override_material(0) as StandardMaterial3D
	billboard.billboard_keep_scale = true
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("#fff0cf")
	paper.border_color = Color("#bc854c")
	paper.set_border_width_all(7)
	paper.set_corner_radius_all(52)
	item_message.add_theme_stylebox_override("panel", paper)

func set_item(item_name: String, timeout_initial_: float, timeout_remaining_: float):
	item_message.set_item(item_name, timeout_initial_, timeout_remaining_)
	if Global.current_map_name == "cafe_tostadas" and item_name == "unknown-order":
		item_message.sub_viewport_container.hide()
		item_message.progress.hide()
		var bell := Control.new()
		bell.custom_minimum_size = Vector2(220, 220)
		bell.draw.connect(func():
			var center := bell.size * 0.5 + Vector2(0, 30)
			var dome := PackedVector2Array()
			for index in range(33):
				dome.append(center + Vector2.from_angle(PI + PI * index / 32.0) * 75.0)
			bell.draw_colored_polygon(dome, Color("#975831"))
			bell.draw_arc(center, 64.0, 3.45, 4.5, 20, Color("#f4c985"), 7.0, true)
			bell.draw_circle(center + Vector2(0, -82), 11, Color("#975831"), true, -1.0, true)
			bell.draw_line(center + Vector2(-81, 10), center + Vector2(81, 10), Color("#77462d"), 11.0, true)
		)
		item_message.v_box_container.add_child(bell)

func set_semi_transparent(val: bool):
	if val != semi_transparent:
		semi_transparent = val
		if semi_transparent:
			anim.queue("fade_out")
		else:
			anim.play_backwards("fade_out")
