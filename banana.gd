extends Area2D

@export var speed: float = 280.0
@export var rotation_speed: float = 12.0
@export var damage: int = 1

var direction: Vector2 = Vector2.RIGHT

func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not area_entered.is_connected(_on_area_entered):
		area_entered.connect(_on_area_entered)
	if has_node("VisibleOnScreenNotifier2D") and not $VisibleOnScreenNotifier2D.screen_exited.is_connected(queue_free):
		$VisibleOnScreenNotifier2D.screen_exited.connect(queue_free)

func _process(delta: float) -> void:
	var dir := direction.normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT

	global_position += dir * speed * delta

	if has_node("Sprite2D"):
		$Sprite2D.rotation += rotation_speed * delta

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("inimigos") or body.is_in_group("inimigo"):
		return

	if body.is_in_group("player"):
		var knockback_dir := direction.normalized()
		if knockback_dir == Vector2.ZERO:
			knockback_dir = (body.global_position - global_position).normalized()
		if body.has_method("levar_dano"):
			body.levar_dano(damage, knockback_dir)
		queue_free()
		return

	queue_free()

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("player"):
		var target := area.get_parent() if not area.has_method("levar_dano") and area.get_parent() != null else area
		var knockback_dir := direction.normalized()
		if knockback_dir == Vector2.ZERO and target is Node2D:
			knockback_dir = (target.global_position - global_position).normalized()
		if target.has_method("levar_dano"):
			target.levar_dano(damage, knockback_dir)
		queue_free()
