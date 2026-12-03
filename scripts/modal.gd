extends Control
## Janela modal (azul ou vermelha) com título, linhas de texto e botões.
## Posições do layout.json › modais. Emite `escolhido(indice)` e se destrói.
##
## botoes: Array de Dictionary { "texto": String, "img": "botao_verde" }.
## opts:   "dim" (opacidade do escurecimento), "valor" (texto com moeda, ex.: "Cr$ 1.840"),
##         "coluna" (true = botões empilhados, para menus).

signal escolhido(indice: int)

const E := preload("res://scripts/ui_style.gd")


func montar(cor: String, titulo: String, linhas: Array, botoes: Array, opts: Dictionary = {}) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var esc := ColorRect.new()
	esc.color = Color(0.07, 0.04, 0.024, opts.get("dim", 0.55 if cor == "azul" else 0.6))
	esc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	esc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(esc)

	E.sprite(self, "ui/modais/modal_%s.png" % ("azul" if cor == "azul" else "vermelho"), Vector2(294, 166))
	E.texto(self, titulo, 640, 230, 34, 800, Color.WHITE, "centro", 6.8, 640)
	for i in linhas.size():
		E.texto(self, linhas[i], 640, 316 + 40 * i, 26, 600, E.CONTORNO, "centro", 0.0, 660)

	if opts.has("valor"):
		E.sprite(self, "ui/hud/moeda.png", Vector2(468, 364), Vector2(55, 55))
		E.texto(self, opts["valor"], 540, 410, 40, 800, Color("FFC93C"), "esquerda", 8.0, 320)

	# Posição dos botões
	var rects: Array = []
	var n := botoes.size()
	if opts.get("coluna", false):
		for i in n:
			rects.append(Rect2(432, 276 + 76 * i, 416, 64))
	elif n == 1:
		rects.append(Rect2(496, 440, 288, 88))
	else:
		rects.append(Rect2(348, 440, 280, 88))
		rects.append(Rect2(652, 440, 280, 88))

	for i in n:
		var r: Rect2 = rects[i]
		var b: Dictionary = botoes[i]
		var tam := 30.0 if n == 1 else (26.0 if not opts.get("coluna", false) else 28.0)
		E.nove(self, "ui/botoes/%s.png" % b.get("img", "botao_creme"), r.position, r.size, [24, 24, 24, 24])
		E.texto(self, b["texto"], r.position.x + r.size.x / 2.0, r.position.y + r.size.y / 2.0 + tam * 0.36,
			tam, 800, E.CONTORNO, "centro", 0.0, r.size.x)
		var area := E.area_clique(self, r.position, r.size)
		area.pressed.connect(_on_botao.bind(i))


func _on_botao(i: int) -> void:
	escolhido.emit(i)
	queue_free()
