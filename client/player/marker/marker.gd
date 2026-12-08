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
class_name Marker
extends Node3D

var interacting := false

@onready var _cube: MeshInstance3D = $Cube
@onready var mat: ShaderMaterial = _cube.get_active_material(0)

func _ready() -> void:
	if Global.current_map_name == "cafe_tostadas":
		mat = mat.duplicate()
		_cube.set_surface_override_material(0, mat)
		mat.set_shader_parameter("idle_color", Vector3(0.72, 0.38, 0.085))
		mat.set_shader_parameter("action_color", Vector3(0.17, 0.66, 0.42))
		mat.set_shader_parameter("max_width", 0.062)

func set_interacting(val: bool):
	mat.set_shader_parameter("interacting", val)
	interacting = val
