# 피의 마녀 투사체 — 플레이어에게 데미지
extends CharacterBody2D

var direction: Vector2 = Vector2.RIGHT
var proj_speed: float = 280.0
var damage: float = 18.0
var lifetime: float = 3.0

func _ready() -> void:
	# Visual: dark red blob
	var outer = ColorRect.new()
	outer.size = Vector2(14, 14)
	outer.position = Vector2(-7, -7)
	outer.color = Color(0.55, 0.02, 0.08)
	add_child(outer)

	var inner = ColorRect.new()
	inner.size = Vector2(8, 8)
	inner.position = Vector2(-4, -4)
	inner.color = Color(0.9, 0.1, 0.15)
	add_child(inner)

	var col = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(12, 12)
	col.shape = shape
	add_child(col)
	set_collision_layer_value(3, true)
	set_collision_mask_value(1, true)

	# Area to detect player
	var area = Area2D.new()
	area.collision_layer = 0
	area.set_collision_mask_value(1, true)
	var acol = CollisionShape2D.new()
	var ashape = RectangleShape2D.new()
	ashape.size = Vector2(12, 12)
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
