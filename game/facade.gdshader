shader_type spatial;
// Vetrata esterna: ogni lastra e' montata con un'inclinazione appena diversa, come nelle facciate vere.
varying vec3 w;
float hash(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float along = abs(n.x) > 0.5 ? w.z - 1.3 : w.x - 1.65;
	vec2 id = floor(vec2(along / 1.5437, w.y / 3.5));
	float a = hash(id);
	float b = hash(id + 7.3);
	vec3 t = vec3(a - 0.5, (b - 0.5) * 0.6, hash(id + 3.1) - 0.5) * 0.030;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + t), 0.0)).xyz);
	float blind = step(0.86, hash(id + 19.0));            // qualche tenda abbassata
	float bh = fract(w.y / 3.5) * 3.5;
	blind *= step(1.0 + 1.6 * b, bh);
	ALBEDO = mix(vec3(0.33, 0.42, 0.50) * (0.90 + 0.16 * a), vec3(0.46, 0.47, 0.46), blind * 0.6);
	METALLIC = mix(0.92, 0.35, blind);
	ROUGHNESS = mix(0.04, 0.22, blind);
	SPECULAR = 0.6;
}
