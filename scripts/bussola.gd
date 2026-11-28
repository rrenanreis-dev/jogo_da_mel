extends Control

const BIOMAS: Array[String] = ["Praia", "Floresta", "Neve"]

var mel: Node2D
var destinos: Array[Node2D] = []
var escolha := 0
var angulo := 0.0
var posicao_alvo := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ilha := mel.get_parent()
	for marcador in BIOMAS:
		var destino := ilha.get_node_or_null("Destinos/" + marcador) as Node2D
		if destino:
			destinos.append(destino)
	if destinos.size() != BIOMAS.size():
		hide()
		set_process(false)
		set_process_unhandled_input(false)

func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("trocar_bioma") and not evento.is_echo():
		escolha = (escolha + 1) % destinos.size()
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	posicao_alvo = destinos[escolha].global_position
	var direcao := mel.global_position.direction_to(posicao_alvo)
	if not direcao.is_zero_approx():
		angulo = lerp_angle(angulo, direcao.angle(), 1.0 - exp(-12.0 * delta))
	queue_redraw()

func _draw() -> void:
	if destinos.size() != BIOMAS.size():
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("#172a2aee"))
	draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), Color("#c89854"), false, 2.0)
	var centro := Vector2(size.x * 0.5, 50.0)
	var dourado := Color("#ebbd73")
	draw_circle(centro, 32.0, Color("#304543"), true, -1, true)
	draw_arc(centro, 32.0, 0, TAU, 40, dourado, 2.0, true)
	for indice in range(8):
		var eixo := Vector2.from_angle(indice * TAU / 8.0)
		draw_line(centro + eixo * 26.0, centro + eixo * 31.0, dourado, 1.4, true)
	var ponta := Vector2.from_angle(angulo)
	var lado := ponta.orthogonal()
	if mel.global_position.distance_to(posicao_alvo) > 48.0:
		draw_colored_polygon(PackedVector2Array([centro + ponta * 25.0, centro + lado * 7.0, centro, centro - lado * 7.0]), Color("#fcd17e"))
		draw_colored_polygon(PackedVector2Array([centro - ponta * 20.0, centro + lado * 7.0, centro, centro - lado * 7.0]), Color("#ad6155"))
	draw_circle(centro, 3.4, Color("#f7e9bd"), true, -1, true)
	draw_string(ThemeDB.fallback_font, Vector2(0, 101), BIOMAS[escolha] + " · Q", HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Color("#fae9c1"))
