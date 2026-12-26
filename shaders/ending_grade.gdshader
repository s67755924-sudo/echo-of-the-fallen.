shader_type canvas_item;
// Краски возвращаются: от серого мира к живому.

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform float colour : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec3 full = textureLod(screen_texture, SCREEN_UV, 0.0).rgb;
	float grey = dot(full, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(mix(grey * vec3(0.74, 0.72, 0.82), full, colour), 1.0);
}
