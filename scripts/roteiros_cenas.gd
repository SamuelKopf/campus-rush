extends RefCounted
## Roteiros das cenas animadas. Cada cena é uma lista de passos que
## cena_animada.gd executa em ordem:
##   ["fundo", "escritorio" | "rua" | "campus", fase_do_cenario]
##   ["titulo", "Anos 60", "linha 1", "linha 2"]        cartão histórico
##   ["ator", id, personagem, x, pose, "Nome no balão"]  aparece parado
##   ["entra", id, personagem, de_x, ate_x, pose, "Nome"] entra andando
##   ["anda", id, ate_x]    ["pose", id, pose]    ["sai", id, ate_x]
##   ["fala", id, "texto"]                               balão de fala
##   ["aperto", id_a, id_b]                              aperto de mão
##   ["assina", "TÍTULO", "subtítulo", "CARIMBO"]        contrato + carimbo
##   ["objeto", id, arquivo, Vector2(centro), escala, na_frente]   ["tira", id]
##   ["ondas", Vector2(centro)]   ["faixa", "texto"]   ["confete"]
##   ["fita"]   ["corta_fita"]   ["som", nome]   ["espera", segundos]
## Personagens: edson, empresario, engenheiro, professora, tabeliao, estudante1, estudante2.
## Poses: neutro, estende (aperto de mão), acena, comemora.

const CENAS := {
	# Tutorial (1951): Edson compra a distribuidora de gás.
	"abertura": [
		["fundo", "escritorio", 1],
		["ator", "vend", "empresario", 880, "neutro", "Antigo dono"],
		["entra", "edson", "edson", -200, 440, "neutro"],
		["fala", "vend", "Então é o senhor que quer comprar a distribuidora de gás?"],
		["fala", "edson", "Sou eu mesmo! Tenho só 26 anos, mas muita vontade de trabalhar."],
		["fala", "vend", "Gostei de você, rapaz. Negócio fechado?"],
		["aperto", "edson", "vend"],
		["assina", "CONTRATO DE COMPRA", "Distribuidora de gás · Fortaleza, 1951", "COMPRADO"],
		["pose", "edson", "comemora"],
		["fala", "edson", "Agora é com a gente. Vamos levar gás de cozinha para a cidade!"],
	],

	# Fase 2 começa: a rádio.
	"radio": [
		["titulo", "Anos 60", "O gás deu certo.", "Agora é hora de o grupo crescer."],
		["fundo", "escritorio", 2],
		["objeto", "mic", "cenas/cutscenes/microfone.png", Vector2(1010, 470), 0.9, false],
		["ator", "dono", "empresario", 840, "neutro", "Dono da rádio"],
		["entra", "edson", "edson", -200, 420, "neutro"],
		["fala", "dono", "Seu Edson! Soube que o senhor quer comprar uma rádio."],
		["fala", "edson", "Quero, sim! Pelo rádio, a gente fala com o Ceará inteiro."],
		["aperto", "edson", "dono"],
		["assina", "CONTRATO DE COMPRA", "Rádio Verdes Mares", "ASSINADO"],
		["ondas", Vector2(1010, 380)],
		["faixa", "Rádio Verdes Mares no ar!"],
	],

	"agua": [
		["fundo", "rua", 2],
		["ator", "eng", "engenheiro", 860, "neutro", "Engenheiro"],
		["entra", "edson", "edson", -200, 420, "neutro"],
		["fala", "eng", "Encontramos uma fonte de água muito boa, Seu Edson!"],
		["fala", "edson", "Então vamos engarrafar essa água para Fortaleza inteira."],
		["aperto", "edson", "eng"],
		["objeto", "agua", "ui/icones_negocios/agua_mineral.png", Vector2(640, 430), 0.42, true],
		["faixa", "Água mineral Indaiá"],
	],

	"esmaltec": [
		["fundo", "escritorio", 2],
		["ator", "eng", "engenheiro", 860, "neutro", "Engenheiro"],
		["entra", "edson", "edson", -200, 420, "neutro"],
		["fala", "eng", "Com uma fábrica, podemos fazer fogões aqui mesmo."],
		["objeto", "planta", "cenas/cutscenes/planta.png", Vector2(640, 440), 0.55, true],
		["fala", "edson", "Fogão e gás: um completa o outro. Vamos construir!"],
		["tira", "planta"],
		["assina", "PROJETO DA FÁBRICA", "Fogões Esmaltec", "APROVADO"],
		["aperto", "edson", "eng"],
		["faixa", "Fogões Esmaltec"],
	],

	# Fase 3 começa: a Fundação.
	"fund": [
		["titulo", "Fortaleza, 1971", "O sonho da universidade", "começa a sair do papel."],
		["fundo", "escritorio", 3],
		["ator", "tab", "tabeliao", 860, "neutro", "Tabelião"],
		["entra", "edson", "edson", -200, 420, "neutro"],
		["fala", "tab", "Os documentos da Fundação Edson Queiroz estão prontos."],
		["fala", "edson", "É ela que vai manter a nossa universidade de pé."],
		["assina", "ESTATUTO", "Fundação Edson Queiroz", "REGISTRADO"],
		["aperto", "edson", "tab"],
		["faixa", "Nasce a Fundação Edson Queiroz"],
	],

	"terr": [
		["fundo", "rua", 3],
		["ator", "eng", "engenheiro", 860, "neutro", "Arquiteto"],
		["entra", "edson", "edson", -200, 420, "neutro"],
		["objeto", "planta", "cenas/cutscenes/planta.png", Vector2(640, 470), 0.55, true],
		["fala", "eng", "Neste terreno cabe o campus inteiro: salas, laboratórios e biblioteca."],
		["fala", "edson", "Então mãos à obra!"],
		["tira", "planta"],
		["aperto", "edson", "eng"],
		["som", "construcao"],
		["faixa", "Começam as obras do campus!"],
	],

	"prof": [
		["fundo", "escritorio", 3],
		["ator", "prof", "professora", 860, "neutro", "Professora"],
		["entra", "edson", "edson", -200, 420, "neutro"],
		["fala", "prof", "Seu Edson, os professores estão prontos para a primeira turma."],
		["fala", "edson", "Uma universidade é feita de bons professores. Sejam bem-vindos!"],
		["aperto", "edson", "prof"],
		["faixa", "Corpo docente completo"],
	],

	"inau": [
		["titulo", "Fortaleza, 1973", "Chegou o grande dia:", "a inauguração da universidade."],
		["fundo", "campus", 3],
		["ator", "e1", "estudante1", 110, "neutro", "Estudante"],
		["ator", "e2", "estudante2", 1170, "neutro", "Estudante"],
		["ator", "prof", "professora", 960, "neutro", "Professora"],
		["ator", "tab", "tabeliao", 320, "neutro", "Tabelião"],
		["fita"],
		["entra", "edson", "edson", -200, 640, "neutro"],
		["fala", "edson", "Declaro inaugurada a Universidade de Fortaleza!"],
		["corta_fita"],
		["pose", "edson", "comemora"], ["pose", "e1", "comemora"], ["pose", "e2", "comemora"],
		["pose", "prof", "acena"], ["pose", "tab", "acena"],
		["confete"],
		["faixa", "Unifor inaugurada!"],
		["espera", 1.5],
	],
}
