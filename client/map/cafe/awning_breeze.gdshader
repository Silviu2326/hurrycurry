shader_type spatial;
render_mode cull_disabled;

uniform vec4 striped_linen : source_color = vec4(0.71, 0.25, 0.19, 1.0);
uniform vec4 natural_linen : source_color = vec4(0.99, 0.91, 0.77, 1.0);

void vertex() {
    vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    float loose_cloth = smoothstep(0.10, 0.96, UV.y);
    float breeze = sin(TIME * 1.27 + world_pos.x * 1.7);
    VERTEX.z += loose_cloth * breeze * 0.035;
    VERTEX.y += loose_cloth * breeze * 0.026;
}

void fragment() {
    float panel = min(UV.x, 0.99999) * 9.0;
    vec3 color = mix(striped_linen.rgb, natural_linen.rgb, mod(floor(panel), 2.0));
    float edge = min(fract(panel), 1.0 - fract(panel));
    float seam = 1.0 - smoothstep(0.004, 0.019 + fwidth(panel), edge);
    float hem = 1.0 - smoothstep(0.002, 0.010 + fwidth(UV.y), abs(UV.y - 0.946));
    float stitches = smoothstep(0.44, 0.68, sin(panel * 64.0)) * hem;
    float weave = sin(panel * 76.0) * sin(UV.y * 101.0);
    color *= 0.94 + 0.045 * cos(6.283 * (panel - 0.5)) + 0.012 * weave;
    ALBEDO = mix(color * (1.0 - 0.15 * seam), natural_linen.rgb, stitches * 0.28);
    ROUGHNESS = 0.88;
}
