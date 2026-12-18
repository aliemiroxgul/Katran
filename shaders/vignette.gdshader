shader_type canvas_item;

// Kenar karartma + ince film greni. Tek renk paletini bozmaz.
uniform float strength : hint_range(0.0, 1.0) = 0.6;
uniform float grain : hint_range(0.0, 0.2) = 0.045;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV - 0.5;
	float v = smoothstep(0.32, 0.9, length(uv * vec2(1.25, 1.0)));
	float n = hash(floor(FRAGCOORD.xy) + floor(TIME * 24.0) * 17.0);
	float g = (n - 0.5) * grain;
	// karartma alfa ile, gren ise hafif açma/kapama
	COLOR = vec4(vec3(max(g, 0.0) * 4.0), clamp(v * strength + abs(g), 0.0, 1.0));
}
