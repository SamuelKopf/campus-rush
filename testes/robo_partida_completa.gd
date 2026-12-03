extends SceneTree
## Robô que joga o Campus Rush do título até a inauguração, PELA INTERFACE:
## um cursor visível vai até cada botão e o clique é um evento de mouse de verdade
## (push_input), então o jogo reage como reagiria a uma pessoa.
## Trechos de espera rodam acelerados (Engine.time_scale) com um aviso na tela.
## Cada quadro de vídeo = 1/30 s. Foi assim que o vídeo de gameplay foi gravado.
##
## Jogar e assistir (na pasta do projeto):
##   godot --fixed-fps 30 --script res://testes/robo_partida_completa.gd
## Gravar o vídeo (cria partida.avi):
##   godot --fixed-fps 30 --write-movie partida.avi --script res://testes/robo_partida_completa.gd
## Atenção: o robô começa um jogo novo. Se houver um save, ele é copiado antes para
## user://savegame_antes_do_robo.json.

var CURSOR_PNG := ProjectSettings.globalize_path("res://testes/cursor_robo.png")
const VEL_ESPERA := 16.0     # velocidade quando o robô só está esperando dinheiro
const VEL_ACAO := 2.0        # velocidade enquanto clica em painéis
const LOG_A_CADA := 900      # quadros

var gs
var scn
var quadro := 0
var _camada: CanvasLayer
var _cursor: TextureRect
var _cursor_pos := Vector2(640, 400)
var _chip: PanelContainer
var _chip_lbl: Label
var _legenda: Label
var _fim := false
var _ultima_vel := 1.0
var _log: Array = []


func _initialize() -> void:
	gs = root.get_node("GameState")
	var save := ProjectSettings.globalize_path("user://savegame.json")
	if FileAccess.file_exists(save):
		DirAccess.copy_absolute(save, ProjectSettings.globalize_path("user://savegame_antes_do_robo.json"))
		DirAccess.remove_absolute(save)
	_montar_overlay()
	change_scene_to_file("res://scenes/title_screen.tscn")
	_rodar.call_deferred()


func _process(_d: float) -> bool:
	quadro += 1
	if quadro % LOG_A_CADA == 0:
		print("[q%d %.1f min] fase=%d saldo=%s campus=%d vel=%.0f" % [quadro, quadro / 1800.0, gs.fase, gs.formatar(gs.saldo), gs.campus.size(), Engine.time_scale])
	return _fim


# =====================================================================
#  Overlay: cursor, aviso de velocidade, legenda
# =====================================================================
func _montar_overlay() -> void:
	_camada = CanvasLayer.new()
	_camada.layer = 120
	root.add_child.call_deferred(_camada)
	var img := Image.load_from_file(CURSOR_PNG)
	_cursor = TextureRect.new()
	_cursor.texture = ImageTexture.create_from_image(img)
	_cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cursor.position = _cursor_pos - Vector2(4, 4)
	_camada.add_child(_cursor)
	_chip = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.165, 0.102, 0.071, 0.88)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 6
	sb.content_margin_bottom = 8
	_chip.add_theme_stylebox_override("panel", sb)
	_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chip.position = Vector2(20, 664)
	_chip_lbl = Label.new()
	_chip_lbl.add_theme_font_override("font", load("res://assets/fontes/Baloo2-Variavel.ttf"))
	_chip_lbl.add_theme_font_size_override("font_size", 22)
	_chip_lbl.add_theme_color_override("font_color", Color("FFC93C"))
	_chip.add_child(_chip_lbl)
	_chip.visible = false
	_camada.add_child(_chip)
	_legenda = Label.new()
	_legenda.add_theme_font_override("font", load("res://assets/fontes/Baloo2-Variavel.ttf"))
	_legenda.add_theme_font_size_override("font_size", 30)
	_legenda.add_theme_color_override("font_color", Color.WHITE)
	_legenda.add_theme_color_override("font_outline_color", Color("2A1A12"))
	_legenda.add_theme_constant_override("outline_size", 10)
	_legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legenda.size = Vector2(1280, 60)
	_legenda.position = Vector2(0, 640)
	_legenda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legenda.visible = false
	_camada.add_child(_legenda)


func velocidade(v: float) -> void:
	Engine.time_scale = v
	_chip.visible = v > 1.01
	_chip_lbl.text = "▶▶ trecho acelerado %d×" % int(v)
	if v != _ultima_vel:
		_ultima_vel = v


func legenda(txt: String, seg: float) -> void:
	_legenda.text = txt
	_legenda.visible = true
	var q := int(seg * 30)
	_esconder_legenda_depois(q)


func _esconder_legenda_depois(q: int) -> void:
	for i in q:
		await process_frame
	_legenda.visible = false


# =====================================================================
#  Esperas e cliques (contados em quadros de vídeo, não em tempo de jogo)
# =====================================================================
func video(seg: float) -> void:
	for i in int(seg * 30):
		await process_frame


func mover(alvo: Vector2, seg: float = -1.0) -> void:
	var de := _cursor_pos
	if seg < 0:
		seg = clampf(de.distance_to(alvo) / 1400.0, 0.18, 0.55)
	var n := maxi(1, int(seg * 30))
	for i in n:
		var t := float(i + 1) / n
		t = t * t * (3.0 - 2.0 * t)
		_cursor_pos = de.lerp(alvo, t)
		_cursor.position = _cursor_pos - Vector2(4, 4)
		var mm := InputEventMouseMotion.new()
		mm.position = _cursor_pos
		mm.global_position = _cursor_pos
		root.push_input(mm, true)
		await process_frame


func clicar(alvo: Vector2, pausa: float = 0.15) -> void:
	await mover(alvo)
	await video(0.06)
	_anel(alvo)
	for pressionado in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressionado
		ev.position = alvo
		ev.global_position = alvo
		root.push_input(ev, true)
		_cursor.scale = Vector2(0.85, 0.85) if pressionado else Vector2.ONE
		await process_frame
	await video(pausa)


func _anel(p: Vector2) -> void:
	var l := Line2D.new()
	l.width = 4.0
	l.default_color = Color("FFC93C")
	var pts := PackedVector2Array()
	for k in 25:
		var a := TAU * k / 24.0
		pts.append(Vector2(cos(a), sin(a)) * 10.0)
	l.points = pts
	l.position = p
	_camada.add_child(l)
	_cursor.move_to_front.call_deferred()
	var n := 10
	for i in n:
		await process_frame
		l.scale = Vector2.ONE * (1.0 + i * 0.25)
		l.modulate.a = 1.0 - float(i) / n
	l.queue_free()


# =====================================================================
#  Roteiro principal
# =====================================================================
func _rodar() -> void:
	await video(0.5)
	velocidade(1.0)
	legenda("Campus Rush · partida completa", 3.5)
	await video(3.5)
	for tentativa in 5:
		await clicar(Vector2(640, 384), 0.3)      # Novo jogo
		await video(1.0)
		if current_scene and current_scene.name == "TitleScreen" and current_scene._confirm.visible:
			await clicar(Vector2(792, 484), 0.3)  # "Começar novo" (havia um save)
			await video(1.0)
		if current_scene and current_scene.name == "GameScreen":
			break
	scn = current_scene
	print("cena atual: ", scn.name if scn else "nenhuma", " q", quadro)
	await _tutorial()
	_log.append("tutorial: quadro %d" % quadro)
	await _jogo_livre()
	print("PARTIDA CONCLUÍDA no quadro ", quadro, " (", quadro / 1800.0, " min de vídeo)")
	for l in _log:
		print("  ", l)
	_fim = true


# ---------- Tutorial ----------
const ACOES := {
	"Q09": Vector2(312, 248), "Q15": Vector2(312, 248), "Q18": Vector2(504, 276), "Q23": Vector2(760, 44),
	"Q25": Vector2(1092, 318), "Q27": Vector2(100, 180), "Q28": Vector2(1104, 260),
	"Q33": Vector2(100, 328), "Q34": Vector2(396, 490), "Q38": Vector2(100, 624), "Q41": Vector2(1004, 626),
}


func _tutorial() -> void:
	var ultimo := ""
	var desde := 0
	while true:
		scn = current_scene
		var t = scn.get("_tutorial") if scn else null
		if t == null or not is_instance_valid(t):
			if gs.tutorial_concluido:
				return
			await process_frame
			continue
		var p: String = t.passo
		if p != ultimo:
			ultimo = p
			desde = quadro
			print("  tutorial ", p, " q", quadro)
		# janela "Bem-vindo de volta" do Q32
		var modal = _modal_em(t)
		if modal:
			await video(2.0)
			await clicar(Vector2(640, 484), 0.4)
			continue
		if t._aguardando_clique and quadro - desde > 75:
			t._liberado_em = 0  # o tutorial ignora cliques nos primeiros 250 ms (pensado para pessoas)
			await clicar(Vector2(clampf(_cursor_pos.x, 300, 1000), 400), 0.2)
			desde = quadro
			continue
		if ACOES.has(p) and quadro - desde > 45:
			var alvo: Vector2 = ACOES[p]
			if p in ["Q09", "Q15"]:
				if not gs.ciclo_rodando("botijoes"):
					await clicar(alvo, 0.1)
				else:
					await process_frame
			else:
				await clicar(alvo, 0.6)
				desde = quadro
			continue
		await process_frame


func _modal_em(n: Node) -> Node:
	for c in n.get_children():
		if c.has_signal("escolhido"):
			return c
	return null


# ---------- Jogo livre ----------
func _jogo_livre() -> void:
	scn = current_scene
	await video(1.0)
	legenda("Agora é com o jogador: comprar, contratar gerentes e juntar dinheiro", 4.0)
	await clicar(Vector2(904, 44), 0.4)             # lote "Máx"
	var mostrou_vel := false
	while true:
		scn = current_scene
		if scn._tela_final != null:
			velocidade(1.0)
			await video(10.0)
			return
		# cena animada tocando: velocidade normal, só assistir
		if scn._cena_tocando:
			velocidade(1.0)
			await video(0.5)
			continue
		# notícia de evento: aproveitar
		if scn._banner_evento != null and is_instance_valid(scn._banner_evento) and not gs.evento_oferta.is_empty():
			velocidade(1.0)
			await video(1.2)
			await clicar(Vector2(856, 210), 0.8)
			continue
		if scn._overlay.visible:
			await _fechar_painel()
			continue
		var op := _melhor_opcao()
		if not op.is_empty():
			velocidade(VEL_ACAO)
			await _executar(op)
			continue
		# nada para comprar: clicar nos negócios sem gerente e esperar acelerado
		velocidade(VEL_ESPERA)
		if not mostrou_vel:
			mostrou_vel = true
			legenda("Esperando o dinheiro render: o vídeo acelera nesses trechos", 4.0)
		var clicou := false
		for i in 4:
			var id: String = scn.NegociosDB.LISTA[i]["id"]
			if gs.negocios[id]["desbloqueado"] and not gs.negocios[id]["gerente"] and not gs.ciclo_rodando(id):
				await _garantir_visivel(i)
				await clicar(_pos_card(i, Vector2(108, 144)), 0.05)
				clicou = true
		if not clicou:
			await video(0.2)


## Escolhe a compra de melhor retorno (igual ao simulador usado no balanceamento).
func _melhor_opcao() -> Dictionary:
	var renda := maxf(gs.renda_por_segundo(), 0.01)
	# campus primeiro: se dá para comprar, compra; se falta pouco, junta dinheiro
	var req := _proximo_requisito()
	var reserva := 0.0
	if req != "":
		var c: float = gs.custo_requisito(req)
		if gs.saldo >= c:
			return {"tipo": "campus", "id": req}
		if c / renda < 150.0:
			reserva = c
	var melhor := {}
	var melhor_pb := 240.0
	var lista = scn.NegociosDB.LISTA
	for i in lista.size():
		var n: Dictionary = lista[i]
		var id: String = n["id"]
		var st: Dictionary = gs.negocios[id]
		var por_seg: float = n["receita"] * gs.multiplicador_total(id) / float(n["ciclo"])
		if not st["gerente"]:
			por_seg *= 0.5
		if not st["desbloqueado"]:
			if gs.negocio_liberado(id):
				_considerar(melhor, {"tipo": "abrir", "i": i}, n["desbloqueio"], por_seg, reserva)
			continue
		_considerar(melhor, {"tipo": "comprar", "i": i}, gs.custo_lote(id, 1), por_seg, reserva)
		if not st["gerente"]:
			_considerar(melhor, {"tipo": "gerente", "i": i}, n["gerente"], n["receita"] * st["qtd"] * gs.multiplicador_total(id) / float(n["ciclo"]) * 0.5, reserva)
	var ml = scn.MelhoriasDB.LISTA
	for k in ml.size():
		var m: Dictionary = ml[k]
		if gs.estado_melhoria(m["id"]) != "disponivel":
			continue
		var ganho := 0.0
		for i in lista.size():
			var id2: String = lista[i]["id"]
			if gs.negocios[id2]["desbloqueado"] and (m["alvo"] == "todos" or m["alvo"] == id2):
				ganho += gs.receita_ciclo(id2) / float(lista[i]["ciclo"]) * (m["mult"] - 1.0)
		_considerar(melhor, {"tipo": "melhoria", "k": k}, m["custo"], ganho, reserva)
	if melhor.is_empty() or melhor["pb"] > melhor_pb:
		return {}
	return melhor["op"]


func _considerar(melhor: Dictionary, op: Dictionary, custo: float, ganho: float, reserva: float) -> void:
	if ganho <= 0.0 or custo > gs.saldo - reserva:
		return
	var pb := custo / ganho
	if melhor.is_empty() or pb < melhor["pb"]:
		melhor["pb"] = pb
		melhor["op"] = op


func _proximo_requisito() -> String:
	for id in scn.CampusDB.ordem_topologica():
		if gs.requisito_disponivel(id):
			return id
	return ""


func _executar(op: Dictionary) -> void:
	match op["tipo"]:
		"abrir":
			await _garantir_visivel(op["i"])
			await clicar(_pos_card(op["i"], Vector2(352, 214)), 0.3)
		"comprar":
			await _garantir_visivel(op["i"])
			await clicar(_pos_card(op["i"], Vector2(300, 172)), 0.1)
		"gerente":
			await _abrir_painel(Vector2(100, 180))
			var sc: ScrollContainer = _scroll_do_painel()
			var i: int = op["i"]
			if sc:
				sc.scroll_vertical = maxi(0, 132 * (i - 2))
				await video(0.2)
			var y := 100 + 90 + 132 * i + 62 - (sc.scroll_vertical if sc else 0)
			await clicar(Vector2(1102, y), 0.5)
			await _fechar_painel()
		"melhoria":
			var k: int = op["k"]
			await _abrir_painel(Vector2(100, 328))
			for p in k / 3:
				await clicar(Vector2(1172, 584), 0.25)
			await clicar(Vector2(396 + 340 * (k % 3), 490), 0.7)
			await _fechar_painel()
		"campus":
			await _abrir_painel(Vector2(100, 624))
			var ordem: Array = scn.CampusDB.ordem_topologica()
			var idx := ordem.find(op["id"])
			var pos := Vector2(204 + 594 + 224 * (idx % 2) + 70, 100 + 268 + 44 * (idx / 2))
			await clicar(pos, 0.8)
			await clicar(Vector2(792, 484), 0.6)        # botão "Comprar"/"Contratar" da janela
			if scn._overlay.visible and not scn._cena_tocando:
				await _fechar_painel()


func _abrir_painel(aba: Vector2) -> void:
	if scn._overlay.visible:
		await _fechar_painel()
	await clicar(aba, 0.5)


func _fechar_painel() -> void:
	if scn._overlay.visible:
		await clicar(Vector2(1220, 142), 0.3)


func _scroll_do_painel() -> ScrollContainer:
	for c in scn._overlay_conteudo.get_children():
		if c is ScrollContainer:
			return c
	return null


func _pos_card(i: int, local: Vector2) -> Vector2:
	var s: int = scn._cards_scroll.scroll_vertical
	return Vector2(204 + (i % 2) * 536, 104 + (i / 2) * 296 - s) + local


## Rola a lista de cards até o card i aparecer inteiro.
func _garantir_visivel(i: int) -> void:
	var sc: ScrollContainer = scn._cards_scroll
	var topo := (i / 2) * 296
	var s := sc.scroll_vertical
	if topo >= s and topo + 288 <= s + 616:
		return
	var alvo := clampi(topo - 160, 0, int(sc.get_v_scroll_bar().max_value))
	var de := s
	for f in 9:
		sc.scroll_vertical = int(lerpf(de, alvo, (f + 1) / 9.0))
		await process_frame
	await video(0.1)
