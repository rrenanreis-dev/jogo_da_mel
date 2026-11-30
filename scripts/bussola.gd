extends Control

const BIOMAS: Array[String] = ["Praia", "Floresta", "Neve"]
const DIRECOES_ROSA: Array[String] = [
	"Leste", "Sudeste", "Sul", "Sudoeste", "Oeste", "Noroeste", "Norte", "Nordeste"
]

var mel: Node2D
var destinos: Array[Node2D] = []
var escolha := 0
var angulo := 0.0
var posicao_alvo := Vector2.ZERO
var direcao_texto := "Norte"
var tempo_pulso := 0.0
var perto_de_osso := false

static func nome_direcao(vetor: Vector2) -> String:
	if vetor.is_zero_approx():
		return "Aqui"
	var ang := fposmod(vetor.angle() + PI / 8.0, TAU)
	var idx := int(floor(ang / (PI / 4.0))) % 8
	return DIRECOES_ROSA[idx]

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
		return
	_avancar_para_pendente()

func _avancar_para_pendente() -> void:
	if not Viagem.biomas_concluidos.has(escolha):
		return
	for i in range(destinos.size()):
		if not Viagem.biomas_concluidos.has(i):
			escolha = i
			return

func _unhandled_input(evento: InputEvent) -> void:
	if get_tree().paused:
		return
	if evento.is_action_pressed("trocar_bioma") and not evento.is_echo():
		escolha = (escolha + 1) % destinos.size()
		Som.tocar("botao", -8.0, 0.04)
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	tempo_pulso += delta
	_avancar_para_pendente()
	posicao_alvo = destinos[escolha].global_position
	var direcao := mel.global_position.direction_to(posicao_alvo)
	if not direcao.is_zero_approx():
		angulo = lerp_angle(angulo, direcao.angle(), 1.0 - exp(-12.0 * delta))
		direcao_texto = nome_direcao(direcao)
	perto_de_osso = _tem_osso_proximo()
	queue_redraw()

func _tem_osso_proximo() -> bool:
	var ilha := mel.get_parent()
	if not ilha or not ilha.has_node("Buracos"):
		return false
	for grupo in ilha.get_node("Buracos").get_children():
		for buraco in grupo.get_children():
			if "ja_foi_cavado" in buraco and not buraco.ja_foi_cavado and buraco.conteudo == 1:
				if mel.global_position.distance_squared_to(buraco.global_position) <= 270.0 * 270.0:
					return true
	return false

func _draw() -> void:
	if destinos.size() != BIOMAS.size():
		return
	var concluido := Viagem.biomas_concluidos.has(escolha)
	draw_rect(Rect2(Vector2.ZERO, size), Color("#172a2aee"))
	var cor_borda := Color("#7ee09b") if concluido else Color("#c89854")
	draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), cor_borda, false, 2.0)

	var centro := Vector2(size.x * 0.5, 54.0)
	var dourado := Color("#ebbd73")
	if perto_de_osso:
		var pulso := 0.5 + 0.5 * sin(tempo_pulso * 7.5)
		draw_arc(centro, 34.0 + pulso * 3.0, 0, TAU, 36, Color(1.0, 0.87, 0.42, 0.35 + 0.45 * pulso), 2.5, true)

	draw_circle(centro, 31.0, Color("#304543"), true, -1, true)
	draw_arc(centro, 31.0, 0, TAU, 40, dourado, 2.0, true)
	for indice in range(8):
		var eixo := Vector2.from_angle(indice * TAU / 8.0)
		var compr := 24.0 if indice % 2 == 0 else 26.5
		draw_line(centro + eixo * compr, centro + eixo * 30.5, dourado, 1.4, true)

	# Pontos cardeais (Rosa dos Ventos)
	draw_string(ThemeDB.fallback_font, centro + Vector2(-12, -33), "N", HORIZONTAL_ALIGNMENT_CENTER, 24, 12, Color("#ffe39b"))
	draw_string(ThemeDB.fallback_font, centro + Vector2(-12, 43), "S", HORIZONTAL_ALIGNMENT_CENTER, 24, 12, Color("#d4c5a3"))
	draw_string(ThemeDB.fallback_font, centro + Vector2(33, 4), "L", HORIZONTAL_ALIGNMENT_LEFT, 16, 12, Color("#d4c5a3"))
	draw_string(ThemeDB.fallback_font, centro + Vector2(-47, 4), "O", HORIZONTAL_ALIGNMENT_RIGHT, 14, 12, Color("#d4c5a3"))

	var ponta := Vector2.from_angle(angulo)
	var lado := ponta.orthogonal()
	if mel.global_position.distance_to(posicao_alvo) > 48.0:
		draw_colored_polygon(PackedVector2Array([centro + ponta * 24.0, centro + lado * 6.5, centro, centro - lado * 6.5]), Color("#fcd17e"))
		draw_colored_polygon(PackedVector2Array([centro - ponta * 19.0, centro + lado * 6.5, centro, centro - lado * 6.5]), Color("#ad6155"))
	draw_circle(centro, 3.2, Color("#f7e9bd"), true, -1, true)

	var rotulo_bioma := BIOMAS[escolha] + (" ✓" if concluido else (" · " + direcao_texto))
	var cor_texto := Color("#98f2b2") if concluido else Color("#fae9c1")
	draw_string(ThemeDB.fallback_font, Vector2(0, 117), rotulo_bioma, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, cor_texto)
	draw_string(ThemeDB.fallback_font, Vector2(0, 134), "Q · Trocar destino", HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color("#c7baa0"))
