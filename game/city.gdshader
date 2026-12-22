shader_type spatial;
// Palazzi della citta': un cubo per edificio, finestre disegnate dalle misure reali.
varying vec3 p;
varying vec3 sz;
varying vec3 nl;
varying float id;

float hash(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	sz = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	p = (VERTEX + 0.5) * sz;
	nl = NORMAL;
	id = float(INSTANCE_ID);
}

float band(float x, float a, float b, float w) {   // 1 fra a e b, con bordo largo w
	return smoothstep(a - w, a + w, x) - smoothstep(b - w, b + w, x);
}

void fragment() {
	vec3 wall = COLOR.rgb;
	float glassy = step(0.75, COLOR.a);
	float plain = step(0.25, COLOR.a) * (1.0 - glassy);
	float up = step(0.5, abs(nl.y));
	vec2 uv = abs(nl.x) > 0.5 ? p.zy : p.xy;
	float wide = abs(nl.x) > 0.5 ? sz.z : sz.x;
	vec2 cell = vec2(wide / max(1.0, floor(wide / mix(3.1, 1.6, glassy))), 3.4);
	vec2 g = uv / cell;
	vec2 f = fract(g);
	vec2 w = fwidth(g);
	vec2 ww = clamp(w, 0.004, 0.5);
	float hw = 0.16 + 0.14 * fract(id * 0.377);       // finestre diverse da un palazzo all'altro
	float hh = 0.20 + 0.10 * fract(id * 0.613);
	float win = mix(band(f.x, hw, 1.0 - hw, ww.x) * band(f.y, hh, 0.82, ww.y), band(f.x, 0.05, 0.95, ww.x) * band(f.y, 0.20, 0.98, ww.y), glassy);
	float mean = mix(0.30, 0.70, glassy);
	win = mix(win, mean, smoothstep(0.35, 0.9, max(w.x, w.y)));
	win *= 1.0 - plain;
	win *= 1.0 - smoothstep(sz.y - 1.3, sz.y - 1.2, uv.y);
	float rnd = hash(floor(g) + id);
	vec3 glass = mix(vec3(0.045, 0.06, 0.075), vec3(0.16, 0.17, 0.16), step(0.82, rnd) * (1.0 - glassy));
	vec3 roof = vec3(0.30, 0.29, 0.28) * (0.8 + 0.3 * hash(vec2(id, 3.0)));
	float edge = min(min(p.x, sz.x - p.x), min(p.z, sz.z - p.z));
	roof = mix(wall * 0.9, roof, smoothstep(0.35, 0.45, edge));
	vec3 side = wall * (0.92 + 0.08 * hash(floor(g.yy)));
	float near = 1.0 - smoothstep(0.05, 0.25, max(w.x, w.y));
	side *= 1.0 - 0.22 * near * (1.0 - glassy) * band(f.y, 0.94, 0.985, ww.y);                                            // marcapiano
	side *= 1.0 + 0.30 * near * (1.0 - glassy) * (1.0 - plain) * band(f.x, hw - 0.04, 1.04 - hw, ww.x) * band(f.y, hh - 0.05, hh, ww.y);   // davanzale
	side = mix(side, glass, win);
	side = mix(side, wall * 0.35, near * win * (1.0 - glassy) * band(f.x, 0.485, 0.515, ww.x));                            // montante
	side *= mix(0.55, 1.0, smoothstep(0.0, 14.0, p.y));   // la base sta nell'ombra delle strade
	ALBEDO = mix(side, roof, up);
	ROUGHNESS = mix(mix(0.88, 0.10, win), 0.95, up);
	METALLIC = mix(win * mix(0.25, 0.75, glassy), 0.0, up);
	SPECULAR = 0.5;
}
