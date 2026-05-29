extends CharacterBody2D

var direction: Vector2 = Vector2.RIGHT
var speed: float = 400.0
var damage: float = 20.0
var pierce: int = 1
var lifetime: float = 3.0
var hit_enemies: Array = []

func _ready():
	# Visual
	var rect = ColorRect.new()
	rect.size = Vector2(12, 8)
	rect.position = Vector2(-6, -4)
	rect.color = Color.YELLOW
	add_child(rect)

	# Collision
	var col = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(12, 8)
	col.shape = shape
	add_child(col)

	# Area for hitting enemies
	var area = Area2D.new()
	area.name = "HitArea"
	var area_col = CollisionShape2D.new()
	var area_shape = RectangleShape2D.new()
	area_shape.size = Vector2(12, 8)
	area_col.shape = area_shape
	area.add_child(area_col)
	area.body_entered.connect(_on_body_entered)
	add_child(area)

	set_collision_layer_value(3, true)
	set_collision_mask_value(2, true)

func _physics_process(delta):
	lifetime -= delta
	if lifetime <= 0:
		queue_free()
		return
	velocity = direction * speed
	move_and_slide()

func _on_body_entered(body):
	if body.is_in_group("enemies") and body not in hit_enemies:
		hit_enemies.append(body)
		body.take_damage(damage)
		pierce -= 1
		if pierce <= 0:
			queue_free()
