extends Control
## Cena animada entre fases (Edson fechando negócios, assinando contratos...).
## Uso:  var c = CenaAnimada.new(); pai.add_child(c); await c.tocar("radio")
## Os roteiros ficam em roteiros_cenas.gd. Clicar avança as falas; o botão
## "Pular cena" encerra na hora. Tudo que espera usa `_arvore` (guardada no
## _ready) porque, se a cena do jogo trocar no meio, get_tree() vira null.

signal terminou

const E := preload("res://scripts/ui_style.gd")
const Roteiros := preload("res://scripts/roteiros_cenas.gd")
const Cenario := preload("res://scripts/cenario.gd")
const CUT := "cenas/cutscenes/"

const ESCALA := 0.95
const PIVO := Vector2(176, 444)          # pés no PNG 352x460
## Distância entre os pés para as mãos se encontrarem (Edson aponta / outro estende).
const DIST_APERTO := 290.0 * ESCALA

const PERSONAGENS := {
	"edson": {"nome": "Edson", "pasta": "personagens/edson/edson_corpo_%s.png",
		"retrato": "personagens/edson/edson_retrato_feliz.png",
		"poses": {"neutro": "neutro", "estende": "aponta", "acena": "acena", "comemora": "comemora", "aponta": "aponta"}},
}
const OUTROS := ["empresario", "engenheiro", "professora", "tabeliao", "estudante1", "estudante2"]

var _arvore: SceneTree
var _pular := false
var _clicou := false
var _fundo: Control
var _atras: Control
var _atores_raiz: Control
var _frente: Control
var _baloes: Control
var _overlay: Control
var _atores: Dictionary = {}     # id -> {raiz, sprite, sombra, personagem, nome, andando}
var _objetos: Dictionary = {}
var _chao := 650.0
var _t := 0.0
var _fita: Dictionary = {}
## Fase da cena: define a roupa do Edson (1 = original, 2 = colete, 3 = terno).
var _fase_cena := 1


func _ready() -> void:
	_arvore = get_tree()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 50
	for n in ["_fundo", "_atras", "_atores_raiz", "_frente", "_baloes", "_overlay"]:
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.size = Vector2(1280, 720)
		add_child(c)
		set(n, c)
	var preto := ColorRect.new()
	preto.color = Color.BLACK
	preto.size = Vector2(1280, 720)
	preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fundo.add_child(preto)
	# botão "Pular cena"
	var bg := E.nove(self, "ui/hud/botao_pular_tutorial.png", Vector2(1040, 16), Vector2(220, 56), [20, 20, 20, 20])
	E.texto(self, "Pular cena ▶▶", 1150, 54, 22, 700, E.CONTORNO, "centro", 0.0, 210)
	var b := E.area_clique(self, Vector2(1040, 16), Vector2(220, 56))
	b.pressed.connect(func() -> void: _pular = true)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		_clicou = true


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ui_accept"):
		_clicou = true
	elif ev.is_action_pressed("ui_cancel"):
		_pular = true


func _process(delta: float) -> void:
	_t += delta
	for id in _atores:
		var a: Dictionary = _atores[id]
		var sp: TextureRect = a["sprite"]
		if a["andando"]:
			sp.position.y = a["base_y"] - absf(sin(_t * 11.0)) * 10.0
			sp.rotation = sin(_t * 11.0) * 0.04
		else:
			# respiração
			sp.position.y = a["base_y"] + sin(_t * 2.2 + a["fase"]) * 2.0
			sp.rotation = 0.0


# =====================================================================
func tocar(nome: String) -> void:
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3)
	for passo in Roteiros.CENAS.get(nome, []):
		if _pular or not is_inside_tree():
			break
		await _executar(passo)
	if is_inside_tree():
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.35)
		await tw.finished
	terminou.emit()
	queue_free()


func _executar(p: Array) -> void:
	match p[0]:
		"fundo": _montar_fundo(p[1], p[2])
		"titulo": await _titulo(p[1], p[2], p[3])
		"ator": _criar_ator(p[1], p[2], p[3], p[4], p[5] if p.size() > 5 else "")
		"entra":
			_criar_ator(p[1], p[2], p[3], p[5], p[6] if p.size() > 6 else "")
			await _andar(p[1], p[4])
		"anda": await _andar(p[1], p[2])
		"sai":
			await _andar(p[1], p[2])
			_atores[p[1]]["raiz"].visible = false
		"pose": _pose(p[1], p[2])
		"fala": await _fala(p[1], p[2])
		"aperto": await _aperto(p[1], p[2])
		"assina": await _assinar(p[1], p[2], p[3])
		"objeto": await _objeto(p[1], p[2], p[3], p[4], p[5])
		"tira": await _tirar(p[1])
		"ondas": await _ondas(p[1])
		"faixa": await _faixa(p[1])
		"confete": _confete()
		"fita": _montar_fita()
		"corta_fita": await _cortar_fita()
		"som": Som.tocar(p[1])
		"espera": await _espera(p[1])


func _espera(seg: float) -> void:
	var t := 0.0
	while t < seg and not _pular and is_inside_tree():
		await _arvore.process_frame
		t += get_process_delta_time()


## Espera um clique, mas segue sozinho depois de `max_seg`.
func _espera_clique(max_seg: float) -> void:
	_clicou = false
	var t := 0.0
	while not _clicou and t < max_seg and not _pular and is_inside_tree():
		await _arvore.process_frame
		t += get_process_delta_time()


# ---------- Fundo ----------
func _montar_fundo(tipo: String, fase: int) -> void:
	_fase_cena = fase
	for c in _fundo.get_children():
		if not (c is ColorRect):
			c.queue_free()
	for c in _frente.get_children():
		c.queue_free()
	if tipo == "escritorio":
		_chao = 650.0
		var janela := Control.new()
		janela.position = Vector2(420, 96)
		janela.size = Vector2(440, 280)
		janela.clip_contents = true
		janela.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fundo.add_child(janela)
		var cen = Cenario.new()
		cen.fase_fixa = fase
		cen.com_veiculos = false
		cen.position = Vector2(-420, -300)
		janela.add_child(cen)
		E.sprite(_fundo, CUT + "escritorio.png", Vector2.ZERO)
		var mesa := E.sprite(_frente, CUT + "mesa.png", Vector2(340, 520))
		mesa.name = "Mesa"
	else:
		_chao = 690.0
		var cen = Cenario.new()
		cen.fase_fixa = fase
		if tipo == "campus":  # inauguração: campus pronto, com a universidade no centro
			var tudo := {}
			for k in ["fund", "terr", "sala", "lab", "bib", "adm", "prof", "aut", "inau"]:
				tudo[k] = true
			cen.campus_fixo = tudo
		_fundo.add_child(cen)


# ---------- Atores ----------
## Pasta das roupas do Edson por fase.
const ROUPAS_EDSON := {2: "colete", 3: "terno"}


func _png(personagem: String, pose: String) -> String:
	if personagem == "edson" and ROUPAS_EDSON.has(_fase_cena):
		var r: String = ROUPAS_EDSON[_fase_cena]
		var p: String = {"estende": "aponta"}.get(pose, pose)
		return "personagens/edson_%s/edson_%s_%s.png" % [r, r, p]
	if PERSONAGENS.has(personagem):
		var d: Dictionary = PERSONAGENS[personagem]
		return d["pasta"] % d["poses"].get(pose, "neutro")
	return "personagens/%s/%s_%s.png" % [personagem, personagem, pose]


func _retrato(personagem: String) -> String:
	if personagem == "edson" and ROUPAS_EDSON.has(_fase_cena):
		var r: String = ROUPAS_EDSON[_fase_cena]
		return "personagens/edson_%s/edson_%s_retrato_feliz.png" % [r, r]
	if PERSONAGENS.has(personagem):
		return PERSONAGENS[personagem]["retrato"]
	return "personagens/%s/%s_retrato.png" % [personagem, personagem]


func _criar_ator(id: String, personagem: String, x: float, pose: String, nome: String) -> void:
	var raiz := Control.new()
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.position = Vector2(x, _chao)
	_atores_raiz.add_child(raiz)
	var sombra := E.sprite(raiz, "personagens/edson/sombra_personagem.png", -Vector2(96, 20) * ESCALA, Vector2(192, 40) * ESCALA)
	var sp := E.sprite(raiz, _png(personagem, pose), -PIVO * ESCALA, Vector2(352, 460) * ESCALA)
	sp.pivot_offset = PIVO * ESCALA
	if nome == "":
		nome = PERSONAGENS[personagem]["nome"] if PERSONAGENS.has(personagem) else personagem.capitalize()
	_atores[id] = {"raiz": raiz, "sprite": sp, "sombra": sombra, "personagem": personagem, "nome": nome,
		"andando": false, "base_y": sp.position.y, "fase": randf() * 6.0}


func _pose(id: String, pose: String) -> void:
	var a: Dictionary = _atores[id]
	a["sprite"].texture = E.tex(_png(a["personagem"], pose))
	# pulinho ao trocar de pose
	var sp: TextureRect = a["sprite"]
	sp.scale = Vector2(1.06, 0.94)
	create_tween().tween_property(sp, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _andar(id: String, ate_x: float) -> void:
	var a: Dictionary = _atores[id]
	var raiz: Control = a["raiz"]
	var dist := absf(ate_x - raiz.position.x)
	if dist < 1.0:
		return
	a["andando"] = true
	var tw := create_tween()
	tw.tween_property(raiz, "position:x", ate_x, dist / 380.0)
	while tw.is_running() and not _pular and is_inside_tree():
		await _arvore.process_frame
	raiz.position.x = ate_x
	a["andando"] = false


# ---------- Balão de fala ----------
func _fala(id: String, texto: String) -> void:
	var a: Dictionary = _atores[id]
	var raiz: Control = a["raiz"]
	for c in _baloes.get_children():
		c.queue_free()
	var largura := 560.0
	var fonte := E.fonte(600)
	var alt_txt := fonte.get_multiline_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, largura - 140, 26).y
	var alt := maxf(112.0, alt_txt + 62.0)
	var topo_cabeca := raiz.position.y - 444.0 * ESCALA
	var pos := Vector2(clampf(raiz.position.x - largura / 2.0, 20.0, 1260.0 - largura), maxf(topo_cabeca - alt - 34.0, 88.0))

	var b := Control.new()
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.position = pos
	b.size = Vector2(largura, alt)
	_baloes.add_child(b)
	# ponta apontando para a cabeça de quem fala
	var ponta := Polygon2D.new()
	var px := clampf(raiz.position.x - pos.x, 60.0, largura - 60.0)
	ponta.polygon = PackedVector2Array([Vector2(px - 22, alt - 4), Vector2(px + 22, alt - 4), Vector2(px, alt + 30)])
	ponta.color = E.CONTORNO
	b.add_child(ponta)
	var ponta2 := Polygon2D.new()
	ponta2.polygon = PackedVector2Array([Vector2(px - 14, alt - 8), Vector2(px + 14, alt - 8), Vector2(px, alt + 19)])
	ponta2.color = Color("FFF8E6")
	var painel := Panel.new()
	painel.size = Vector2(largura, alt)
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("FFF8E6")
	sb.set_corner_radius_all(26)
	sb.set_border_width_all(6)
	sb.border_color = E.CONTORNO
	painel.add_theme_stylebox_override("panel", sb)
	b.add_child(painel)
	b.add_child(ponta2)
	E.sprite(b, _retrato(a["personagem"]), Vector2(16, alt / 2.0 - 42), Vector2(84, 84))
	E.texto(b, a["nome"], 116, 40, 22, 800, Color("C2302A"), "esquerda", 0.0, 400)
	var l := Label.new()
	var ls := LabelSettings.new()
	ls.font = fonte
	ls.font_size = 26
	ls.font_color = E.CONTORNO
	ls.line_spacing = -4
	l.label_settings = ls
	l.text = texto
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = Vector2(116, 46)
	l.size = Vector2(largura - 140, alt - 50)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.visible_ratio = 0.0
	b.add_child(l)
	b.pivot_offset = Vector2(px, alt)
	b.scale = Vector2(0.6, 0.6)
	create_tween().tween_property(b, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Som.tocar("botao")
	# quem fala dá um pulinho
	var sp: TextureRect = a["sprite"]
	var tw := create_tween()
	tw.tween_property(sp, "scale", Vector2(0.97, 1.04), 0.12)
	tw.tween_property(sp, "scale", Vector2.ONE, 0.18)
	# texto aparecendo letra a letra (clique mostra tudo)
	_clicou = false
	var n := texto.length()
	var t := 0.0
	while l.visible_ratio < 1.0 and not _pular and is_inside_tree():
		await _arvore.process_frame
		t += get_process_delta_time()
		l.visible_ratio = 1.0 if _clicou else minf(1.0, t * 45.0 / maxf(n, 1))
	await _espera_clique(1.4 + n * 0.035)
	if is_instance_valid(b):
		var tw2 := b.create_tween()
		tw2.tween_property(b, "modulate:a", 0.0, 0.15)
		tw2.tween_callback(b.queue_free)


# ---------- Aperto de mão ----------
func _aperto(id_a: String, id_b: String) -> void:
	var ra: Control = _atores[id_a]["raiz"]
	var rb: Control = _atores[id_b]["raiz"]
	var meio := (ra.position.x + rb.position.x) / 2.0
	var xa := meio - DIST_APERTO / 2.0
	var xb := meio + DIST_APERTO / 2.0
	_andar(id_a, xa)
	await _andar(id_b, xb)
	await _espera(0.15)
	_pose(id_a, "estende")
	_pose(id_b, "estende")
	await _espera(0.25)
	# sacode as mãos 3 vezes
	var maos := Vector2(meio, _chao - 222.0 * ESCALA)
	for i in 3:
		for id in [id_a, id_b]:
			var sp: TextureRect = _atores[id]["sprite"]
			var tw := create_tween()
			tw.tween_property(sp, "position:y", _atores[id]["base_y"] - 8.0, 0.09)
			tw.tween_property(sp, "position:y", _atores[id]["base_y"] + 4.0, 0.09)
		await _espera(0.2)
	Som.tocar("compra")
	_explosao_estrelas(maos, 8)
	await _texto_pulando("Negócio fechado!", maos + Vector2(0, -150))
	await _espera(0.5)
	_pose(id_a, "neutro")
	_pose(id_b, "neutro")


func _explosao_estrelas(centro: Vector2, n: int) -> void:
	for i in n:
		var st := E.sprite(_baloes, CUT + "estrela.png", centro - Vector2(24, 24), Vector2(48, 48))
		st.pivot_offset = Vector2(24, 24)
		var ang := TAU * i / n + randf() * 0.3
		var alvo := centro - Vector2(24, 24) + Vector2(cos(ang), sin(ang)) * randf_range(90, 150)
		var tw := st.create_tween().set_parallel(true)
		tw.tween_property(st, "position", alvo, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(st, "rotation", randf_range(-3, 3), 0.55)
		tw.tween_property(st, "modulate:a", 0.0, 0.3).set_delay(0.35)
		tw.chain().tween_callback(st.queue_free)


func _texto_pulando(txt: String, centro: Vector2) -> void:
	var l := E.texto(_baloes, txt, centro.x, centro.y, 46, 800, Color("FFC93C"), "centro", 9.0, 700)
	l.pivot_offset = Vector2(350, 30)
	l.scale = Vector2(0.3, 0.3)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.3)
	tw.tween_callback(l.queue_free)
	await _espera(1.2)


# ---------- Contrato + carimbo ----------
func _assinar(titulo: String, subtitulo: String, carimbo: String) -> void:
	var o := Control.new()
	o.size = Vector2(1280, 720)
	o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(o)
	var esc := ColorRect.new()
	esc.color = Color(0.07, 0.04, 0.024, 0.55)
	esc.size = Vector2(1280, 720)
	esc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	o.add_child(esc)
	var papel := Control.new()
	papel.size = Vector2(332, 420)
	papel.position = Vector2(474, 150)
	papel.pivot_offset = Vector2(166, 210)
	papel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	o.add_child(papel)
	E.sprite(papel, CUT + "contrato.png", Vector2.ZERO)
	E.texto(papel, titulo, 166, 66, 26, 800, E.CONTORNO, "centro", 0.0, 300)
	E.texto(papel, subtitulo, 166, 98, 18, 700, Color("6A5440"), "centro", 0.0, 300)
	var assinatura := Line2D.new()
	assinatura.width = 5.0
	assinatura.default_color = Color("1E3A8A")
	assinatura.joint_mode = Line2D.LINE_JOINT_ROUND
	assinatura.begin_cap_mode = Line2D.LINE_CAP_ROUND
	assinatura.end_cap_mode = Line2D.LINE_CAP_ROUND
	papel.add_child(assinatura)
	var caneta := E.sprite(papel, CUT + "caneta.png", Vector2(240, 220), Vector2(140, 140))
	# entra girando
	papel.rotation = -0.5
	papel.scale = Vector2(0.4, 0.4)
	o.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(o, "modulate:a", 1.0, 0.25)
	tw.tween_property(papel, "rotation", -0.04, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(papel, "scale", Vector2(1.15, 1.15), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _espera(0.6)
	# assinatura (rabisco) desenhada aos poucos, com a caneta acompanhando a ponta
	var pontos := PackedVector2Array()
	var n := 70
	var dur := 1.3
	var t := 0.0
	var feitos := 0
	while feitos < n and not _pular and is_inside_tree():
		await _arvore.process_frame
		t += get_process_delta_time()
		var alvo := mini(n, int(t / dur * n))
		while feitos < alvo:
			var u := float(feitos) / n
			var p := Vector2(52 + u * 150, 352 + sin(u * 26.0) * 11.0 * (1.0 - u * 0.4) - sin(u * 6.0) * 8.0)
			pontos.append(p)
			feitos += 1
		assinatura.points = pontos
		if pontos.size() > 0:
			caneta.position = pontos[pontos.size() - 1] - Vector2(108, 124)
	var tw3 := create_tween()
	tw3.tween_property(caneta, "position", caneta.position + Vector2(140, -60), 0.3)
	tw3.parallel().tween_property(caneta, "modulate:a", 0.0, 0.3)
	await _espera(0.25)
	# carimbo
	var c := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0)
	sb.set_border_width_all(7)
	sb.border_color = Color("C2302A")
	sb.set_corner_radius_all(12)
	c.add_theme_stylebox_override("panel", sb)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = Vector2(250, 76)
	c.position = Vector2(166 - 125, 220)
	c.pivot_offset = Vector2(125, 38)
	papel.add_child(c)
	E.texto(c, carimbo, 125, 52, 38, 800, Color("C2302A"), "centro", 0.0, 250)
	c.rotation = -0.25
	c.scale = Vector2(2.6, 2.6)
	c.modulate.a = 0.0
	var tw4 := create_tween().set_parallel(true)
	tw4.tween_property(c, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw4.tween_property(c, "modulate:a", 0.9, 0.1)
	await _espera(0.16)
	Som.tocar("gerente")
	_tremer(papel, 10.0)
	await _espera_clique(1.4)
	var tw5 := create_tween().set_parallel(true)
	tw5.tween_property(o, "modulate:a", 0.0, 0.3)
	tw5.tween_property(papel, "position:y", papel.position.y + 80.0, 0.3)
	await _espera(0.3)
	o.queue_free()


func _tremer(n: Control, forca: float) -> void:
	var base := n.position
	var tw := create_tween()
	for i in 6:
		tw.tween_property(n, "position", base + Vector2(randf_range(-forca, forca), randf_range(-forca, forca)), 0.03)
	tw.tween_property(n, "position", base, 0.03)


# ---------- Objetos, ondas, faixa, confete ----------
func _objeto(id: String, arquivo: String, centro: Vector2, escala: float, na_frente: bool) -> void:
	var tex := E.tex(arquivo)
	var tam := tex.get_size() * escala
	var o := E.sprite(_frente if na_frente else _atras, arquivo, centro - tam / 2.0, tam)
	o.pivot_offset = tam / 2.0
	o.scale = Vector2.ZERO
	_objetos[id] = o
	Som.tocar("desbloqueio")
	var tw := create_tween()
	tw.tween_property(o, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if na_frente:
		var tw2 := o.create_tween().set_loops()
		tw2.tween_property(o, "position:y", o.position.y - 8.0, 0.8).set_trans(Tween.TRANS_SINE)
		tw2.tween_property(o, "position:y", o.position.y, 0.8).set_trans(Tween.TRANS_SINE)
	await _espera(0.5)


func _tirar(id: String) -> void:
	if not _objetos.has(id):
		return
	var o: TextureRect = _objetos[id]
	_objetos.erase(id)
	var tw := o.create_tween()
	tw.tween_property(o, "scale", Vector2.ZERO, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(o.queue_free)
	await _espera(0.25)


func _ondas(centro: Vector2) -> void:
	for i in 4:
		var anel := Line2D.new()
		anel.width = 7.0
		anel.default_color = Color("FFC93C")
		var pts := PackedVector2Array()
		for k in 33:
			var a := -PI * 0.85 + PI * 0.7 * k / 32.0
			pts.append(Vector2(cos(a), sin(a)) * 30.0)
		anel.points = pts
		anel.position = centro
		_atras.add_child(anel)
		var tw := anel.create_tween().set_parallel(true)
		tw.tween_property(anel, "scale", Vector2(5, 5), 1.4).set_delay(i * 0.3)
		tw.tween_property(anel, "modulate:a", 0.0, 1.4).set_delay(i * 0.3)
		tw.chain().tween_callback(anel.queue_free)
	await _espera(0.8)


func _faixa(texto: String) -> void:
	var f := Control.new()
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.size = Vector2(692, 204)
	f.position = Vector2(294, 90)
	f.pivot_offset = Vector2(346, 102)
	_overlay.add_child(f)
	E.sprite(f, "cenas/abertura/faixa_titulo.png", Vector2.ZERO)
	var tam := 52.0 if texto.length() <= 20 else (46.0 if texto.length() <= 26 else 40.0)
	E.texto(f, texto, 346, 112, tam, 800, Color("FFC93C"), "centro", 10.0, 660)
	f.rotation = -0.05
	f.scale = Vector2(0.2, 0.2)
	Som.tocar("fase")
	var tw := create_tween()
	tw.tween_property(f, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 8:
		var b := E.sprite(f, "ui/efeitos/brilho.png", Vector2(randf_range(20, 640), randf_range(10, 170)), Vector2(40, 40))
		b.pivot_offset = Vector2(20, 20)
		b.scale = Vector2.ZERO
		var tb := b.create_tween()
		tb.tween_interval(0.3 + i * 0.12)
		tb.tween_property(b, "scale", Vector2(1.3, 1.3), 0.25)
		tb.tween_property(b, "scale", Vector2.ZERO, 0.35)
	await _espera_clique(2.6)


func _confete() -> void:
	var cores := [Color("E74C3C"), Color("FFC93C"), Color("2E86DE"), Color("26A65B"), Color("F5792A"), Color.WHITE]
	for i in 110:
		var r := ColorRect.new()
		r.color = cores[i % cores.size()]
		r.size = Vector2(randf_range(10, 18), randf_range(6, 10))
		r.pivot_offset = r.size / 2.0
		r.position = Vector2(randf_range(0, 1280), randf_range(-300, -20))
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_overlay.add_child(r)
		var d := randf_range(2.2, 3.8)
		var tw := r.create_tween().set_parallel(true)
		tw.tween_property(r, "position:y", 760.0, d).set_delay(randf() * 0.8)
		tw.tween_property(r, "position:x", r.position.x + randf_range(-120, 120), d).set_delay(randf() * 0.8)
		tw.tween_property(r, "rotation", randf_range(-12, 12), d)
		tw.chain().tween_callback(r.queue_free)


# ---------- Fita de inauguração ----------
func _montar_fita() -> void:
	var y := _chao - 190.0
	var postes: Array = []
	for x in [96.0, 1184.0]:
		var p := ColorRect.new()
		p.color = Color("8B5E3C")
		p.size = Vector2(16, 190)
		p.position = Vector2(x - 8, y)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_frente.add_child(p)
		postes.append(p)
	var esq := Line2D.new()
	esq.width = 18.0
	esq.default_color = Color("E74C3C")
	esq.points = PackedVector2Array([Vector2(96, y + 10), Vector2(640, y + 30)])
	var dir := Line2D.new()
	dir.width = 18.0
	dir.default_color = Color("E74C3C")
	dir.points = PackedVector2Array([Vector2(640, y + 30), Vector2(1184, y + 10)])
	_frente.add_child(esq)
	_frente.add_child(dir)
	var laco := E.sprite(_frente, CUT + "laco.png", Vector2(540, y - 30), Vector2(200, 120))
	laco.pivot_offset = Vector2(100, 60)
	_fita = {"esq": esq, "dir": dir, "laco": laco, "y": y}


func _cortar_fita() -> void:
	if _fita.is_empty():
		return
	var y: float = _fita["y"]
	Som.tocar("compra")
	var laco: TextureRect = _fita["laco"]
	var tw := create_tween().set_parallel(true)
	tw.tween_property(laco, "scale", Vector2(1.6, 1.6), 0.15)
	tw.chain().tween_property(laco, "modulate:a", 0.0, 0.25)
	# as duas metades caem
	var esq: Line2D = _fita["esq"]
	var dir: Line2D = _fita["dir"]
	var tw2 := create_tween().set_parallel(true)
	tw2.tween_method(func(v: float) -> void:
		esq.points = PackedVector2Array([Vector2(96, y + 10), Vector2(96 + 544 * (1.0 - v), y + 30 + 230 * v)]), 0.0, 1.0, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw2.tween_method(func(v: float) -> void:
		dir.points = PackedVector2Array([Vector2(1184 - 544 * (1.0 - v), y + 30 + 230 * v), Vector2(1184, y + 10)]), 0.0, 1.0, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_explosao_estrelas(Vector2(640, y + 30), 10)
	await _espera(0.7)


# ---------- Cartão histórico ----------
func _titulo(t1: String, t2: String, t3: String) -> void:
	var c := Control.new()
	c.size = Vector2(1280, 720)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(c)
	var cen = Cenario.new()
	cen.fase_fixa = 1
	cen.com_veiculos = false
	c.add_child(cen)
	var esc := ColorRect.new()
	esc.color = Color(0.478, 0.353, 0.227, 0.6)
	esc.size = Vector2(1280, 720)
	esc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(esc)
	var g := Control.new()
	g.size = Vector2(1280, 720)
	g.pivot_offset = Vector2(640, 360)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(g)
	E.sprite(g, "cenas/abertura/cartao_historico.png", Vector2(294, 114))
	E.texto(g, t1, 640, 492, 48, 800, E.CONTORNO, "centro", 0.0, 640)
	E.texto(g, t2, 640, 544, 24, 600, Color("5A4430"), "centro", 0.0, 680)
	E.texto(g, t3, 640, 576, 24, 600, Color("5A4430"), "centro", 0.0, 680)
	g.rotation = 0.03
	g.scale = Vector2(0.8, 0.8)
	c.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(c, "modulate:a", 1.0, 0.4)
	tw.tween_property(g, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Som.tocar("fase")
	await _espera(0.4)
	await _espera_clique(3.2)
	var tw2 := create_tween()
	tw2.tween_property(c, "modulate:a", 0.0, 0.4)
	tw2.tween_callback(c.queue_free)
	await _espera(0.2)
