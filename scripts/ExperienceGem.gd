extends Area2D

var exp_value: int = 5
var attract_speed: float = 0.0
var player: Node2D = null
const ATTRACT_RANGE: float = 220.0

func _ready() -> void:
	var rect = ColorRect.new()
	rect.size = Vector2(10, 10)
	rect.position = Vector2(-5, -5)
	rect.color = Color(0.25, 0.85, 1.0)
	add_child(rect)

	var shine = ColorRect.new()
	shine.size = Vector2(4, 4)
	shine.position = Vector2(-6, -6)
	shine.color = Color(0.7, 0.95, 1.0)
	add_child(shine)

	var col = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 7
	col.shape = shape
	add_child(col)
	set_collision_layer_value(4, true)
	set_collision_mask_value(1, true)
	body_entered.connect(_on_body_entered)

func setup(p: Node2D, value: int) -> void:
	player = p
	exp_value = value

func _physics_process(delta: float) -> void:
	if player == null:
		return
	var dist = global_position.distance_to(player.global_position)
	if dist < ATTRACT_RANGE:
		attract_speed = lerpf(attract_speed, 320.0, delta * 6.0)
		global_position = global_position.move_toward(player.global_position, attract_speed * delta)

func _on_body_entered(body: Node) -> void:
	if body == player:
		var scene = get_parent()
		if scene and scene.has_method("collect_exp"):
			scene.collect_exp(exp_value)
		queue_free()
