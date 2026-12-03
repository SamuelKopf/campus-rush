extends RefCounted
## Conquistas da partida. A condição de cada uma é verificada em
## GameState.verificar_conquistas(); as marcadas como "manual" são dadas
## diretamente por quem as dispara (tutorial, ganho offline).

const LISTA := [
	{"id": "primeiro_negocio", "nome": "Primeiro negócio novo", "desc": "Desbloqueie um segundo negócio."},
	{"id": "primeiro_gerente", "nome": "Primeiro gerente", "desc": "Contrate um gerente."},
	{"id": "tutorial", "nome": "Tutorial concluído", "desc": "Termine o tutorial do Edson.", "manual": true},
	{"id": "cem_unidades", "nome": "Cem unidades", "desc": "Tenha 100 unidades de um mesmo negócio."},
	{"id": "todos_negocios", "nome": "Império do gás", "desc": "Desbloqueie todos os negócios da Fase 1."},
	{"id": "fase2", "nome": "Anos 60", "desc": "Abra a Rádio Verdes Mares e comece a Fase 2."},
	{"id": "grupo_completo", "nome": "Grupo Edson Queiroz", "desc": "Abra todos os negócios da Fase 2."},
	{"id": "todos_gerentes", "nome": "Equipe completa", "desc": "Contrate todos os gerentes."},
	{"id": "milionario", "nome": "Primeiro milhão", "desc": "Junte Cr$ 1 milhão em caixa."},
	{"id": "melhorias_fase1", "nome": "Tudo melhorado", "desc": "Compre todas as melhorias da Fase 1."},
	{"id": "todas_melhorias", "nome": "Sempre melhorando", "desc": "Compre todas as melhorias."},
	{"id": "fundacao", "nome": "Nasce a Fundação", "desc": "Crie a Fundação Edson Queiroz."},
	{"id": "primeira_construcao", "nome": "Primeira construção", "desc": "Construa as salas de aula do campus."},
	{"id": "professores", "nome": "Corpo docente", "desc": "Contrate todos os professores necessários."},
	{"id": "offline", "nome": "Bem-vindo de volta", "desc": "Receba ganhos com o jogo fechado.", "manual": true},
	{"id": "inauguracao", "nome": "Unifor inaugurada!", "desc": "Inaugure a Universidade de Fortaleza."},
]


static func get_conquista(id: String) -> Dictionary:
	for c in LISTA:
		if c["id"] == id:
			return c
	return {}
