extends Node

const QUANTIDADE_CANAIS := 8

var mudo := false
var _canais: Array[AudioStreamPlayer] = []
var _indice := 0
var _cache: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(QUANTIDADE_CANAIS):
		var player := AudioStreamPlayer.new()
		add_child(player)
		_canais.append(player)

func alternar_mudo() -> bool:
	mudo = not mudo
	if mudo:
		for canal in _canais:
			canal.stop()
	return mudo

func tocar(nome: String, volume_db: float = -4.0, variacao_pitch: float = 0.06) -> void:
	if mudo or _canais.is_empty():
		return
	var stream := _obter_stream(nome)
	if stream == null:
		return
	var canal := _canais[_indice]
	_indice = (_indice + 1) % _canais.size()
	canal.stream = stream
	canal.volume_db = volume_db
	canal.pitch_scale = randf_range(1.0 - variacao_pitch, 1.0 + variacao_pitch) if variacao_pitch > 0.0 else 1.0
	canal.play()

func _obter_stream(nome: String) -> AudioStream:
	if _cache.has(nome):
		return _cache[nome]
	var caminho := "res://sons/%s.wav" % nome
	if not ResourceLoader.exists(caminho):
		return null
	var recurso := load(caminho) as AudioStream
	if recurso:
		_cache[nome] = recurso
	return recurso
