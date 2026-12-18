shader_type canvas_item;

// Prosedürel yağmur: damlalar CPU'da tek tek taşınmaz, her piksel kendi sütununa düşen damlayı hesaplar.
// Uzay dünya pikseli (düğüm orijinde). Lamba konisinden geçen damla parlar, şimşekte tüm yağmur aydınlanır.
uniform float speed = 1300.0;
uniform float wind = 0.16;          // her 1 piksel düşüşte x kayması
uniform float streak = 20.0;
uniform float col_w = 10.0;         // sütun genişliği (piksel): küçüldükçe sıklaşır
uniform float density : hint_range(0.0, 1.0) = 0.35;
uniform float shade = 0.45;
uniform float alpha = 0.22;
uniform float line_w = 1.0;
uniform float flash = 0.0;
uniform int lamp_n = 0;
uniform vec4 lamps_a[8];            // konum.x, konum.y, açı, yarım açıklık
uniform vec4 lamps_b[8];            // boy, parlaklık

varying vec2 wp;

void vertex() {
	wp = VERTEX;
}

float h1(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float h2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float x = wp.x - wind * wp.y;               // eğik sütunlar
	float ci = floor(x / col_w);
	float r1 = h1(ci);
	float r2 = h1(ci + 31.7);
	float r3 = h1(ci + 73.1);
	float cx = (ci + 0.2 + 0.6 * r3) * col_w;
	float wmask = 1.0 - smoothstep(line_w * 0.5, line_w * 0.5 + 0.8, abs(x - cx));
	if (wmask <= 0.0) {
		discard;
	}
	float period = mix(220.0, 480.0, r2);
	float t = TIME * speed * mix(0.85, 1.15, r1) + r1 * 997.0 - wp.y;
	float cell = floor(t / period);
	if (h2(vec2(ci, cell)) > density) {
		discard;
	}
	float len = streak * mix(0.8, 1.2, r2);
	float ph = t - cell * period;               // 0: damlanın başı
	if (ph > len) {
		discard;
	}
	float tail = 1.0 - ph / len;

	float lit = 0.0;
	for (int i = 0; i < lamp_n; i++) {
		vec2 d = wp - lamps_a[i].xy;
		float dist = length(d);
		float ln = lamps_b[i].x;
		if (dist < ln && dist > 1.0) {
			float half_a = lamps_a[i].w;
			float da = abs(mod(atan(d.y, d.x) - lamps_a[i].z + PI, 2.0 * PI) - PI);
			lit += lamps_b[i].y * (1.0 - dist / ln) * (1.0 - smoothstep(half_a * 0.6, half_a, da));
		}
	}
	float v = shade + lit * 1.3 + flash * 0.6;
	float a = (alpha + lit * 0.45 + flash * 0.3) * tail * wmask;
	COLOR = vec4(vec3(v), clamp(a, 0.0, 1.0));
}
