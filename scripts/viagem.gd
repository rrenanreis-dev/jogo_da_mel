extends CanvasLayer

var em_transicao := false
var retorno_barco := Vector2.ZERO
var vida_mel := -1
var inimigos_despertos: Dictionary = {}
var buracos_abertos: Dictionary = {}
var ossos: Dictionary = {}
var biomas_concluidos: Dictionary = {}
var conteudo_buracos: Dictionary = {}
var curas_coletadas: Dictionary = {}
var inimigos_derrotados := 0
var pontuacao := 0
var tempo_expedicao := 0.0
var contar_tempo := false
var vitoria_alcancada := false

@onready var cortina := ColorRect.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	cortina.color = Color("#101923")
	add_child(cortina)
	cortina.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cortina.modulate.a = 0.0
	cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if contar_tempo and not em_transicao and not get_tree().paused:
		tempo_expedicao += delta

func formatar_tempo() -> String:
	var total := int(tempo_expedicao)
	var minutos := total / 60
	var segundos := total % 60
	return "%02d:%02d" % [minutos, segundos]

func novo_jogo() -> void:
	if not em_transicao:
		reiniciar()
		trocar("res://cutscene.tscn" if ResourceLoader.exists("res://cutscene.tscn") else "res://ilhas.tscn")

func nova_expedicao() -> void:
	if not em_transicao:
		reiniciar()
		trocar("res://ilha_aberta.tscn")

func reiniciar() -> void:
	retorno_barco = Vector2.ZERO
	vida_mel = -1
	inimigos_despertos.clear()
	buracos_abertos.clear()
	ossos.clear()
	biomas_concluidos.clear()
	conteudo_buracos.clear()
	curas_coletadas.clear()
	inimigos_derrotados = 0
	pontuacao = 0
	tempo_expedicao = 0.0
	contar_tempo = false
	vitoria_alcancada = false

func adicionar_pontos(valor: int) -> void:
	pontuacao = maxi(0, pontuacao + valor)
	var mel := get_tree().get_first_node_in_group("player")
	if mel and mel.has_node("CanvasLayer"):
		var hud := mel.get_node("CanvasLayer")
		if hud.has_method("atualizar_pontuacao"):
			hud.atualizar_pontuacao(pontuacao)

func embarcar(ponto: Vector2) -> void:
	if em_transicao:
		return
	retorno_barco = ponto
	trocar("res://ilhas.tscn")

func trocar(destino: String) -> void:
	if em_transicao:
		return
	get_tree().paused = false
	em_transicao = true
	contar_tempo = false
	cortina.mouse_filter = Control.MOUSE_FILTER_STOP
	await escurecer(1.0, 0.25)
	for inimigo in get_tree().get_nodes_in_group("inimigos"):
		if inimigo.has_method("guardar_estado_do_buraco"):
			inimigo.guardar_estado_do_buraco()
	var erro := get_tree().change_scene_to_file(destino)
	if erro == OK:
		await get_tree().scene_changed
	else:
		push_error("Cena indisponível: " + destino)
	await escurecer(0.0, 0.35)
	cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	em_transicao = false
	contar_tempo = (destino == "res://ilha_aberta.tscn")

func escurecer(opacidade: float, duracao: float) -> Signal:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(cortina, "modulate:a", opacidade, duracao)
	return tween.finished
