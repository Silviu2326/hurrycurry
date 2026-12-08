shader_type spatial;
varying vec2 weave;

void vertex() {
	weave = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz * 9.5;
}

void fragment() {
	vec2 width = max(fwidth(weave), vec2(0.01));
	vec2 bars = smoothstep(vec2(0.26) - width, vec2(0.26) + width, abs(fract(weave) - 0.5));
	ALBEDO = mix(vec3(0.91, 0.78, 0.58), vec3(0.46, 0.13, 0.10), (bars.x + bars.y) * 0.43);
	ROUGHNESS = 0.98;
}
