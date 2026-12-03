shader_type canvas_item;
// Escurecimento do tutorial: retângulo de tela cheia com um furo de cantos
// arredondados (raio 28 px) sobre a região destacada. furo = (x, y, largura, altura).
// Largura 0 = escurece a tela inteira, sem furo.

uniform vec4 cor : source_color = vec4(0.07, 0.04, 0.024, 0.62);
uniform vec4 furo = vec4(0.0, 0.0, 0.0, 0.0);
uniform float raio = 28.0;
uniform vec2 tela = vec2(1280.0, 720.0);

void fragment() {
	vec2 p = UV * tela;
	float a = 1.0;
	if (furo.z > 0.0) {
		vec2 meio = furo.xy + furo.zw * 0.5;
		vec2 q = abs(p - meio) - furo.zw * 0.5 + vec2(raio);
		float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - raio;
		a = smoothstep(-1.0, 1.0, d);
	}
	COLOR = vec4(cor.rgb, cor.a * a);
}
