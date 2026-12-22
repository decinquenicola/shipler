shader_type spatial;
// Fune a trefoli: la trama scorre con il movimento reale.
instance uniform float len = 1.0;
instance uniform float travel = 0.0;
instance uniform float radius = 0.0055;
uniform vec3 col : source_color = vec3(0.40, 0.385, 0.36);
uniform float strands = 7.0;
varying float vl;
void vertex() { vl = UV.y * len; }
void fragment() {
	float p = fract(UV.x * strands + (vl + travel) * 14.0);
	float h = sin(p * 3.14159);
	float w = 0.5 + 0.5 * sin((UV.x * strands * 6.0 - (vl + travel) * 160.0));
	float far = clamp(length(VERTEX) * 0.35 - 0.6, 0.0, 1.0);
	float k = mix(mix(0.25, 1.0, h) * mix(0.8, 1.0, w), 0.68, far);
	ALBEDO = col * k;
	METALLIC = 0.85;
	ROUGHNESS = mix(0.62, 0.42, h);
	SPECULAR = 0.5;
}
