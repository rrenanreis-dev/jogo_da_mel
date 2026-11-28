extends CharacterBody2D

@export var speed := 200.0
@export var velocidade_corrida := 332.0
@export var dano_ataque := 1
@export var alcance_ataque := 96.0
@export var vida_maxima := 3
@export var total_ossos := 3

var ossos_coletados := 0
var vida_atual: int
var direcao_olhando := Vector2.DOWN
var buracos_proximos: Array[Area2D] = []
var buraco_atual: Area2D
var buraco_cavado: Area2D
var esta_cavando := false
var esta_atacando := false
var esta_levando_dano := false
var invencivel := false
var ataque_aplicado := false
var correndo := false
var tempo_ataque := 0.0
var intervalo_mordida := 0.0
var entrada_mordida := 0.0
var velocidade_mordida := 0.0
var impacto := 0.0
var local_impacto := Vector2.ZERO
var tempo_empurrao := 0.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hud = $CanvasLayer

func _ready() -> void:
	vida_atual = mini(Viagem.vida_mel, vida_maxima) if Viagem.vida_mel > 0 else vida_maxima
	ossos_coletados = Viagem.ossos.size()
	animated_sprite.animation_finished.connect(_finalizar_animacao)
	hud.atualizar_vida(vida_atual, vida_maxima)
	hud.atualizar_ossos(ossos_coletados, total_ossos)

func _physics_process(delta: float) -> void:
	if Viagem.em_transicao or vida_atual == 0:
		return
	intervalo_mordida = maxf(0.0, intervalo_mordida - delta)
	entrada_mordida = maxf(0.0, entrada_mordida - delta)
	if impacto > 0.0:
		impacto = maxf(0.0, impacto - delta)
		queue_redraw()
	if Input.is_action_just_pressed("atacar") and not esta_cavando and not esta_levando_dano:
		entrada_mordida = 0.19
	if esta_cavando:
		return
	if esta_atacando:
		tempo_ataque += delta
		velocity = direcao_olhando * velocidade_mordida if tempo_ataque < 0.12 else Vector2.ZERO
		move_and_slide()
		_verificar_mordida()
		queue_redraw()
		return
	if esta_levando_dano:
		if tempo_empurrao > 0.0:
			tempo_empurrao -= delta
			move_and_slide()
			velocity = velocity.move_toward(Vector2.ZERO, 920.0 * delta)
			if tempo_empurrao <= 0.0:
				esta_levando_dano = false
				pose_parada()
		return

	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	correndo = Input.is_action_pressed("correr") and not direction.is_zero_approx()
	velocity = direction * (velocidade_corrida if correndo else speed)
	move_and_slide()
	if direction != Vector2.ZERO:
		virar(direction)
		animated_sprite.play(sufixo_direcional(), 1.65 if correndo else 1.0)
	else:
		animated_sprite.pause()

	if entrada_mordida > 0.0 and intervalo_mordida <= 0.0:
		atacar()
	elif Input.is_action_just_pressed("ui_accept"):
		buraco_atual = selecionar_buraco()
		if is_instance_valid(buraco_atual):
			iniciar_cavar()

func virar(direcao: Vector2) -> void:
	if direcao.is_zero_approx():
		return
	if absf(direcao.x) >= absf(direcao.y):
		direcao_olhando = Vector2(signf(direcao.x), 0)
	else:
		direcao_olhando = Vector2(0, signf(direcao.y))
	animated_sprite.flip_h = direcao_olhando == Vector2.LEFT

func sufixo_direcional() -> String:
	if direcao_olhando == Vector2.UP:
		return "cima"
	if direcao_olhando == Vector2.DOWN:
		return "baixo"
	return "lado"

func pose_parada() -> void:
	animated_sprite.animation = sufixo_direcional()
	animated_sprite.set_frame_and_progress(0, 0)
	animated_sprite.pause()

func atacar() -> void:
	if esta_cavando or esta_atacando or esta_levando_dano or vida_atual == 0:
		return
	entrada_mordida = 0.0
	ataque_aplicado = false
	esta_atacando = true
	tempo_ataque = 0.0
	intervalo_mordida = 0.43
	velocidade_mordida = 275.0 if correndo else 112.0
	animated_sprite.play("mordida_" + sufixo_direcional())

func _verificar_mordida() -> void:
	if ataque_aplicado or animated_sprite.frame < 1:
		return
	ataque_aplicado = true
	var alvo: Node2D
	var menor := alcance_ataque * alcance_ataque
	for inimigo in get_tree().get_nodes_in_group("inimigos"):
		if inimigo.is_queued_for_deletion() or inimigo.morto or not inimigo.pode_receber_golpe():
			continue
		var diferenca: Vector2 = inimigo.global_position - global_position
		var distancia := diferenca.length_squared()
		if distancia >= menor or direcao_olhando.dot(diferenca.normalized()) < 0.40:
			continue
		var consulta := PhysicsRayQueryParameters2D.create(global_position, inimigo.global_position, 2)
		if not get_world_2d().direct_space_state.intersect_ray(consulta).is_empty():
			continue
		alvo = inimigo
		menor = distancia
	if alvo:
		alvo.levar_dano(dano_ataque)
		local_impacto = alvo.global_position - Vector2(0, 18)
		impacto = 0.19

func _draw() -> void:
	if esta_atacando and tempo_ataque >= 0.065 and tempo_ataque < 0.16:
		var cor := Color("#fce5b6")
		cor.a = 1.0 - (tempo_ataque - 0.065) / 0.095
		var centro := direcao_olhando * 16.0 - Vector2(0, 12)
		draw_arc(centro, 41.0, direcao_olhando.angle() - 0.84, direcao_olhando.angle() + 0.84, 8, cor, 2.6)
	if impacto > 0.0:
		var centro := to_local(local_impacto)
		var passo := 1.0 - impacto / 0.19
		for indice in range(7):
			var raio := Vector2.from_angle(indice * TAU / 7.0)
			var ponto := (centro + raio * (8.0 + 25.0 * passo)).snapped(Vector2(3, 3))
			var cor := Color("#fff1b5") if indice % 2 == 0 else Color("#f09853")
			cor.a = 1.0 - passo
			draw_rect(Rect2(ponto, Vector2(5, 5)), cor)

func definir_buraco_atual(buraco: Area2D) -> void:
	if not buracos_proximos.has(buraco):
		buracos_proximos.append(buraco)

func limpar_buraco_atual(buraco: Area2D) -> void:
	buracos_proximos.erase(buraco)

func selecionar_buraco() -> Area2D:
	var melhor: Area2D
	var distancia := INF
	for buraco in buracos_proximos:
		if not is_instance_valid(buraco) or buraco.ja_foi_cavado:
			continue
		var nova := global_position.distance_squared_to(buraco.global_position)
		if nova < distancia:
			melhor = buraco
			distancia = nova
	return melhor

func iniciar_cavar() -> void:
	esta_cavando = true
	buraco_cavado = buraco_atual
	velocity = Vector2.ZERO
	virar(global_position.direction_to(buraco_cavado.global_position))
	animated_sprite.play("cavar_" + sufixo_direcional())

func _finalizar_animacao() -> void:
	if esta_cavando:
		esta_cavando = false
		pose_parada()
		if is_instance_valid(buraco_cavado):
			buraco_cavado.revelar_conteudo()
		buraco_cavado = null
	elif esta_atacando or animated_sprite.animation == &"triste":
		esta_atacando = false
		velocity = Vector2.ZERO
		esta_levando_dano = false
		pose_parada()

func reagir_buraco_vazio() -> void:
	esta_levando_dano = true
	animated_sprite.play(&"triste")

func coletar_osso(chave: String) -> void:
	Viagem.ossos[chave] = true
	ossos_coletados = Viagem.ossos.size()
	hud.atualizar_ossos(ossos_coletados, total_ossos)

func recuperar_vida(quantidade: int) -> bool:
	if Viagem.em_transicao or vida_atual <= 0 or vida_atual >= vida_maxima:
		return false
	vida_atual = mini(vida_maxima, vida_atual + quantidade)
	Viagem.vida_mel = vida_atual
	hud.atualizar_vida(vida_atual, vida_maxima)
	animated_sprite.modulate = Color("#b4ffad")
	create_tween().tween_property(animated_sprite, "modulate", Color.WHITE, 0.35)
	return true

func levar_dano(quantidade: int, direcao_empurrao: Vector2) -> void:
	if Viagem.em_transicao or invencivel or vida_atual == 0:
		return
	esta_cavando = false
	esta_atacando = false
	correndo = false
	entrada_mordida = 0.0
	buraco_cavado = null
	invencivel = true
	esta_levando_dano = true
	vida_atual = maxi(0, vida_atual - quantidade)
	Viagem.vida_mel = vida_atual
	hud.atualizar_vida(vida_atual, vida_maxima)
	animated_sprite.play(&"dano")
	if vida_atual == 0:
		velocity = Vector2.ZERO
		var derrota := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
		derrota.tween_property(animated_sprite, "modulate", Color("#694853"), 0.62)
		derrota.tween_property(animated_sprite, "rotation", -0.34, 0.58)
		await derrota.finished
		Viagem.trocar("res://game_over.tscn")
		return
	velocity = direcao_empurrao.normalized() * 260.0
	tempo_empurrao = 0.23
	await get_tree().create_timer(0.67).timeout
	invencivel = false
