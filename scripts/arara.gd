extends Node2D

const VELOCIDADE_VOO := 470.0
const ALTURA_VOO := 55.0
const POUSO_ATRAS := Vector2(61, 21)
const RAIO_DICA_OSSO := 330.0

var mel: CharacterBody2D
var posicao_anterior := Vector2.ZERO
var altura := 0.0
var parada := 0.30
var voando := false
var ponto_pouso := Vector2.ZERO
var buraco_osso_perto: Node2D = null
var tempo_dica := 0.0
var cooldown_pio := 0.0
var mostrou_aviso_dica := false

@onready var ave: AnimatedSprite2D = $Ave

func _ready() -> void:
	mel = get_tree().get_first_node_in_group("player") as CharacterBody2D
	if mel:
		posicao_anterior = mel.global_position
		global_position = posicao_anterior + POUSO_ATRAS
		ponto_pouso = global_position
	ave.play(&"pouso")

func _buscar_buraco_osso_proximo() -> Node2D:
	var ilha := get_tree().current_scene
	if not ilha or not ilha.has_node("Buracos"):
		return null
	var melhor: Node2D = null
	var menor := RAIO_DICA_OSSO * RAIO_DICA_OSSO
	for grupo in ilha.get_node("Buracos").get_children():
		for buraco in grupo.get_children():
			if "ja_foi_cavado" in buraco and not buraco.ja_foi_cavado and buraco.conteudo == 1:
				var d := mel.global_position.distance_squared_to(buraco.global_position)
				if d < menor:
					menor = d
					melhor = buraco
	return melhor

func _physics_process(delta: float) -> void:
	if not is_instance_valid(mel) or Viagem.em_transicao:
		return
	cooldown_pio = maxf(0.0, cooldown_pio - delta)
	buraco_osso_perto = _buscar_buraco_osso_proximo()

	# Modo dica: a Arara fica agitada e circula perto do buraco que esconde um osso!
	if is_instance_valid(buraco_osso_perto) and mel.vida_atual > 0:
		tempo_dica += delta
		voando = true
		var orbita := Vector2.from_angle(tempo_dica * 3.2) * 34.0
		var destino_dica := buraco_osso_perto.global_position + orbita
		ir_para(destino_dica, delta)
		altura = move_toward(altura, ALTURA_VOO * 0.72 + sin(tempo_dica * 6.5) * 6.0, 200.0 * delta)
		if cooldown_pio <= 0.0:
			Som.tocar("arara_dica", -6.0, 0.08)
			cooldown_pio = 4.2
			if not mostrou_aviso_dica and mel.hud and mel.hud.has_method("mostrar_aviso"):
				mostrou_aviso_dica = true
				mel.hud.mostrar_aviso("A Arara avistou um osso por perto!", Color("#ffe894"))
		ave.position.y = -altura - 12.0
		ave.play(&"voo")
		queue_redraw()
		return

	tempo_dica = 0.0
	var movimento := mel.global_position - posicao_anterior
	posicao_anterior = mel.global_position
	if movimento.length_squared() >= 0.25:
		parada = 0.0
	else:
		parada += delta

	if parada < 0.29 and mel.vida_atual > 0:
		var direcao: Vector2 = movimento.normalized() if not movimento.is_zero_approx() else mel.direcao_olhando
		voando = true
		var lado := direcao.rotated(PI / 2.0)
		ir_para(mel.global_position - direcao * 75.0 + lado * 28.0, delta)
		altura = move_toward(altura, ALTURA_VOO, 185.0 * delta)
	elif voando:
		if parada - delta < 0.29:
			ponto_pouso = escolher_pouso()
		ir_para(ponto_pouso, delta)
		if global_position.distance_to(ponto_pouso) < 13.0:
			altura = move_toward(altura, 0.0, 150.0 * delta)
		if is_zero_approx(altura):
			voando = false

	ave.position.y = -altura - 12.0
	ave.play(&"voo" if voando else &"pouso")
	queue_redraw()

func ir_para(ponto: Vector2, delta: float) -> void:
	var direcao := global_position.direction_to(ponto)
	if absf(direcao.x) > 0.15:
		ave.flip_h = direcao.x < 0.0
	global_position = global_position.move_toward(ponto, VELOCIDADE_VOO * delta)

func escolher_pouso() -> Vector2:
	var ilha := get_tree().current_scene
	var costa := ilha.get_node("Terreno/Costa") as CollisionPolygon2D
	for lado in [POUSO_ATRAS, Vector2(-61, 21), Vector2(0, -65), Vector2(0, 65)]:
		var ponto: Vector2 = mel.global_position + lado
		if not Geometry2D.is_point_in_polygon(ponto, costa.polygon):
			continue
		var consulta := PhysicsPointQueryParameters2D.new()
		consulta.position = ponto
		consulta.collision_mask = 2
		if get_world_2d().direct_space_state.intersect_point(consulta, 1).is_empty():
			return ponto
	return mel.global_position

func _draw() -> void:
	var alfa := lerpf(0.32, 0.16, altura / ALTURA_VOO)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 10.0, Color(0.025, 0.16, 0.14, alfa))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if is_instance_valid(buraco_osso_perto):
		var topo := Vector2(0, -altura - 42.0 + sin(tempo_dica * 8.0) * 3.0)
		draw_circle(topo, 9.0, Color("#241b14e0"))
		draw_arc(topo, 9.0, 0.0, TAU, 16, Color("#ffd86b"), 1.6)
		draw_string(ThemeDB.fallback_font, topo + Vector2(-4, 5), "!", HORIZONTAL_ALIGNMENT_CENTER, 8, 15, Color("#ffe985"))
