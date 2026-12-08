/*
	Hurry Curry! - a game about cooking
	Copyright (C) 2026 Hurry Curry! Contributors

	This program is free software: you can redistribute it and/or modify
	it under the terms of the GNU Affero General Public License as published by
	the Free Software Foundation, version 3 of the License only.

	This program is distributed in the hope that it will be useful,
	but WITHOUT ANY WARRANTY; without even the implied warranty of
	MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
	GNU Affero General Public License for more details.

	You should have received a copy of the GNU Affero General Public License
	along with this program.  If not, see <https://www.gnu.org/licenses/>.

*/
shader_type spatial;
render_mode unshaded;

uniform float progress = 0.;
uniform bool bad = false;
uniform float aspect_ratio = 1.;

bool roundrect(vec2 pos, vec2 size, float r) {
	return distance(pos, clamp(pos, vec2(r), size - r)) - r <= 0.;
}

void fragment() {
	vec3 color = vec3(0., .5, 0.);
	float alpha_fac = 1.;
	if (bad) {
		color = vec3(progress, 1. - progress, 0.);
		ALPHA *= (sin(TIME * 15.) + 1.) * .5;
	}
	if (UV.x > progress) {
		color = vec3(0.1, 0.1, 0.1);
	}
	vec2 aspect = vec2(1., 1./aspect_ratio);
	if (!roundrect(UV.xy*aspect, vec2(1)*aspect, 0.05)) {
		ALPHA = 0.;
	}
	ALBEDO = color;
}

void vertex() {
	mat4 modified_model_view = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0],
		INV_VIEW_MATRIX[1],
		INV_VIEW_MATRIX[2],
		MODEL_MATRIX[3]
	);
	MODELVIEW_MATRIX = modified_model_view;
}
