extends Node
## Música e efeitos sonoros (autoload "Som").
## A trilha é um baião em três camadas tocando juntas e sincronizadas; cada fase
## do jogo liga mais uma camada (GDD: "a música ganha instrumentos conforme o
## jogador avança"). Os efeitos tocam com Som.tocar("nome").
## Buses: Master > Musica e Efeitos, com volumes separados nas Opções.

const PASTA := "res://assets/audio/"
const EFEITOS := ["clique", "botao", "moeda", "compra", "desbloqueio", "gerente",
	"melhoria", "conquista", "construcao", "fase", "erro"]
## Volume (dB) de cada efeito, para equilibrar os mais frequentes.
const AJUSTE_DB := {"moeda": -10.0, "clique": -4.0, "botao": -6.0}
const VOZES := 8
const MOEDA_INTERVALO_MS := 140

var _camadas: Array[AudioStreamPlayer] = []
var _vozes: Array[AudioStreamPlayer] = []
var _proxima_voz := 0
var _streams: Dictionary = {}
var _ultima_moeda := 0
var _camadas_ligadas := 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_criar_bus("Musica")
	_criar_bus("Efeitos")
	for nome in EFEITOS:
		var s = load(PASTA + nome + ".wav")
		if s:
			_streams[nome] = s
	for i in 3:
		var p := AudioStreamPlayer.new()
		p.bus = "Musica"
		var st = load(PASTA + "musica_camada%d.ogg" % (i + 1))
		if st is AudioStreamOggVorbis:
			st.loop = true
		p.stream = st
		p.volume_db = 0.0 if i == 0 else -80.0
		add_child(p)
		_camadas.append(p)
	for i in VOZES:
		var v := AudioStreamPlayer.new()
		v.bus = "Efeitos"
		add_child(v)
		_vozes.append(v)
	_ligar_sinais()
	aplicar_volumes()
	# Todas as camadas começam juntas para ficarem no mesmo compasso.
	for p in _camadas:
		if p.stream:
			p.play()
	definir_camadas(1)


func _criar_bus(nome: String) -> void:
	if AudioServer.get_bus_index(nome) != -1:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, nome)
	AudioServer.set_bus_send(i, "Master")


func aplicar_volumes() -> void:
	_volume_bus("Musica", GameState.volume_musica)
	_volume_bus("Efeitos", GameState.volume_efeitos)


func _volume_bus(nome: String, v: float) -> void:
	var i := AudioServer.get_bus_index(nome)
	if i != -1:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))


## Quantas camadas da trilha tocam (1 a 3). Entra/sai com fade de 1,5 s.
func definir_camadas(n: int) -> void:
	_camadas_ligadas = clampi(n, 1, 3)
	for i in _camadas.size():
		var alvo := 0.0 if i < _camadas_ligadas else -80.0
		var p := _camadas[i]
		var tw := create_tween()
		tw.tween_property(p, "volume_db", alvo if alvo > -80.0 else -60.0, 1.5)
		if alvo <= -80.0:
			tw.tween_property(p, "volume_db", -80.0, 0.0)


func tocar(nome: String, variar_tom: bool = false) -> void:
	if not _streams.has(nome):
		return
	if nome == "moeda":
		var agora := Time.get_ticks_msec()
		if agora - _ultima_moeda < MOEDA_INTERVALO_MS:
			return
		_ultima_moeda = agora
	var v := _vozes[_proxima_voz]
	_proxima_voz = (_proxima_voz + 1) % _vozes.size()
	v.stream = _streams[nome]
	v.volume_db = AJUSTE_DB.get(nome, 0.0)
	v.pitch_scale = randf_range(0.94, 1.06) if variar_tom else 1.0
	v.play()


# ---------- Ligação com o jogo ----------
func _ligar_sinais() -> void:
	GameState.acao.connect(_on_acao)
	GameState.ciclo_iniciado.connect(func(_id: String) -> void: tocar("clique", true))
	GameState.ciclo_completo.connect(func(_id: String, _g: float) -> void: tocar("moeda", true))
	GameState.conquista_obtida.connect(func(_id: String, _n: String) -> void: tocar("conquista"))
	GameState.fase_mudou.connect(func(f: int) -> void:
		tocar("fase")
		definir_camadas(f))
	GameState.aba_aberta.connect(func(_c: String) -> void: tocar("botao"))
	GameState.multiplicador_mudou.connect(func() -> void: tocar("botao"))


func _on_acao(tipo: String) -> void:
	tocar(tipo)
