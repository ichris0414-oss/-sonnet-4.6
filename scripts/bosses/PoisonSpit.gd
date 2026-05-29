# 역병 용 독 투사체
extends CharacterBody2D

var direction: Vector2 = Vector2.RIGHT
var proj_speed: float = 200.0
var damage: float = 22.0
var poison_dps: float = 8.0
var lifetime: float = 4.0

func _ready() -> void:
	# Blob visual
	var outer = ColorRect.new()
	outer.size = Vector2(18, 18)
	outer.position = Vector2(-9, -9)
	outer.color = Color(0.2, 0.55, 0.05, 0.9)
	add_child(outer)

	var inner = ColorRect.new()
	inner.size = Vector2(10, 10)
	inner.position = Vector2(-5, -5)
	inner.color = Color(0.4, 0.85, 0.1)
	add_child(inner)

	var col = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 9
	col.shape = shape
	add_child(col)
	set_collision_layer_value(3, true)
	set_collision_mask_value(1, true)

	var area = Area2D.new()
	area.collision_layer = 0
	area.set_collision_mask_value(1, true)
	var acol = CollisionShape2D.new()
	var ashape = CircleShape2D.new()
	ashape.radius = 9
	acol.shape = ashape
	area.add_child(acol)
	area.body_entered.connect(_on_hit)
	add_child(area)

func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	velocity = direction * proj_speed
	move_and_slide()

func _on_hit(body: Node) -> void:
	if body.is_in_group("enemies"):
		return
	if body.has_method("take_damage"):
		body.take_damage(damage)
	queue_free()
