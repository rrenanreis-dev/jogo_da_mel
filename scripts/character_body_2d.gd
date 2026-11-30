extends CharacterBody2D

# Velocidade de movimento do navio em pixels por segundo
@export var speed: float = 220.0

# Referência automática para o nó AnimatedSprite2D filho
@onready var animated_sprite = $AnimatedSprite2D

func _ready() -> void:
	if Viagem.retorno_barco != Vector2.ZERO:
		position = Viagem.retorno_barco

func _physics_process(_delta: float) -> void:
	if Viagem.em_transicao:
		animated_sprite.pause()
		return
	var dir_x := int(Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D)) \
			   - int(Input.is_action_pressed("ui_left")  or Input.is_key_pressed(KEY_A))
	var dir_y := int(Input.is_action_pressed("ui_down")  or Input.is_key_pressed(KEY_S)) \
			   - int(Input.is_action_pressed("ui_up")    or Input.is_key_pressed(KEY_W))
	var direction := Vector2(dir_x, dir_y).normalized()

	velocity = direction * speed
	move_and_slide()
	position = position.clamp(Vector2(30, 28), Vector2(1060, 550))

	if direction != Vector2.ZERO:
		animated_sprite.play()
		if abs(direction.y) > abs(direction.x):
			if direction.y < 0:
				animated_sprite.animation = "cima"
				animated_sprite.flip_h = false
			else:
				animated_sprite.animation = "baixo"
				animated_sprite.flip_h = false
		else:
			animated_sprite.animation = "lado"
			animated_sprite.flip_h = (direction.x > 0)
	else:
		animated_sprite.stop()
