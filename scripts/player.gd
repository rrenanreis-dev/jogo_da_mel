extends CharacterBody2D

const NOMES_BIOMAS: Array[String] = ["Praia", "Floresta", "Neve"]
const DIRECOES_ROSA: Array[String] = [
	"Leste", "Sudeste", "Sul", "Sudoeste", "Oeste", "Noroeste", "Norte", "Nordeste"
]

@export var speed := 200.0
@export var velocidade_corrida := 332.0
@export var dano_ataque := 1
@export var alcance_ataque := 96.0
@export var vida_maxima := 3
@export var total_ossos := 3

var ossos_coletados := 0
var vida_atual: int
var direcao_olhando := Vector2.DOWN
var olhando_esquerda := false
var buracos_proximos: Array[Area2D] = []
var buraco_atual: Area2D
var buraco_cavado: Area2D
var esta_cavando := false
var esta_atacando := false
var esta_levando_dano := false
var reagindo_vazio := false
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
var tempo_invencivel := 0.0
var tremor_forca := 0.0
var tremor_tempo := 0.0
var tremor_duracao := 0.15

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hud = $CanvasLayer
@onready var camera: Camera2D = get_node_or_null("Camera2D") as Camera2D

func _ready() -> void:
	vida_atual = mini(Viagem.vida_mel, vida_maxima) if Viagem.vida_mel > 0 else vida_maxima
	ossos_coletados = Viagem.ossos.size()
	animated_sprite.animation_finished.connect(_finalizar_animacao)
	hud.atualizar_vida(vida_atual, vida_maxima)
	hud.atualizar_ossos(ossos_coletados, total_ossos)
	hud.atualizar_pontuacao(Viagem.pontuacao)
	pose_parada()

func _ler_direcao() -> Vector2:
	var dir_x := int(Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D)) \
			   - int(Input.is_action_pressed("ui_left")  or Input.is_key_pressed(KEY_A))
	var dir_y := int(Input.is_action_pressed("ui_down")  or Input.is_key_pressed(KEY_S)) \
			   - int(Input.is_action_pressed("ui_up")    or Input.is_key_pressed(KEY_W))
	var vetor := Vector2(dir_x, dir_y)
	return vetor.normalized() if not vetor.is_zero_approx() else Vector2.ZERO

func tremer_camera(forca: float, duracao: float) -> void:
	if forca >= tremor_forca or tremor_tempo <= 0.0:
		tremor_forca = forca
		tremor_tempo = duracao
		tremor_duracao = maxf(duracao, 0.01)

func _atualizar_feedback(delta: float) -> void:
	if tremor_tempo > 0.0 and camera:
		tremor_tempo = maxf(0.0, tremor_tempo - delta)
		var intensidade := tremor_forca * (tremor_tempo / tremor_duracao)
		camera.offset = Vector2(randf_range(-intensidade, intensidade), randf_range(-intensidade, intensidade))
		if tremor_tempo <= 0.0:
			camera.offset = Vector2.ZERO
	if invencivel and vida_atual > 0:
		tempo_invencivel += delta
		animated_sprite.modulate.a = 0.42 if int(tempo_invencivel * 18.0) % 2 == 0 else 1.0
	elif animated_sprite.modulate.a < 1.0 and vida_atual > 0:
		animated_sprite.modulate.a = 1.0

func _physics_process(delta: float) -> void:
	_atualizar_feedback(delta)
	if Viagem.em_transicao or Viagem.vitoria_alcancada or vida_atual == 0:
		return
	intervalo_mordida = maxf(0.0, intervalo_mordida - delta)
	entrada_mordida = maxf(0.0, entrada_mordida - delta)
	if impacto > 0.0:
		impacto = maxf(0.0, impacto - delta)
		queue_redraw()
	if Input.is_action_just_pressed("atacar") and not esta_cavando and not esta_levando_dano:
		reagindo_vazio = false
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

	var direction := _ler_direcao()
	if reagindo_vazio:
		if direction != Vector2.ZERO or entrada_mordida > 0.0:
			reagindo_vazio = false
		else:
			return

	correndo = (Input.is_action_pressed("correr") or Input.is_key_pressed(KEY_SHIFT)) and not direction.is_zero_approx()
	velocity = direction * (velocidade_corrida if correndo else speed)
	move_and_slide()
	if direction != Vector2.ZERO:
		virar(direction)
		if correndo:
			tocar_corrida()
		else:
			_tocar_se_mudou(sufixo_direcional(), 1.0)
	else:
		pose_parada()

	if entrada_mordida > 0.0 and intervalo_mordida <= 0.0:
		atacar()
	elif Input.is_action_just_pressed("ui_accept"):
		buraco_atual = selecionar_buraco()
		if is_instance_valid(buraco_atual):
			iniciar_cavar()

func virar(direcao: Vector2) -> void:
	if direcao.is_zero_approx():
		return
	if direcao.x < -0.05:
		olhando_esquerda = true
	elif direcao.x > 0.05:
		olhando_esquerda = false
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

func tocar_corrida() -> void:
	var sufixo := sufixo_direcional()
	for nome in ["correr_" + sufixo, "correndo " + sufixo, "correndo_" + sufixo]:
		if animated_sprite.sprite_frames.has_animation(nome):
			animated_sprite.flip_h = (direcao_olhando == Vector2.LEFT)
			_tocar_se_mudou(nome, 1.0)
			return
	_tocar_se_mudou(sufixo, 1.65)

func pose_parada() -> void:
	var sufixo := sufixo_direcional()
	for nome in ["parado_" + sufixo, "idle_" + sufixo]:
		if animated_sprite.sprite_frames.has_animation(nome):
			animated_sprite.flip_h = (direcao_olhando == Vector2.LEFT)
			_tocar_se_mudou(nome, 1.0)
			return
	for nome in ["parado", "idle"]:
		if animated_sprite.sprite_frames.has_animation(nome):
			animated_sprite.flip_h = olhando_esquerda
			_tocar_se_mudou(nome, 1.0)
			return
	animated_sprite.animation = sufixo
	animated_sprite.set_frame_and_progress(0, 0)
	animated_sprite.pause()

func _tocar_se_mudou(nome: String, escala_vel: float = 1.0) -> void:
	if animated_sprite.animation != nome or not animated_sprite.is_playing():
		animated_sprite.play(nome, escala_vel)
	else:
		animated_sprite.speed_scale = escala_vel

func atacar() -> void:
	if esta_cavando or esta_atacando or esta_levando_dano or vida_atual == 0:
		return
	entrada_mordida = 0.0
	ataque_aplicado = false
	esta_atacando = true
	reagindo_vazio = false
	tempo_ataque = 0.0
	intervalo_mordida = 0.43
	velocidade_mordida = 275.0 if correndo else 112.0
	animated_sprite.flip_h = (direcao_olhando == Vector2.LEFT)
	Som.tocar("morder", -5.0, 0.08)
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
		Som.tocar("acerto", -3.0, 0.1)
		tremer_camera(5.0, 0.12)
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
	reagindo_vazio = false
	buraco_cavado = buraco_atual
	velocity = Vector2.ZERO
	virar(global_position.direction_to(buraco_cavado.global_position))
	Som.tocar("cavar", -5.0, 0.07)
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
		reagindo_vazio = false
		velocity = Vector2.ZERO
		pose_parada()

func _dica_direcao_osso() -> String:
	var ilha := get_tree().current_scene
	if not ilha or not ilha.has_node("Buracos"):
		return ""
	var melhor: Node2D = null
	var menor := INF
	for grupo in ilha.get_node("Buracos").get_children():
		for buraco in grupo.get_children():
			if "ja_foi_cavado" in buraco and not buraco.ja_foi_cavado and buraco.conteudo == 1:
				var d := global_position.distance_squared_to(buraco.global_position)
				if d < menor:
					menor = d
					melhor = buraco
	if not is_instance_valid(melhor):
		return ""
	var v := global_position.direction_to(melhor.global_position)
	var ang := fposmod(v.angle() + PI / 8.0, TAU)
	return DIRECOES_ROSA[int(floor(ang / (PI / 4.0))) % 8]

func reagir_buraco_vazio() -> void:
	reagindo_vazio = true
	velocity = Vector2.ZERO
	Som.tocar("buraco_vazio", -6.0, 0.05)
	animated_sprite.play(&"triste")
	var dica := _dica_direcao_osso()
	if not dica.is_empty():
		hud.mostrar_aviso("Nada aqui! Tente seguir para %s!" % dica, Color("#f7d49c"))

func coletar_osso(chave: String, bioma: int = -1) -> void:
	Viagem.ossos[chave] = true
	if bioma >= 0 and bioma < NOMES_BIOMAS.size():
		Viagem.biomas_concluidos[bioma] = true
	ossos_coletados = Viagem.ossos.size()
	hud.atualizar_ossos(ossos_coletados, total_ossos)
	Viagem.adicionar_pontos(500)
	Som.tocar("osso", -2.5, 0.0)
	animated_sprite.modulate = Color("#fff3a8")
	create_tween().tween_property(animated_sprite, "modulate", Color.WHITE, 0.45)

	if ossos_coletados >= total_ossos:
		Viagem.vitoria_alcancada = true
		Viagem.adicionar_pontos(vida_atual * 200)
		velocity = Vector2.ZERO
		pose_parada()
		hud.mostrar_aviso("Todos os ossos encontrados! +%d pts de bônus!" % (vida_atual * 200), Color("#ffe17d"))
		await get_tree().create_timer(1.15).timeout
		Viagem.trocar("res://cutscene_final.tscn" if ResourceLoader.exists("res://cutscene_final.tscn") else "res://vitoria.tscn")
	elif bioma >= 0 and bioma < NOMES_BIOMAS.size():
		hud.mostrar_aviso("Osso da %s encontrado! (+500 pts · %d/%d)" % [NOMES_BIOMAS[bioma], ossos_coletados, total_ossos], Color("#ffe9a6"))
	else:
		hud.mostrar_aviso("Osso encontrado! (+500 pts · %d/%d)" % [ossos_coletados, total_ossos], Color("#ffe9a6"))

func recuperar_vida(quantidade: int) -> bool:
	if Viagem.em_transicao or vida_atual <= 0 or vida_atual >= vida_maxima:
		return false
	vida_atual = mini(vida_maxima, vida_atual + quantidade)
	Viagem.vida_mel = vida_atual
	hud.atualizar_vida(vida_atual, vida_maxima)
	Viagem.adicionar_pontos(50)
	Som.tocar("cura", -4.0, 0.04)
	animated_sprite.modulate = Color("#b4ffad")
	create_tween().tween_property(animated_sprite, "modulate", Color.WHITE, 0.35)
	return true

func levar_dano(quantidade: int, direcao_empurrao: Vector2) -> void:
	if Viagem.em_transicao or Viagem.vitoria_alcancada or invencivel or vida_atual == 0:
		return
	esta_cavando = false
	esta_atacando = false
	reagindo_vazio = false
	correndo = false
	entrada_mordida = 0.0
	buraco_cavado = null
	invencivel = true
	tempo_invencivel = 0.0
	esta_levando_dano = true
	vida_atual = maxi(0, vida_atual - quantidade)
	Viagem.vida_mel = vida_atual
	hud.atualizar_vida(vida_atual, vida_maxima)
	Som.tocar("dano", -3.0, 0.06)
	tremer_camera(10.0, 0.20)
	animated_sprite.play(&"dano")
	if vida_atual == 0:
		velocity = Vector2.ZERO
		animated_sprite.modulate = Color.WHITE
		var derrota := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
		derrota.tween_property(animated_sprite, "modulate", Color("#694853"), 0.62)
		derrota.tween_property(animated_sprite, "rotation", -0.34, 0.58)
		await derrota.finished
		Viagem.trocar("res://game_over.tscn")
		return
	velocity = direcao_empurrao.normalized() * 260.0
	tempo_empurrao = 0.23
	await get_tree().create_timer(0.75).timeout
	invencivel = false
	animated_sprite.modulate.a = 1.0
