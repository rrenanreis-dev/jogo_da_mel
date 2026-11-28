extends CanvasLayer

var em_transicao := false
var retorno_barco := Vector2.ZERO
var vida_mel := -1
var inimigos_despertos: Dictionary = {}
var buracos_abertos: Dictionary = {}
var ossos: Dictionary = {}
var conteudo_buracos: Dictionary = {}
var curas_coletadas: Dictionary = {}

@onready var cortina := ColorRect.new()

func _ready() -> void:
	layer = 100
	cortina.color = Color("#101923")
	add_child(cortina)
	cortina.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cortina.modulate.a = 0.0
	cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE

func novo_jogo() -> void:
	if not em_transicao:
		reiniciar()
		trocar("res://ilhas.tscn")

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
	conteudo_buracos.clear()
	curas_coletadas.clear()

func embarcar(ponto: Vector2) -> void:
	if em_transicao:
		return
	retorno_barco = ponto
	trocar("res://ilhas.tscn")

func trocar(destino: String) -> void:
	if em_transicao:
		return
	em_transicao = true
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

func escurecer(opacidade: float, duracao: float) -> Signal:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(cortina, "modulate:a", opacidade, duracao)
	return tween.finished
