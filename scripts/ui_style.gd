extends RefCounted
## Paleta do GDD + helpers para montar a UI com os assets de produção.
## Todas as posições vêm do layout.json do pacote de assets (tela 1280x720,
## canto superior esquerdo do PNG). Textos são desenhados aqui com a Baloo 2.

const AZUL := Color("2E86DE")
const AMARELO := Color("F7B731")
const LARANJA := Color("F5792A")
const VERDE := Color("26A65B")
const VERMELHO := Color("E74C3C")
const MARROM := Color("8B5E3C")
const CREME := Color("FFF3D6")
const CONTORNO := Color("2A1A12")

const ASSETS := "res://assets/"
const FONTE := "res://assets/fontes/Baloo2-Variavel.ttf"

static var _cache_fontes: Dictionary = {}
static var _cache_tex: Dictionary = {}


## Baloo 2 no peso pedido (600, 700 ou 800).
static func fonte(peso: int) -> Font:
	if _cache_fontes.has(peso):
		return _cache_fontes[peso]
	var fv := FontVariation.new()
	fv.base_font = load(FONTE)
	var tag := TextServerManager.get_primary_interface().name_to_tag("weight")
	fv.variation_opentype = {tag: peso}
	_cache_fontes[peso] = fv
	return fv


## Carrega um PNG de assets/ (caminho relativo, ex.: "ui/hud/moeda.png").
static func tex(rel: String) -> Texture2D:
	if _cache_tex.has(rel):
		return _cache_tex[rel]
	var t := load(ASSETS + rel) as Texture2D
	if t == null:
		push_warning("Asset não encontrado: " + rel)
	_cache_tex[rel] = t
	return t


## Imagem em posição fixa. Sem `tamanho`, usa o tamanho original do PNG.
static func sprite(pai: Node, rel: String, pos: Vector2, tamanho: Vector2 = Vector2.ZERO) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex(rel)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = pos
	r.size = tamanho if tamanho != Vector2.ZERO else r.texture.get_size()
	pai.add_child(r)
	return r


## Imagem 9-slice (margens: esquerda, cima, direita, baixo).
static func nove(pai: Node, rel: String, pos: Vector2, tamanho: Vector2, m: Array) -> NinePatchRect:
	var n := NinePatchRect.new()
	n.texture = tex(rel)
	n.patch_margin_left = m[0]
	n.patch_margin_top = m[1]
	n.patch_margin_right = m[2]
	n.patch_margin_bottom = m[3]
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.position = pos
	n.size = tamanho
	pai.add_child(n)
	return n


## Texto posicionado pela linha de base, como no layout.json.
## alinh: "esquerda", "centro" ou "fim". contorno = espessura do layout.
static func texto(pai: Node, conteudo: String, x: float, linha_base: float, tamanho: float,
		peso: int, cor: Color, alinh: String = "centro", contorno: float = 0.0, largura: float = 520.0) -> Label:
	var l := Label.new()
	var f := fonte(peso)
	var ls := LabelSettings.new()
	ls.font = f
	ls.font_size = int(round(tamanho))
	ls.font_color = cor
	if contorno > 0.0:
		ls.outline_size = int(round(contorno * 0.6))
		ls.outline_color = CONTORNO
	l.label_settings = ls
	l.text = conteudo
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size = Vector2(largura, tamanho * 1.6)
	match alinh:
		"esquerda":
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			l.position.x = x
		"fim":
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			l.position.x = x - largura
		_:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.position.x = x - largura / 2.0
	l.position.y = linha_base - f.get_ascent(ls.font_size)
	pai.add_child(l)
	return l


## Área clicável invisível por cima de uma imagem.
static func area_clique(pai: Node, pos: Vector2, tamanho: Vector2) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.position = pos
	b.size = tamanho
	for estado in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pai.add_child(b)
	return b


## Caixa lisa arredondada (usada em trilhos de slider etc.).
static func caixa(cor: Color, raio: int = 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(raio)
	s.border_width_left = 3
	s.border_width_right = 3
	s.border_width_top = 3
	s.border_width_bottom = 3
	s.border_color = CONTORNO
	return s
