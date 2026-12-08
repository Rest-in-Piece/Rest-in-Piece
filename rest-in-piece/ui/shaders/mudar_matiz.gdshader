// Troca de cor "de verdade" (matiz/saturação/brilho) em qualquer painel.
// Use em: nó -> CanvasItem -> Material -> New ShaderMaterial -> Shader -> este arquivo.
// O material afeta só o desenho do próprio painel (o fundo), não os filhos (textos).
shader_type canvas_item;

uniform float matiz : hint_range(-0.5, 0.5) = 0.0;
uniform float saturacao : hint_range(0.0, 2.0) = 1.0;
uniform float brilho : hint_range(0.0, 2.0) = 1.0;

vec3 rgb_para_hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv_para_rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	vec3 hsv = rgb_para_hsv(COLOR.rgb);
	hsv.x = fract(hsv.x + matiz);
	hsv.y = clamp(hsv.y * saturacao, 0.0, 1.0);
	hsv.z = clamp(hsv.z * brilho, 0.0, 1.0);
	COLOR.rgb = hsv_para_rgb(hsv);
}
