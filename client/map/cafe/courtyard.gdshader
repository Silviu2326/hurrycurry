shader_type spatial;
uniform vec4 sandstone : source_color = vec4(0.66, 0.58, 0.51, 1.0);
varying vec2 paving;
void vertex() {
	paving = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz * vec2(1.1, 2.2);
}
void fragment() {
	vec2 brick = paving;
	brick.x += mod(floor(brick.y), 2.0) * 0.5;
	vec2 edge = 0.5 - abs(fract(brick) - 0.5);
	float bevel = smoothstep(0.006, 0.035, min(edge.x, edge.y));
	float shade = fract(sin(dot(floor(brick), vec2(36.8, 61.1))) * 418.2);
	ALBEDO = sandstone.rgb * (0.80 + shade * 0.095 + bevel * 0.12);
	ROUGHNESS = 0.95;
}
