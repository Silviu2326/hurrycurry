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

import bpy
from sys import argv

directory = argv[-3].removesuffix("/")
list_file = argv[-2]
resolution = int(argv[-1])

for name in open(list_file):
    name = name.strip()
    print(f"-- {name}")
    input_glb = f"{directory}/{name}.glb"
    output_png = f"{directory}/{name}.png"
    print(input_glb, output_png)

    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False, confirm=False)

    bpy.ops.import_scene.gltf(filepath=input_glb)

    bpy.context.scene.camera = bpy.data.objects["Camera3D"]
    bpy.context.scene.render.film_transparent = True
    bpy.context.scene.render.resolution_x = resolution
    bpy.context.scene.render.resolution_y = resolution
    bpy.context.scene.render.image_settings.file_format = "PNG"
    bpy.context.scene.render.engine = 'CYCLES'
    bpy.context.scene.cycles.samples = 512
    bpy.context.scene.view_settings.view_transform = 'Khronos PBR Neutral'

    bpy.ops.render.render()
    bpy.data.images["Render Result"].save_render(output_png)
