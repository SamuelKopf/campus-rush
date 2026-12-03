extends Control
## Cenário vivo (1280x720), um para cada fase:
##   Fase 1 — Fortaleza, 1951: casario, igreja, mar e jangada (camadas do pacote de arte).
##   Fase 2 — Fortaleza, anos 60: prédios, lojas com toldo, rua asfaltada, postes,
##            caixa d'água, a fábrica com fumaça na chaminé e a antena da rádio.
##   Fase 3 — campus em obras: morros, gramado, cerca, guindaste e os prédios da
##            universidade surgindo conforme os requisitos do campus são cumpridos.
## Na troca de fase o cenário novo aparece por cima do antigo (fade).
## Usado na tela de título, na tela do jogo e nas cenas animadas.

const E := preload("res://scripts/ui_style.gd")
const F1 := "cenarios/fortaleza_1951/camadas/"
const F2 := "cenarios/fortaleza_anos60/"
const F3 := "cenarios/campus_obras/"
const CUT := "cenas/cutscenes/"

## Luz do céu por fase (índice = fase): dia claro, fim de tarde suave, dourado.
const LUZ_CEU := [Color.WHITE, Color.WHITE, Color(1.0, 0.99, 0.97), Color(1.0, 0.97, 0.93)]

## Prédios do campus: requisito -> [arquivo, posição]
const PREDIOS := {
	"sala": ["salas.png", Vector2(196, 300)],
	"lab": ["laboratorio.png", Vector2(-10, 330)],
	"bib": ["biblioteca.png", Vector2(852, 318)],
	"adm": ["administrativo.png", Vector2(1112, 236)],
}

## Se > 0, ignora o GameState e usa esta fase (cenas animadas e editor).
var fase_fixa: int = 0
## Requisitos do campus a mostrar (null = os do GameState). Ex.: {"inau": true, ...}
var campus_fixo = null
var com_veiculos := true

var _fase_atual := 0
var _conjunto: Control
var _t := 0.0
# referências do conjunto atual (as que animam)
var _r: Dictionary = {}
var _prox_veiculo := 4.0
var _prox_fumaca := 0.0


func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	if not Engine.is_editor_hint() and fase_fixa == 0:
		GameState.fase_mudou.connect(func(_f: int) -> void: atualizar())
		GameState.campus_mudou.connect(atualizar)
	atualizar(true)


func _fase() -> int:
	if fase_fixa > 0 or Engine.is_editor_hint():
		return maxi(fase_fixa, 1)
	return GameState.fase


func _campus() -> Dictionary:
	if campus_fixo != null:
		return campus_fixo
	if Engine.is_editor_hint():
		return {}
	return GameState.campus


## Monta o cenário da fase (ou só atualiza o campus, se a fase não mudou).
func atualizar(imediato: bool = false) -> void:
	var f := _fase()
	if f != _fase_atual:
		var antigo := _conjunto
		_fase_atual = f
		_r = {}
		_conjunto = Control.new()
		_conjunto.size = size
		_conjunto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_conjunto)
		match f:
			1: _montar_fase1()
			2: _montar_fase2()
			_: _montar_fase3()
		if antigo:
			if imediato:
				antigo.queue_free()
			else:
				_conjunto.modulate.a = 0.0
				var tw := create_tween()
				tw.tween_property(_conjunto, "modulate:a", 1.0, 1.2)
				tw.tween_callback(antigo.queue_free)
	if f == 3:
		_atualizar_campus(imediato)


func _ceu(p: Control) -> void:
	var c := E.sprite(p, F1 + "01_ceu.png", Vector2.ZERO)
	c.modulate = LUZ_CEU[_fase_atual]


func _coqueiros(p: Control) -> void:
	_r["coq_e"] = E.sprite(p, F1 + "07_coqueiro_esquerdo.png", Vector2.ZERO)
	_r["coq_e"].pivot_offset = Vector2(60, 600)
	_r["coq_d"] = E.sprite(p, F1 + "08_coqueiro_direito.png", Vector2.ZERO)
	_r["coq_d"].pivot_offset = Vector2(1220, 600)


# ---------- Fase 1 ----------
func _montar_fase1() -> void:
	var p := _conjunto
	_ceu(p)
	E.sprite(p, F1 + "02_mar.png", Vector2.ZERO)
	_r["jangada"] = E.sprite(p, F1 + "03_jangada.png", Vector2.ZERO)
	_r["jangada"].pivot_offset = Vector2(1000, 440)
	E.sprite(p, F1 + "04_igreja.png", Vector2.ZERO)
	E.sprite(p, F1 + "05_casario.png", Vector2.ZERO)
	E.sprite(p, F1 + "06_rua.png", Vector2.ZERO)
	_r["veiculos"] = _camada(p)
	_coqueiros(p)
	_r["rua_y"] = 604.0


# ---------- Fase 2 ----------
func _montar_fase2() -> void:
	var p := _conjunto
	_ceu(p)
	E.sprite(p, F1 + "02_mar.png", Vector2.ZERO)
	E.sprite(p, F2 + "01_fundo.png", Vector2.ZERO)
	# antena da rádio, com a luz piscando no topo
	var ant := Control.new()
	ant.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ant.position = Vector2(700, 90)
	p.add_child(ant)
	E.sprite(ant, CUT + "antena.png", Vector2.ZERO, Vector2(120, 300))
	_r["luz_antena"] = E.sprite(ant, "ui/efeitos/brilho.png", Vector2(42, -10), Vector2(36, 36))
	E.sprite(p, F2 + "02_fabrica.png", Vector2.ZERO)
	_r["fumaca"] = _camada(p)
	E.sprite(p, F2 + "03_predios.png", Vector2.ZERO)
	E.sprite(p, F2 + "04_rua.png", Vector2.ZERO)
	_r["veiculos"] = _camada(p)
	_coqueiros(p)
	_r["rua_y"] = 606.0


# ---------- Fase 3 ----------
func _montar_fase3() -> void:
	var p := _conjunto
	_ceu(p)
	E.sprite(p, F3 + "01_morros.png", Vector2.ZERO)
	E.sprite(p, F3 + "02_campo.png", Vector2.ZERO)
	# universidade (prédio principal): só na inauguração
	var uni := E.sprite(p, "ui/icones_negocios/universidade.png", Vector2(530, 176), Vector2(310, 310))
	uni.pivot_offset = Vector2(155, 310)
	uni.visible = false
	_r["uni"] = uni
	for id in PREDIOS:
		var d: Array = PREDIOS[id]
		var pr := E.sprite(p, F3 + d[0], d[1])
		pr.pivot_offset = Vector2(pr.size.x / 2.0, pr.size.y)
		pr.visible = false
		_r["predio_" + id] = pr
	_r["andaime"] = E.sprite(p, F3 + "andaime.png", Vector2.ZERO)
	_r["andaime"].visible = false
	# guindaste: a torre fica parada; o braço "gira" (encurta e estica, como em perspectiva)
	var g := Control.new()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.position = Vector2(560, 40)
	p.add_child(g)
	E.sprite(g, F3 + "guindaste_torre.png", Vector2.ZERO)
	var braco := E.sprite(g, F3 + "guindaste_braco.png", Vector2(38, -16))
	braco.pivot_offset = Vector2(22, 36)
	_r["guindaste"] = g
	_r["braco"] = braco
	_r["cerca"] = E.sprite(p, F3 + "03_cerca.png", Vector2.ZERO)
	_r["placa"] = E.sprite(p, F3 + "placa.png", Vector2(700, 420))
	_r["festa"] = _camada(p)
	_r["veiculos"] = _camada(p)
	_coqueiros(p)
	_r["rua_y"] = 0.0  # sem rua: não passam veículos


func _atualizar_campus(imediato: bool) -> void:
	var c := _campus()
	var tem_terreno: bool = c.get("terr", false)
	var inaugurado: bool = c.get("inau", false)
	# prédios: aparecem crescendo do chão
	var proximo := ""
	for id in PREDIOS:
		var pr: TextureRect = _r["predio_" + id]
		var feito: bool = c.get(id, false)
		if feito and not pr.visible:
			pr.visible = true
			if not imediato:
				pr.scale = Vector2(1, 0)
				create_tween().tween_property(pr, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if not feito and proximo == "" and tem_terreno:
			proximo = id
	# andaime em cima do próximo prédio a construir
	var a: TextureRect = _r["andaime"]
	a.visible = proximo != ""
	if proximo != "":
		var d: Array = PREDIOS[proximo]
		var tam := E.tex(F3 + d[0]).get_size()
		a.position = d[1] + Vector2(0, tam.y - 240)
		a.size = Vector2(tam.x, 240)
	_r["guindaste"].visible = tem_terreno and not inaugurado
	_r["cerca"].visible = tem_terreno and not inaugurado
	_r["placa"].visible = not inaugurado
	var uni: TextureRect = _r["uni"]
	if inaugurado and not uni.visible:
		uni.visible = true
		if not imediato:
			uni.scale = Vector2(1, 0)
			create_tween().tween_property(uni, "scale", Vector2.ONE, 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_bandeirolas(_r["festa"])


func _bandeirolas(p: Control) -> void:
	var cores := [Color("E74C3C"), Color("FFC93C"), Color("2E86DE"), Color("26A65B")]
	for fio in [[Vector2(0, 230), Vector2(640, 300), Vector2(1280, 230)]]:
		var l := Line2D.new()
		l.width = 3.0
		l.default_color = E.CONTORNO
		l.points = PackedVector2Array(fio)
		p.add_child(l)
		for i in 24:
			var t := float(i) / 23.0
			var pos: Vector2 = (fio[0] as Vector2).lerp(fio[1], t * 2.0) if t < 0.5 else (fio[1] as Vector2).lerp(fio[2], (t - 0.5) * 2.0)
			var b := Polygon2D.new()
			b.polygon = PackedVector2Array([Vector2(-12, 0), Vector2(12, 0), Vector2(0, 24)])
			b.color = cores[i % cores.size()]
			b.position = pos
			p.add_child(b)


func _camada(p: Control) -> Control:
	var c := Control.new()
	c.size = size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(c)
	return c


# ---------- Animações ----------
func _process(delta: float) -> void:
	_t += delta
	if _r.has("jangada"):
		_r["jangada"].position = Vector2(sin(_t * 0.12) * 60.0, sin(_t * 1.6) * 3.0)
		_r["jangada"].rotation = sin(_t * 1.6) * 0.03
	if _r.has("coq_e"):
		_r["coq_e"].rotation = sin(_t * 0.9) * 0.012
		_r["coq_d"].rotation = sin(_t * 0.8 + 1.0) * 0.012
	if _r.has("luz_antena"):
		_r["luz_antena"].modulate.a = 0.35 + 0.65 * absf(sin(_t * 2.5))
	if _r.has("braco"):
		_r["braco"].scale.x = 0.72 + 0.28 * cos(_t * 0.35)
	if _r.has("fumaca"):
		_prox_fumaca -= delta
		if _prox_fumaca <= 0.0:
			_prox_fumaca = 0.7
			_soltar_fumaca()
	if com_veiculos and not Engine.is_editor_hint() and _r.get("rua_y", 0.0) > 0.0:
		_prox_veiculo -= delta
		if _prox_veiculo <= 0.0:
			_prox_veiculo = randf_range(12.0, 22.0)
			_passar_veiculo()


func _soltar_fumaca() -> void:
	var f := E.sprite(_r["fumaca"], F2 + "fumaca.png", Vector2(1120, 160), Vector2(80, 72))
	f.pivot_offset = Vector2(40, 36)
	f.scale = Vector2(0.5, 0.5)
	var tw := f.create_tween().set_parallel(true)
	tw.tween_property(f, "position", Vector2(1120 - randf_range(40, 120), -60), 6.0)
	tw.tween_property(f, "scale", Vector2(1.8, 1.8), 6.0)
	tw.tween_property(f, "modulate:a", 0.0, 6.0).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(f.queue_free)


## Na Fase 1 passa o caminhão de gás; na Fase 2, caminhão ou fusca (no sentido contrário).
func _passar_veiculo() -> void:
	var y: float = _r["rua_y"]
	var carro := _fase_atual == 2 and randf() < 0.5
	var v: TextureRect
	if carro:
		v = E.sprite(_r["veiculos"], F2 + "carro.png", Vector2(1300, y + 6), Vector2(186, 88))
		v.flip_h = true
	else:
		v = E.sprite(_r["veiculos"], CUT + "caminhao.png", Vector2(-240, y), Vector2(206, 108))
	var destino := -260.0 if carro else 1320.0
	var base_y := v.position.y
	var tw := v.create_tween()
	tw.tween_property(v, "position:x", destino, 8.0 if carro else 9.0)
	tw.parallel().tween_method(func(k: float) -> void:
		if is_instance_valid(v):
			v.position.y = base_y - absf(sin(k * 18.0)) * 3.0, 0.0, 1.0, 9.0)
	tw.tween_callback(v.queue_free)
