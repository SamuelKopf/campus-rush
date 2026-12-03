extends RefCounted
## Melhorias (upgrades), organizadas em ÁRVORE: cada melhoria tem um "pai" e só
## pode ser comprada depois dele. A raiz da árvore é quem tem pai = "".
##
## alvo  = id do negócio que recebe o multiplicador, ou "todos".
## mult  = multiplicador de receita (acumula com os marcos e com outras melhorias).
## fase  = fase mínima do jogo para a melhoria aparecer liberada.
## A ordem da LISTA é a ordem dos cards no painel (o tutorial usa o primeiro).
## Custos ajustados com a simulação da partida.

const LISTA := [
	{"id": "botijoes_reforcados", "nome": "Botijões reforçados", "alvo": "botijoes", "mult": 3.0,
		"custo": 2500.0, "pai": "", "fase": 1, "icone": "entrega_botijoes"},
	{"id": "balcao_novo", "nome": "Balcão novo", "alvo": "revenda", "mult": 3.0,
		"custo": 40000.0, "pai": "botijoes_reforcados", "fase": 1, "icone": "revenda_gas_loja"},
	{"id": "anuncio_radio", "nome": "Anúncio no rádio", "alvo": "todos", "mult": 2.0,
		"custo": 100000000.0, "pai": "", "fase": 2, "icone": "radio"},
	{"id": "entrega_bicicleta", "nome": "Entregas de bicicleta", "alvo": "botijoes", "mult": 3.0,
		"custo": 150000.0, "pai": "botijoes_reforcados", "fase": 1, "icone": "entrega_botijoes"},
	{"id": "caminhoes_novos", "nome": "Caminhões novos", "alvo": "distribuidora", "mult": 3.0,
		"custo": 400000.0, "pai": "balcao_novo", "fase": 1, "icone": "distribuidora_gas"},
	{"id": "envase_automatico", "nome": "Envase automático", "alvo": "frota", "mult": 3.0,
		"custo": 5000000.0, "pai": "caminhoes_novos", "fase": 1, "icone": "frota_engarrafadora"},
	{"id": "contabilidade", "nome": "Contabilidade moderna", "alvo": "todos", "mult": 2.0,
		"custo": 25000000.0, "pai": "envase_automatico", "fase": 1, "icone": "jornal"},
	{"id": "locutores", "nome": "Locutores populares", "alvo": "radio", "mult": 3.0,
		"custo": 50000000.0, "pai": "anuncio_radio", "fase": 2, "icone": "radio"},
	{"id": "fonte_nova", "nome": "Nova fonte de água", "alvo": "agua", "mult": 3.0,
		"custo": 500000000.0, "pai": "locutores", "fase": 2, "icone": "agua_mineral"},
	{"id": "linha_montagem", "nome": "Linha de montagem", "alvo": "esmaltec", "mult": 3.0,
		"custo": 5000000000.0, "pai": "fonte_nova", "fase": 2, "icone": "fabrica_fogoes"},
	{"id": "exportacao", "nome": "Vendas para todo o Brasil", "alvo": "todos", "mult": 2.0,
		"custo": 20000000000.0, "pai": "linha_montagem", "fase": 2, "icone": "tv"},
]


static func get_melhoria(id: String) -> Dictionary:
	for m in LISTA:
		if m["id"] == id:
			return m
	return {}


## Filhos de um nó da árvore (melhorias que dependem diretamente dele).
static func filhos(id: String) -> Array:
	var r: Array = []
	for m in LISTA:
		if m["pai"] == id:
			r.append(m["id"])
	return r


## Caminho da raiz até a melhoria (subindo pelos pais).
static func caminho_da_raiz(id: String) -> Array:
	var r: Array = []
	var atual := id
	while atual != "":
		r.push_front(atual)
		atual = get_melhoria(atual).get("pai", "")
	return r
