shader_type spatial;

uniform vec4 wood_joint : source_color = vec4(0.48, 0.32, 0.22, 1.0);
uniform vec4 tile_grout : source_color = vec4(0.78, 0.72, 0.60, 1.0);
uniform float tile_saturation : hint_range(0.0, 1.0) = 0.62;
uniform float tile_contrast : hint_range(0.5, 1.2) = 0.86;
uniform sampler2D hydraulic_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D parquet_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D botanical_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec2 floor_pos;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ellipse_sdf(vec2 p, vec2 center, vec2 radius) {
	return (length((p - center) / radius) - 1.0) * min(radius.x, radius.y);
}

// Afternoon light from the shop windows falls softly across the glazed tiles.
float window_light(vec2 pos) {
	float depth = pos.y - 2.0;
	float projected_x = pos.x - depth * 0.40;
	float pane_x = abs(abs(projected_x - 6.5) - 3.82);
	float softness = 0.12 + 0.05 * max(depth, 0.0);
	float span = 1.0 - smoothstep(1.42 - softness, 1.42 + softness, pane_x);
	float divider = abs(fract(pane_x / 0.75 + 0.5) - 0.5) * 0.75;
	float mullions = smoothstep(0.01, softness * 1.4, divider);
	float hem = 2.55 + 0.09 * sin(TIME * 1.5 + projected_x * 1.8);
	float opening = smoothstep(-0.18, 0.12, depth) * (1.0 - smoothstep(hem, hem + 0.24, depth));
	float shadow = span * opening * mix(0.42, 1.0, mullions) * smoothstep(0.01, 0.16, abs(depth - 1.0));
	return shadow;
}

float leaf_cluster_shadow(vec2 pos, vec2 tree_center, float seed) {
	vec2 rel = pos - tree_center;
	float canopy = 1.0 - smoothstep(2.5, 4.8, length(rel));
	vec2 q = rel * 2.2;
	vec2 cell = floor(q);
	vec2 leaf_p = fract(q) - 0.5;
	float chance = hash21(cell + vec2(seed, seed * 1.7));
	vec2 jitter = (vec2(hash21(cell + vec2(seed + 7.1)), hash21(cell + vec2(seed + 19.3))) - 0.5) * 0.40;
	float angle = (hash21(cell + vec2(seed * 2.3)) - 0.5) * 3.14159;
	mat2 rotate_leaf = mat2(vec2(cos(angle), -sin(angle)), vec2(sin(angle), cos(angle)));
	float leaf_sdf = ellipse_sdf(rotate_leaf * (leaf_p - jitter), vec2(0.0), vec2(0.39, 0.145));
	float edge_aa = max(fwidth(leaf_p.x), fwidth(leaf_p.y));
	float leaf = (1.0 - smoothstep(-edge_aa, edge_aa, leaf_sdf)) * step(0.28, chance);
	float dapple = sin(rel.x * 1.7 + sin(rel.y * 2.1)) * sin(rel.y * 1.55 - rel.x * 0.8);
	return canopy * (0.10 + leaf * 0.82 + max(dapple, 0.0) * 0.08);
}

float contact_shadow_box(vec2 pos, vec2 center, vec2 half_size, float strength, float margin) {
	vec2 q = abs(pos - center) - half_size;
	float distance_to_box = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0);
	float under_object = 1.0 - smoothstep(-0.12, 0.035, distance_to_box);
	float halo = 1.0 - smoothstep(0.0, margin, max(distance_to_box, 0.0));
	return max(under_object, halo * 0.62) * strength;
}

float contact_shadow_table(vec2 pos, vec2 center, float radius, float strength, float margin) {
	float distance_to_table = length(pos - center) - radius;
	float under_object = 1.0 - smoothstep(-0.10, 0.025, distance_to_table);
	float halo = 1.0 - smoothstep(0.0, margin, max(distance_to_table, 0.0));
	return max(under_object, halo * 0.62) * strength;
}

vec3 hydraulic_tile(vec2 pos, out float joint_ao) {
	// The hand-painted 2x2 tile texture repeats every 2.6 m in world space.
	vec2 uv = pos / 2.6;
	vec3 painted = texture(hydraulic_texture, uv).rgb;
	float luminance = dot(painted, vec3(0.2126, 0.7152, 0.0722));
	vec3 surface = mix(vec3(luminance), painted, tile_saturation);
	surface = (surface - vec3(0.20)) * tile_contrast + vec3(0.20);
	surface *= vec3(0.99, 1.01, 1.0);
	// Hide the non-matching outer pixels of the 2x2 block under a fine mortar joint.
	vec2 block_edge = min(fract(uv), 1.0 - fract(uv));
	float seam = 1.0 - smoothstep(0.0025, 0.0055, min(block_edge.x, block_edge.y));
	surface = mix(surface, tile_grout.rgb, seam);
	float glaze = sin(pos.x * 1.4 + sin(pos.y * 1.1)) * sin(pos.y * 1.3 + pos.x * 0.47);
	joint_ao = mix(0.98, 0.90, seam);
	return surface * (0.996 + glaze * 0.008);
}

vec3 botanical_border(vec2 pos) {
	vec2 uv = vec2(pos.x / 13.0, (pos.y - 6.05) / 0.86);
	return texture(botanical_texture, uv).rgb;
}

vec3 herringbone_floor(vec2 pos, out float joint_ao) {
	const float board_width = 0.17;
	const float board_length = 0.85;
	const float board_cells = 5.0;
	// Rotate the alternating horizontal/vertical bond so the parquet runs at 45°.
	vec2 q = pos - vec2(6.5, 6.91);
	const float diagonal = 0.70710678;
	q = vec2(q.x * diagonal + q.y * diagonal, -q.x * diagonal + q.y * diagonal);
	vec2 g = q / board_width;
	vec2 cell = floor(g);
	vec2 local = fract(g);
	float sum = cell.x + cell.y;
	float sequence = mod(sum, board_cells * 2.0);
	float horizontal = sequence < board_cells ? 1.0 : 0.0;
	float along;
	float across;
	vec2 plank_id;
	if (horizontal > 0.5) {
		along = (sequence + local.x) * board_width;
		across = local.y * board_width;
		plank_id = vec2(floor(sum / (board_cells * 2.0)), cell.y);
	} else {
		along = (sequence - board_cells + local.y) * board_width;
		across = local.x * board_width;
		plank_id = vec2(cell.x, floor(sum / (board_cells * 2.0)));
	}
	float variation = hash21(plank_id);
	vec2 grain_uv = vec2(along / board_length, across / board_width);
	grain_uv += vec2(hash21(plank_id + vec2(8.8)), hash21(plank_id + vec2(17.4)));
	vec3 surface = texture(parquet_texture, grain_uv).rgb;
	surface *= mix(vec3(0.94, 0.92, 0.89), vec3(1.05, 1.04, 1.0), variation);
	float edge_distance = min(min(across, board_width - across), min(along, board_length - along));
	float aa = max(fwidth(pos.x), fwidth(pos.y));
	float joint = 1.0 - smoothstep(0.004 - aa, 0.010 + aa, edge_distance);
	surface *= mix(0.97, 1.0, smoothstep(0.004, 0.025, edge_distance));
	surface = mix(surface, wood_joint.rgb, joint * 0.34);
	joint_ao = mix(0.96, 1.0, smoothstep(0.0, 0.025, edge_distance));
	return surface;
}

void vertex() {
	floor_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec3 surface;
	float joint_ao;
	if (floor_pos.y < 6.05) {
		surface = hydraulic_tile(floor_pos, joint_ao);
	} else if (floor_pos.y < 6.91) {
		surface = botanical_border(floor_pos);
		joint_ao = 0.96;
	} else {
		surface = herringbone_floor(floor_pos, joint_ao);
	}
	float sunlight = window_light(floor_pos);
	float leaf_shadow = max(leaf_cluster_shadow(floor_pos, vec2(-1.1, 1.4), 1.3),
		max(leaf_cluster_shadow(floor_pos, vec2(14.1, 2.6), 3.7),
			leaf_cluster_shadow(floor_pos, vec2(8.4, 10.5), 5.9))) * 0.24;
	float contact_shadow = max(contact_shadow_box(floor_pos, vec2(6.5, 5.5), vec2(1.5, 0.5), 0.24, 0.28),
		max(contact_shadow_table(floor_pos, vec2(3.5, 7.5), 0.43, 0.21, 0.24),
			contact_shadow_table(floor_pos, vec2(9.5, 7.5), 0.43, 0.21, 0.24)));
	// Low, soft plinth shadows pin the long counter boxes to the floor.
	contact_shadow = max(contact_shadow, contact_shadow_box(floor_pos, vec2(6.5, 1.55), vec2(5.35, 0.45), 0.17, 0.22));
	contact_shadow = max(contact_shadow, contact_shadow_box(floor_pos, vec2(1.30, 4.7), vec2(0.48, 2.25), 0.15, 0.20));
	contact_shadow = max(contact_shadow, contact_shadow_box(floor_pos, vec2(11.70, 4.7), vec2(0.48, 2.25), 0.15, 0.20));
	ALBEDO = surface * mix(vec3(0.96, 0.96, 0.93), vec3(1.045, 1.025, 0.995), sunlight) * (1.0 - leaf_shadow) * (1.0 - contact_shadow);
	ROUGHNESS = 0.85;
	SPECULAR = 0.24;
	AO = joint_ao;
}
