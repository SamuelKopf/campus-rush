extends Control
## Tela principal (Quadros 03, 06, 13+ do storyboard). Layout 1280x720 montado
## com os assets de produção e as posições do layout.json.
## Camadas (trás → frente): fundo, menu lateral, cards, painéis, barra superior.
## Painéis: Gerentes, Melhorias (árvore), Conquistas e Campus (grafo de requisitos).

const E := preload("res://scripts/ui_style.gd")
const NegociosDB := preload("res://scripts/negocios_db.gd")
const MelhoriasDB := preload("res://scripts/melhorias_db.gd")
const CampusDB := preload("res://scripts/campus_db.gd")
const ConquistasDB := preload("res://scripts/conquistas_db.gd")
const BusinessCard := preload("res://scripts/business_card.gd")
const Tutorial := preload("res://scripts/tutorial.gd")
const Modal := preload("res://scripts/modal.gd")
const Toast := preload("res://scripts/toast.gd")
const Cenario := preload("res://scripts/cenario.gd")
const CenaAnimada := preload("res://scripts/cena_animada.gd")
const NegociosIcone := "ui/icones_negocios/%s.png"

const TITLE_SCENE := "res://scenes/title_screen.tscn"
const GAME_SCENE := "res://scenes/game_screen.tscn"
const AUTOSAVE_SEG := 10.0

## Cards em duas colunas, dentro de uma área com rolagem que começa em (204, 104).
## Com a rolagem no topo, os quatro primeiros ficam nas posições do layout.json.
const CARDS_ORIGEM := Vector2(204, 104)
const CARDS_PASSO := Vector2(536, 296)
const ABAS := [["gerentes", "Gerentes"], ["melhorias", "Melhorias"], ["conquistas", "Conquistas"], ["campus", "Campus"]]
const LOTES := [[1, "x1"], [10, "x10"], [100, "x100"], [0, "Máx"]]

## O painel fica em (204, 100): as posições abaixo já são relativas a ele
## (layout.json › paineis, menos 204 em x e 100 em y).
const MELHORIAS_POR_PAGINA := 3
const COR_TEXTO2 := Color("6A5440")
const COR_BLOQ := Color("5A6470")
const COR_OK := Color("3E9137")

## Árvore de requisitos: centro de cada nó (layout.json › arvore_requisitos, já relativo ao painel).
const ARV_NOS := {
	"fund": [Vector2(96, 312), ["Fundação", "EQ"]],
	"terr": [Vector2(240, 312), ["Terreno"]],
	"sala": [Vector2(384, 312), ["Salas de", "aula"]],
	"lab": [Vector2(528, 180), ["Labora-", "tório"]],
	"bib": [Vector2(528, 312), ["Biblio-", "teca"]],
	"adm": [Vector2(528, 444), ["Prédio", "adm."]],
	"prof": [Vector2(672, 312), ["Profes-", "sores"]],
	"aut": [Vector2(816, 312), ["Autori-", "zação"]],
	"inau": [Vector2(960, 312), ["Inaugu-", "ração"]],
}
## Curvas de Bézier das setas: [início, controle 1, controle 2, fim].
const ARV_ARESTAS := [
	["fund", "terr", [Vector2(158, 312), Vector2(188, 312), Vector2(148, 312), Vector2(172, 312)]],
	["terr", "sala", [Vector2(302, 312), Vector2(332, 312), Vector2(292, 312), Vector2(316, 312)]],
	["sala", "lab", [Vector2(446, 312), Vector2(476, 312), Vector2(436, 180), Vector2(460, 180)]],
	["sala", "bib", [Vector2(446, 312), Vector2(476, 312), Vector2(436, 312), Vector2(460, 312)]],
	["sala", "adm", [Vector2(446, 312), Vector2(476, 312), Vector2(436, 444), Vector2(460, 444)]],
	["lab", "prof", [Vector2(590, 180), Vector2(620, 180), Vector2(580, 312), Vector2(604, 312)]],
	["bib", "prof", [Vector2(590, 312), Vector2(620, 312), Vector2(580, 312), Vector2(604, 312)]],
	["adm", "prof", [Vector2(590, 444), Vector2(620, 444), Vector2(580, 312), Vector2(604, 312)]],
	["prof", "aut", [Vector2(734, 312), Vector2(764, 312), Vector2(724, 312), Vector2(748, 312)]],
	["aut", "inau", [Vector2(878, 312), Vector2(908, 312), Vector2(868, 312), Vector2(892, 312)]],
]

var _lbl_saldo: Label
var _lbl_ano: Label
var _marcador_lote: TextureRect
var _lbl_lotes: Dictionary = {}     # int -> Label
var _abas_img: Dictionary = {}      # chave -> TextureRect
var _badge_conquistas: Control
var _lbl_badge: Label
var _cards: Dictionary = {}
var _menu_root: Control
var _cards_root: Control
var _cards_scroll: ScrollContainer
var _pular_nodes: Array = []
var _tutorial: Control
var _modal_aberto := false
var _overlay: Control
var _overlay_img: TextureRect
var _overlay_titulo: Label
var _overlay_conteudo: Control
var _aba_atual: String = ""
var _linhas_gerente: Dictionary = {}
var _autosave: float = 0.0

# Melhorias
var _pag_melhorias := 0
var _cards_melhoria: Array = []     # Array de Dictionary com as peças de cada card visível

# Campus
var _modo_campus := "lista"         # "lista" ou "arvore"
var _campus_ui: Dictionary = {}
var _arv_nos_ui: Dictionary = {}
var _arv_linhas: Array = []         # [Line2D, pontos completos, ponta]
var _nos_destacados: Array = []     # usado pelo tutorial (Q43–Q44)
## O tutorial esconde a linha do tempo até o Q45.
var linha_do_tempo_visivel := true
var _tela_final: Control
var _fila_avisos: Array = []
var _fila_cenas: Array = []
var _cena_tocando := false
var _saldo_mostrado := 0.0
var _lbl_renda: Label
var _moeda_hud: TextureRect
var _ultimo_voo: Dictionary = {}    # id -> ms do último voo de moedas
var _banner_evento: Control
var _chip_evento: Control
var _lbl_chip_evento: Label
var _mostrando_avisos := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(Cenario.new())
	_menu_root = _novo_grupo()
	_cards_scroll = ScrollContainer.new()
	_cards_scroll.position = CARDS_ORIGEM
	_cards_scroll.size = Vector2(1076, 720 - CARDS_ORIGEM.y)
	_cards_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_cards_scroll.follow_focus = false
	_estilizar_barra(_cards_scroll.get_v_scroll_bar())
	add_child(_cards_scroll)
	_cards_root = _cards_scroll
	_build_menu_lateral()
	_build_cards()
	_build_overlay()
	_build_hud()
	GameState.saldo_mudou.connect(_on_saldo)
	GameState.negocio_mudou.connect(_on_negocio)
	GameState.multiplicador_mudou.connect(_atualizar_lotes)
	GameState.abas_mudaram.connect(_atualizar_abas)
	GameState.melhorias_mudaram.connect(_atualizar_painel)
	GameState.campus_mudou.connect(_atualizar_painel)
	GameState.ano_mudou.connect(_atualizar_ano)
	GameState.fase_mudou.connect(_on_fase_mudou)
	GameState.conquista_obtida.connect(_on_conquista)
	GameState.historia.connect(_enfileirar_cena)
	GameState.evento_oferecido.connect(_mostrar_banner_evento)
	GameState.evento_expirou.connect(_fechar_banner_evento)
	GameState.evento_iniciado.connect(_on_evento_iniciado)
	GameState.evento_terminou.connect(_on_evento_terminou)
	add_to_group("tela_jogo")
	GameState.iniciar_producao(self)
	Som.definir_camadas(GameState.fase)
	_saldo_mostrado = GameState.saldo
	_on_saldo()
	_atualizar_lotes()
	_atualizar_abas()
	_atualizar_badge()
	_iniciar_tutorial_se_preciso()
	if not GameState.tutorial_ativo:
		GameState.verificar_conquistas()
		_oferecer_ganho_offline.call_deferred()


func _exit_tree() -> void:
	GameState.parar_producao(self)


func _novo_grupo() -> Control:
	var g := Control.new()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(g)
	return g


## Botão 9-slice com texto e área de clique. Devolve {bg, lbl, btn}.
func _botao(pai: Node, img: String, pos: Vector2, tam: Vector2, texto: String, tam_fonte: float, cor: Color = E.CONTORNO) -> Dictionary:
	var bg := E.nove(pai, "ui/botoes/%s.png" % img, pos, tam, [24, 24, 24, 24])
	var lbl := E.texto(pai, texto, pos.x + tam.x / 2.0, pos.y + tam.y / 2.0 + tam_fonte * 0.36, tam_fonte, 800, cor, "centro", 0.0, tam.x)
	var btn := E.area_clique(pai, pos, tam)
	return {"bg": bg, "lbl": lbl, "btn": btn}


# ---------- Tutorial ----------
func _iniciar_tutorial_se_preciso() -> void:
	var tem_pular := not GameState.tutorial_concluido
	for n in _pular_nodes:
		n.visible = tem_pular
	if GameState.tutorial_concluido:
		return
	GameState.preparar_tutorial()
	_atualizar_ano()
	_atualizar_badge()
	mostrar_ui_jogo(false)
	_tutorial = Tutorial.new()
	_tutorial.tela = self
	add_child(_tutorial)  # por último: fica acima de tudo


## Abertura do tutorial: só o cenário e a barra superior (sem menu e cards).
func mostrar_ui_jogo(visivel: bool) -> void:
	for g in [_menu_root, _cards_root]:
		if visivel and not g.visible:
			g.modulate.a = 0.0
			g.visible = true
			create_tween().tween_property(g, "modulate:a", 1.0, 0.4)
		elif not visivel:
			g.visible = false


func fechar_painel() -> void:
	_fechar_overlay()


func tutorial_terminou() -> void:
	for n in _pular_nodes:
		n.visible = false
	_tutorial = null
	linha_do_tempo_visivel = true
	_nos_destacados.clear()


func _process(delta: float) -> void:
	_animar_hud(delta)
	if GameState.tutorial_ativo:
		return
	_autosave += delta
	if _autosave >= AUTOSAVE_SEG:
		_autosave = 0.0
		GameState.save_game()


# ---------- Barra superior ----------
func _build_hud() -> void:
	E.sprite(self, "ui/hud/hud_barra.png", Vector2.ZERO)
	_moeda_hud = E.sprite(self, "ui/hud/moeda.png", Vector2(20, 12))
	_moeda_hud.pivot_offset = _moeda_hud.size / 2.0
	_lbl_saldo = E.texto(self, "Cr$ 0", 96, 62, 44, 800, Color.WHITE, "esquerda", 8.8, 280)
	_lbl_saldo.pivot_offset = Vector2(0, 30)
	_lbl_renda = E.texto(self, "", 98, 87, 19, 800, Color("D8FFC8"), "esquerda", 5.0, 280)

	E.sprite(self, "ui/hud/pilula_ano.png", Vector2(388, 14))
	_lbl_ano = E.texto(self, "", 514, 54, 24, 800, E.CONTORNO, "centro", 0.0, 240)
	_atualizar_ano()

	E.sprite(self, "ui/hud/seletor_lote_fundo.png", Vector2(648, 14))
	_marcador_lote = E.sprite(self, "ui/hud/seletor_lote_marcador.png", Vector2(651, 21))
	for i in LOTES.size():
		var m: int = LOTES[i][0]
		_lbl_lotes[m] = E.texto(self, LOTES[i][1], 688 + 72 * i, 54, 21, 800, Color.WHITE, "centro", 0.0, 70)
		var b := E.area_clique(self, Vector2(651 + 72 * i, 21), Vector2(74, 46))
		b.pressed.connect(GameState.set_multiplicador.bind(m))

	_pular_nodes.append(E.sprite(self, "ui/hud/botao_pular_tutorial.png", Vector2(952, 16)))
	_pular_nodes.append(E.texto(self, "Pular tutorial", 1062, 54, 22, 700, E.CONTORNO, "centro", 0.0, 210))

	E.sprite(self, "ui/hud/botao_ajuda.png", Vector2(1188, 12))
	E.texto(self, "?", 1220, 56, 32, 800, E.CONTORNO, "centro", 0.0, 60)
	E.area_clique(self, Vector2(1188, 12), Vector2(64, 64)).pressed.connect(_abrir_menu)


func _atualizar_ano() -> void:
	if _lbl_ano:
		_lbl_ano.text = "%s · Fase %d" % [GameState.rotulo_periodo(), GameState.fase]


func _on_saldo() -> void:
	# gastos aparecem na hora; ganhos "contam" até o valor (ver _process)
	if GameState.saldo < _saldo_mostrado:
		_saldo_mostrado = GameState.saldo
		_lbl_saldo.text = "Cr$ %s" % GameState.formatar(_saldo_mostrado)
	_atualizar_gerentes()
	_atualizar_painel_leve()


func _on_negocio(_id: String) -> void:
	_atualizar_gerentes()


func _atualizar_lotes() -> void:
	for i in LOTES.size():
		var m: int = LOTES[i][0]
		var ativo := m == GameState.multiplicador_compra
		if ativo:
			_marcador_lote.position.x = 651 + 72 * i
		var ls: LabelSettings = _lbl_lotes[m].label_settings
		ls.font_color = E.CONTORNO if ativo else Color.WHITE


# ---------- Conquistas (aviso e contador) ----------
func _on_conquista(_id: String, nome: String) -> void:
	_atualizar_badge()
	if _aba_atual == "conquistas":
		_abrir_aba_forcado("conquistas")
	if not GameState.tutorial_ativo:  # no tutorial, o próprio roteiro mostra os avisos
		_fila_avisos.append("Conquista: %s" % nome)
		if not _mostrando_avisos:
			_mostrar_avisos()


## Avisos de conquista um de cada vez (várias podem chegar juntas).
func _mostrar_avisos() -> void:
	_mostrando_avisos = true
	var arvore := get_tree()
	while not _fila_avisos.is_empty():
		Toast.mostrar(self, _fila_avisos.pop_front(), 316.0, 1.8)
		await arvore.create_timer(2.5).timeout
		if not is_inside_tree():
			return
	_mostrando_avisos = false


func _atualizar_badge() -> void:
	if _badge_conquistas == null:
		return
	var n := GameState.conquistas.size()
	_badge_conquistas.visible = n > 0
	_lbl_badge.text = str(n)


# ---------- Menu lateral ----------
func _build_menu_lateral() -> void:
	E.nove(_menu_root, "ui/menu_lateral/painel_lateral.png", Vector2(8, 100), Vector2(184, 608), [32, 32, 32, 32])
	for i in ABAS.size():
		var chave: String = ABAS[i][0]
		var y := 112 + 148 * i
		_abas_img[chave] = E.sprite(_menu_root, "ui/menu_lateral/aba_%s_normal.png" % chave, Vector2(24, y))
		E.texto(_menu_root, ABAS[i][1], 100, y + 116, 21, 800, Color.WHITE, "centro", 4.2, 150)
		E.area_clique(_menu_root, Vector2(24, y), Vector2(152, 136)).pressed.connect(_abrir_aba.bind(chave, ABAS[i][1]))

	# Contador de conquistas (bolinha vermelha no canto da aba)
	_badge_conquistas = Panel.new()
	_badge_conquistas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_conquistas.position = Vector2(140, 112 + 148 * 2 - 6)
	_badge_conquistas.size = Vector2(40, 40)
	var sb := E.caixa(E.VERMELHO, 20)
	_badge_conquistas.add_theme_stylebox_override("panel", sb)
	_menu_root.add_child(_badge_conquistas)
	_lbl_badge = E.texto(_badge_conquistas, "0", 20, 29, 22, 800, Color.WHITE, "centro", 0.0, 40)


## Aba bloqueada, normal ou ativa (aberta).
func _atualizar_abas() -> void:
	for a in ABAS:
		var chave: String = a[0]
		var estado := "normal"
		if not GameState.abas_liberadas[chave]:
			estado = "bloqueada"
		elif _aba_atual == chave:
			estado = "ativa"
		_abas_img[chave].texture = E.tex("ui/menu_lateral/aba_%s_%s.png" % [chave, estado])


# ---------- Cards ----------
func _build_cards() -> void:
	var n := NegociosDB.LISTA.size()
	var linhas := ceili(n / 2.0)
	var conteudo := Control.new()
	conteudo.mouse_filter = Control.MOUSE_FILTER_PASS
	conteudo.custom_minimum_size = Vector2(1064, CARDS_PASSO.y * linhas + 24)
	_cards_scroll.add_child(conteudo)
	for i in n:
		var card = BusinessCard.new()
		card.setup(NegociosDB.LISTA[i]["id"])
		card.position = Vector2((i % 2) * CARDS_PASSO.x, (i / 2) * CARDS_PASSO.y)
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		conteudo.add_child(card)
		_cards[NegociosDB.LISTA[i]["id"]] = card


func _estilizar_barra(b: VScrollBar) -> void:
	var trilho := E.caixa(Color(0.16, 0.1, 0.07, 0.35), 6)
	var pegador := E.caixa(E.CREME, 6)
	b.add_theme_stylebox_override("scroll", trilho)
	b.add_theme_stylebox_override("grabber", pegador)
	b.add_theme_stylebox_override("grabber_highlight", pegador)
	b.add_theme_stylebox_override("grabber_pressed", pegador)
	b.custom_minimum_size.x = 10


## Roda do mouse sobre os cards rola a lista (os botões dos cards não deixam
## o evento chegar ao ScrollContainer, então tratamos aqui antes deles).
func _input(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton and ev.pressed):
		return
	if ev.button_index != MOUSE_BUTTON_WHEEL_UP and ev.button_index != MOUSE_BUTTON_WHEEL_DOWN:
		return
	if _overlay.visible or _modal_aberto or GameState.tutorial_ativo or not _cards_scroll.visible:
		return
	if not _cards_scroll.get_global_rect().has_point(ev.position):
		return
	_cards_scroll.scroll_vertical += 90 if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else -90
	get_viewport().set_input_as_handled()


## Leva a lista até o card de um negócio (usado quando a fase muda).
func rolar_ate(id: String) -> void:
	var c: Control = _cards[id]
	var alvo := int(clampf(c.position.y - 0.0, 0.0, 100000.0))
	create_tween().tween_property(_cards_scroll, "scroll_vertical", alvo, 0.5).set_trans(Tween.TRANS_CUBIC)


# ---------- Painéis ----------
func _build_overlay() -> void:
	_overlay = Control.new()
	_overlay.position = Vector2(204, 100)
	_overlay.size = Vector2(1064, 600)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP  # não deixa o clique passar para os cards
	_overlay.visible = false
	add_child(_overlay)

	_overlay_img = E.sprite(_overlay, "ui/paineis/painel_gerentes.png", Vector2.ZERO)
	_overlay_titulo = E.texto(_overlay, "Gerentes", 40, 56, 30, 800, Color.WHITE, "esquerda", 6.0, 600)
	E.sprite(_overlay, "ui/paineis/botao_fechar.png", Vector2(990, 16))
	E.area_clique(_overlay, Vector2(990, 16), Vector2(52, 52)).pressed.connect(_fechar_overlay)

	_overlay_conteudo = Control.new()
	_overlay_conteudo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_overlay_conteudo)


func _abrir_aba(chave: String, _titulo: String = "") -> void:
	if not GameState.abas_liberadas[chave]:
		return
	if _overlay.visible and _aba_atual == chave:
		_fechar_overlay()
		return
	_fechar_overlay()
	if chave == "campus":
		_modo_campus = "lista"
	if chave == "melhorias":
		_pag_melhorias = 0
	_abrir_aba_forcado(chave)
	GameState.aba_aberta.emit(chave)


## (Re)monta o conteúdo do painel sem fechar.
func _abrir_aba_forcado(chave: String) -> void:
	_aba_atual = chave
	_overlay.visible = true
	_atualizar_abas()
	var painel: String = {"gerentes": "gerentes", "conquistas": "gerentes", "melhorias": "melhorias", "campus": "campus"}[chave]
	_overlay_img.texture = E.tex("ui/paineis/painel_%s.png" % painel)
	for c in _overlay_conteudo.get_children():
		c.queue_free()
	_linhas_gerente.clear()
	_cards_melhoria.clear()
	_campus_ui.clear()
	_arv_nos_ui.clear()
	_arv_linhas.clear()
	match chave:
		"gerentes":
			_overlay_titulo.text = "Gerentes"
			_montar_gerentes()
		"melhorias":
			_overlay_titulo.text = "Melhorias"
			_montar_melhorias()
		"conquistas":
			_overlay_titulo.text = "Conquistas · %d de %d" % [GameState.conquistas.size(), ConquistasDB.LISTA.size()]
			_montar_conquistas()
		"campus":
			if _modo_campus == "arvore":
				_overlay_titulo.text = "Árvore de requisitos"
				_montar_arvore()
			else:
				_overlay_titulo.text = "Campus"
				_montar_campus()
	_atualizar_gerentes()
	_atualizar_painel_leve()


func _fechar_overlay() -> void:
	_overlay.visible = false
	_aba_atual = ""
	_atualizar_abas()


## Depois de comprar algo: remonta o painel aberto.
func _atualizar_painel() -> void:
	if _overlay.visible and (_aba_atual == "melhorias" or _aba_atual == "campus"):
		_abrir_aba_forcado(_aba_atual)


## A cada mudança de saldo: só troca as cores dos botões (sem remontar nada).
func _atualizar_painel_leve() -> void:
	if not _overlay.visible:
		return
	if _aba_atual == "melhorias":
		for c in _cards_melhoria:
			var m: Dictionary = MelhoriasDB.get_melhoria(c["id"])
			if GameState.estado_melhoria(c["id"]) == "disponivel":
				var pode: bool = GameState.saldo + 0.0001 >= m["custo"]
				c["botao"]["bg"].texture = E.tex("ui/botoes/%s.png" % ("botao_laranja" if pode else "botao_cinza"))


# ---------- Gerentes ----------
func _montar_gerentes() -> void:
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(28, 90)
	scroll.size = Vector2(1008, 496)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_overlay_conteudo.add_child(scroll)
	var lista := Control.new()
	lista.custom_minimum_size = Vector2(1008, 132 * NegociosDB.LISTA.size())
	lista.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(lista)

	for i in NegociosDB.LISTA.size():
		var n: Dictionary = NegociosDB.LISTA[i]
		var linha := Control.new()
		linha.position = Vector2(0, 132 * i)
		linha.size = Vector2(1008, 124)
		linha.mouse_filter = Control.MOUSE_FILTER_PASS
		lista.add_child(linha)

		var fundo := E.sprite(linha, "ui/paineis/gerentes/linha_gerente_ativa.png", Vector2.ZERO)
		E.sprite(linha, "ui/paineis/gerentes/avatar_gerente.png", Vector2(20, 18))
		E.texto(linha, n["nome_gerente"], 124, 54, 26, 700, E.CONTORNO, "esquerda", 0.0, 600)
		E.texto(linha, n["desc_gerente"], 124, 92, 22, 600, COR_TEXTO2, "esquerda", 0.0, 620)

		var bg := E.nove(linha, "ui/botoes/botao_laranja.png", Vector2(756, 24), Vector2(228, 76), [24, 24, 24, 24])
		var lbl := E.texto(linha, "", 870, 69, 20, 800, E.CONTORNO, "centro", 0.0, 220)
		var btn := E.area_clique(linha, Vector2(756, 24), Vector2(228, 76))
		btn.pressed.connect(GameState.contratar_gerente.bind(n["id"]))

		var carimbo := E.sprite(linha, "ui/paineis/gerentes/carimbo_contratado.png", Vector2(742, 22))
		carimbo.pivot_offset = carimbo.size / 2.0
		carimbo.rotation_degrees = -8.0
		E.texto(carimbo, "CONTRATADO", 122, 54, 28, 800, COR_OK, "centro", 0.0, 240)

		_linhas_gerente[n["id"]] = {"fundo": fundo, "bg": bg, "lbl": lbl, "btn": btn, "carimbo": carimbo}


func _atualizar_gerentes() -> void:
	if _linhas_gerente.is_empty():
		return
	for n in NegociosDB.LISTA:
		var l: Dictionary = _linhas_gerente[n["id"]]
		var st: Dictionary = GameState.negocios[n["id"]]
		var contratado: bool = st["gerente"]
		var aberto: bool = st["desbloqueado"]
		var pode: bool = aberto and GameState.saldo + 0.0001 >= n["gerente"]
		l["carimbo"].visible = contratado
		l["bg"].visible = not contratado
		l["lbl"].visible = not contratado
		l["btn"].visible = not contratado
		l["fundo"].texture = E.tex("ui/paineis/gerentes/linha_gerente_%s.png" % ("ativa" if aberto else "inativa"))
		l["bg"].texture = E.tex("ui/botoes/botao_%s.png" % ("laranja" if pode else "cinza"))
		l["lbl"].text = "Contratar Cr$ %s" % GameState.formatar(n["gerente"]) if aberto else "Negócio bloqueado"


# ---------- Melhorias ----------
func _montar_melhorias() -> void:
	var total := MelhoriasDB.LISTA.size()
	var paginas := ceili(float(total) / MELHORIAS_POR_PAGINA)
	_pag_melhorias = clampi(_pag_melhorias, 0, paginas - 1)
	var ini := _pag_melhorias * MELHORIAS_POR_PAGINA
	for i in range(ini, mini(ini + MELHORIAS_POR_PAGINA, total)):
		_card_melhoria(MelhoriasDB.LISTA[i], Vector2(32 + 340 * (i - ini), 96))

	E.texto(_overlay_conteudo, "Próximas melhorias aparecem conforme as anteriores são compradas.",
		36, 492, 22, 600, COR_TEXTO2, "esquerda", 0.0, 740)
	if paginas > 1:
		var ant := _botao(_overlay_conteudo, "botao_creme", Vector2(804, 456), Vector2(64, 56), "◀", 24)
		ant["btn"].pressed.connect(_mudar_pagina.bind(-1))
		E.texto(_overlay_conteudo, "%d/%d" % [_pag_melhorias + 1, paginas], 902, 494, 24, 800, E.CONTORNO, "centro", 0.0, 80)
		var prox := _botao(_overlay_conteudo, "botao_creme", Vector2(936, 456), Vector2(64, 56), "▶", 24)
		prox["btn"].pressed.connect(_mudar_pagina.bind(1))


func _mudar_pagina(d: int) -> void:
	_pag_melhorias += d
	_abrir_aba_forcado("melhorias")


func _card_melhoria(m: Dictionary, pos: Vector2) -> void:
	var estado := GameState.estado_melhoria(m["id"])
	var ativo := estado == "comprada" or estado == "disponivel"
	var c := Control.new()
	c.position = pos
	c.size = Vector2(320, 356)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_conteudo.add_child(c)

	E.sprite(c, "ui/paineis/melhorias/card_melhoria_%s.png" % ("ativo" if ativo else "inativo"), Vector2.ZERO)
	var icone := "ui/icones_negocios/%s.png" % m["icone"] if ativo else "ui/icones_negocios/bloqueados/%s_bloqueado.png" % m["icone"]
	E.sprite(c, icone, Vector2(96, 28), Vector2(128, 128))
	E.sprite(c, "ui/paineis/melhorias/selo_multiplicador_melhoria.png", Vector2(204, 24))
	E.texto(c, "×%d" % int(m["mult"]), 248, 60, 24, 800, Color.WHITE, "centro", 4.8, 88)
	if not ativo:
		E.sprite(c, "ui/glifos/glifo_cadeado.png", Vector2(32, 10))

	E.texto(c, m["nome"], 160, 200, 25, 800, E.CONTORNO, "centro", 0.0, 300)
	var alvo: String = "Todos os negócios" if m["alvo"] == "todos" else NegociosDB.get_negocio(m["alvo"])["nome"]
	if estado == "bloqueada":
		alvo = "Depois de: %s" % MelhoriasDB.get_melhoria(m["pai"])["nome"]
	E.texto(c, alvo, 160, 232, 21, 600, COR_TEXTO2, "centro", 0.0, 300)

	var txt := ""
	var img := "botao_cinza"
	match estado:
		"comprada":
			txt = "Comprada"
			img = "botao_verde"
		"disponivel":
			txt = "Cr$ %s" % GameState.formatar(m["custo"])
			img = "botao_laranja" if GameState.saldo + 0.0001 >= m["custo"] else "botao_cinza"
		"fase":
			txt = "Fase %d" % int(m["fase"])
		_:
			txt = "Bloqueada"
	var b := _botao(c, img, Vector2(36, 256), Vector2(248, 76), txt, 24)
	if estado == "disponivel":
		b["btn"].pressed.connect(_on_comprar_melhoria.bind(m["id"]))
	else:
		b["btn"].mouse_default_cursor_shape = Control.CURSOR_ARROW
	_cards_melhoria.append({"id": m["id"], "no": c, "botao": b})


func _on_comprar_melhoria(id: String) -> void:
	if not GameState.comprar_melhoria(id):
		Toast.mostrar(self, "Dinheiro insuficiente", 600.0, 1.2)


# ---------- Conquistas ----------
func _montar_conquistas() -> void:
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(28, 90)
	scroll.size = Vector2(1008, 496)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_overlay_conteudo.add_child(scroll)
	var lista := Control.new()
	lista.custom_minimum_size = Vector2(1008, 132 * ConquistasDB.LISTA.size())
	lista.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(lista)
	for i in ConquistasDB.LISTA.size():
		var cq: Dictionary = ConquistasDB.LISTA[i]
		var tem: bool = GameState.conquistas.has(cq["id"])
		var linha := Control.new()
		linha.position = Vector2(0, 132 * i)
		linha.size = Vector2(1008, 124)
		linha.mouse_filter = Control.MOUSE_FILTER_PASS
		lista.add_child(linha)
		E.sprite(linha, "ui/paineis/gerentes/linha_gerente_%s.png" % ("ativa" if tem else "inativa"), Vector2.ZERO)
		E.sprite(linha, "ui/glifos/%s.png" % ("glifo_estrela_dourada" if tem else "glifo_cadeado"), Vector2(32, 30))
		E.texto(linha, cq["nome"], 124, 54, 26, 700, E.CONTORNO if tem else COR_BLOQ, "esquerda", 0.0, 600)
		E.texto(linha, cq["desc"], 124, 92, 22, 600, COR_TEXTO2, "esquerda", 0.0, 620)
		E.texto(linha, "Conquistada!" if tem else "Bloqueada", 870, 74, 26, 800, COR_OK if tem else COR_BLOQ, "centro", 0.0, 240)


# ---------- Campus: lista de requisitos ----------
func _montar_campus() -> void:
	var p := _overlay_conteudo
	var cumpridos := GameState.requisitos_cumpridos()
	var total := CampusDB.NOS.size()
	var frac := float(cumpridos) / float(total)

	E.sprite(p, "ui/paineis/campus/ilustracao_terreno_vazio.png", Vector2(32, 100))
	# A universidade vai "aparecendo" sobre o terreno conforme os requisitos são cumpridos
	var uni := E.sprite(p, "ui/icones_negocios/universidade.png", Vector2(116, 104), Vector2(340, 340))
	uni.modulate.a = 0.0 if cumpridos == 0 else 0.25 + 0.75 * frac
	var legenda := "Terreno vazio"
	if GameState.requisito_concluido("inau"):
		legenda = "Universidade de Fortaleza"
	elif cumpridos > 0:
		legenda = "Em obras: %d de %d" % [cumpridos, total]
	E.texto(p, legenda, 286, 504, 24, 700, COR_TEXTO2, "centro", 0.0, 500)

	E.texto(p, "Universidade", 580, 140, 30, 700, E.CONTORNO, "esquerda", 0.0, 440)
	E.texto(p, "Requisitos cumpridos: %d de %d" % [cumpridos, total], 580, 180, 24, 600, COR_TEXTO2, "esquerda", 0.0, 440)
	E.sprite(p, "ui/paineis/campus/barra_requisitos_fundo.png", Vector2(576, 196))
	if cumpridos > 0:
		E.nove(p, "ui/card_negocio/barra_progresso_preenchimento.png", Vector2(582, 202), Vector2(maxf(44.0, 436.0 * frac), 32), [22, 0, 22, 0])

	var ordem := CampusDB.ordem_topologica()
	for k in ordem.size():
		var id: String = ordem[k]
		var col := k % 2
		var lin := k / 2
		var centro := Vector2(594 + 224 * col, 268 + 44 * lin)
		var feito := GameState.requisito_concluido(id)
		var livre := GameState.requisito_disponivel(id)
		var glifo := "glifo_estrela_dourada" if feito else ("glifo_campus" if livre else "glifo_cadeado")
		E.sprite(p, "ui/glifos/%s.png" % glifo, centro - Vector2(16, 16), Vector2(32, 32))
		var rot: String = CampusDB.NOS[id]["curto"]
		if CampusDB.NOS[id]["tipo"] == "qtd":
			rot += " %d/%d" % [GameState.professores, int(CampusDB.NOS[id]["meta"])]
		var cor := COR_OK if feito else (E.CONTORNO if livre else COR_BLOQ)
		E.texto(p, rot, centro.x + 22, centro.y + 8, 22, 700, cor, "esquerda", 0.0, 200)
		var area := E.area_clique(p, centro - Vector2(18, 20), Vector2(214, 40))
		area.pressed.connect(_clicar_requisito.bind(id))

	var dica := "Clique num requisito liberado para comprá-lo."
	var falta := GameState.negocio_faltando("fund")
	if falta != "" and not GameState.requisito_concluido("fund"):
		dica = "Para começar, abra: %s (Fase 2)." % NegociosDB.get_negocio(falta)["nome"]
	E.texto(p, dica, 580, 474, 19, 600, COR_TEXTO2, "esquerda", 0.0, 460)
	var b := _botao(p, "botao_azul", Vector2(576, 488), Vector2(448, 76), "Ver árvore de requisitos", 24)
	b["btn"].pressed.connect(abrir_arvore)
	_campus_ui["botao_arvore"] = b


func abrir_arvore() -> void:
	_modo_campus = "arvore"
	_abrir_aba_forcado("campus")
	GameState.aba_aberta.emit("arvore")


func _voltar_para_lista() -> void:
	_modo_campus = "lista"
	_abrir_aba_forcado("campus")


# ---------- Campus: árvore (grafo) ----------
func _montar_arvore() -> void:
	var p := _overlay_conteudo
	var voltar := _botao(p, "botao_creme", Vector2(790, 18), Vector2(180, 56), "◀ Voltar", 22)
	voltar["btn"].pressed.connect(_voltar_para_lista)

	# Arestas (desenhadas antes, ficam atrás dos nós)
	for a in ARV_ARESTAS:
		var pts := _bezier(a[2], 16)
		var linha := Line2D.new()
		linha.width = 5.0
		linha.default_color = E.CONTORNO
		linha.joint_mode = Line2D.LINE_JOINT_ROUND
		linha.begin_cap_mode = Line2D.LINE_CAP_ROUND
		linha.points = pts
		p.add_child(linha)
		var fim: Vector2 = pts[pts.size() - 1]
		var ponta := E.sprite(p, "ui/paineis/campus/grafo/seta_ponta.png", fim - Vector2(15, 15))
		ponta.pivot_offset = Vector2(15, 15)
		ponta.rotation = (fim - pts[pts.size() - 3]).angle()
		_arv_linhas.append([linha, pts, ponta])

	for id in ARV_NOS:
		var centro: Vector2 = ARV_NOS[id][0]
		var rotulo: Array = ARV_NOS[id][1]
		var feito := GameState.requisito_concluido(id)
		var livre := GameState.requisito_disponivel(id)
		var dest := E.sprite(p, "ui/paineis/campus/grafo/destaque_no.png", centro - Vector2(76, 64))
		var img := "no_bloqueado"
		if id == "inau":
			img = "no_final_ativo" if (feito or livre) else "no_final"
		elif feito or livre:
			img = "no_disponivel"
		E.sprite(p, "ui/paineis/campus/grafo/%s.png" % img, centro - Vector2(66, 54))
		if rotulo.size() == 2:
			E.texto(p, rotulo[0], centro.x, centro.y - 8, 21, 800, E.CONTORNO, "centro", 0.0, 132)
			E.texto(p, rotulo[1], centro.x, centro.y + 16, 21, 800, E.CONTORNO, "centro", 0.0, 132)
		else:
			E.texto(p, rotulo[0], centro.x, centro.y + 4, 21, 800, E.CONTORNO, "centro", 0.0, 132)
		if CampusDB.NOS[id]["tipo"] == "qtd" and not feito:
			E.texto(p, "%d/%d" % [GameState.professores, int(CampusDB.NOS[id]["meta"])], centro.x, centro.y + 40, 18, 800, COR_TEXTO2, "centro", 0.0, 132)
		if feito:
			E.sprite(p, "ui/glifos/glifo_estrela_dourada.png", centro + Vector2(48, -44) - Vector2(15, 15), Vector2(30, 30))
		elif not livre:
			E.sprite(p, "ui/glifos/glifo_cadeado.png", centro + Vector2(48, -44) - Vector2(15, 15), Vector2(30, 30))
		var area := E.area_clique(p, centro - Vector2(66, 54), Vector2(132, 108))
		area.pressed.connect(_clicar_requisito.bind(id))
		_arv_nos_ui[id] = {"destaque": dest, "livre": livre and not feito}
	_atualizar_destaques_arvore()

	if linha_do_tempo_visivel:
		_montar_linha_do_tempo(p)
	else:
		E.texto(p, "Cada requisito depende dos anteriores. Cadeado = ainda bloqueado.", 532, 560, 22, 600, COR_TEXTO2, "centro", 0.0, 900)


## Linha do tempo (Q45): 1951 → anos 60 → 1971 → 1973.
func _montar_linha_do_tempo(p: Control) -> void:
	var linha := Line2D.new()
	linha.width = 8.0
	linha.default_color = E.CONTORNO
	linha.points = PackedVector2Array([Vector2(96, 544), Vector2(960, 544)])
	p.add_child(linha)
	var pontos := [
		[96, "1951", true],
		[384, "anos 60", GameState.fase >= 2],
		[672, "1971", GameState.requisito_concluido("fund")],
		[960, "1973", GameState.requisito_concluido("inau")],
	]
	for pt in pontos:
		E.sprite(p, "ui/paineis/campus/linha_tempo_ponto_%s.png" % ("ativo" if pt[2] else "inativo"), Vector2(pt[0] - 20, 524))
		E.texto(p, pt[1], pt[0], 584, 21, 800, E.CONTORNO, "centro", 0.0, 140)
	for f in [[96, "Fase 1"], [384, "Fase 2"], [816, "Fase 3"]]:
		E.texto(p, f[1], f[0], 516, 20, 700, COR_TEXTO2, "centro", 0.0, 140)


func _bezier(c: Array, n: int) -> PackedVector2Array:
	var r := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		var u := 1.0 - t
		r.append(u * u * u * c[0] + 3.0 * u * u * t * c[1] + 3.0 * u * t * t * c[2] + t * t * t * c[3])
	return r


## Destaque: nós liberados para compra (ou os que o tutorial pedir).
func _atualizar_destaques_arvore() -> void:
	for id in _arv_nos_ui:
		var d: TextureRect = _arv_nos_ui[id]["destaque"]
		var on: bool = id in _nos_destacados if not _nos_destacados.is_empty() else _arv_nos_ui[id]["livre"]
		d.visible = on
		if on:
			d.modulate.a = 1.0
			var tw := d.create_tween().set_loops()
			tw.tween_property(d, "modulate:a", 0.45, 0.6).set_trans(Tween.TRANS_SINE)
			tw.tween_property(d, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE)


## Usado pelo tutorial (Q43–Q44). Lista vazia volta ao normal.
func destacar_nos(ids: Array) -> void:
	_nos_destacados = ids.duplicate()
	if not _arv_nos_ui.is_empty():
		_atualizar_destaques_arvore()


## Q42: as setas se desenham da esquerda para a direita.
func animar_setas(dur: float) -> void:
	if _arv_linhas.is_empty():
		return
	for l in _arv_linhas:
		l[0].points = PackedVector2Array([l[1][0]])
		l[2].visible = false
	create_tween().tween_method(_desenhar_setas, 0.0, 1.0, dur)


func _desenhar_setas(t: float) -> void:
	var x := lerpf(150.0, 900.0, t)
	for l in _arv_linhas:
		if not is_instance_valid(l[0]):
			continue
		var todos: PackedVector2Array = l[1]
		var parte := PackedVector2Array()
		for q in todos:
			if q.x <= x:
				parte.append(q)
		if parte.size() < 2:
			parte = PackedVector2Array([todos[0], todos[0]])
		l[0].points = parte
		l[2].visible = parte.size() == todos.size()


# ---------- Comprar requisito ----------
func _clicar_requisito(id: String) -> void:
	if _modal_aberto or GameState.tutorial_ativo:
		return
	var n: Dictionary = CampusDB.NOS[id]
	if GameState.requisito_concluido(id):
		Toast.mostrar(self, "%s: concluído!" % n["curto"], 600.0, 1.2)
		return
	var neg_falta := GameState.negocio_faltando(id)
	if neg_falta != "":
		Toast.mostrar(self, "Antes, abra o negócio %s" % NegociosDB.get_negocio(neg_falta)["nome"], 600.0, 2.0)
		return
	if not GameState.requisito_disponivel(id):
		var faltam: Array = []
		for f in CampusDB.pendentes_antes(id, GameState.campus):
			faltam.append(CampusDB.NOS[f]["curto"])
		faltam.reverse()  # do primeiro passo ao último
		Toast.mostrar(self, "Falta antes: %s" % ", ".join(faltam), 600.0, 2.0)
		return
	var linhas: Array = [n["desc"]]
	var botao := "Comprar"
	if n["tipo"] == "qtd":
		linhas.append("Contratados: %d de %d" % [GameState.professores, int(n["meta"])])
		botao = "Contratar"
	else:
		var libera: Array = []
		for s in CampusDB.sucessores(id):
			libera.append(CampusDB.NOS[s]["curto"])
		linhas.append("Libera: %s" % ", ".join(libera) if not libera.is_empty() else "É o último passo!")
	var custo := GameState.custo_requisito(id)
	var pode := GameState.saldo + 0.0001 >= custo
	var m := Modal.new()
	add_child(m)
	m.montar("azul", n["nome"], linhas,
		[{"texto": "Cancelar", "img": "botao_creme"}, {"texto": botao, "img": "botao_verde" if pode else "botao_cinza"}],
		{"valor": "Cr$ %s" % GameState.formatar(custo)})
	_modal_aberto = true
	var escolha: int = await m.escolhido
	_modal_aberto = false
	if escolha == 1 and not GameState.comprar_requisito(id):
		Toast.mostrar(self, "Dinheiro insuficiente", 600.0, 1.2)


# ---------- Mudança de fase ----------
func _on_fase_mudou(f: int) -> void:
	if f == 2:
		rolar_ate("radio")


# ---------- HUD animado ----------
var _acum_renda := 0.0


func _animar_hud(delta: float) -> void:
	var alvo := GameState.saldo
	if absf(alvo - _saldo_mostrado) > 0.004:
		_saldo_mostrado = lerpf(_saldo_mostrado, alvo, 1.0 - exp(-12.0 * delta))
		if absf(alvo - _saldo_mostrado) < maxf(0.01, alvo * 0.0005):
			_saldo_mostrado = alvo
		_lbl_saldo.text = "Cr$ %s" % GameState.formatar(_saldo_mostrado)
	_acum_renda += delta
	if _acum_renda > 0.25:
		_acum_renda = 0.0
		var r := GameState.renda_por_segundo()
		_lbl_renda.text = "+Cr$ %s/s" % GameState.formatar(r) if r > 0.0 else ""


## Chamado pelos cards: moedas saem do ícone e voam até o caixa.
func moedas_voando(id: String, origem: Vector2, qtd: int) -> void:
	var agora := Time.get_ticks_msec()
	if agora - int(_ultimo_voo.get(id, 0)) < 350:
		return
	_ultimo_voo[id] = agora
	var r := _cards_scroll.get_global_rect()
	if not r.has_point(origem):
		origem = Vector2(clampf(origem.x, r.position.x, r.end.x), clampf(origem.y, r.position.y + 10, r.end.y - 10))
	var fim := Vector2(52, 44)
	for i in qtd:
		var m := E.sprite(self, "ui/hud/moeda.png", origem - Vector2(20, 20), Vector2(40, 40))
		m.z_index = 20
		var meio := origem.lerp(fim, 0.5) + Vector2(randf_range(-80, 80), randf_range(-120, -40))
		var tw := m.create_tween()
		tw.tween_interval(0.08 * i)
		tw.tween_method(func(t: float) -> void:
			m.position = origem.lerp(meio, t).lerp(meio.lerp(fim, t), t) - Vector2(20, 20)
			m.scale = Vector2.ONE * lerpf(1.0, 0.7, t), 0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			m.queue_free()
			_pulsar_caixa())


func _pulsar_caixa() -> void:
	_moeda_hud.scale = Vector2(1.25, 1.25)
	create_tween().tween_property(_moeda_hud, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_lbl_saldo.scale = Vector2(1.06, 1.06)
	create_tween().tween_property(_lbl_saldo, "scale", Vector2.ONE, 0.18)


# ---------- Cenas animadas (história) ----------
func _enfileirar_cena(id: String) -> void:
	if GameState.tutorial_ativo:
		return
	_fila_cenas.append(id)
	if not _cena_tocando:
		_tocar_cenas.call_deferred()


func _tocar_cenas() -> void:
	_cena_tocando = true
	var arvore := get_tree()
	while not _fila_cenas.is_empty():
		while _modal_aberto:
			await arvore.process_frame
			if not is_inside_tree():
				return
		var id: String = _fila_cenas.pop_front()
		await tocar_cena(id)
		if not is_inside_tree():
			return
		if id == "inau":
			_mostrar_tela_final()
	_cena_tocando = false


## Toca uma cena e espera ela acabar (o tutorial também usa).
func tocar_cena(id: String) -> void:
	GameState.eventos_pausados = true
	_fechar_banner_evento()
	var c = CenaAnimada.new()
	add_child(c)
	await c.tocar(id)
	GameState.eventos_pausados = false


# ---------- Eventos com bônus ----------
func _mostrar_banner_evento(ev: Dictionary) -> void:
	_fechar_banner_evento()
	var b := Control.new()
	b.position = Vector2(330, 96)
	b.size = Vector2(620, 150)
	b.z_index = 15
	add_child(b)
	_banner_evento = b
	var p := Panel.new()
	p.size = b.size
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("FFF8E6")
	sb.set_corner_radius_all(22)
	sb.set_border_width_all(6)
	sb.border_color = E.CONTORNO
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 8
	p.add_theme_stylebox_override("panel", sb)
	b.add_child(p)
	var fita := Panel.new()
	fita.position = Vector2(150, -18)
	fita.size = Vector2(160, 40)
	fita.add_theme_stylebox_override("panel", E.caixa(E.VERMELHO, 18))
	b.add_child(fita)
	E.texto(fita, "NOTÍCIA!", 80, 29, 22, 800, Color.WHITE, "centro", 0.0, 160)
	E.sprite(b, NegociosIcone % ev["icone"], Vector2(18, 15), Vector2(120, 120))
	E.texto(b, ev["titulo"], 150, 56, 28, 800, E.CONTORNO, "esquerda", 0.0, 440)
	E.texto(b, ev["texto"], 150, 88, 20, 600, Color("6A5440"), "esquerda", 0.0, 440)
	var alvo: String = "todos os negócios" if ev["alvo"] == "todos" else NegociosDB.get_negocio(ev["alvo"])["nome"]
	E.texto(b, "×%d em %s por %d s" % [int(ev["mult"]), alvo, int(ev["dur"])], 150, 118, 19, 800, Color("C2302A"), "esquerda", 0.0, 300)
	var bt := _botao(b, "botao_verde", Vector2(446, 88), Vector2(160, 52), "Aproveitar!", 22)
	bt["btn"].pressed.connect(GameState.aceitar_evento)
	# barra do tempo para aceitar
	var barra := ColorRect.new()
	barra.color = E.LARANJA
	barra.position = Vector2(20, 140)
	barra.size = Vector2(580, 6)
	b.add_child(barra)
	create_tween().tween_property(barra, "size:x", 0.0, GameState.OFERTA_SEG)
	b.position.y = -160
	create_tween().tween_property(b, "position:y", 96.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Som.tocar("desbloqueio")


func _fechar_banner_evento() -> void:
	if _banner_evento and is_instance_valid(_banner_evento):
		var b := _banner_evento
		var tw := b.create_tween()
		tw.tween_property(b, "position:y", -170.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(b.queue_free)
	_banner_evento = null


func _on_evento_iniciado(ev: Dictionary) -> void:
	_fechar_banner_evento()
	Som.tocar("melhoria")
	if _chip_evento:
		_chip_evento.queue_free()
	var c := Control.new()
	c.position = Vector2(952, 16)
	c.size = Vector2(228, 56)
	add_child(c)
	_chip_evento = c
	var p := Panel.new()
	p.size = c.size
	p.add_theme_stylebox_override("panel", E.caixa(E.AMARELO, 26))
	c.add_child(p)
	E.sprite(c, NegociosIcone % ev["icone"], Vector2(6, 4), Vector2(48, 48))
	_lbl_chip_evento = E.texto(c, "", 140, 38, 20, 800, E.CONTORNO, "centro", 0.0, 170)
	c.pivot_offset = c.size / 2.0
	c.scale = Vector2.ZERO
	create_tween().tween_property(c, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var tw := c.create_tween().set_loops()
	tw.tween_property(p, "modulate", Color(1.15, 1.1, 0.9), 0.5)
	tw.tween_property(p, "modulate", Color.WHITE, 0.5)
	_atualizar_chip_evento()


func _atualizar_chip_evento() -> void:
	var arvore := get_tree()
	while _chip_evento and is_instance_valid(_chip_evento) and not GameState.evento_ativo.is_empty():
		var ev: Dictionary = GameState.evento_ativo["ev"]
		var seg := int(ceil(GameState.evento_ativo["resta"]))
		_lbl_chip_evento.text = "×%d  ·  %d:%02d" % [int(ev["mult"]), seg / 60, seg % 60]
		await arvore.create_timer(0.2).timeout
		if not is_inside_tree():
			return


func _on_evento_terminou() -> void:
	if _chip_evento and is_instance_valid(_chip_evento):
		var c := _chip_evento
		var tw := c.create_tween()
		tw.tween_property(c, "scale", Vector2.ZERO, 0.25)
		tw.tween_callback(c.queue_free)
	_chip_evento = null


# ---------- Ganho offline ----------
func _oferecer_ganho_offline() -> void:
	if GameState.offline_ganho <= 0.0 or GameState.tutorial_ativo:
		return
	var m := Modal.new()
	add_child(m)
	m.montar("azul", "Bem-vindo de volta!",
		["Enquanto você esteve fora (%s)," % GameState.formatar_tempo(GameState.offline_seg), "seus gerentes renderam:"],
		[{"texto": "Coletar", "img": "botao_verde"}], {"valor": "Cr$ %s" % GameState.formatar(GameState.offline_ganho)})
	_modal_aberto = true
	await m.escolhido
	_modal_aberto = false
	GameState.coletar_offline()


# ---------- Tela final (Epílogo) ----------
func _mostrar_tela_final() -> void:
	if _tela_final != null:
		return
	_fechar_overlay()
	var t := Control.new()
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	t.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(t)
	_tela_final = t
	var esc := ColorRect.new()
	esc.color = Color(0.07, 0.04, 0.024, 0.65)
	esc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	esc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_child(esc)

	var uni := E.sprite(t, "ui/icones_negocios/universidade.png", Vector2(530, -4), Vector2(220, 220))
	uni.pivot_offset = Vector2(110, 110)
	for i in 6:
		var b := E.sprite(t, "ui/efeitos/brilho.png", Vector2(520 + (i % 3) * 110, 20 + (i / 3) * 120), Vector2(40, 40))
		b.pivot_offset = Vector2(20, 20)
		var tw := b.create_tween().set_loops()
		tw.tween_interval(0.15 * i)
		tw.tween_property(b, "scale", Vector2(1.4, 1.4), 0.4)
		tw.tween_property(b, "scale", Vector2(0.6, 0.6), 0.4)

	E.sprite(t, "personagens/edson/sombra_personagem.png", Vector2(104, 680), Vector2(192, 40))
	E.sprite(t, "personagens/edson_terno/edson_terno_comemora.png", Vector2(200, 700) - Vector2(176, 444), Vector2(352, 460))

	E.sprite(t, "ui/modais/modal_azul.png", Vector2(294, 200))
	E.texto(t, "Unifor inaugurada!", 640, 264, 34, 800, Color.WHITE, "centro", 6.8, 640)
	var unidades := 0
	for id in GameState.negocios:
		unidades += int(GameState.negocios[id]["qtd"])
	var linhas := [
		"Fortaleza, 1973 · o sonho virou realidade.",
		"Tempo de jogo: %s" % GameState.formatar_tempo(GameState.tempo_jogado),
		"Dinheiro ganho: Cr$ %s" % GameState.formatar(GameState.total_ganho),
		"Unidades de negócios: %d" % unidades,
		"Conquistas: %d de %d" % [GameState.conquistas.size(), ConquistasDB.LISTA.size()],
	]
	for i in linhas.size():
		E.texto(t, linhas[i], 640, 336 + 36 * i, 24 if i > 0 else 22, 700 if i > 0 else 600, E.CONTORNO, "centro", 0.0, 660)
	var b2 := _botao(t, "botao_verde", Vector2(486, 524), Vector2(308, 80), "Continuar jogando", 26)
	b2["btn"].pressed.connect(_fechar_tela_final)

	t.modulate.a = 0.0
	create_tween().tween_property(t, "modulate:a", 1.0, 0.5)


func _fechar_tela_final() -> void:
	if _tela_final:
		_tela_final.queue_free()
		_tela_final = null


# ---------- Menu do "?" ----------
func _abrir_menu() -> void:
	if GameState.tutorial_ativo or _modal_aberto:
		return
	var m := Modal.new()
	add_child(m)
	m.montar("azul", "Menu", [],
		[{"texto": "Continuar", "img": "botao_verde"},
		{"texto": "Rever tutorial", "img": "botao_creme"},
		{"texto": "Voltar ao título", "img": "botao_cinza"}], {"coluna": true})
	_modal_aberto = true
	var escolha: int = await m.escolhido
	_modal_aberto = false
	match escolha:
		1:
			_confirmar_rever_tutorial()
		2:
			GameState.save_game()
			var err := get_tree().change_scene_to_file(TITLE_SCENE)
			if err != OK:
				push_error("Falha ao abrir %s (código de erro %d)" % [TITLE_SCENE, err])


## Rever o tutorial reinicia a partida (ele usa uma partida própria).
func _confirmar_rever_tutorial() -> void:
	var m := Modal.new()
	add_child(m)
	m.montar("vermelho", "Rever o tutorial?",
		["Isso reinicia a partida atual.", "O progresso de agora será perdido."],
		[{"texto": "Cancelar", "img": "botao_creme"}, {"texto": "Reiniciar", "img": "botao_laranja"}])
	_modal_aberto = true
	var escolha: int = await m.escolhido
	_modal_aberto = false
	if escolha == 1:
		GameState.new_game()
		get_tree().change_scene_to_file(GAME_SCENE)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		GameState.save_game()
