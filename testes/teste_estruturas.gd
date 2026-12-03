extends SceneTree
## Testes automáticos das estruturas de dados e das fórmulas do jogo.
## Rodar na pasta do projeto:
##   godot --headless --script res://testes/teste_estruturas.gd
## Mostra OK/FALHOU para cada verificação e termina com o total.

const HeapMin := preload("res://scripts/heap_min.gd")
const CampusDB := preload("res://scripts/campus_db.gd")
const MelhoriasDB := preload("res://scripts/melhorias_db.gd")
const NegociosDB := preload("res://scripts/negocios_db.gd")

var _ok := 0
var _falhas := 0


func _initialize() -> void:
	print("== Campus Rush: testes das estruturas de dados ==")
	_testar_heap()
	_testar_grafo()
	_testar_arvore()
	_testar_formulas()
	print("== %d verificações OK, %d falhas ==" % [_ok, _falhas])
	quit(1 if _falhas > 0 else 0)


func checar(cond: bool, nome: String) -> void:
	if cond:
		_ok += 1
		print("  OK      ", nome)
	else:
		_falhas += 1
		print("  FALHOU  ", nome)


# ---------- Heap mínimo ----------
func _testar_heap() -> void:
	print("Heap mínimo (heap_min.gd)")
	var h = HeapMin.new()
	checar(h.vazio(), "heap novo começa vazio")
	var chaves := [7.0, 3.0, 9.0, 1.0, 5.0, 3.5, 12.0, 0.5]
	for i in chaves.size():
		h.inserir(chaves[i], "item%d" % i)
	checar(h.tamanho() == chaves.size(), "tamanho depois de 8 inserções")
	checar(is_equal_approx(h.chave_topo(), 0.5), "o topo é sempre a menor chave")
	var saida: Array = []
	while not h.vazio():
		saida.append(h.chave_topo())
		h.remover_topo()
	var ordenado := chaves.duplicate()
	ordenado.sort()
	checar(saida == ordenado, "remover o topo repetidamente devolve as chaves em ordem crescente")
	# muitos valores aleatórios
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var vals: Array = []
	for i in 500:
		var v := rng.randf_range(0, 1000)
		vals.append(v)
		h.inserir(v, i)
	vals.sort()
	var ok := true
	for v in vals:
		if not is_equal_approx(h.chave_topo(), v):
			ok = false
		h.remover_topo()
	checar(ok, "500 valores aleatórios saem em ordem")


# ---------- Grafo do campus ----------
func _testar_grafo() -> void:
	print("Grafo de requisitos (campus_db.gd)")
	var ordem: Array = CampusDB.ordem_topologica()
	checar(ordem.size() == CampusDB.NOS.size(), "a ordenação topológica inclui os 9 requisitos (sem ciclo)")
	var pos := {}
	for i in ordem.size():
		pos[ordem[i]] = i
	var respeita := true
	for id in CampusDB.NOS:
		for d in CampusDB.NOS[id]["deps"]:
			if pos[d] >= pos[id]:
				respeita = false
	checar(respeita, "toda dependência vem antes do requisito que depende dela")
	checar(ordem[0] == "fund" and ordem[ordem.size() - 1] == "inau", "começa na Fundação e termina na Inauguração")
	var faltam: Array = CampusDB.pendentes_antes("prof", {"fund": true, "terr": true, "sala": true, "lab": true})
	checar(faltam.has("bib") and faltam.has("adm") and not faltam.has("lab"), "busca em largura acha o que falta antes dos professores")
	checar(CampusDB.disponivel("terr", {"fund": true}) and not CampusDB.disponivel("sala", {"fund": true}), "um requisito só fica disponível com as dependências prontas")
	checar(CampusDB.sucessores("sala").size() == 3, "as salas liberam três prédios (laboratório, biblioteca e administração)")


# ---------- Árvore de melhorias ----------
func _testar_arvore() -> void:
	print("Árvore de melhorias (melhorias_db.gd)")
	var raizes := 0
	var pais_validos := true
	for m in MelhoriasDB.LISTA:
		if m["pai"] == "":
			raizes += 1
		elif MelhoriasDB.get_melhoria(m["pai"]).is_empty():
			pais_validos = false
	checar(raizes == 2, "duas raízes (Fase 1 e Fase 2)")
	checar(pais_validos, "todo pai citado existe")
	var caminho: Array = MelhoriasDB.caminho_da_raiz("contabilidade")
	checar(caminho.size() == 5 and caminho[0] == "botijoes_reforcados", "caminho da raiz até 'Contabilidade moderna' tem 5 nós")
	checar(MelhoriasDB.filhos("botijoes_reforcados").size() == 2, "'Botijões reforçados' tem dois filhos")


# ---------- Fórmulas da economia ----------
func _testar_formulas() -> void:
	print("Fórmulas de custo (game_state.gd)")
	var gs = root.get_node("GameState")
	gs._resetar_partida()  # só na memória: não mexe no save do jogador
	var r: float = NegociosDB.CRESCIMENTO
	# soma da PG = somar unidade a unidade
	var id := "revenda"
	gs.negocios[id]["desbloqueado"] = true
	gs.negocios[id]["qtd"] = 7
	var base: float = NegociosDB.get_negocio(id)["custo_base"]
	var soma := 0.0
	for k in 10:
		soma += base * pow(r, 7 - 1 + k)
	checar(is_equal_approx(gs.custo_lote(id, 10), soma), "custo de 10 unidades = soma da PG unidade a unidade")
	# máximo comprável pelo logaritmo
	gs.saldo = soma + 1.0
	checar(gs.max_compravel(id) == 10, "com dinheiro para 10, o máximo comprável é 10")
	gs.saldo = soma - 1.0
	checar(gs.max_compravel(id) == 9, "um cruzeiro a menos, o máximo cai para 9")
	# marcos dobram a receita
	gs.negocios[id]["qtd"] = 50
	checar(is_equal_approx(gs.multiplicador_marcos(id), 4.0), "50 unidades = marcos 25 e 50 = ×4")
	gs._resetar_partida()
