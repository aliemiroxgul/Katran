shader_type canvas_item;

// Katran'ın boyalı karelerine canlılık: ısındıkça titreşim ve aşağı akma, parlak gözler HDR.
uniform float heat : hint_range(0.0, 1.0) = 0.0;
uniform float liquid : hint_range(0.0, 1.0) = 0.0;
uniform float rim_px = 7.0;
uniform float rim_value = 0.62;
// Ak: Katran'ın negatifi (beyaz, ışıkla yaşayan). don: karanlıkta tutan kırağı.
uniform float ak : hint_range(0.0, 1.0) = 0.0;
uniform float don : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float w = heat * 0.006 + liquid * 0.01;
	uv.x += sin(uv.y * 38.0 + TIME * 4.0) * w;
	uv.y -= max(0.0, sin(uv.x * 52.0 + TIME * 1.3)) * heat * 0.012;
	vec4 c = texture(TEXTURE, uv) * COLOR;
	// iç kenar ışığı: siluet karanlık zeminde okunsun (bkz. referans çizimlerdeki ince açık kontur)
	vec2 px = TEXTURE_PIXEL_SIZE * rim_px;
	float amin = min(min(texture(TEXTURE, uv + vec2(px.x, 0.0)).a, texture(TEXTURE, uv - vec2(px.x, 0.0)).a),
					 min(texture(TEXTURE, uv + vec2(0.0, px.y)).a, texture(TEXTURE, uv - vec2(0.0, px.y)).a));
	float edge = clamp(c.a - amin, 0.0, 1.0);
	c.rgb = mix(c.rgb, vec3(rim_value + heat * 0.5), edge * 0.85);
	float lum = dot(c.rgb, vec3(0.3333));
	// gözler ve en parlak noktalar neon gibi parlasın
	c.rgb *= 1.0 + smoothstep(0.82, 0.97, lum) * 1.4;
	// ısınan yüzeyde parlaklar beyazlaşır
	c.rgb += smoothstep(0.3, 0.8, lum) * heat * 0.35;
	if (ak > 0.0) {
		// negatif: gövde porselen beyazı, kontur ve gözler koyu
		vec3 n = vec3(1.0) - clamp(c.rgb, 0.0, 1.0);
		n = n * 0.92 + 0.04;
		// kırağı kenardan içe tutar: geniş kenar bandında parlayan (HDR) buz noktaları, gövde grileşir
		vec2 px2 = TEXTURE_PIXEL_SIZE * rim_px * 3.5;
		float amin2 = min(min(texture(TEXTURE, uv + vec2(px2.x, 0.0)).a, texture(TEXTURE, uv - vec2(px2.x, 0.0)).a),
						  min(texture(TEXTURE, uv + vec2(0.0, px2.y)).a, texture(TEXTURE, uv - vec2(0.0, px2.y)).a));
		float bant = clamp(c.a - amin2, 0.0, 1.0);
		// kareler 0.2 ölçekle çizilir: 16 texel ~ 3 ekran pikseli
		float kum = fract(sin(dot(floor(UV / TEXTURE_PIXEL_SIZE / 16.0), vec2(12.9898, 78.233))) * 43758.5453);
		n = mix(n, vec3(0.5), don * 0.5);
		n = mix(n, vec3(1.25), bant * don * 0.55);
		n += step(0.8, kum) * bant * don * 1.2;
		c.rgb = mix(c.rgb, n, ak);
	}
	COLOR = c;
}
