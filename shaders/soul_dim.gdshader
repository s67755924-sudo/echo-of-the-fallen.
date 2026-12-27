shader_type canvas_item;
// The price of the light: for a moment the world turns grey, dim and blurry.
// "haze" is the same greyness without the blur, for when the world stays grey.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float haze : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 sharp = textureLod(screen_texture, SCREEN_UV, 0.0).rgb;
	vec3 soft = textureLod(screen_texture, SCREEN_UV, 2.2 * strength).rgb;
	vec3 colour = mix(sharp, soft, strength);
	float amount = max(strength, haze);
	float grey = dot(colour, vec3(0.299, 0.587, 0.114));
	colour = mix(colour, vec3(grey) * vec3(0.92, 0.9, 1.0), amount * 0.85);
	float edge = smoothstep(0.25, 0.8, distance(SCREEN_UV, vec2(0.5)));
	colour *= 1.0 - amount * (0.3 + 0.55 * edge);
	COLOR = vec4(colour, 1.0);
}
