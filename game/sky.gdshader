shader_type sky;
// Cielo sereno; salendo di quota diventa piu' scuro e l'orizzonte si abbassa.
uniform float alt : hint_range(0.0, 1.0) = 0.0;
uniform vec3 sun_dir = vec3(0.7, 0.55, -0.4);

void sky() {
	vec3 d = normalize(EYEDIR);
	float y = d.y + alt * 0.06;
	float t = clamp(y, 0.0, 1.0);
	vec3 zen = mix(vec3(0.115, 0.27, 0.62), vec3(0.022, 0.075, 0.30), alt);
	vec3 hor = mix(vec3(0.62, 0.74, 0.86), vec3(0.50, 0.68, 0.88), alt);
	vec3 c = mix(hor, zen, pow(t, 0.42));
	c = mix(c, hor * 0.86, smoothstep(0.0, -0.12, y));
	float s = max(dot(d, normalize(sun_dir)), 0.0);
	c += vec3(1.0, 0.86, 0.62) * (pow(s, 6.0) * 0.12 + pow(s, 90.0) * 0.35);
	if (!AT_CUBEMAP_PASS) c += vec3(1.0, 0.95, 0.85) * smoothstep(0.99985, 0.99993, s) * 30.0;
	COLOR = c;
}
