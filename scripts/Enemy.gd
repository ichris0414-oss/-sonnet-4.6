extends CharacterBody2D

signal died(exp_value, position)

var base_speed: float = 80.0
var max_health: float = 30.0
var damage: float = 10.0
var exp_value: int = 5
var contact_damage_rate: float = 1.0

var current_health: float
var player: Node2D = null
var damage_timer: float = 0.0
var is_dead: bool = false
var slow_timer: float = 0.0
var slow_factor: float = 1.0

func _ready() -> void:
	current_health = max_health
	add_to_group("enemies")
	_build_visuals()
	_build_collision()

func _build_visuals() -> void:
	# Body
	var body = ColorRect.new()
	body.name = "Body"
	body.size = Vector2(24, 24)
	body.position = Vector2(-12, -12)
	body.color = Color(0.78, 0.1, 0.1)
	add_child(body)

	# Eyes
	var le = ColorRect.new()
	le.size = Vector2(5, 4)
	le.position = Vector2(-9, -7)
	le.color = Color(0.95, 0.85, 0.1)
	add_child(le)

	var re = ColorRect.new()
	re.size = Vector2(5, 4)
	re.position = Vector2(4, -7)
	re.color = Color(0.95, 0.85, 0.1)
	add_child(re)

	# HP bar bg
	var hb_bg = ColorRect.new()
	hb_bg.size = Vector2(26, 4)
	hb_bg.position = Vector2(-13, -18)
	hb_bg.color = Color(0.15, 0.15, 0.15)
	add_child(hb_bg)

	var hb = ColorRect.new()
	hb.name = "HPBar"
	hb.size = Vector2(26, 4)
	hb.position = Vector2(-13, -18)
	hb.color = Color(0.15, 0.85, 0.15)
	add_child(hb)

func _build_collision() -> void:
	var col = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(22, 22)
	col.shape = shape
	add_child(col)
	set_collision_layer_value(2, true)
	set_collision_mask_value(1, true)

func setup(p: Node2D) -> void:
	player = p

func apply_slow(factor: float, duration: float) -> void:
	slow_factor = minf(slow_factor, factor)
	slow_timer = maxf(slow_timer, duration)

func _physics_process(delta: float) -> void:
	if is_dead or player == null:
		return

	# Slow management
	var effective_speed: float
	if slow_timer > 0.0:
		slow_timer -= delta
		effective_speed = base_speed * slow_factor
		var body = get_node_or_null("Body")
		if body: body.color = Color(0.35, 0.45, 0.9)
	else:
		effective_speed = base_speed
		slow_factor = 1.0
		var body = get_node_or_null("Body")
		if body: body.color = Color(0.78, 0.1, 0.1)

	var dir = (player.global_position - global_position).normalized()
	velocity = dir * effective_speed
	move_and_slide()

	if global_position.distance_to(player.global_position) < 20:
		damage_timer -= delta
		if damage_timer <= 0.0:
			damage_timer = 1.0 / contact_damage_rate
			player.take_damage(damage)

func take_damage(amount: float) -> void:
	if is_dead: return
	current_health -= amount
	var hb = get_node_or_null("HPBar")
	if hb:
		hb.size.x = 26.0 * maxf(0.0, current_health / max_health)
	if current_health <= 0.0:
		_die()

func _die() -> void:
	is_dead = true
	died.emit(exp_value, global_position)
	queue_free()
