@tool
extends Control
## Tela de título (Quadro 01). Posições do layout.json › tela_titulo.

const E := preload("res://scripts/ui_style.gd")

const GAME_SCENE := "res://scenes/game_screen.tscn"
const OPTIONS_SCENE := "res://scenes/options_screen.tscn"

var _bg_continuar: NinePatchRect
var _btn_continuar: Button
var _lbl_continuar: Label
var _confirm: Control
var _edson: TextureRect


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh_buttons()


func _build_ui() -> void:
	# Fundo + escurecimento leve
	if Engine.is_editor_hint():
		E.sprite(self, "cenarios/fortaleza_1951/fortaleza_1951_completo.png", Vector2.ZERO)
	else:
		add_child(preload("res://scripts/cenario.gd").new())  # cenário vivo
	var esc := ColorRect.new()
	esc.color = Color(0.07, 0.04, 0.024, 0.25)
	esc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	esc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(esc)

	# Edson acenando (pés em 240,660; escala 0,95; pivô dos pés em 176,444 no PNG)
	var escala := 0.95
	var pes := Vector2(240, 660)
	var sombra := E.sprite(self, "personagens/edson/sombra_personagem.png", pes - Vector2(96, 20) * escala, Vector2(192, 40) * escala)
	sombra.name = "Sombra"
	_edson = E.sprite(self, "personagens/edson/edson_corpo_acena.png", pes - Vector2(176, 444) * escala, Vector2(352, 460) * escala)
	if not Engine.is_editor_hint():
		var tw := create_tween().set_loops()
		tw.tween_property(_edson, "position:y", _edson.position.y - 5.0, 0.8).set_trans(Tween.TRANS_SINE)
		tw.tween_property(_edson, "position:y", _edson.position.y, 0.8).set_trans(Tween.TRANS_SINE)

	# Faixa do título, girada -3° em torno de (640,184)
	var faixa := Control.new()
	faixa.position = Vector2(294, 82)
	faixa.size = Vector2(692, 204)
	faixa.pivot_offset = Vector2(640, 184) - faixa.position
	faixa.rotation_degrees = -3.0
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(faixa)
	E.sprite(faixa, "cenas/abertura/faixa_titulo.png", Vector2.ZERO)
	E.texto(faixa, "Campus Rush", 346, 102, 60, 800, Color("FFC93C"), "centro", 12.0, 680)
	E.texto(faixa, "Fortaleza · 1951–1973", 346, 162, 30, 800, Color.WHITE, "centro", 6.0, 680)

	# Botões
	_botao("botao_verde", Vector2(496, 340), Vector2(288, 88), "Novo jogo", 394.8, 30, _on_novo_jogo_pressed)
	var c := _botao("botao_cinza", Vector2(496, 436), Vector2(288, 80), "Continuar", 485.4, 26, _on_continuar_pressed)
	_bg_continuar = c[0]
	_btn_continuar = c[1]
	_lbl_continuar = c[2]
	_botao("botao_creme", Vector2(496, 524), Vector2(288, 80), "Opções", 573.4, 26, _on_opcoes_pressed)

	if not Engine.is_editor_hint():
		_build_confirmacao()


## Cria botão 9-slice + texto + área de clique. Devolve [fundo, botão, rótulo].
func _botao(img: String, pos: Vector2, tam: Vector2, texto: String, linha_base: float, tamanho: float, acao: Callable) -> Array:
	var bg := E.nove(self, "ui/botoes/%s.png" % img, pos, tam, [24, 24, 24, 24])
	var lbl := E.texto(self, texto, pos.x + tam.x / 2.0, linha_base, tamanho, 800, E.CONTORNO, "centro", 0.0, tam.x)
	var b := E.area_clique(self, pos, tam)
	b.pressed.connect(acao)
	return [bg, b, lbl]


# ---------- Confirmação "Novo jogo" (usa a janela vermelha do pacote) ----------
func _build_confirmacao() -> void:
	_confirm = Control.new()
	_confirm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm.visible = false
	add_child(_confirm)

	var esc := ColorRect.new()
	esc.color = Color(0.07, 0.04, 0.024, 0.60)
	esc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	esc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confirm.add_child(esc)

	E.sprite(_confirm, "ui/modais/modal_vermelho.png", Vector2(294, 166))
	E.texto(_confirm, "Novo jogo?", 640, 230, 34, 800, Color.WHITE, "centro", 6.8, 600)
	E.texto(_confirm, "Já existe um jogo salvo.", 640, 316, 26, 600, E.CONTORNO, "centro", 0.0, 600)
	E.texto(_confirm, "Começar um novo apaga o progresso atual.", 640, 356, 26, 600, E.CONTORNO, "centro", 0.0, 640)

	E.nove(_confirm, "ui/botoes/botao_creme.png", Vector2(348, 440), Vector2(280, 88), [24, 24, 24, 24])
	E.texto(_confirm, "Cancelar", 488, 492, 28, 800, E.CONTORNO, "centro", 0.0, 270)
	E.area_clique(_confirm, Vector2(348, 440), Vector2(280, 88)).pressed.connect(func() -> void: _confirm.visible = false)

	E.nove(_confirm, "ui/botoes/botao_laranja.png", Vector2(652, 440), Vector2(280, 88), [24, 24, 24, 24])
	E.texto(_confirm, "Começar novo", 792, 494, 26, 800, E.CONTORNO, "centro", 0.0, 270)
	E.area_clique(_confirm, Vector2(652, 440), Vector2(280, 88)).pressed.connect(_start_new_game)


func _refresh_buttons() -> void:
	if Engine.is_editor_hint():
		return
	var tem_save: bool = GameState.has_save()
	_btn_continuar.disabled = not tem_save
	_btn_continuar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if tem_save else Control.CURSOR_ARROW
	_bg_continuar.texture = E.tex("ui/botoes/%s.png" % ("botao_azul" if tem_save else "botao_cinza"))
	_lbl_continuar.label_settings.font_color = Color.WHITE if tem_save else E.CONTORNO
	_btn_continuar.tooltip_text = "" if tem_save else "Crie um novo jogo primeiro."


# ---------- Ações dos botões ----------
func _go_to(path: String) -> void:
	var err := get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("Falha ao abrir %s (código de erro %d)" % [path, err])


func _on_novo_jogo_pressed() -> void:
	if Engine.is_editor_hint():
		return
	if GameState.has_save():
		_confirm.visible = true
	else:
		_start_new_game()


func _start_new_game() -> void:
	GameState.new_game()
	_go_to(GAME_SCENE)


func _on_continuar_pressed() -> void:
	if Engine.is_editor_hint():
		return
	if GameState.load_game():
		_go_to(GAME_SCENE)
	else:
		_refresh_buttons()


func _on_opcoes_pressed() -> void:
	if Engine.is_editor_hint():
		return
	_go_to(OPTIONS_SCENE)
