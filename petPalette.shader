shader_type canvas_item;

// petPalettes.png: una fila por genebaz (melonPalettes.png: una por tipo de melon), 5 tonos cada una (borde, sombra, base, luz, brillo).
// Los sprites se dibujan con la fila 0 y aca se cambian por los de "row".
uniform sampler2D palettes;
uniform int row = 0;
uniform float rows = 3.0;

const float TONES = 5.0;

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	for (int i = 0; i < 5; i++) {
		float x = (float(i) + 0.5) / TONES;
		vec3 from = texture(palettes, vec2(x, 0.5 / rows)).rgb;
		if (distance(color.rgb, from) < 0.01) {
			color.rgb = texture(palettes, vec2(x, (float(row) + 0.5) / rows)).rgb;
			break;
		}
	}
	COLOR = color;
}
