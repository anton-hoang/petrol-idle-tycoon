shader_type canvas_item;
// 2-color palette swap + optional road-dust (clean/dirty variant) shader for 3/4 vehicles.
// Key colors on base vehicle sprites:
//   key_primary = #c74242 (0.780392, 0.258824, 0.258824)
//   key_shade   = #85262c (0.521569, 0.149020, 0.172549)

uniform vec4 key_primary : source_color = vec4(0.780392, 0.258824, 0.258824, 1.0);
uniform vec4 key_shade : source_color = vec4(0.521569, 0.149020, 0.172549, 1.0);
uniform vec4 target_primary : source_color = vec4(0.780392, 0.258824, 0.258824, 1.0);
uniform vec4 target_shade : source_color = vec4(0.521569, 0.149020, 0.172549, 1.0);
uniform float tolerance : hint_range(0.01, 0.2) = 0.05;
uniform float dirt_amount : hint_range(0.0, 0.45) = 0.0;

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	if (col.a > 0.01) {
		if (distance(col.rgb, key_primary.rgb) < tolerance) {
			col.rgb = target_primary.rgb;
		} else if (distance(col.rgb, key_shade.rgb) < tolerance) {
			col.rgb = target_shade.rgb;
		}
		// Subtle warm road dust along lower body (UV.y > 0.58) for dirty vehicle variants
		if (dirt_amount > 0.01 && UV.y > 0.58 && UV.y < 0.88) {
			float dust_factor = smoothstep(0.58, 0.85, UV.y) * dirt_amount;
			col.rgb = mix(col.rgb, vec3(0.56, 0.47, 0.37), dust_factor);
		}
	}
	COLOR = col * COLOR;
}
