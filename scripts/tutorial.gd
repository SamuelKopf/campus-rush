extends Control
## Tutorial guiado do Edson (storyboard Q02–Q50), escrito como um roteiro em
## sequência: cada passo é uma fala (clique para continuar), uma ação obrigatória
## (o resto da tela fica bloqueado) ou uma pausa automática.
##
## Posições, textos e destaques vêm de quadros.json / layout.json do pacote.

const E := preload("res://scripts/ui_style.gd")
const Modal := preload("res://scripts/modal.gd")
const Toast := preload("res://scripts/toast.gd")
const SHADER := preload("res://scripts/tutorial_dim.gdshader")

const MOLD := "ui/tutorial/molduras_destaque/"

# Regiões destacadas (furo_px) e molduras (arquivo, posição) de quadros.json
const R_PULAR := Rect2(948, 12, 228, 64)
const R_CARD1 := Rect2(208, 108, 520, 280)
const R_CARD2 := Rect2(744, 108, 520, 280)
const R_ICONE1 := Rect2(228, 164, 168, 168)
const R_BARRA1 := Rect2(404, 164, 304, 60)
const R_CAIXA := Rect2(12, 8, 364, 72)
const R_COMPRAR1 := Rect2(404, 232, 200, 88)
const R_LOTE := Rect2(648, 12, 300, 64)
const R_MARCO1 := Rect2(400, 332, 312, 48)
const R_ABA_GER := Rect2(24, 112, 152, 136)
const R_CONTRATAR := Rect2(984, 216, 236, 84)
const R_AJUDA := Rect2(1188, 12, 64, 64)
const R_ABA_MELH := Rect2(24, 260, 152, 136)
const R_ABA_CONQ := Rect2(24, 408, 152, 136)
const R_ABA_CAMPUS := Rect2(24, 556, 152, 136)
const R_CARD_MELH1 := Rect2(232, 192, 328, 364)
const R_ILUSTRACAO := Rect2(232, 196, 516, 428)
const R_REQUISITOS := Rect2(768, 200, 480, 380)
const R_VER_ARVORE := Rect2(772, 580, 464, 92)

const M_PULAR := ["destaque_botao_pular.png", Vector2(934, -2)]
const M_CARD1 := ["destaque_card_negocio_1.png", Vector2(194, 94)]
const M_CARD2 := ["destaque_card_negocio_2.png", Vector2(730, 94)]
const M_ICONE1 := ["destaque_icone_negocio_1.png", Vector2(214, 150)]
const M_BARRA1 := ["destaque_barra_ciclo_1.png", Vector2(390, 150)]
const M_CAIXA := ["destaque_caixa_dinheiro.png", Vector2(-2, -6)]
const M_COMPRAR1 := ["destaque_botao_comprar_1.png", Vector2(390, 218)]
const M_LOTE := ["destaque_seletor_lote.png", Vector2(634, -2)]
const M_MARCO1 := ["destaque_marco_1.png", Vector2(386, 318)]
const M_ABA := ["destaque_aba.png", Vector2(10, 98)]
const M_CONTRATAR := ["destaque_botao_contratar.png", Vector2(970, 202)]
const M_AJUDA := ["destaque_botao_ajuda.png", Vector2(1174, -2)]
const M_ABA_MELH := ["destaque_aba.png", Vector2(10, 246)]
const M_ABA_CONQ := ["destaque_aba.png", Vector2(10, 394)]
const M_ABA_CAMPUS := ["destaque_aba.png", Vector2(10, 542)]
const M_CARD_MELH1 := ["destaque_card_melhoria_1.png", Vector2(218, 178)]
const M_ILUSTRACAO := ["destaque_ilustracao_campus.png", Vector2(218, 182)]
const M_REQUISITOS := ["destaque_lista_requisitos.png", Vector2(754, 186)]
const M_VER_ARVORE := ["destaque_botao_ver_arvore.png", Vector2(758, 566)]

const DICA_CONTINUAR := "▶ Clique para continuar"

## A tela do jogo (game_screen.gd): mostra/esconde menu e cards, abas e painéis.
var tela: Control
## Nome do passo em andamento (útil para depurar e testar).
var passo: String = ""

var _dim: ColorRect
var _dim_mat: ShaderMaterial
var _furo_atual := Vector4()
var _bloq: Control
var _moldura: TextureRect
var _pular_area: Button
var _extras: Control
var _balao: Control
var _mao: Control

var _clicou := false
var _aguardando_clique := false
var _liberado_em := 0
var _pulado := false
## Guardada porque, depois de "Pular", este nó sai da árvore e get_tree() passa a devolver null.
var _arvore: SceneTree
var _modal_aberto := false
var _flags: Dictionary = {}
var _edson: TextureRect
var _sombra: TextureRect


func _ready() -> void:
	_arvore = get_tree()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_dim = ColorRect.new()
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim_mat = ShaderMaterial.new()
	_dim_mat.shader = SHADER
	_dim.material = _dim_mat
	_dim.modulate.a = 0.0
	add_child(_dim)

	_bloq = Control.new()
	_bloq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bloq)

	_moldura = E.sprite(self, "ui/tutorial/molduras_destaque/destaque_aba.png", Vector2.ZERO)
	_moldura.visible = false

	# Botão "Pular tutorial" sempre acessível, por cima dos bloqueios
	_pular_area = E.area_clique(self, Vector2(952, 16), Vector2(220, 56))
	_pular_area.pressed.connect(pedir_pular)
	_pular_area.visible = false  # só depois da abertura (o botão aparece a partir do Q03)

	_extras = Control.new()
	_extras.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_extras)
	_balao = Control.new()
	_balao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_balao)
	_mao = Control.new()
	_mao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_mao)

	# Eventos do jogo viram "flags" que o roteiro consulta
	GameState.ciclo_iniciado.connect(func(_id: String) -> void: _flags["ciclo_iniciado"] = true)
	GameState.ciclo_completo.connect(_on_ciclo_completo)
	GameState.aba_aberta.connect(func(c: String) -> void: _flags["aba_" + c] = true)

	_roteiro.call_deferred()


# =====================================================================
#  ROTEIRO
# =====================================================================
func _roteiro() -> void:
	# ---- Abertura: cartão histórico (Q02) e a rua vazia (Q03) ----
	passo = "Q02"
	await _cartao_historico()

	# Cena animada: Edson fecha a compra da distribuidora com o antigo dono
	passo = "Q02b"
	await tela.tocar_cena("abertura")
	await _se_pulado_parar()

	passo = "Q03"
	_pular_area.visible = true
	_preparar("bloqueio", {})
	await _espera(1.5)

	# ---- Edson entra em cena (Q04–Q05) ----
	passo = "Q04"
	_edson_mostrar("acena", 600.0, 660.0, 1.0, -120.0)
	await _fala(["Olá! Eu sou o Edson. Acabei de comprar uma pequena", "distribuidora de gás aqui em Fortaleza."],
		{"pos": "em_cima", "ret": "feliz"})

	passo = "Q05"
	_edson_mostrar("aponta", 500.0, 660.0, 1.0)
	var sonho := E.sprite(_extras, "cenas/abertura/sonho_campus.png", Vector2(754, 126))
	sonho.modulate.a = 0.0
	create_tween().tween_property(sonho, "modulate:a", 1.0, 0.5)
	await _fala(["Meu sonho é grande: um dia, quero construir uma", "universidade para o Ceará."],
		{"pos": "em_cima", "ret": "aponta"})

	# ---- O jogo aparece (Q06–Q08) ----
	passo = "Q06"
	_edson_sumir()
	create_tween().tween_property(sonho, "modulate:a", 0.0, 0.3).finished.connect(sonho.queue_free)
	tela.mostrar_ui_jogo(true)
	await _fala(["Mas tudo começa pequeno. Vou te mostrar como os", "negócios funcionam."],
		{"pos": "embaixo", "ret": "neutro"})

	passo = "Q07"
	await _fala(["Se já conhece jogos assim, pode pular o tutorial", "aqui em cima. Dá para revê-lo depois pelo menu."],
		{"pos": "embaixo", "ret": "aponta", "furo": R_PULAR, "mold": M_PULAR})

	passo = "Q08"
	await _fala(["Este é o nosso primeiro negócio: a entrega de", "botijões, de porta em porta."],
		{"pos": "embaixo", "ret": "neutro", "furo": R_CARD1, "mold": M_CARD1})

	# ---- Primeiro ciclo (Q09–Q14). Ciclo 3x mais lento para dar tempo de ler. ----
	passo = "Q09"
	GameState.fator_ciclo = 3.0
	_flags.erase("ciclo_iniciado")
	await _acao(["Clique no ícone para fazer uma entrega."],
		{"pos": "embaixo", "ret": "aponta", "furo": R_ICONE1, "mold": M_ICONE1, "mao": Vector2(340, 264),
		"dica": "Faça: clique no ícone"}, func() -> bool: return _flags.has("ciclo_iniciado"))

	passo = "Q11"
	_flags.erase("ciclo_completo")
	_preparar("bloqueio", {"linhas": ["Cada negócio trabalha em ciclos. Veja a barra", "enchendo."],
		"pos": "embaixo", "ret": "neutro", "furo": R_BARRA1, "mold": M_BARRA1})
	await _esperar_cond(func() -> bool: return _flags.has("ciclo_completo"))
	GameState.fator_ciclo = 1.0

	passo = "Q13"
	_preparar("bloqueio", {})
	await _espera(0.9)  # as moedas voam até o caixa

	passo = "Q14"
	await _fala(["Pronto! Quando a barra enche, o dinheiro entra no", "caixa, aqui em cima."],
		{"pos": "embaixo", "ret": "feliz", "furo": R_CAIXA, "mold": M_CAIXA})

	# ---- Juntar dinheiro e comprar (Q15–Q20) ----
	passo = "Q15"
	await _acao(["Faça mais algumas entregas até juntar Cr$ 4."],
		{"pos": "embaixo", "ret": "aponta", "furo": R_CARD1, "mold": M_CARD1, "mao": Vector2(340, 264),
		"dica": "Faça: junte Cr$ 4"}, func() -> bool: return GameState.saldo >= 4.0)

	passo = "Q18"
	await _acao(["Agora compre mais uma unidade. Mais unidades", "rendem mais dinheiro por ciclo."],
		{"pos": "embaixo", "ret": "aponta", "furo": R_COMPRAR1, "mold": M_COMPRAR1, "mao": Vector2(504, 280),
		"dica": "Faça: clique em Comprar"}, func() -> bool: return GameState.negocios["botijoes"]["qtd"] >= 2)

	passo = "Q20"
	await _fala(["Repare: cada nova unidade fica um pouco mais cara", "que a anterior."],
		{"pos": "embaixo", "ret": "neutro", "furo": R_COMPRAR1, "mold": M_COMPRAR1})

	# ---- Avanço de tempo: 5 unidades (Q21) ----
	passo = "Q21"
	await _avanco_de_tempo(5, 12.40)

	passo = "Q22"
	await _fala(["Estes botões compram várias unidades de uma vez:", "10, 100 ou o máximo possível."],
		{"pos": "embaixo", "ret": "aponta", "furo": R_LOTE, "mold": M_LOTE, "mao": Vector2(760, 44)})

	passo = "Q23"
	await _acao(["Estes botões compram várias unidades de uma vez:", "10, 100 ou o máximo possível."],
		{"pos": "embaixo", "ret": "aponta", "furo": R_LOTE, "mold": M_LOTE, "mao": Vector2(760, 44),
		"dica": "Faça: escolha x10"}, func() -> bool: return GameState.multiplicador_compra == 10)

	# ---- Marcos de unidades (Q24) ----
	passo = "Q24"
	await _avanco_de_tempo(25, 58.0)
	GameState.set_multiplicador(1)
	await _fala(["Ao chegar a 25 unidades, o negócio passa a render", "o dobro! Os próximos marcos são 50 e 100."],
		{"pos": "em_cima", "ret": "feliz", "furo": R_MARCO1, "mold": M_MARCO1})

	# ---- Desbloquear a revenda (Q25–Q26) ----
	passo = "Q25"
	GameState.saldo = 64.0
	GameState.saldo_mudou.emit()
	await _acao(["Com dinheiro guardado, você também desbloqueia", "novos negócios. Vamos abrir a revenda de gás!"],
		{"pos": "embaixo", "ret": "aponta", "furo": R_CARD2, "mold": M_CARD2, "mao": Vector2(1092, 318),
		"dica": "Faça: desbloqueie a Revenda"}, func() -> bool: return GameState.negocios["revenda"]["desbloqueado"])

	passo = "Q26"
	_preparar("bloqueio", {})
	Toast.mostrar(self, "Conquista: primeiro negócio novo!", 316.0)
	await _espera(2.0)

	# ---- Gerentes (Q27–Q32) ----
	passo = "Q27"
	GameState.saldo = 1020.0
	GameState.saldo_mudou.emit()
	GameState.liberar_aba("gerentes")
	_flags.erase("aba_gerentes")
	await _acao(["Clicar o tempo todo cansa, né? Vamos contratar", "alguém de confiança para cuidar das entregas."],
		{"pos": "embaixo", "ret": "aponta", "furo": R_ABA_GER, "mold": M_ABA, "mao": Vector2(100, 184),
		"dica": "Faça: abra Gerentes"}, func() -> bool: return _flags.has("aba_gerentes"))

	passo = "Q28"
	await _acao(["Este gerente cuida da entrega de botijões.", "Contrate-o!"],
		{"pos": "embaixo", "ret": "aponta", "furo": R_CONTRATAR, "mold": M_CONTRATAR, "mao": Vector2(1104, 260),
		"dica": "Faça: Contratar"}, func() -> bool: return GameState.negocios["botijoes"]["gerente"])

	passo = "Q29"
	_preparar("bloqueio", {})
	Toast.mostrar(self, "Conquista: primeiro gerente!", 600.0)
	await _espera(1.0)
	tela.fechar_painel()
	await _espera(0.5)

	passo = "Q30"
	await _fala(["Viu? Agora a entrega roda sozinha, sem você", "precisar clicar."],
		{"pos": "embaixo", "ret": "feliz", "furo": R_CARD1, "mold": M_CARD1})

	passo = "Q31"
	await _fala(["E tem mais: os negócios com gerente continuam", "trabalhando mesmo com o jogo fechado."],
		{"pos": "embaixo", "ret": "feliz"})

	passo = "Q32"
	await _bem_vindo_de_volta()

	# ---- Melhorias (Q33–Q36) ----
	passo = "Q33"
	GameState.saldo = 2600.0
	GameState.saldo_mudou.emit()
	GameState.liberar_aba("melhorias")
	_flags.erase("aba_melhorias")
	await _acao(["Agora vamos fazer o dinheiro render ainda mais.", "Abra as Melhorias."],
		{"pos": "embaixo", "ret": "aponta", "furo": R_ABA_MELH, "mold": M_ABA_MELH, "mao": Vector2(100, 332),
		"dica": "Faça: abra Melhorias"}, func() -> bool: return _flags.has("aba_melhorias"))

	passo = "Q34"
	await _acao(["Botijões reforçados: as entregas rendem o triplo!"],
		{"pos": "embaixo", "ret": "aponta", "furo": R_CARD_MELH1, "mold": M_CARD_MELH1, "mao": Vector2(400, 492),
		"dica": "Faça: compre a melhoria"}, func() -> bool: return GameState.melhorias.has("botijoes_reforcados"))

	passo = "Q35"
	_preparar("bloqueio", {})
	_numero_flutuante("×3!", Vector2(400, 192))
	var brilho := E.sprite(_extras, "ui/efeitos/brilho.png", Vector2(496, 196))
	brilho.pivot_offset = Vector2(24, 24)
	var twb := brilho.create_tween()
	twb.tween_property(brilho, "scale", Vector2(1.6, 1.6), 0.5)
	twb.parallel().tween_property(brilho, "modulate:a", 0.0, 0.5)
	twb.tween_callback(brilho.queue_free)
	await _espera(1.0)
	tela.fechar_painel()
	await _espera(0.3)

	passo = "Q36"
	await _fala(["De Cr$ 50 para Cr$ 150 por ciclo! Algumas", "melhorias valem para todos os negócios de uma vez."],
		{"pos": "embaixo", "ret": "feliz", "furo": R_CARD1, "mold": M_CARD1})

	# ---- Conquistas (Q37) ----
	passo = "Q37"
	GameState.liberar_aba("conquistas")
	await _fala(["Suas conquistas ficam guardadas aqui. Você já", "ganhou duas!"],
		{"pos": "embaixo", "ret": "feliz", "furo": R_ABA_CONQ, "mold": M_ABA_CONQ})

	# ---- Campus e árvore de requisitos (Q38–Q45) ----
	passo = "Q38"
	GameState.liberar_aba("campus")
	_flags.erase("aba_campus")
	await _acao(["Agora, a parte mais importante: o nosso grande", "objetivo. Abra a aba Campus."],
		{"pos": "em_cima", "ret": "aponta", "furo": R_ABA_CAMPUS, "mold": M_ABA_CAMPUS, "mao": Vector2(100, 628),
		"dica": "Faça: abra Campus"}, func() -> bool: return _flags.has("aba_campus"))

	passo = "Q39"
	await _fala(["Hoje isto é só um sonho num terreno vazio. Mas", "cada cruzeiro que ganharmos nos aproxima dele."],
		{"pos": "em_cima", "ret": "neutro", "furo": R_ILUSTRACAO, "mold": M_ILUSTRACAO})

	passo = "Q40"
	await _fala(["Para fundar a universidade, precisamos cumprir", "nove requisitos."],
		{"pos": "embaixo", "ret": "aponta", "furo": R_REQUISITOS, "mold": M_REQUISITOS})

	passo = "Q41"
	tela.linha_do_tempo_visivel = false
	_flags.erase("aba_arvore")
	await _acao(["Veja como um requisito leva ao outro."],
		{"pos": "em_cima", "ret": "aponta", "furo": R_VER_ARVORE, "mold": M_VER_ARVORE, "mao": Vector2(1000, 628),
		"dica": "Faça: Ver árvore"}, func() -> bool: return _flags.has("aba_arvore"))

	passo = "Q42"
	_preparar("bloqueio", {})
	tela.animar_setas(1.5)
	await _espera(1.7)

	passo = "Q43"
	tela.destacar_nos(["fund", "terr"])
	await _fala(["Primeiro a Fundação, depois o terreno, depois os", "prédios... Cada etapa custa dinheiro e depende da", "anterior."],
		{"pos": "embaixo", "ret": "aponta"})

	passo = "Q44"
	tela.destacar_nos(["prof"])
	await _fala(["E uma universidade precisa de bons professores.", "Vamos contratar um número mínimo deles."],
		{"pos": "embaixo", "ret": "neutro"})

	passo = "Q45"
	tela.destacar_nos([])
	tela.linha_do_tempo_visivel = true
	tela.abrir_arvore()
	await _fala(["Vamos viver mais de vinte anos de história até lá:", "de 1951 até a inauguração, em 1973."],
		{"pos": "em_cima", "ret": "feliz"})
	tela.fechar_painel()

	# ---- Encerramento (Q46–Q50) ----
	passo = "Q46"
	GameState.liberar_todas_abas()
	_edson_mostrar("comemora", 940.0, 680.0, 1.0)
	await _fala(["Você já sabe o básico! Agora é com você. Vamos", "construir essa universidade juntos!"],
		{"pos": "embaixo", "ret": "feliz", "dim_total": 0.45, "dica": "▶ Clique para começar"})
	_edson_sumir()

	passo = "Q47"
	_preparar("bloqueio", {})
	GameState.adicionar_saldo(100.0)
	GameState.dar_conquista("tutorial")
	Toast.mostrar(self, "Conquista: tutorial concluído! +Cr$ 100", 316.0)
	await _espera(2.2)

	passo = "Q48"
	await _fala(["Se precisar, é só clicar no ponto de interrogação", "para rever minhas dicas."],
		{"pos": "em_cima", "ret": "neutro", "furo": R_AJUDA, "mold": M_AJUDA})

	passo = "Q50"
	_preparar("bloqueio", {})
	_edson_mostrar("acena", 1180.0, 704.0, 0.55)
	await _espera(1.4)
	_edson_sumir()
	await _espera(0.4)
	_terminar()


# =====================================================================
#  PASSOS BÁSICOS (fala / ação / espera)
# =====================================================================
## Fala: mostra o balão e espera o jogador clicar (ou Enter/Espaço).
func _fala(linhas: Array, o: Dictionary) -> void:
	await _se_pulado_parar()
	o["linhas"] = linhas
	if not o.has("dica"):
		o["dica"] = DICA_CONTINUAR
	_preparar("clique", o)
	_clicou = false
	_liberado_em = Time.get_ticks_msec() + 250
	_aguardando_clique = true
	while not _clicou and not _pulado:
		await _arvore.process_frame
	_aguardando_clique = false
	await _se_pulado_parar()


## Ação obrigatória: só a região destacada responde; segue quando `cond` for verdadeira.
func _acao(linhas: Array, o: Dictionary, cond: Callable) -> void:
	await _se_pulado_parar()
	o["linhas"] = linhas
	_preparar("acao", o)
	await _esperar_cond(cond)


func _esperar_cond(cond: Callable) -> void:
	while not _pulado and not cond.call():
		await _arvore.process_frame
	await _se_pulado_parar()


func _espera(seg: float) -> void:
	var t := 0.0
	while t < seg and not _pulado:
		await _arvore.process_frame
		t += get_process_delta_time()
	await _se_pulado_parar()


## Atalho do storyboard ("avanço de tempo"): ajusta unidades e saldo do negócio 1.
func _avanco_de_tempo(unidades: int, dinheiro: float) -> void:
	await _se_pulado_parar()
	_preparar("bloqueio", {})
	var aviso := E.texto(_extras, "Algum tempo depois...", 640, 340, 40, 800, Color.WHITE, "centro", 8.0, 700)
	aviso.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(aviso, "modulate:a", 1.0, 0.25)
	await _espera(0.5)
	GameState.negocios["botijoes"]["qtd"] = unidades
	GameState.saldo = dinheiro
	GameState.negocio_mudou.emit("botijoes")
	GameState.saldo_mudou.emit()
	await _espera(0.9)
	var tw2 := create_tween()
	tw2.tween_property(aviso, "modulate:a", 0.0, 0.25)
	tw2.tween_callback(aviso.queue_free)


# =====================================================================
#  CENAS ESPECIAIS
# =====================================================================
func _cartao_historico() -> void:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	E.sprite(c, "cenarios/fortaleza_1951/fortaleza_1951_completo.png", Vector2.ZERO)
	var camada := ColorRect.new()
	camada.color = Color(0.478, 0.353, 0.227, 0.55)
	camada.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	camada.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(camada)
	var grupo := Control.new()  # tudo gira +2° junto com o cartão
	grupo.size = Vector2(1280, 720)
	grupo.pivot_offset = Vector2(640, 360)
	grupo.rotation_degrees = 2.0
	grupo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(grupo)
	E.sprite(grupo, "cenas/abertura/cartao_historico.png", Vector2(294, 114))
	E.texto(grupo, "Fortaleza, 1951", 640, 492, 48, 800, E.CONTORNO, "centro", 0.0, 640)
	E.texto(grupo, "Um jovem empreendedor compra uma pequena", 640, 544, 24, 600, Color("5A4430"), "centro", 0.0, 680)
	E.texto(grupo, "distribuidora de gás de cozinha.", 640, 576, 24, 600, Color("5A4430"), "centro", 0.0, 680)

	c.modulate.a = 0.0
	create_tween().tween_property(c, "modulate:a", 1.0, 0.4)
	_preparar("clique", {})
	_clicou = false
	_liberado_em = Time.get_ticks_msec() + 400
	_aguardando_clique = true
	var t := 0.0
	while not _clicou and t < 3.0 and not _pulado:  # avança sozinho em 3 s ou com um clique
		await _arvore.process_frame
		t += get_process_delta_time()
	_aguardando_clique = false
	await _se_pulado_parar()
	var tw := create_tween()
	tw.tween_property(c, "modulate:a", 0.0, 0.4)
	tw.tween_callback(c.queue_free)
	await _espera(0.4)


func _bem_vindo_de_volta() -> void:
	await _se_pulado_parar()
	_preparar("bloqueio", {})
	var m := Modal.new()
	add_child(m)
	m.montar("azul", "Bem-vindo de volta!",
		["Enquanto você esteve fora (2 h),", "seus gerentes renderam:"],
		[{"texto": "Coletar", "img": "botao_verde"}], {"valor": "Cr$ 1.840"})
	_modal_aberto = true
	await m.escolhido
	_modal_aberto = false
	GameState.adicionar_saldo(1840.0)


# =====================================================================
#  PULAR (Q49)
# =====================================================================
func pedir_pular() -> void:
	if _modal_aberto or _pulado:
		return
	var m := Modal.new()
	add_child(m)
	m.montar("vermelho", "Pular o tutorial?",
		["Você pode revê-lo a qualquer momento", "pelo botão “?” no canto da tela."],
		[{"texto": "Continuar tutorial", "img": "botao_creme"}, {"texto": "Pular", "img": "botao_laranja"}])
	_modal_aberto = true
	var escolha: int = await m.escolhido
	_modal_aberto = false
	if escolha == 1:
		_pulado = true
		GameState.pular_tutorial()
		_arvore.reload_current_scene.call_deferred()


## Depois de "Pular" o roteiro não deve mexer em mais nada: fica parado até a
## cena ser recarregada (que destrói este nó).
func _se_pulado_parar() -> void:
	while _pulado:
		await _arvore.process_frame


func _terminar() -> void:
	if _pulado:
		return
	GameState.concluir_tutorial()
	tela.tutorial_terminou()
	queue_free()


# =====================================================================
#  EVENTOS
# =====================================================================
func _on_ciclo_completo(_id: String, _ganho: float) -> void:
	_flags["ciclo_completo"] = true
	if passo == "Q11" or passo == "Q13":
		_moedas_voando()


## Q35: número que sobe e some (ex.: "×3!").
func _numero_flutuante(texto: String, centro: Vector2) -> void:
	var l := E.texto(_extras, texto, centro.x, centro.y, 32, 800, Color("FFC93C"), "centro", 6.0, 200)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 40.0, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)


## Q13: três moedas saem do ícone do negócio e voam até o caixa do HUD.
func _moedas_voando() -> void:
	for i in 3:
		var moeda := E.sprite(self, "ui/hud/moeda.png", Vector2(300, 250), Vector2(44, 44))
		moeda.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var inicio := Vector2(280, 230)
		var meio := Vector2(170, 90 + i * 14)
		var fim := Vector2(40, 36)
		var tw := moeda.create_tween()
		tw.tween_interval(0.12 * i)
		tw.tween_method(func(t: float) -> void:
			moeda.position = inicio.lerp(meio, t).lerp(meio.lerp(fim, t), t), 0.0, 1.0, 0.55)
		tw.tween_callback(moeda.queue_free)


# =====================================================================
#  VISUAL: escurecimento, bloqueios, moldura, balão, mão, Edson
# =====================================================================
## Configura tudo de uma vez para o passo atual.
## modo: "clique" (qualquer clique avança), "acao" (só o furo responde), "bloqueio" (nada responde).
func _preparar(modo: String, o: Dictionary) -> void:
	var furo: Rect2 = o.get("furo", Rect2())
	_bloquear(modo, furo)
	_escurecer(furo, o.get("dim_total", 0.0))
	_moldura_set(o.get("mold", []) if furo.size != Vector2.ZERO else [])
	_mao_set(o.get("mao", null))
	if o.has("linhas"):
		_balao_set(o["linhas"], o.get("pos", "embaixo"), o.get("ret", "neutro"), o.get("dica", ""))
	else:
		_balao_off()


func _escurecer(furo: Rect2, dim_total: float) -> void:
	var sem_furo := furo.size == Vector2.ZERO
	if sem_furo and dim_total <= 0.0:
		create_tween().tween_property(_dim, "modulate:a", 0.0, 0.2)
		return
	var alvo := Vector4(furo.position.x, furo.position.y, furo.size.x, furo.size.y)
	_dim_mat.set_shader_parameter("cor", Color(0.07, 0.04, 0.024, dim_total if sem_furo else 0.62))
	if _dim.modulate.a < 0.5:
		_dim_mat.set_shader_parameter("furo", alvo)
		_furo_atual = alvo
		create_tween().tween_property(_dim, "modulate:a", 1.0, 0.2)
	else:
		var de := _furo_atual
		_furo_atual = alvo
		var tw := create_tween()
		tw.tween_method(func(t: float) -> void:
			_dim_mat.set_shader_parameter("furo", de.lerp(alvo, t)), 0.0, 1.0, 0.25)


func _bloquear(modo: String, furo: Rect2) -> void:
	for c in _bloq.get_children():
		c.queue_free()
	if modo == "acao" and furo.size != Vector2.ZERO:
		var f := furo
		_novo_bloqueio(Rect2(0, 0, 1280, f.position.y))
		_novo_bloqueio(Rect2(0, f.end.y, 1280, 720 - f.end.y))
		_novo_bloqueio(Rect2(0, f.position.y, f.position.x, f.size.y))
		_novo_bloqueio(Rect2(f.end.x, f.position.y, 1280 - f.end.x, f.size.y))
		return
	var b := _novo_bloqueio(Rect2(0, 0, 1280, 720))
	if modo == "clique":
		b.gui_input.connect(_on_bloqueio_input)


func _novo_bloqueio(r: Rect2) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.position = r.position
	c.size = r.size
	_bloq.add_child(c)
	return c


func _on_bloqueio_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		_registrar_clique()


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ui_accept"):
		_registrar_clique()


func _registrar_clique() -> void:
	if _aguardando_clique and not _modal_aberto and Time.get_ticks_msec() >= _liberado_em:
		_clicou = true


func _moldura_set(m: Array) -> void:
	if m.is_empty():
		_moldura.visible = false
		return
	_moldura.texture = E.tex(MOLD + m[0])
	_moldura.size = _moldura.texture.get_size()
	_moldura.position = m[1]
	_moldura.visible = true


func _balao_off() -> void:
	for c in _balao.get_children():
		c.queue_free()


## Balão de fala. Geometria do layout.json › tutorial.balao (1 a 3 linhas).
func _balao_set(linhas: Array, pos: String, ret: String, dica: String) -> void:
	_balao_off()
	var n := linhas.size()
	var embaixo := pos == "embaixo"
	var alt := 104.0 + 34.0 * n
	var cy := 704.0 - alt if embaixo else 136.0
	var primeira := cy + 80.0

	E.nove(_balao, "ui/tutorial/balao_fala_fundo.png", Vector2(236, cy), Vector2(816, alt), [36, 36, 36, 36])
	E.sprite(_balao, "ui/tutorial/balao_fala_ponta.png", Vector2(202, 574 if embaixo else 190))
	E.sprite(_balao, "personagens/edson/edson_retrato_%s.png" % ret, Vector2(24, 504 if embaixo else 120))
	E.texto(_balao, "Edson", 272, cy + 44.0, 23, 800, Color("C2302A"), "esquerda", 0.0, 300)
	for i in n:
		E.texto(_balao, linhas[i], 272, primeira + 34.0 * i, 27, 600, E.CONTORNO, "esquerda", 0.0, 760)
	if dica != "":
		var y_dica := 682.0 if embaixo else primeira + 34.0 * (n - 1) + 36.0
		E.texto(_balao, dica, 1024, y_dica, 20, 700, Color("2780C2"), "fim", 0.0, 420)

	# "Pop": escala 0,8 → 1,0
	_balao.pivot_offset = Vector2(640, cy + alt / 2.0)
	_balao.scale = Vector2(0.8, 0.8)
	_balao.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_balao, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_balao, "modulate:a", 1.0, 0.12)


## Mãozinha: a ponta do dedo fica em `ponto`; sobe e desce 8 px, e as ondas pulsam.
func _mao_set(ponto: Variant) -> void:
	for c in _mao.get_children():
		c.queue_free()
	if ponto == null:
		return
	var raiz := Control.new()
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.position = ponto
	_mao.add_child(raiz)
	var ondas := E.sprite(raiz, "ui/tutorial/ponteiro_ondas.png", Vector2(-44, -44))
	ondas.pivot_offset = Vector2(44, 44)
	var mao := E.sprite(raiz, "ui/tutorial/ponteiro_mao.png", Vector2(-44, -44))
	var t1 := raiz.create_tween().set_loops()
	t1.tween_property(raiz, "position:y", float(ponto.y) + 8.0, 0.45).set_trans(Tween.TRANS_SINE)
	t1.tween_property(raiz, "position:y", float(ponto.y), 0.45).set_trans(Tween.TRANS_SINE)
	var t2 := ondas.create_tween().set_loops()
	t2.tween_property(ondas, "scale", Vector2(1.2, 1.2), 0.6)
	t2.tween_property(ondas, "scale", Vector2(0.8, 0.8), 0.0)
	mao.z_index = 1


func _edson_mostrar(pose: String, pes_x: float, pes_y: float, escala: float, de_x: float = INF) -> void:
	_edson_sumir(true)
	var pivo := Vector2(176, 444) * escala
	_sombra = E.sprite(_extras, "personagens/edson/sombra_personagem.png",
		Vector2(pes_x, pes_y) - Vector2(96, 20) * escala, Vector2(192, 40) * escala)
	_edson = E.sprite(_extras, "personagens/edson/edson_corpo_%s.png" % pose,
		Vector2(pes_x, pes_y) - pivo, Vector2(352, 460) * escala)
	if de_x != INF:  # entra deslizando (0,4 s)
		_edson.position.x = de_x - pivo.x
		_sombra.position.x = de_x - 96.0 * escala
		var tw := create_tween().set_parallel(true)
		tw.tween_property(_edson, "position:x", pes_x - pivo.x, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(_sombra, "position:x", pes_x - 96.0 * escala, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _edson_sumir(imediato: bool = false) -> void:
	for n in [_edson, _sombra]:
		if n == null or not is_instance_valid(n):
			continue
		if imediato:
			n.queue_free()
		else:
			var tw: Tween = n.create_tween()
			tw.tween_property(n, "modulate:a", 0.0, 0.25)
			tw.tween_callback(n.queue_free)
	_edson = null
	_sombra = null
