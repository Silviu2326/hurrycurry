shader_type spatial;

uniform sampler2D expressions : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 honey : source_color = vec4(0.76, 0.455, 0.225, 1.0);
instance uniform float blink : hint_range(0.0, 1.0) = 0.0;
instance uniform float smile : hint_range(0.0, 1.0) = 0.0;

varying vec3 head_normal;

void vertex() {
    head_normal = normalize(VERTEX);
    vec2 muzzle = (head_normal.xy - vec2(0.0, -0.115)) / vec2(0.39, 0.235);
    float front = smoothstep(0.3, 0.75, head_normal.z);
    float snout = exp(-dot(muzzle, muzzle)) * front;
    VERTEX.z += 0.078 * snout;
    NORMAL = normalize(NORMAL + vec3(muzzle.x * 0.49, muzzle.y * 0.65, 0.0) * snout);
}

void fragment() {
    vec3 n = normalize(head_normal);
    vec2 face_uv = clamp(vec2(n.x, -n.y) * 0.5 + 0.5, vec2(0.002), vec2(0.998));
    vec2 uv = vec2(face_uv.x / 3.0, face_uv.y);
    vec4 open_face = texture(expressions, uv);
    vec4 closed_face = texture(expressions, uv + vec2(1.0 / 3.0, 0.0));
    vec4 happy_face = texture(expressions, uv + vec2(2.0 / 3.0, 0.0));
    vec4 face = mix(mix(open_face, closed_face, blink), happy_face, smile);
    float front = smoothstep(0.08, 0.48, n.z);
    float nap = 0.98 + 0.02 * sin(n.y * 36.0 + n.z * 16.0) * sin(n.x * 47.0);
    ALBEDO = mix(honey.rgb * nap, face.rgb, face.a * front);
    ROUGHNESS = 0.93;
    SPECULAR = 0.24;
}
