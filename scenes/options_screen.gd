@tool
extends Control
## Tela de opções: volume geral, música, efeitos e tela cheia (também com F11 / Alt+Enter).
## Usa a janela azul do pacote de assets (modais/modal_azul.png).

const E := preload("res://scripts/ui_style.gd")

const TITLE_SCENE := "res://scenes/title_screen.tscn"

var _lbl_volumes: Dictionary = {}   # chave -> Label do "80%"
var _bg_tela_cheia: NinePatchRect
var _lbl_tela_cheia: Label

## [chave, rótulo, y da linha de base do rótulo]
const LINHAS_VOLUME := [["master", "Volume geral", 200], ["musica", "Música", 290], ["efeitos", "Efeitos sonoros", 380]]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# No editor o GameState não existe, então usamos valores padrão
	var valores := {"master": 0.8, "musica": 0.7, "efeitos": 0.9}
	if not Engine.is_editor_hint():
		GameState.sincronizar_fullscreen()
		valores = {"master": GameState.volume_master, "musica": GameState.volume_musica, "efeitos": GameState.volume_efeitos}

	# Fundo escurecido + janela (9-slice para caber os três volumes)
	E.sprite(self, "cenarios/fortaleza_1951/fortaleza_1951_completo.png", Vector2.ZERO)
	var esc := ColorRect.new()
	esc.color = Color(0.07, 0.04, 0.024, 0.55)
	esc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	esc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(esc)
	E.nove(self, "ui/modais/modal_azul.png", Vector2(294, 60), Vector2(692, 600), [40, 100, 40, 40])
	E.texto(self, "Opções", 640, 124, 34, 800, Color.WHITE, "centro", 6.8, 600)

	for l in LINHAS_VOLUME:
		var chave: String = l[0]
		E.texto(self, l[1], 346, l[2], 26, 700, E.CONTORNO, "esquerda", 0.0, 300)
		_lbl_volumes[chave] = E.texto(self, "", 934, l[2], 26, 800, E.CONTORNO, "fim", 0.0, 120)
		var sl := _criar_slider(valores[chave])
		sl.position.y = l[2] + 12
		sl.value_changed.connect(_on_volume_changed.bind(chave))
		add_child(sl)
		_atualizar_volume_texto(chave, valores[chave])

	# Tela cheia
	E.texto(self, "Tela cheia", 346, 484, 26, 700, E.CONTORNO, "esquerda", 0.0, 300)
	E.texto(self, "Atalho: F11", 346, 512, 18, 600, Color("6A5440"), "esquerda", 0.0, 300)
	_bg_tela_cheia = E.nove(self, "ui/botoes/botao_cinza.png", Vector2(754, 454), Vector2(180, 68), [24, 24, 24, 24])
	_lbl_tela_cheia = E.texto(self, "", 844, 498, 24, 800, E.CONTORNO, "centro", 0.0, 170)
	var area := E.area_clique(self, Vector2(754, 454), Vector2(180, 68))
	area.pressed.connect(_on_tela_cheia_pressed)

	# Voltar
	E.nove(self, "ui/botoes/botao_creme.png", Vector2(496, 556), Vector2(288, 76), [24, 24, 24, 24])
	E.texto(self, "Voltar", 640, 606, 28, 800, E.CONTORNO, "centro", 0.0, 280)
	E.area_clique(self, Vector2(496, 556), Vector2(288, 76)).pressed.connect(_on_voltar_pressed)

	_atualizar_tela_cheia()
	if not Engine.is_editor_hint():
		GameState.fullscreen_mudou.connect(_atualizar_tela_cheia)


func _criar_slider(valor: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = valor
	s.focus_mode = Control.FOCUS_NONE
	s.position = Vector2(346, 318)
	s.size = Vector2(588, 44)

	var trilho := E.caixa(Color("3A2A20"), 10)
	trilho.content_margin_top = 10
	trilho.content_margin_bottom = 10
	var enchido := E.caixa(E.VERDE, 10)
	enchido.content_margin_top = 10
	enchido.content_margin_bottom = 10
	s.add_theme_stylebox_override("slider", trilho)
	s.add_theme_stylebox_override("grabber_area", enchido)
	s.add_theme_stylebox_override("grabber_area_highlight", enchido)

	# A moeda do HUD serve de cursor do slider
	var img := E.tex("ui/hud/moeda.png").get_image()
	img.resize(40, 40, Image.INTERPOLATE_LANCZOS)
	var cursor := ImageTexture.create_from_image(img)
	s.add_theme_icon_override("grabber", cursor)
	s.add_theme_icon_override("grabber_highlight", cursor)
	s.add_theme_icon_override("grabber_disabled", cursor)

	return s


func _atualizar_volume_texto(chave: String, v: float) -> void:
	_lbl_volumes[chave].text = "%d%%" % int(round(v * 100.0))


func _atualizar_tela_cheia() -> void:
	var ligada := false if Engine.is_editor_hint() else GameState.fullscreen
	_lbl_tela_cheia.text = "Ligada" if ligada else "Desligada"
	_bg_tela_cheia.texture = E.tex("ui/botoes/%s.png" % ("botao_verde" if ligada else "botao_cinza"))


func _on_volume_changed(value: float, chave: String) -> void:
	_atualizar_volume_texto(chave, value)
	if Engine.is_editor_hint():
		return
	match chave:
		"master":
			GameState.volume_master = value
		"musica":
			GameState.volume_musica = value
		"efeitos":
			GameState.volume_efeitos = value
			Som.tocar("moeda")
	GameState.apply_settings()


func _on_tela_cheia_pressed() -> void:
	if Engine.is_editor_hint():
		return
	GameState.set_fullscreen(not GameState.fullscreen)


func _on_voltar_pressed() -> void:
	if Engine.is_editor_hint():
		return
	GameState.save_settings()
	get_tree().change_scene_to_file(TITLE_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if not Engine.is_editor_hint() and event.is_action_pressed("ui_cancel"):
		_on_voltar_pressed()
