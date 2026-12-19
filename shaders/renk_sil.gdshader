shader_type canvas_item;

// Ara sahne paneli: renk silme dalgası.
// ilerleme 0 -> resim tam renkli; 1 -> tamamen gri. Dalga "odak" noktasından (fener) halka gibi yayılır.
// Halkanın önünde soğuk beyaz bir parıltı bandı, arkasında grileşen ve hafif kararan resim.
// ters = true: renk geri gelir (dalga renk taşır).
uniform float ilerleme : hint_range(0.0, 1.0) = 0.0;
uniform vec2 odak = vec2(0.85, 0.35);
uniform float en_boy = 1.5;          // resmin genişlik / yükseklik oranı (dalga yuvarlak kalsın)
uniform bool ters = false;
uniform float doygunluk = 1.0;       // panel her zaman bu kadar renkli (gri panellerde 0 olmaz, etkisi yok)

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 d = (UV - odak) * vec2(en_boy, 1.0);
	float r = length(d);
	// dalganın kenarı biraz tırtıklı olsun: boya gibi
	float a = atan(d.y, d.x);
	float tirtik = 0.025 * sin(a * 9.0 + r * 30.0) + 0.018 * sin(a * 23.0 - r * 14.0);
	float yaricap = ilerleme * 2.2 - 0.05;
	float ic = smoothstep(yaricap + 0.02, yaricap - 0.04, r + tirtik);   // dalganın içi: 1
	float bant = exp(-pow((r + tirtik - yaricap) / 0.035, 2.0)) * step(0.001, ilerleme) * (1.0 - smoothstep(0.85, 1.0, ilerleme));
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 gri = vec3(lum) * 0.92;
	float g = ters ? 1.0 - ic : ic;
	vec3 renk = mix(c.rgb, gri, g);
	// bant: beyaz yanık, hafif kırık parlama
	renk += vec3(0.85, 0.9, 1.0) * bant * (0.7 + 0.3 * hash(floor(UV * 240.0)));
	COLOR = vec4(renk, c.a);
}
