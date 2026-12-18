shader_type canvas_item;

// Yavaş sürüklenen gri sis / pus. Gürültü önceden üretilmiş dokudan okunur (piksel başına 2 örnek):
// prosedürel fbm'e göre çok ucuz. Dünya pikselinde: kamera kaydıkça sis yerinde kalır.
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec2 size = vec2(1000.0, 200.0);
uniform float density : hint_range(0.0, 1.0) = 0.3;
uniform float value = 0.6;
uniform float scale = 0.004;
uniform vec2 drift = vec2(14.0, 0.0);      // piksel / sn
uniform float fade_top : hint_range(0.0, 1.0) = 0.7;
uniform float fade_bottom : hint_range(0.0, 1.0) = 0.1;
uniform float fade_sides = 60.0;           // piksel
uniform float flash = 0.0;                 // şimşek anında pus aydınlanır

varying vec2 lp;

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec2 uv = lp / size;
	vec2 p = (lp - drift * TIME) * scale * 0.35;
	float n1 = texture(noise_tex, p * vec2(0.6, 1.0)).r;
	float n2 = texture(noise_tex, p * 1.9 + vec2(TIME * 0.011, -TIME * 0.007) + 0.37).r;
	float f = smoothstep(0.38, 0.8, n1 * 0.6 + n2 * 0.4);
	float m = smoothstep(0.0, max(fade_top, 0.001), uv.y) * smoothstep(1.0, 1.0 - max(fade_bottom, 0.001), uv.y);
	m *= smoothstep(0.0, fade_sides, lp.x) * smoothstep(size.x, size.x - fade_sides, lp.x);
	float a = f * density * m;
	COLOR = vec4(vec3(value + flash * 0.6), a * (1.0 + flash * 1.5));
}
