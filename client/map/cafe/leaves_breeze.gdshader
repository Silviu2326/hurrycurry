shader_type spatial;

uniform vec4 leaf_color : source_color = vec4(0.45, 0.55, 0.38, 1.0);

void vertex() {
	vec3 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float tip_weight = clamp((VERTEX.y + 0.5) * 1.2, 0.0, 1.0);
	float local_scale_x = max(length(MODEL_MATRIX[0].xyz), 0.001);
	float local_scale_z = max(length(MODEL_MATRIX[2].xyz), 0.001);
	VERTEX.x += sin(TIME * 1.1 + world_position.x * 1.7 + world_position.z) * 0.025 * tip_weight / local_scale_x;
	VERTEX.z += cos(TIME * 0.85 + world_position.z * 1.5 + world_position.x) * 0.025 * tip_weight / local_scale_z;
}

void fragment() {
	ALBEDO = leaf_color.rgb;
	ROUGHNESS = 0.96;
}
