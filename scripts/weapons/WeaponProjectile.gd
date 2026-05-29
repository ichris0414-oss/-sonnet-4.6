extends CharacterBody2D

# Set these before add_child
var direction: Vector2 = Vector2.RIGHT
var proj_speed: float = 380.0
var damage: float = 25.0
var pierce: int = 1
var slow_factor: float = 1.0
var slow_duration: float = 0.0
var lifetime: float = 2.5
var proj_color: Color = Color.WHITE
var proj_size: Vector2 = Vector2(14, 8)
var proj_rotation_deg: float = 0.0
var proj_shape: String = "rect"  # "rect", "cross", "diamond"

var hit_enemies: Array = []

func _ready() -> void:
	rotation_degrees = proj_rotation_deg
	_build_visual()
	_build_collision()

func _build_visual() -> void:
	if proj_shape == "cross":
		# Horizontal bar
		var h = ColorRect.new()
		h.size = Vector2(proj_size.x, proj_size.y * 0.35)
		h.position = Vector2(-proj_size.x * 0.5, -proj_size.y * 0.175)
		h.color = proj_color
		add_child(h)
		# Vertical bar
		var v = ColorRect.new()
		v.size = Vector2(proj_size.x * 0.35, proj_size.y)
		v.position = Vector2(-proj_size.x * 0.175, -proj_size.y * 0.5)
		v.color = proj_color
		add_child(v)
	elif proj_shape == "diamond":
		# Two rects that together look like a diamond when rotated
		var r = ColorRect.new()
		r.size = proj_size
		r.position = -proj_size * 0.5
		r.color = proj_color
		add_child(r)
		# Inner highlight
		var hl = ColorRect.new()
		var hs = proj_size * 0.5
		hl.size = hs
		hl.position = -hs * 0.5
		hl.color = proj_color.lightened(0.4)
		add_child(hl)
	else:
		var rect = ColorRect.new()
		rect.size = proj_size
		rect.position = -proj_size * 0.5
		rect.color = proj_color
		add_child(rect)
		# Bright core
		var core = ColorRect.new()
		core.size = proj_size * 0.5
		core.position = -proj_size * 0.25
		core.color = proj_color.lightened(0.5)
		add_child(core)

func _build_collision() -> void:
	var col = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = proj_size
	col.shape = shape
	add_child(col)
	set_collision_layer_value(3, true)
	set_collision_mask_value(2, true)

	var area = Area2D.new()
	area.collision_layer = 0
	area.set_collision_mask_value(2, true)
	var acol = CollisionShape2D.new()
	var ashape = RectangleShape2D.new()
	ashape.size = proj_size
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
	if not body.is_in_group("enemies") or body in hit_enemies:
		return
	hit_enemies.append(body)
	body.take_damage(damage)
	if slow_factor < 1.0 and body.has_method("apply_slow"):
		body.apply_slow(slow_factor, slow_duration)
	pierce -= 1
	if pierce <= 0:
		queue_free()
