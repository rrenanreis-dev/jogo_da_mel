extends CharacterBody2D

const BANANA_SCENE: PackedScene = preload("res://banana.tscn")
const CENA_CURA: PackedScene = preload("res://cura.tscn")
const TEMPO_PREPARACAO := 0.32

@export var banana_speed: float = 280.0
@export var banana_damage: int = 1
@export var vida_maxima: int = 3

var vida_atual: int
var morto := false
var levando_dano := false
var alvo: Node2D
var direcao_arremesso := Vector2.RIGHT
var flash_dano := 0.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var ponto: Marker2D = $PontoArremesso
@onready var deteccao: Area2D = $ZonaDeteccao
@onready var cooldown: Timer = $CooldownTiro
@onready var arremesso: Timer = $Preparacao

func _ready() -> void:
	vida_atual = vida_maxima
	add_to_group("inimigos")
	deteccao.body_entered.connect(_detectar)
	deteccao.body_exited.connect(_perder_alvo)
	cooldown.timeout.connect(_preparar_arremesso)
	arremesso.timeout.connect(_arremessar)
	sprite.play(&"andar")

func _physics_process(delta: float) -> void:
	if flash_dano > 0.0:
		flash_dano = maxf(0.0, flash_dano - delta)
		if flash_dano <= 0.0:
			sprite.modulate = Color.WHITE
	if levando_dano and not morto:
		move_and_slide()
		velocity = velocity.move_toward(Vector2.ZERO, 1100.0 * delta)

func _draw() -> void:
	if not morto and vida_atual < vida_maxima and vida_atual > 0:
		var largura := 30.0
		var topo := sprite.position.y - 32.0
		draw_rect(Rect2(-largura * 0.5 - 1.0, topo - 1.0, largura + 2.0, 6.0), Color("#1b1410d8"))
		var pct := float(vida_atual) / float(maxi(vida_maxima, 1))
		draw_rect(Rect2(-largura * 0.5, topo, largura * pct, 4.0), Color("#e85d52"))

func _detectar(corpo: Node2D) -> void:
	if not morto and corpo.is_in_group("player"):
		alvo = corpo
		if not levando_dano:
			cooldown.start(0.48)

func _perder_alvo(corpo: Node2D) -> void:
	if corpo == alvo:
		alvo = null
		cooldown.stop()
		arremesso.stop()
		if not morto and not levando_dano:
			sprite.play(&"andar")

func _preparar_arremesso() -> void:
	if Viagem.em_transicao or morto or levando_dano or not is_instance_valid(alvo):
		return
	var visao := PhysicsRayQueryParameters2D.create(global_position, alvo.global_position, 2)
	if not get_world_2d().direct_space_state.intersect_ray(visao).is_empty():
		cooldown.start(0.42)
		return
	sprite.flip_h = alvo.global_position.x < global_position.x
	ponto.position.x = -24.0 if sprite.flip_h else 24.0
	var posicao_alvo := alvo.global_position
	if alvo is CharacterBody2D:
		var tempo_voo := ponto.global_position.distance_to(posicao_alvo) / maxf(banana_speed, 1.0)
		posicao_alvo += alvo.velocity * minf(tempo_voo * 0.35, 0.2)
	direcao_arremesso = ponto.global_position.direction_to(posicao_alvo)
	sprite.play(&"ataque")
	arremesso.start(TEMPO_PREPARACAO)

func _arremessar() -> void:
	if Viagem.em_transicao or morto or levando_dano or not is_instance_valid(alvo):
		return
	var banana := BANANA_SCENE.instantiate()
	banana.direction = direcao_arremesso
	banana.speed = banana_speed
	banana.damage = banana_damage
	var cena := get_tree().current_scene as Node2D
	banana.position = cena.to_local(ponto.global_position)
	cena.add_child(banana)
	sprite.play(&"andar")
	cooldown.start()

func pode_receber_golpe() -> bool:
	return not morto and not levando_dano

func levar_dano(quantidade: int) -> void:
	if morto or levando_dano:
		return
	vida_atual = maxi(0, vida_atual - quantidade)
	cooldown.stop()
	arremesso.stop()
	sprite.modulate = Color(2.2, 1.8, 1.8, 1.0)
	flash_dano = 0.10
	queue_redraw()
	if vida_atual == 0:
		morrer()
		return
	levando_dano = true
	sprite.play(&"dano")
	var mel := get_tree().get_first_node_in_group("player") as Node2D
	var lado := Vector2.LEFT if not sprite.flip_h else Vector2.RIGHT
	if mel and not mel.global_position.is_equal_approx(global_position):
		lado = mel.global_position.direction_to(global_position)
	velocity = lado * 190.0
	await sprite.animation_finished
	levando_dano = false
	velocity = Vector2.ZERO
	sprite.play(&"andar")
	if is_instance_valid(alvo):
		cooldown.start()

func morrer() -> void:
	morto = true
	Viagem.inimigos_derrotados += 1
	Viagem.adicionar_pontos(150)
	Som.tocar("derrota_inimigo", -4.0, 0.08)
	queue_redraw()
	$CollisionShape2D.set_deferred("disabled", true)
	deteccao.set_deferred("monitoring", false)
	sprite.play(&"derrota")
	await sprite.animation_finished
	var mel := get_tree().get_first_node_in_group("player")
	if is_instance_valid(mel) and "vida_atual" in mel and mel.vida_atual < mel.vida_maxima and randf() <= 0.45:
		var cena := get_tree().current_scene
		if cena:
			var coracao := CENA_CURA.instantiate() as Area2D
			coracao.persistente = false
			var pai: Node2D = cena.get_node_or_null("Curas") as Node2D
			if not pai:
				pai = cena as Node2D
			coracao.position = pai.to_local(global_position)
			pai.add_child(coracao)
	var tween := create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.24)
	tween.tween_callback(queue_free)
