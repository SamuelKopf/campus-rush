extends Node

signal saldo_mudou
signal negocio_mudou(id: String)
signal multiplicador_mudou
signal fullscreen_mudou
signal ciclo_iniciado(id: String)
signal ciclo_completo(id: String, ganho: float)
signal aba_aberta(chave: String)
signal abas_mudaram
signal melhorias_mudaram
signal campus_mudou
signal campus_concluido
signal ano_mudou
signal conquista_obtida(id: String, nome: String)
## A fase do jogo avançou (2 = anos 60, 3 = 1971). A tela mostra um cartão histórico.
signal fase_mudou(nova: int)
## Algo foi feito pelo jogador: "compra", "desbloqueio", "gerente", "melhoria",
## "construcao" ou "erro" (faltou dinheiro). O autoload Som toca o efeito.
signal acao(tipo: String)
## Momento da história com cena animada ("radio", "agua", "esmaltec", "fund", "terr", "prof", "inau").
signal historia(id: String)
## Eventos com bônus temporário.
signal evento_oferecido(ev: Dictionary)
signal evento_expirou
signal evento_iniciado(ev: Dictionary)
signal evento_terminou

const NegociosDB := preload("res://scripts/negocios_db.gd")
const MelhoriasDB := preload("res://scripts/melhorias_db.gd")
const CampusDB := preload("res://scripts/campus_db.gd")
const ConquistasDB := preload("res://scripts/conquistas_db.gd")
const HeapMin := preload("res://scripts/heap_min.gd")
const EventosDB := preload("res://scripts/eventos_db.gd")

const SAVE_PATH := "user://savegame.json"
const SETTINGS_PATH := "user://settings.cfg"
## Teto do ganho offline (12 h), para não estourar a economia.
const OFFLINE_MAX_SEG := 12.0 * 3600.0
## Abaixo disso não vale a pena mostrar o "Bem-vindo de volta".
const OFFLINE_MIN_SEG := 30.0

# Dados do jogo
var saldo: float = 0.0
var ano: int = 1951
var fase: int = 1
var tutorial_concluido: bool = false
## id -> { "desbloqueado": bool, "qtd": int, "gerente": bool }  (tabela hash)
var negocios: Dictionary = {}
## id da melhoria -> true (compradas)
var melhorias: Dictionary = {}
## id do requisito do campus -> true (concluídos)
var campus: Dictionary = {}
## professores já contratados (requisito "prof", do tipo quantidade)
var professores: int = 0
## id da conquista -> true
var conquistas: Dictionary = {}

# Estatísticas da partida (tela final)
var tempo_jogado: float = 0.0
var total_ganho: float = 0.0

## Ganho offline calculado no último load_game (a tela do jogo oferece a coleta).
var offline_seg: float = 0.0
var offline_ganho: float = 0.0

## Abas do menu lateral liberadas (o tutorial libera uma a uma).
var abas_liberadas: Dictionary = {"gerentes": true, "melhorias": true, "conquistas": true, "campus": true}
## true enquanto o tutorial guiado está rodando (não salva nem faz autosave).
var tutorial_ativo: bool = false
## Multiplica a duração dos ciclos (o tutorial usa 3 no primeiro ciclo para dar tempo de ler).
var fator_ciclo: float = 1.0

## Quantidade por compra: 1, 10, 100 ou 0 (= máximo possível)
var multiplicador_compra: int = 1

# Opções
var volume_master: float = 0.8
var volume_musica: float = 0.7
var volume_efeitos: float = 0.9
var fullscreen: bool = false

# ---------- Produção (fila de prioridade) ----------
## Relógio da produção, em segundos de jogo.
var _relogio: float = 0.0
## Heap com o instante em que cada ciclo em andamento termina.
var _heap = HeapMin.new()
## id -> {"inicio": float, "fim": float} dos ciclos em andamento.
var _ciclos: Dictionary = {}
## Quem ligou a produção (a tela do jogo). Só ele pode desligar.
var _dono_producao: Object = null

# ---------- Eventos ----------
## Evento em andamento: {"ev": Dictionary, "resta": float} (vazio = nenhum).
var evento_ativo: Dictionary = {}
## Notícia esperando o jogador aceitar: {"ev": Dictionary, "resta": float}.
var evento_oferta: Dictionary = {}
## Segundos até a próxima notícia.
var _prox_evento: float = 150.0
## A tela pausa os eventos durante cenas animadas.
var eventos_pausados := false
const OFERTA_SEG := 15.0


func _ready() -> void:
	_resetar_partida()
	load_settings()
	apply_settings()
	if CampusDB.ordem_topologica().is_empty():
		push_error("Os requisitos do campus têm um ciclo: o grafo precisa ser acíclico.")


## F11 ou Alt+Enter alternam a tela cheia em qualquer tela do jogo.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
			set_fullscreen(not fullscreen)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_D and event.ctrl_pressed and event.shift_pressed:
			modo_demonstracao()
			get_viewport().set_input_as_handled()


## Ctrl+Shift+D: para apresentar o jogo sem esperar (soma 5 minutos de renda,
## ou Cr$ 10 mil no começo). Fica fora do tutorial.
func modo_demonstracao() -> void:
	if tutorial_ativo or not producao_ligada():
		return
	var renda := 0.0
	for id in negocios:
		if negocios[id]["desbloqueado"]:
			renda += receita_ciclo(id) / float(NegociosDB.get_negocio(id)["ciclo"])
	adicionar_saldo(maxf(renda * 300.0, 10000.0))


func set_fullscreen(ligado: bool) -> void:
	fullscreen = ligado
	apply_settings()
	save_settings()
	fullscreen_mudou.emit()


## Lê o modo real da janela (caso o SO tenha mudado por fora).
func sincronizar_fullscreen() -> void:
	var modo := DisplayServer.window_get_mode()
	fullscreen = modo == DisplayServer.WINDOW_MODE_FULLSCREEN or modo == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


func _resetar_negocios() -> void:
	negocios.clear()
	for n in NegociosDB.LISTA:
		var aberto: bool = n["desbloqueio"] <= 0.0
		negocios[n["id"]] = {
			"desbloqueado": aberto,
			"qtd": 1 if aberto else 0,
			"gerente": false,
		}


## Volta tudo ao começo da partida (negócios, melhorias, campus, conquistas...).
func _resetar_partida() -> void:
	saldo = 0.0
	ano = 1951
	fase = 1
	multiplicador_compra = 1
	_resetar_negocios()
	melhorias.clear()
	campus.clear()
	professores = 0
	conquistas.clear()
	tempo_jogado = 0.0
	total_ganho = 0.0
	evento_ativo = {}
	evento_oferta = {}
	_prox_evento = 150.0
	offline_seg = 0.0
	offline_ganho = 0.0


# ---------- Produção ----------
## Liga a produção (chamado pela tela do jogo). Negócios com gerente já começam rodando.
func iniciar_producao(dono: Object) -> void:
	_dono_producao = dono
	_relogio = 0.0
	_heap.limpar()
	_ciclos.clear()
	for id in negocios:
		if negocios[id]["gerente"]:
			iniciar_ciclo(id)


func parar_producao(dono: Object) -> void:
	if dono != _dono_producao:
		return
	_dono_producao = null
	_heap.limpar()
	_ciclos.clear()


func producao_ligada() -> bool:
	return _dono_producao != null and is_instance_valid(_dono_producao)


func duracao_ciclo(id: String) -> float:
	return maxf(float(NegociosDB.get_negocio(id)["ciclo"]) * fator_ciclo, 0.05)


## Começa um ciclo: agenda no heap o instante em que ele termina.
func iniciar_ciclo(id: String) -> bool:
	if not producao_ligada() or not negocios[id]["desbloqueado"] or _ciclos.has(id):
		return false
	var fim := _relogio + duracao_ciclo(id)
	_ciclos[id] = {"inicio": _relogio, "fim": fim}
	_heap.inserir(fim, id)
	ciclo_iniciado.emit(id)
	return true


func ciclo_rodando(id: String) -> bool:
	return _ciclos.has(id)


## Progresso do ciclo atual, de 0 a 1.
func progresso_ciclo(id: String) -> float:
	if not _ciclos.has(id):
		return 0.0
	var c: Dictionary = _ciclos[id]
	return clampf((_relogio - c["inicio"]) / maxf(c["fim"] - c["inicio"], 0.0001), 0.0, 1.0)


func restante_ciclo(id: String) -> float:
	if not _ciclos.has(id):
		return duracao_ciclo(id)
	return maxf(_ciclos[id]["fim"] - _relogio, 0.0)


func _process(delta: float) -> void:
	if not producao_ligada():
		return
	if not tutorial_ativo:
		tempo_jogado += delta
	_relogio += delta
	_atualizar_eventos(delta)
	# Só olha o topo do heap: o próximo ciclo a terminar. Os outros esperam.
	while not _heap.vazio() and _heap.chave_topo() <= _relogio:
		var fim: float = _heap.chave_topo()
		var id: String = _heap.remover_topo()
		if not _ciclos.has(id) or not is_equal_approx(_ciclos[id]["fim"], fim):
			continue  # entrada antiga, já descartada
		var ganho := receita_ciclo(id)
		total_ganho += ganho
		adicionar_saldo(ganho)
		ciclo_completo.emit(id, ganho)
		if negocios[id]["gerente"]:
			var novo_fim := fim + duracao_ciclo(id)
			_ciclos[id] = {"inicio": fim, "fim": novo_fim}
			_heap.inserir(novo_fim, id)
		else:
			_ciclos.erase(id)


# ---------- Eventos ----------
func _atualizar_eventos(delta: float) -> void:
	if not evento_ativo.is_empty():
		evento_ativo["resta"] -= delta
		if evento_ativo["resta"] <= 0.0:
			var alvo: String = evento_ativo["ev"]["alvo"]
			evento_ativo = {}
			evento_terminou.emit()
			_avisar_negocios(alvo)
		return
	if tutorial_ativo or eventos_pausados:
		return
	if not evento_oferta.is_empty():
		evento_oferta["resta"] -= delta
		if evento_oferta["resta"] <= 0.0:
			evento_oferta = {}
			evento_expirou.emit()
			_prox_evento = randf_range(90.0, 160.0)
		return
	_prox_evento -= delta
	if _prox_evento <= 0.0:
		oferecer_evento()


## Sorteia uma notícia entre as possíveis (negócio exigido aberto).
func oferecer_evento() -> void:
	var possiveis: Array = []
	for ev in EventosDB.LISTA:
		if negocios[ev["requer"]]["desbloqueado"]:
			possiveis.append(ev)
	if possiveis.is_empty():
		_prox_evento = 60.0
		return
	var ev: Dictionary = possiveis[randi() % possiveis.size()]
	evento_oferta = {"ev": ev, "resta": OFERTA_SEG}
	evento_oferecido.emit(ev)


func aceitar_evento() -> void:
	if evento_oferta.is_empty():
		return
	var ev: Dictionary = evento_oferta["ev"]
	evento_oferta = {}
	evento_ativo = {"ev": ev, "resta": float(ev["dur"])}
	_prox_evento = randf_range(150.0, 240.0)
	evento_iniciado.emit(ev)
	_avisar_negocios(ev["alvo"])


func _avisar_negocios(alvo: String) -> void:
	for n in NegociosDB.LISTA:
		if alvo == "todos" or alvo == n["id"]:
			negocio_mudou.emit(n["id"])


func multiplicador_evento(id: String) -> float:
	if evento_ativo.is_empty():
		return 1.0
	var ev: Dictionary = evento_ativo["ev"]
	return float(ev["mult"]) if ev["alvo"] == id or ev["alvo"] == "todos" else 1.0


# ---------- Economia ----------
func adicionar_saldo(valor: float) -> void:
	saldo += valor
	saldo_mudou.emit()
	if saldo >= 1000000.0 and not conquistas.has("milionario"):
		verificar_conquistas()


func gastar(valor: float) -> bool:
	if saldo + 0.0001 < valor:
		return false
	saldo -= valor
	saldo_mudou.emit()
	return true


## Multiplicador acumulado dos marcos atingidos (×2 em 25, ×2 em 50...).
func multiplicador_marcos(id: String) -> float:
	var qtd: int = negocios[id]["qtd"]
	var mult := 1.0
	for marco in NegociosDB.MARCOS:
		if qtd >= marco:
			mult *= 2.0
	return mult


## Multiplicador das melhorias compradas que valem para este negócio (ou para todos).
func multiplicador_melhorias(id: String) -> float:
	var mult := 1.0
	for m in MelhoriasDB.LISTA:
		if melhorias.has(m["id"]) and (m["alvo"] == id or m["alvo"] == "todos"):
			mult *= m["mult"]
	return mult


## Marcos × melhorias (é o número do selo "×N" no card).
func multiplicador_total(id: String) -> float:
	return multiplicador_marcos(id) * multiplicador_melhorias(id) * multiplicador_evento(id)


## Receita por ciclo, já com marcos e melhorias.
func receita_ciclo(id: String) -> float:
	var d: Dictionary = NegociosDB.get_negocio(id)
	return d["receita"] * negocios[id]["qtd"] * multiplicador_total(id)


## Próximo marco ainda não atingido (ou -1 se acabaram).
func proximo_marco(id: String) -> int:
	var qtd: int = negocios[id]["qtd"]
	for marco in NegociosDB.MARCOS:
		if qtd < marco:
			return marco
	return -1


## Custo de comprar n unidades a partir da quantidade atual.
## Soma de PG: primeiro × (r^n − 1) / (r − 1)
func custo_lote(id: String, n: int) -> float:
	if n <= 0:
		return 0.0
	var d: Dictionary = NegociosDB.get_negocio(id)
	var qtd: int = negocios[id]["qtd"]
	var r: float = NegociosDB.CRESCIMENTO
	var primeiro: float = d["custo_base"] * pow(r, maxi(qtd - 1, 0))
	return primeiro * (pow(r, n) - 1.0) / (r - 1.0)


## Quantas unidades o jogador pode comprar agora com o saldo atual.
func max_compravel(id: String) -> int:
	var d: Dictionary = NegociosDB.get_negocio(id)
	var qtd: int = negocios[id]["qtd"]
	var r: float = NegociosDB.CRESCIMENTO
	var primeiro: float = d["custo_base"] * pow(r, maxi(qtd - 1, 0))
	if saldo < primeiro:
		return 0
	# n = floor(log(1 + saldo*(r-1)/primeiro) / log(r))
	var n := int(floor(log(1.0 + saldo * (r - 1.0) / primeiro) / log(r) + 0.000001))
	while n > 0 and custo_lote(id, n) > saldo + 0.0001:
		n -= 1
	return n


## Quantidade que o botão "Comprar" vai tentar comprar (mostra pelo menos 1).
func qtd_para_comprar(id: String) -> int:
	if multiplicador_compra == 0:
		return maxi(max_compravel(id), 1)
	return multiplicador_compra


func comprar(id: String) -> bool:
	if not negocios[id]["desbloqueado"]:
		return false
	var n := qtd_para_comprar(id)
	if not gastar(custo_lote(id, n)):
		acao.emit("erro")
		return false
	negocios[id]["qtd"] += n
	acao.emit("compra")
	negocio_mudou.emit(id)
	verificar_conquistas()
	return true


## O negócio exigido antes deste já está aberto?
func negocio_liberado(id: String) -> bool:
	var req: String = NegociosDB.get_negocio(id).get("requer", "")
	return req == "" or negocios[req]["desbloqueado"]


func desbloquear(id: String) -> bool:
	var d: Dictionary = NegociosDB.get_negocio(id)
	if negocios[id]["desbloqueado"] or not negocio_liberado(id):
		return false
	if not gastar(d["desbloqueio"]):
		acao.emit("erro")
		return false
	acao.emit("desbloqueio")
	negocios[id]["desbloqueado"] = true
	negocios[id]["qtd"] = 1
	negocio_mudou.emit(id)
	var f := int(d.get("fase", 1))
	if f > fase and fase < 3:
		mudar_fase(f)
	if f == 2:
		historia.emit(id)
	verificar_conquistas()
	return true


## 1 = 1951 (gás), 2 = anos 60 (Grupo Edson Queiroz), 3 = 1971 (universidade).
func mudar_fase(f: int) -> void:
	fase = f
	ano = [1951, 1951, 1960, 1971][clampi(f, 1, 3)]
	ano_mudou.emit()
	melhorias_mudaram.emit()
	for n in NegociosDB.LISTA:
		negocio_mudou.emit(n["id"])
	fase_mudou.emit(f)


## Texto da pílula do HUD: "1951", "Anos 60", "1971", "1973".
func rotulo_periodo() -> String:
	return "Anos 60" if ano == 1960 else str(ano)


func contratar_gerente(id: String) -> bool:
	var d: Dictionary = NegociosDB.get_negocio(id)
	if negocios[id]["gerente"] or not negocios[id]["desbloqueado"]:
		return false
	if not gastar(d["gerente"]):
		acao.emit("erro")
		return false
	acao.emit("gerente")
	negocios[id]["gerente"] = true
	if not ciclo_rodando(id):
		iniciar_ciclo(id)
	negocio_mudou.emit(id)
	verificar_conquistas()
	return true


func set_multiplicador(m: int) -> void:
	multiplicador_compra = m
	multiplicador_mudou.emit()


# ---------- Melhorias (árvore) ----------
## "comprada", "disponivel", "fase" (precisa de fase maior) ou "bloqueada" (falta o pai).
func estado_melhoria(id: String) -> String:
	if melhorias.has(id):
		return "comprada"
	var m: Dictionary = MelhoriasDB.get_melhoria(id)
	if fase < int(m["fase"]):
		return "fase"
	if m["pai"] != "" and not melhorias.has(m["pai"]):
		return "bloqueada"
	return "disponivel"


func comprar_melhoria(id: String) -> bool:
	if estado_melhoria(id) != "disponivel":
		return false
	var m: Dictionary = MelhoriasDB.get_melhoria(id)
	if not gastar(m["custo"]):
		acao.emit("erro")
		return false
	acao.emit("melhoria")
	melhorias[id] = true
	melhorias_mudaram.emit()
	for n in NegociosDB.LISTA:
		if m["alvo"] == "todos" or m["alvo"] == n["id"]:
			negocio_mudou.emit(n["id"])
	verificar_conquistas()
	return true


# ---------- Campus (grafo de requisitos) ----------
func requisito_concluido(id: String) -> bool:
	return campus.get(id, false)


func requisito_disponivel(id: String) -> bool:
	var req: String = CampusDB.NOS[id].get("requer_negocio", "")
	if req != "" and not negocios[req]["desbloqueado"]:
		return false
	return CampusDB.disponivel(id, campus)


## Negócio que ainda falta abrir para liberar o requisito ("" se nenhum).
func negocio_faltando(id: String) -> String:
	var req: String = CampusDB.NOS[id].get("requer_negocio", "")
	if req != "" and not negocios[req]["desbloqueado"]:
		return req
	return ""


func requisitos_cumpridos() -> int:
	return campus.size()


## Preço da próxima compra do requisito (para "prof", o próximo professor).
func custo_requisito(id: String) -> float:
	var n: Dictionary = CampusDB.NOS[id]
	if n["tipo"] == "qtd":
		return n["custo"] * pow(CampusDB.CRESCIMENTO_QTD, professores)
	return n["custo"]


func comprar_requisito(id: String) -> bool:
	if not requisito_disponivel(id):
		return false
	if not gastar(custo_requisito(id)):
		acao.emit("erro")
		return false
	acao.emit("construcao")
	var n: Dictionary = CampusDB.NOS[id]
	if n["tipo"] == "qtd":
		professores += 1
		if professores >= int(n["meta"]):
			campus[id] = true
	else:
		campus[id] = true
	campus_mudou.emit()
	if id == "fund" and campus.has("fund"):
		mudar_fase(3)
	if campus.has(id) and id in ["fund", "terr", "prof", "inau"]:
		historia.emit(id)
	verificar_conquistas()
	if id == "inau" and campus.has("inau"):
		ano = 1973
		ano_mudou.emit()
		save_game()
		campus_concluido.emit()
	return true


# ---------- Conquistas ----------
func dar_conquista(id: String) -> void:
	if conquistas.has(id):
		return
	var c: Dictionary = ConquistasDB.get_conquista(id)
	if c.is_empty():
		return
	conquistas[id] = true
	conquista_obtida.emit(id, c["nome"])


## Confere as condições das conquistas automáticas.
func verificar_conquistas() -> void:
	var abertos := 0
	var com_gerente := 0
	var max_qtd := 0
	for id in negocios:
		if negocios[id]["desbloqueado"]:
			abertos += 1
		if negocios[id]["gerente"]:
			com_gerente += 1
		max_qtd = maxi(max_qtd, negocios[id]["qtd"])
	if abertos >= 2:
		dar_conquista("primeiro_negocio")
	if _todos_abertos(NegociosDB.da_fase(1)):
		dar_conquista("todos_negocios")
	if negocios["radio"]["desbloqueado"]:
		dar_conquista("fase2")
	if _todos_abertos(NegociosDB.da_fase(2)):
		dar_conquista("grupo_completo")
	if com_gerente >= 1:
		dar_conquista("primeiro_gerente")
	if com_gerente == negocios.size():
		dar_conquista("todos_gerentes")
	if max_qtd >= 100:
		dar_conquista("cem_unidades")
	if saldo >= 1000000.0:
		dar_conquista("milionario")
	var todas := true
	for m in MelhoriasDB.LISTA:
		if int(m["fase"]) <= 1 and not melhorias.has(m["id"]):
			todas = false
	if todas:
		dar_conquista("melhorias_fase1")
	if melhorias.size() == MelhoriasDB.LISTA.size():
		dar_conquista("todas_melhorias")
	if campus.has("fund"):
		dar_conquista("fundacao")
	if campus.has("sala"):
		dar_conquista("primeira_construcao")
	if campus.has("prof"):
		dar_conquista("professores")
	if campus.has("inau"):
		dar_conquista("inauguracao")


func _todos_abertos(ids: Array) -> bool:
	for id in ids:
		if not negocios[id]["desbloqueado"]:
			return false
	return true


## Renda por segundo agora: negócios com gerente ou com ciclo em andamento.
func renda_por_segundo() -> float:
	var total := 0.0
	for id in negocios:
		if negocios[id]["desbloqueado"] and (negocios[id]["gerente"] or ciclo_rodando(id)):
			total += receita_ciclo(id) / float(NegociosDB.get_negocio(id)["ciclo"])
	return total


# ---------- Ganho offline ----------
## Receita por segundo dos negócios que têm gerente (só eles rendem com o jogo fechado).
func renda_por_segundo_gerentes() -> float:
	var total := 0.0
	for id in negocios:
		if negocios[id]["gerente"] and negocios[id]["desbloqueado"]:
			total += receita_ciclo(id) / float(NegociosDB.get_negocio(id)["ciclo"])
	return total


func _calcular_offline(salvo_em: float) -> void:
	offline_seg = 0.0
	offline_ganho = 0.0
	if salvo_em <= 0.0:
		return
	var seg := clampf(Time.get_unix_time_from_system() - salvo_em, 0.0, OFFLINE_MAX_SEG)
	var ganho := renda_por_segundo_gerentes() * seg
	if seg >= OFFLINE_MIN_SEG and ganho > 0.0:
		offline_seg = seg
		offline_ganho = ganho


## Chamado quando o jogador clica em "Coletar".
func coletar_offline() -> void:
	if offline_ganho <= 0.0:
		return
	total_ganho += offline_ganho
	adicionar_saldo(offline_ganho)
	offline_ganho = 0.0
	offline_seg = 0.0
	dar_conquista("offline")


## "2 h 15 min", "5 min", "40 s"
static func formatar_tempo(seg: float) -> String:
	var s := int(seg)
	var h := s / 3600
	var m := (s % 3600) / 60
	if h > 0:
		return "%d h %d min" % [h, m] if m > 0 else "%d h" % h
	if m > 0:
		return "%d min" % m
	return "%d s" % s


# ---------- Tutorial ----------
func preparar_tutorial() -> void:
	_resetar_partida()
	fator_ciclo = 1.0
	for k in abas_liberadas:
		abas_liberadas[k] = false
	tutorial_ativo = true
	abas_mudaram.emit()
	saldo_mudou.emit()


func liberar_aba(chave: String) -> void:
	abas_liberadas[chave] = true
	abas_mudaram.emit()


func liberar_todas_abas() -> void:
	for k in abas_liberadas:
		abas_liberadas[k] = true
	abas_mudaram.emit()


## Fim normal do tutorial: o progresso feito durante ele é mantido.
func concluir_tutorial() -> void:
	fator_ciclo = 1.0
	tutorial_ativo = false
	tutorial_concluido = true
	liberar_todas_abas()
	save_game()


## "Pular": começa o jogo limpo, sem o que foi dado durante o tutorial.
func pular_tutorial() -> void:
	_resetar_partida()
	concluir_tutorial()


# ---------- Formatação ----------
## Formata em estilo brasileiro: 1.020 / 4,60 / 1,25 mi ...
func formatar(valor: float, casas_decimais: bool = false) -> String:
	const SUFIXOS := ["", "", " mi", " bi", " tri", " qua", " qui"]
	if valor >= 1000000.0:
		var i := 0
		var v := valor
		while v >= 1000.0 and i < 6:
			v /= 1000.0
			i += 1
		if i < SUFIXOS.size():
			return ("%.2f" % v).replace(".", ",") + SUFIXOS[i]
		return "%.2e" % valor
	var inteiro := int(floor(valor))
	var s := _milhares(inteiro)
	if casas_decimais or (valor - inteiro > 0.004 and valor < 1000.0):
		var cents := int(round((valor - inteiro) * 100.0))
		if cents >= 100:
			cents = 0
			s = _milhares(inteiro + 1)
		s += "," + ("%02d" % cents)
	return s


func _milhares(n: int) -> String:
	var s := str(n)
	var out := ""
	var cont := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		cont += 1
		if cont % 3 == 0 and i > 0:
			out = "." + out
	return out


# ---------- Save do jogo ----------
func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func new_game() -> void:
	_resetar_partida()
	tutorial_concluido = false
	save_game()


func save_game() -> void:
	if tutorial_ativo:
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_error("Não foi possível salvar o jogo.")
		return
	f.store_string(JSON.stringify({
		"saldo": saldo,
		"ano": ano,
		"fase": fase,
		"tutorial_concluido": tutorial_concluido,
		"negocios": negocios,
		"melhorias": melhorias.keys(),
		"campus": campus.keys(),
		"professores": professores,
		"conquistas": conquistas.keys(),
		"tempo_jogado": tempo_jogado,
		"total_ganho": total_ganho,
		"salvo_em": Time.get_unix_time_from_system(),
	}))


func load_game() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return false
	_resetar_partida()
	saldo = data.get("saldo", 0.0)
	ano = int(data.get("ano", 1951))
	fase = int(data.get("fase", 1))
	tutorial_concluido = data.get("tutorial_concluido", false)
	tutorial_ativo = false
	liberar_todas_abas()
	var salvos = data.get("negocios", {})
	if typeof(salvos) == TYPE_DICTIONARY:
		for id in salvos:
			if negocios.has(id) and typeof(salvos[id]) == TYPE_DICTIONARY:
				negocios[id]["desbloqueado"] = bool(salvos[id].get("desbloqueado", false))
				negocios[id]["qtd"] = int(salvos[id].get("qtd", 0))
				negocios[id]["gerente"] = bool(salvos[id].get("gerente", false))
	for id in data.get("melhorias", []):
		if not MelhoriasDB.get_melhoria(str(id)).is_empty():
			melhorias[str(id)] = true
	for id in data.get("campus", []):
		if CampusDB.NOS.has(str(id)):
			campus[str(id)] = true
	professores = int(data.get("professores", 0))
	for id in data.get("conquistas", []):
		if not ConquistasDB.get_conquista(str(id)).is_empty():
			conquistas[str(id)] = true
	tempo_jogado = float(data.get("tempo_jogado", 0.0))
	total_ganho = float(data.get("total_ganho", 0.0))
	_calcular_offline(float(data.get("salvo_em", 0.0)))
	return true


# ---------- Opções ----------
func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "volume_master", volume_master)
	cfg.set_value("audio", "volume_musica", volume_musica)
	cfg.set_value("audio", "volume_efeitos", volume_efeitos)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.save(SETTINGS_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	volume_master = cfg.get_value("audio", "volume_master", 0.8)
	volume_musica = cfg.get_value("audio", "volume_musica", 0.7)
	volume_efeitos = cfg.get_value("audio", "volume_efeitos", 0.9)
	fullscreen = cfg.get_value("video", "fullscreen", false)


func apply_settings() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume_master, 0.0001)))
	var som := get_node_or_null("/root/Som")
	if som:
		som.aplicar_volumes()
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen
		else DisplayServer.WINDOW_MODE_WINDOWED
	)
