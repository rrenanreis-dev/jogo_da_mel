extends Node2D

const VELOCIDADE_VOO := 470.0
const ALTURA_VOO := 55.0
const POUSO_ATRAS := Vector2(61, 21)

var mel: CharacterBody2D
var posicao_anterior := Vector2.ZERO
var altura := 0.0
var parada := 0.30
var voando := false
var ponto_pouso := Vector2.ZERO

@onready var ave: AnimatedSprite2D = $Ave

func _ready() -> void:
	mel = get_tree().get_first_node_in_group("player") as CharacterBody2D
	if mel:
		posicao_anterior = mel.global_position
		global_position = posicao_anterior + POUSO_ATRAS
		ponto_pouso = global_position
	ave.play(&"pouso")

func _physics_process(delta: float) -> void:
	if not is_instance_valid(mel) or Viagem.em_transicao:
		return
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
