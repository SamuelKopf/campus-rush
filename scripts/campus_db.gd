extends RefCounted
## Requisitos para fundar a universidade, como um GRAFO DIRECIONADO ACÍCLICO (DAG).
## Cada nó lista em "deps" os nós que precisam estar concluídos antes dele
## (as arestas do grafo vão de cada dependência para o nó).
##
## tipo "unico": compra única por `custo`.
## tipo "qtd":   compra `meta` unidades; cada uma custa custo × 1,15^(já compradas).
## requer_negocio = negócio que precisa estar aberto (a Fundação exige o Grupo completo).
## Custos ajustados com a simulação da partida.

const CRESCIMENTO_QTD := 1.15

const NOS := {
	"fund": {"nome": "Fundação Edson Queiroz", "curto": "Fundação", "tipo": "unico", "custo": 1.0e9,
		"deps": [], "requer_negocio": "esmaltec", "desc": "Criar a fundação que vai manter a universidade."},
	"terr": {"nome": "Terreno", "curto": "Terreno", "tipo": "unico", "custo": 2.5e9,
		"deps": ["fund"], "desc": "Comprar o terreno onde o campus será erguido."},
	"sala": {"nome": "Salas de aula", "curto": "Salas de aula", "tipo": "unico", "custo": 6.0e9,
		"deps": ["terr"], "desc": "Construir o primeiro bloco de salas de aula."},
	"lab": {"nome": "Laboratório", "curto": "Laboratório", "tipo": "unico", "custo": 1.2e10,
		"deps": ["sala"], "desc": "Montar os laboratórios de ensino."},
	"bib": {"nome": "Biblioteca", "curto": "Biblioteca", "tipo": "unico", "custo": 1.2e10,
		"deps": ["sala"], "desc": "Construir e equipar a biblioteca."},
	"adm": {"nome": "Prédio administrativo", "curto": "Prédio adm.", "tipo": "unico", "custo": 1.2e10,
		"deps": ["sala"], "desc": "Erguer o prédio da administração."},
	"prof": {"nome": "Professores", "curto": "Professores", "tipo": "qtd", "custo": 1.5e9, "meta": 10,
		"deps": ["lab", "bib", "adm"], "desc": "Contratar o número mínimo de professores."},
	"aut": {"nome": "Autorização oficial", "curto": "Autorização", "tipo": "unico", "custo": 3.5e10,
		"deps": ["prof"], "desc": "Obter a autorização para funcionar como universidade."},
	"inau": {"nome": "Inauguração da Unifor", "curto": "Inauguração", "tipo": "unico", "custo": 6.0e10,
		"deps": ["aut"], "desc": "Inaugurar a Universidade de Fortaleza!"},
}


## Sucessores diretos de um nó (quem depende dele): a lista de adjacência do grafo.
static func sucessores(id: String) -> Array:
	var r: Array = []
	for outro in NOS:
		if id in NOS[outro]["deps"]:
			r.append(outro)
	return r


## Ordenação topológica (algoritmo de Kahn). Devolve [] se houver ciclo.
static func ordem_topologica() -> Array:
	var grau: Dictionary = {}
	for id in NOS:
		grau[id] = NOS[id]["deps"].size()
	var fila: Array = []
	for id in NOS:
		if grau[id] == 0:
			fila.append(id)
	var ordem: Array = []
	while not fila.is_empty():
		var u: String = fila.pop_front()
		ordem.append(u)
		for v in sucessores(u):
			grau[v] -= 1
			if grau[v] == 0:
				fila.append(v)
	return ordem if ordem.size() == NOS.size() else []


## Busca em largura "para trás": todos os requisitos ainda não concluídos que
## faltam antes de `id` (do mais próximo ao mais distante).
static func pendentes_antes(id: String, concluidos: Dictionary) -> Array:
	var faltam: Array = []
	var visitados := {id: true}
	var fila: Array = [id]
	while not fila.is_empty():
		var u: String = fila.pop_front()
		for d in NOS[u]["deps"]:
			if visitados.has(d):
				continue
			visitados[d] = true
			if not concluidos.get(d, false):
				faltam.append(d)
			fila.append(d)
	return faltam


## Um nó está disponível quando todas as suas dependências estão concluídas.
static func disponivel(id: String, concluidos: Dictionary) -> bool:
	if concluidos.get(id, false):
		return false
	for d in NOS[id]["deps"]:
		if not concluidos.get(d, false):
			return false
	return true
