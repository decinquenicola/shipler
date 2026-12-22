shader_type spatial;
render_mode shadows_disabled;
// Terreno: strade a scacchiera attorno alla torre, fiume, poi campi fino all'orizzonte.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 w;

void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float line(float d, float h, float aa) { return 1.0 - smoothstep(h - aa, h + aa, abs(d)); }

void fragment() {
	vec2 p = w.xz;
	vec2 cell = vec2(138.0, 112.0);
	vec2 q = mod(p - vec2(0.0, 13.0), cell) - cell * 0.5;   // 0 al centro della strada
	vec2 aa = clamp(fwidth(p), vec2(0.02), vec2(30.0));
	float a = max(aa.x, aa.y);
	float n = texture(noise, p * 0.0007).r;
	float n2 = texture(noise, p * 0.011).r;
	float r = length(p);
	float town = 1.0 - smoothstep(3000.0, 3500.0, r + n * 500.0);
	float road = max(line(q.x, 7.0, a), line(q.y, 7.0, a));
	float walk = max(line(q.x, 9.5, a), line(q.y, 9.5, a));
	float fine = 1.0 - smoothstep(0.05, 0.35, a);
	float cross_ = min(abs(q.x), abs(q.y));
	float mark = 0.0;
	if (abs(q.y) > 11.0) mark = max(mark, line(q.x, 0.08, a) * step(0.5, fract(p.y / 6.0)));
	if (abs(q.x) > 11.0) mark = max(mark, line(q.y, 0.08, a) * step(0.5, fract(p.x / 6.0)));
	if (abs(q.y) > 8.0 && abs(q.y) < 11.0) mark = max(mark, line(q.x, 6.5, a) * step(0.5, fract(p.x / 1.1)));
	if (abs(q.x) > 8.0 && abs(q.x) < 11.0) mark = max(mark, line(q.y, 6.5, a) * step(0.5, fract(p.y / 1.1)));
	vec3 block = mix(vec3(0.27, 0.26, 0.24), vec3(0.14, 0.20, 0.08), smoothstep(0.42, 0.62, n2));
	vec3 col = mix(block, vec3(0.33, 0.32, 0.31), walk);
	col = mix(col, vec3(0.065, 0.066, 0.07) * (0.85 + 0.3 * n2), road);
	col = mix(col, vec3(0.62), mark * fine * road);
	vec2 fc = floor(p / vec2(410.0, 300.0) + n * 0.8);
	float h = fract(sin(dot(fc, vec2(12.99, 78.23))) * 43758.5);
	vec3 field = mix(mix(vec3(0.13, 0.19, 0.06), vec3(0.34, 0.30, 0.14), step(0.62, h)), vec3(0.05, 0.10, 0.03), step(0.80, h));
	col = mix(field * (0.75 + 0.5 * n2), col, town);
	float rv = abs(p.x + p.y * 0.25 - 620.0 + 130.0 * sin(p.y * 0.0021)) - 95.0;
	float water = 1.0 - smoothstep(-a - 0.5, a + 0.5, rv);
	float bank = (1.0 - smoothstep(8.0, 10.0 + a, rv)) * (1.0 - water);
	col = mix(col, vec3(0.30, 0.29, 0.27), bank);
	col = mix(col, vec3(0.025, 0.06, 0.075), water);
	ALBEDO = col;
	ROUGHNESS = mix(0.95, 0.10, water);
	SPECULAR = mix(0.3, 0.6, water);
}
