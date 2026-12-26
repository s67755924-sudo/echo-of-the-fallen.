shader_type canvas_item;
// Ветер в финальной картине: кроны, волосы, плащ и дыхание героя.
// Картинки weights и weights2 говорят, что и насколько сильно качается.

uniform sampler2D weights : filter_linear, repeat_disable; // R листва, G волосы, B плащ
uniform sampler2D weights2 : filter_linear, repeat_disable; // R дыхание, G разброс фаз
uniform float clock = 0.0; // секунды внутри круга в 12 секунд
uniform vec2 picture_size = vec2(1672.0, 940.0);

void fragment() {
	// Все частоты целые, поэтому круг замыкается без скачка.
	float w = clock * TAU / 12.0;
	vec3 m = texture(weights, UV).rgb;
	vec2 m2 = texture(weights2, UV).rg;
	vec2 p = UV * picture_size;
	float phase = m2.g * TAU * 3.0;
	float gust = 0.8 + 0.2 * sin(2.0 * w - p.x * 0.004);

	vec2 offset = vec2(0.0);
	offset.x += m.r * 3.4 * gust * (0.75 * sin(5.0 * w + phase) + 0.35 * sin(11.0 * w + 1.7 * phase));
	offset.y += m.r * 1.5 * gust * sin(7.0 * w + 1.3 * phase);
	offset.x += m.g * 3.6 * gust * sin(8.0 * w - p.y * 0.10 + p.x * 0.03);
	offset.y += m.g * 2.0 * sin(6.0 * w - p.x * 0.09);
	offset.x += m.b * 2.8 * gust * sin(5.0 * w - p.y * 0.05);
	offset.y += m.b * 1.6 * sin(6.0 * w - p.x * 0.06);
	offset.y += m2.r * 1.4 * sin(3.0 * w);

	COLOR = texture(TEXTURE, UV - offset / picture_size);
}
