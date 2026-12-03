extends Control
## Cartão de negócio (528x288). Posições relativas ao canto do card, tiradas do
## layout.json › tela_jogo › cards (card 1 em x=204, y=104).

const E := preload("res://scripts/ui_style.gd")
const NegociosDB := preload("res://scripts/negocios_db.gd")

var id: String
var dados: Dictionary
## O ciclo é controlado pelo GameState (heap de produção); o card só desenha.
var rodando: bool:
	get:
		return GameState.ciclo_rodando(id)

var _ativo: Control
var _bloq: Control

# peças do estado ativo
var _nome_a: Label
var _icone: TextureRect
var _btn_icone: Button
var _fill: NinePatchRect
var _lbl_receita: Label
var _bg_comprar: TextureRect
var _lbl_comprar1: Label
var _lbl_preco: Label
var _lbl_timer: Label
var _lbl_qtd: Label
var _lbl_marco: Label
var _marco_fill: NinePatchRect
var _selo_gerente: TextureRect
var _selo_mult: Control
var _lbl_mult: Label
var _btn_comprar: Button

# peças do estado bloqueado
var _nome_b: Label
var _bg_desb: TextureRect
var _lbl_custo: Label
var _lbl_desb: Label
var _btn_desb: Button

const COR_BLOQ := Color("5A6470")

# estado anterior, para animar só o que mudou
var _qtd_ant := -1
var _mult_marcos_ant := 1.0
var _ger_ant := false
var _aberto_ant := false
var _t := 0.0


func setup(negocio_id: String) -> void:
	id = negocio_id
	dados = NegociosDB.get_negocio(id)


func _ready() -> void:
	size = Vector2(528, 288)
	_build()
	GameState.saldo_mudou.connect(refresh)
	GameState.negocio_mudou.connect(_on_negocio_mudou)
	GameState.multiplicador_mudou.connect(refresh)
	GameState.ciclo_completo.connect(_on_ciclo_completo)
	refresh()


func _on_negocio_mudou(n: String) -> void:
	if n == id:
		refresh()


func _process(delta: float) -> void:
	_t += delta
	if GameState.negocios[id]["desbloqueado"]:
		_atualizar_ciclo()
		# evento ativo neste negócio: o selo ×N pulsa
		var ev := GameState.multiplicador_evento(id) > 1.0
		_selo_mult.scale = Vector2.ONE * (1.0 + 0.12 * absf(sin(_t * 6.0))) if ev else Vector2.ONE


# ---------- Montagem ----------
func _build() -> void:
	_ativo = Control.new()
	_ativo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ativo)
	_bloq = Control.new()
	_bloq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bloq)
	_build_ativo()
	_build_bloqueado()


func _build_ativo() -> void:
	var p := _ativo
	E.sprite(p, "ui/card_negocio/card_fundo.png", Vector2.ZERO)
	_nome_a = E.texto(p, dados["nome"], 28, 44, 24, 700, E.CONTORNO, "esquerda")

	E.sprite(p, "ui/card_negocio/circulo_icone.png", Vector2(32, 68))
	_icone = E.sprite(p, "ui/icones_negocios/%s.png" % dados["icone"], Vector2(32, 64), Vector2(152, 152))
	_icone.pivot_offset = Vector2(76, 76)
	_btn_icone = E.area_clique(p, Vector2(32, 68), Vector2(152, 152))
	_btn_icone.pressed.connect(_on_icone_pressed)

	var pil := E.sprite(p, "ui/card_negocio/pilula_contador.png", Vector2(52, 212))
	pil.name = "Pilula"
	_lbl_qtd = E.texto(p, "1", 108, 246, 24, 800, Color.WHITE, "centro", 4.8, 112)

	E.sprite(p, "ui/card_negocio/barra_progresso_fundo.png", Vector2(200, 60))
	_fill = E.nove(p, "ui/card_negocio/barra_progresso_preenchimento.png", Vector2(208, 68), Vector2(32, 44), [22, 0, 22, 0])
	_lbl_receita = E.texto(p, "Cr$ 1", 352, 100, 25, 800, Color.WHITE, "centro", 5.0, 280)

	_bg_comprar = E.sprite(p, "ui/card_negocio/botao_comprar_inativo.png", Vector2(200, 128))
	_lbl_comprar1 = E.texto(p, "Comprar x1", 300, 164, 20, 700, E.CONTORNO, "centro", 0.0, 190)
	_lbl_preco = E.texto(p, "Cr$ 4,00", 300, 198, 25, 800, E.CONTORNO, "centro", 0.0, 190)
	_btn_comprar = E.area_clique(p, Vector2(200, 128), Vector2(200, 88))
	_btn_comprar.pressed.connect(_on_comprar_pressed)

	E.sprite(p, "ui/card_negocio/caixa_timer.png", Vector2(404, 128))
	_lbl_timer = E.texto(p, "00:01", 454, 182, 22, 700, Color.WHITE, "centro", 0.0, 96)

	_lbl_marco = E.texto(p, "Marco 1/25", 204, 262, 19, 700, Color("7A5A3A"), "esquerda", 0.0, 120)
	E.sprite(p, "ui/card_negocio/barra_marco_fundo.png", Vector2(325, 243))
	_marco_fill = E.nove(p, "ui/card_negocio/barra_marco_preenchimento.png", Vector2(330, 248), Vector2(6, 14), [3, 0, 3, 0])

	_selo_gerente = E.sprite(p, "ui/card_negocio/selo_gerente.png", Vector2(142, 54))
	_selo_mult = Control.new()
	_selo_mult.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(_selo_mult)
	E.sprite(_selo_mult, "ui/card_negocio/selo_multiplicador.png", Vector2(12, 60))
	_lbl_mult = E.texto(_selo_mult, "×2", 50, 94, 23, 800, Color.WHITE, "centro", 4.6, 76)


func _build_bloqueado() -> void:
	var p := _bloq
	E.sprite(p, "ui/card_negocio/card_fundo_bloqueado.png", Vector2.ZERO)
	_nome_b = E.texto(p, dados["nome"], 28, 44, 24, 700, COR_BLOQ, "esquerda")
	E.sprite(p, "ui/card_negocio/circulo_icone_bloqueado.png", Vector2(32, 68))
	E.sprite(p, "ui/icones_negocios/bloqueados/%s_bloqueado.png" % dados["icone"], Vector2(36, 72), Vector2(144, 144))
	E.sprite(p, "ui/glifos/glifo_cadeado.png", Vector2(320, 58))
	_lbl_desb = E.texto(p, "Desbloqueie por", 352, 160, 21, 700, COR_BLOQ, "centro", 0.0, 300)
	_bg_desb = E.sprite(p, "ui/card_negocio/botao_desbloquear_inativo.png", Vector2(216, 176))
	_lbl_custo = E.texto(p, "Cr$ 60", 352, 226, 26, 800, E.CONTORNO, "centro", 0.0, 260)
	_btn_desb = E.area_clique(p, Vector2(216, 176), Vector2(272, 76))
	_btn_desb.pressed.connect(_on_desbloquear_pressed)


# ---------- Atualização visual ----------
func refresh() -> void:
	var st: Dictionary = GameState.negocios[id]
	var aberto: bool = st["desbloqueado"]
	_animar_mudancas(st)
	_ativo.visible = aberto
	_bloq.visible = not aberto

	if not aberto:
		var custo: float = dados["desbloqueio"]
		_lbl_custo.text = "Cr$ %s" % GameState.formatar(custo)
		var liberado := GameState.negocio_liberado(id)
		_lbl_desb.text = "Desbloqueie por" if liberado else "Abra antes: %s" % NegociosDB.get_negocio(dados["requer"])["nome"]
		var pode := liberado and GameState.saldo + 0.0001 >= custo
		_bg_desb.texture = E.tex("ui/card_negocio/botao_desbloquear_%s.png" % ("ativo" if pode else "inativo"))
		return

	var n := GameState.qtd_para_comprar(id)
	var custo_compra := GameState.custo_lote(id, n)
	var pode_comprar := GameState.saldo + 0.0001 >= custo_compra
	_bg_comprar.texture = E.tex("ui/card_negocio/botao_comprar_%s.png" % ("ativo" if pode_comprar else "inativo"))
	_lbl_comprar1.text = "Comprar Máx (%d)" % n if GameState.multiplicador_compra == 0 else "Comprar x%d" % n
	_lbl_preco.text = "Cr$ %s" % GameState.formatar(custo_compra, true)

	_lbl_qtd.text = str(st["qtd"])
	_selo_gerente.visible = st["gerente"]

	# Selo ×N: marcos × melhorias (some se for ×1)
	var mult := GameState.multiplicador_total(id)
	_selo_mult.visible = mult > 1.0
	_lbl_mult.text = "×%s" % GameState.formatar(mult)

	var marco := GameState.proximo_marco(id)
	if marco > 0:
		_lbl_marco.text = "Marco %d/%d" % [st["qtd"], marco]
		_marco_fill.size.x = maxf(6.0, 168.0 * float(st["qtd"]) / float(marco))
	else:
		_lbl_marco.text = "Marcos completos"
		_marco_fill.size.x = 168.0

	_atualizar_ciclo()


func _atualizar_ciclo() -> void:
	_fill.size.x = maxf(32.0, 288.0 * GameState.progresso_ciclo(id))
	_lbl_receita.text = "Cr$ %s" % GameState.formatar(GameState.receita_ciclo(id))
	var restante: float = GameState.restante_ciclo(id)
	var seg := int(ceil(restante - 0.0001))
	_lbl_timer.text = "%02d:%02d" % [seg / 60, seg % 60]


# ---------- Ações ----------
func _on_icone_pressed() -> void:
	if not GameState.iniciar_ciclo(id):
		return
	# Q10: ícone escala 0,9 → 1,1 → 1,0 em 0,2 s
	_icone.scale = Vector2(0.9, 0.9)
	var tw := create_tween()
	tw.tween_property(_icone, "scale", Vector2(1.1, 1.1), 0.1)
	tw.tween_property(_icone, "scale", Vector2.ONE, 0.1)


func _on_comprar_pressed() -> void:
	GameState.comprar(id)


func _on_desbloquear_pressed() -> void:
	GameState.desbloquear(id)


func _on_ciclo_completo(negocio: String, ganho: float) -> void:
	if negocio != id:
		return
	get_tree().call_group("tela_jogo", "moedas_voando", id, _icone.get_global_rect().get_center(), 2 if ganho > 0 else 0)
	_flutuar("+Cr$ %s" % GameState.formatar(ganho))


# ---------- Animações ----------
func _animar_mudancas(st: Dictionary) -> void:
	var aberto: bool = st["desbloqueado"]
	var qtd: int = st["qtd"]
	var mm := GameState.multiplicador_marcos(id) if aberto else 1.0
	if _qtd_ant < 0:  # primeira vez: só guarda
		_qtd_ant = qtd
		_mult_marcos_ant = mm
		_ger_ant = st["gerente"]
		_aberto_ant = aberto
		return
	pivot_offset = size / 2.0
	if aberto and not _aberto_ant:
		# desbloqueio: o card "vira" e solta brilhos
		scale = Vector2(0.0, 1.0)
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_brilhos(10)
	elif aberto and qtd > _qtd_ant:
		var tw2 := create_tween()
		tw2.tween_property(self, "scale", Vector2(1.035, 1.035), 0.07)
		tw2.tween_property(self, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_flutuar_em("+%d" % (qtd - _qtd_ant), Vector2(108, 210), Color.WHITE)
	if aberto and mm > _mult_marcos_ant:
		# marco atingido (25, 50, 100...): ×2 grande e brilhos
		_brilhos(12)
		_flutuar_em("Marco! ×2", Vector2(264, 150), Color("FFC93C"), 44)
		Som.tocar("melhoria")
	if st["gerente"] and not _ger_ant:
		_selo_gerente.pivot_offset = _selo_gerente.size / 2.0
		_selo_gerente.scale = Vector2(2.2, 2.2)
		create_tween().tween_property(_selo_gerente, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_brilhos(6)
	_qtd_ant = qtd
	_mult_marcos_ant = mm
	_ger_ant = st["gerente"]
	_aberto_ant = aberto


func _brilhos(n: int) -> void:
	for i in n:
		var b := E.sprite(self, "ui/efeitos/brilho.png", Vector2(randf_range(20, 480), randf_range(20, 240)), Vector2(44, 44))
		b.pivot_offset = Vector2(22, 22)
		b.z_index = 10
		b.scale = Vector2.ZERO
		var tw := b.create_tween()
		tw.tween_interval(randf() * 0.25)
		tw.tween_property(b, "scale", Vector2(1.3, 1.3), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(b, "rotation", randf_range(-2, 2), 0.5)
		tw.tween_property(b, "scale", Vector2.ZERO, 0.3)
		tw.tween_callback(b.queue_free)


func _flutuar_em(texto: String, pos: Vector2, cor: Color, tam: float = 30.0) -> void:
	var l := E.texto(self, texto, pos.x, pos.y, tam, 800, cor, "centro", 6.0, 300)
	l.z_index = 11
	l.pivot_offset = Vector2(150, tam * 0.6)
	l.scale = Vector2(0.4, 0.4)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", l.position.y - 40.0, 0.7)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.3)
	tw.tween_callback(l.queue_free)


func _flutuar(texto: String) -> void:
	var l := E.texto(self, texto, 300, 110, 28, 800, Color("5CCB4A"), "centro", 6.0, 240)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 46.0, 0.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.chain().tween_callback(l.queue_free)
