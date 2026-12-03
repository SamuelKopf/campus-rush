extends RefCounted
## Aviso de conquista (layout.json › aviso_conquista): faixa com estrela e texto,
## centralizada em x=640. Desce do topo, fica um tempo e some.

const E := preload("res://scripts/ui_style.gd")


static func mostrar(pai: Node, texto: String, y: float = 316.0, duracao: float = 2.5) -> Control:
	var largura := 64.0 + 12.8 * texto.length()
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.position = Vector2(640.0 - largura / 2.0, y)
	c.size = Vector2(largura, 64)
	pai.add_child(c)
	E.nove(c, "ui/avisos/toast_fundo.png", Vector2.ZERO, Vector2(largura, 64), [32, 32, 32, 32])
	E.sprite(c, "ui/glifos/glifo_estrela_dourada.png", Vector2(36 - 24, 32 - 24), Vector2(48, 48))
	E.texto(c, texto, 68, 42, 23, 700, Color.WHITE, "esquerda", 0.0, largura)

	c.modulate.a = 0.0
	c.position.y = y - 60.0
	var tw := c.create_tween()
	tw.set_parallel(true)
	tw.tween_property(c, "modulate:a", 1.0, 0.25)
	tw.tween_property(c, "position:y", y, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(duracao)
	tw.chain().tween_property(c, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(c.queue_free)
	return c
