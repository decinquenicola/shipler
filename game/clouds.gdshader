shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Uno strato di nuvole: quattro piani sovrapposti danno spessore e parallasse.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float cut = 0.55;
uniform float level = 0.0;
varying vec3 w;

void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = w.xz + vec2(TIME * 6.0, 0.0);
	float n = texture(noise, p * 0.00016).r * 0.62 + texture(noise, p * 0.00061 + 0.3).r * 0.26 + texture(noise, p * 0.0027).r * 0.12;
	float d = smoothstep(cut, cut + 0.10, n);
	float dist = length(w - CAMERA_POSITION_WORLD);
	float side = CAMERA_POSITION_WORLD.y > w.y ? 1.0 : 0.0;
	vec3 lit = mix(vec3(0.62, 0.68, 0.76), vec3(1.0, 0.99, 0.97), clamp(level * 0.7 + 0.3 * (n - cut) * 8.0, 0.0, 1.0));
	ALBEDO = mix(lit * 0.82, lit * 1.25, side);
	ALPHA = d * 0.62 * smoothstep(4.0, 120.0, dist) * (1.0 - smoothstep(7000.0, 12500.0, dist));
}
