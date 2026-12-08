shader_type canvas_item;

uniform vec3 background_key : source_color = vec3(1.0, 0.91, 0.98);
uniform float key_softness = 0.20;

void fragment() {
	vec4 logo = texture(TEXTURE, UV) * COLOR;
	float separation = distance(logo.rgb, background_key);
	logo.a *= smoothstep(key_softness, key_softness + 0.26, separation);
	COLOR = logo;
}
