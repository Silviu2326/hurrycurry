shader_type spatial;
render_mode cull_disabled;

void vertex() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float tip = smoothstep(-2.4, 1.4, VERTEX.x);
	float breeze = sin(TIME * 0.78 + world_pos.z * 1.2);
	VERTEX.z += tip * (0.058 * breeze + 0.021 * sin(TIME * 1.51 + world_pos.x * 1.7));
}
