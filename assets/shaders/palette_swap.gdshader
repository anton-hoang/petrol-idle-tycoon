shader_type canvas_item;
// Simple 2-color palette swap shader for pixel-art vehicle color variants.
// Key colors on base vehicle sprites:
//   key_primary = #c93a3a (0.788, 0.227, 0.227)
//   key_shade   = #8a2222 (0.541, 0.133, 0.133)

uniform vec4 key_primary : source_color = vec4(0.788235, 0.227451, 0.227451, 1.0);
uniform vec4 key_shade : source_color = vec4(0.541176, 0.133333, 0.133333, 1.0);
uniform vec4 target_primary : source_color = vec4(0.788235, 0.227451, 0.227451, 1.0);
uniform vec4 target_shade : source_color = vec4(0.541176, 0.133333, 0.133333, 1.0);
uniform float tolerance : hint_range(0.01, 0.2) = 0.04;

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	if (col.a > 0.01) {
		if (distance(col.rgb, key_primary.rgb) < tolerance) {
			col.rgb = target_primary.rgb;
		} else if (distance(col.rgb, key_shade.rgb) < tolerance) {
			col.rgb = target_shade.rgb;
		}
	}
	COLOR = col * COLOR;
}
