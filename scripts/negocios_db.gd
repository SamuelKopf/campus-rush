extends RefCounted
## Dados dos negócios. Fase 1 (1951): o gás. Fase 2 (anos 60): o Grupo Edson Queiroz.
## Valores da Fase 1 vêm do Storyboard (Quadros 06-26); o resto foi ajustado com a
## simulação da partida (cerca de 75 min até a inauguração para um jogador ativo).
## fase   = fase do jogo em que o negócio entra (abrir o primeiro da Fase 2 muda a fase).
## requer = negócio que precisa estar aberto antes deste.
##
## custo_base  = preço da PRÓXIMA unidade quando o jogador tem 1 unidade.
##               Custo da próxima = custo_base × 1,15^(qtd - 1)
## desbloqueio = custo para abrir o negócio (ganha 1 unidade de graça).
## gerente     = custo para contratar o gerente (automatiza o negócio).

const CRESCIMENTO := 1.15
const MARCOS := [25, 50, 100, 200, 300, 400]  # cada marco dobra a receita

const LISTA := [
	{
		"id": "botijoes",
		"icone": "entrega_botijoes",
		"desc_gerente": "Faz a Entrega de botijões rodar sozinha",
		"nome": "Entrega de botijões",
		"custo_base": 4.0,
		"desbloqueio": 0.0,       # já começa aberto
		"receita": 1.0,
		"ciclo": 1.0,
		"gerente": 1000.0,
		"nome_gerente": "Gerente da Entrega",
	},
	{
		"id": "revenda",
		"icone": "revenda_gas_loja",
		"desc_gerente": "Faz a Revenda de gás rodar sozinha",
		"nome": "Revenda de gás",
		"custo_base": 60.0,
		"desbloqueio": 60.0,
		"receita": 60.0,
		"ciclo": 3.0,
		"gerente": 15000.0,
		"nome_gerente": "Gerente da Revenda",
	},
	{
		"id": "distribuidora",
		"icone": "distribuidora_gas",
		"desc_gerente": "Faz a Distribuidora rodar sozinha",
		"nome": "Distribuidora de gás",
		"custo_base": 720.0,
		"desbloqueio": 720.0,
		"receita": 540.0,
		"ciclo": 6.0,
		"gerente": 100000.0,
		"nome_gerente": "Gerente da Distribuidora",
	},
	{
		"id": "frota",
		"icone": "frota_engarrafadora",
		"desc_gerente": "Faz a Frota e engarrafadora rodar sozinha",
		"nome": "Frota e engarrafadora",
		"custo_base": 8640.0,
		"desbloqueio": 8640.0,
		"receita": 4320.0,
		"ciclo": 12.0,
		"gerente": 500000.0,
		"nome_gerente": "Gerente da Frota",
	},
	{
		"id": "radio",
		"icone": "radio",
		"desc_gerente": "Faz a Rádio Verdes Mares rodar sozinha",
		"nome": "Rádio Verdes Mares",
		"custo_base": 103680.0,
		"desbloqueio": 103680.0,
		"receita": 51840.0,
		"ciclo": 24.0,
		"gerente": 1200000.0,
		"nome_gerente": "Diretor da Rádio",
		"fase": 2,
		"requer": "frota",
	},
	{
		"id": "agua",
		"icone": "agua_mineral",
		"desc_gerente": "Faz a Indaiá rodar sozinha",
		"nome": "Água mineral Indaiá",
		"custo_base": 1244160.0,
		"desbloqueio": 1244160.0,
		"receita": 622080.0,
		"ciclo": 48.0,
		"gerente": 10000000.0,
		"nome_gerente": "Diretor da Indaiá",
		"fase": 2,
		"requer": "radio",
	},
	{
		"id": "esmaltec",
		"icone": "fabrica_fogoes",
		"desc_gerente": "Faz a fábrica de fogões rodar sozinha",
		"nome": "Fogões Esmaltec",
		"custo_base": 14929920.0,
		"desbloqueio": 14929920.0,
		"receita": 7464960.0,
		"ciclo": 96.0,
		"gerente": 111000000.0,
		"nome_gerente": "Diretor da Esmaltec",
		"fase": 2,
		"requer": "agua",
	},
]


## Ids dos negócios de uma fase.
static func da_fase(f: int) -> Array:
	var r: Array = []
	for n in LISTA:
		if int(n.get("fase", 1)) == f:
			r.append(n["id"])
	return r


static func get_negocio(id: String) -> Dictionary:
	for n in LISTA:
		if n["id"] == id:
			return n
	return {}
