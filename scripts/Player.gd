extends CharacterBody2D

signal health_changed(current, max_health)
signal died

var speed: float = 200.0
var max_health: float = 100.0
var current_health: float
var hp_regen: float = 0.0
var is_dead: bool = false

var weapons: Array = []

func _ready() -> void:
	current_health = max_health
	set_collision_layer_value(1, true)
	set_collision_mask_value(2, true)

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_handle_movement()
	if hp_regen > 0.0 and current_health < max_health:
		heal(hp_regen * delta)

func _handle_movement() -> void:
	var dir = Vector2.ZERO
	if Input.is_action_pressed("ui_right"): dir.x += 1.0
	if Input.is_action_pressed("ui_left"):  dir.x -= 1.0
	if Input.is_action_pressed("ui_down"):  dir.y += 1.0
	if Input.is_action_pressed("ui_up"):    dir.y -= 1.0
	velocity = dir.normalized() * speed
	move_and_slide()

func take_damage(amount: float) -> void:
	if is_dead: return
	current_health -= amount
	health_changed.emit(current_health, max_health)
	if current_health <= 0.0:
		_die()

func heal(amount: float) -> void:
	current_health = minf(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)

func _die() -> void:
	is_dead = true
	died.emit()

func has_weapon(script_name: String) -> bool:
	for w in weapons:
		if is_instance_valid(w) and w.get_script().resource_path.get_file() == script_name:
			return true
	return false

func get_weapon(script_name: String):
	for w in weapons:
		if is_instance_valid(w) and w.get_script().resource_path.get_file() == script_name:
			return w
	return null

func add_weapon(script_path: String, scene: Node):
	var weapon = Node2D.new()
	weapon.set_script(load(script_path))
	add_child(weapon)
	weapon.setup(self, scene)
	weapons.append(weapon)
	return weapon

func apply_stat_upgrade(upg: Dictionary) -> void:
	match upg.type:
		"speed":
			speed += upg.value
		"max_health":
			max_health += upg.value
			current_health += upg.value
			health_changed.emit(current_health, max_health)
		"hp_regen":
			hp_regen += upg.value
