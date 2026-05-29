# 그림자 거인 (Shadow Titan) — 1분 등장
# 거대한 암흑 기사. 느리지만 강력한 충격파 스킬 보유
# 시각: 짙은 보라+검정 몸체, 붉은 눈, 어깨 갑옷, 뿔
extends CharacterBody2D

signal boss_health_changed(current, max_hp)
signal boss_died

const MAX_HP: float = 900.0
const BASE_SPEED: float = 55.0
const CONTACT_DAMAGE: float = 22.0
const SHOCKWAVE_DAMAGE: float = 35.0
const SHOCKWAVE_RADIUS: float = 160.0
const SHOCKWAVE_INTERVAL: float = 5.0
const EXP_DROP: int = 220

var current_hp: float = MAX_HP
var speed: float = BASE_SPEED
var player: Node2D = null
var game_scene: Node = null
var shockwave_timer: float = 3.0
var contact_timer: float = 0.0
var is_dead: bool = false
var enraged: bool = false
var wave_visual_timer: float = 0.0

func _ready() -> void:
	add_to_group("enemies")
	add_to_group("bosses")
	_build_visuals()
	_build_collision()
	set_collision_layer_value(2, true)
	set_collision_mask_value(1, true)

func _build_visuals() -> void:
	# Body (64×68)
	var body = ColorRect.new()
	body.name = "Body"
	body.size = Vector2(64, 68)
	body.position = Vector2(-32, -34)
	body.color = Color(0.12, 0.04, 0.22)
	add_child(body)

	# Chest armor
	var chest = ColorRect.new()
	chest.size = Vector2(44, 30)
	chest.position = Vector2(-22, -10)
	chest.color = Color(0.22, 0.05, 0.38)
	add_child(chest)

	# Left shoulder pad
	var ls = ColorRect.new()
	ls.size = Vector2(22, 14)
	ls.position = Vector2(-38, -18)
	ls.color = Color(0.28, 0.06, 0.44)
	add_child(ls)

	# Right shoulder pad
	var rs = ColorRect.new()
	rs.size = Vector2(22, 14)
	rs.position = Vector2(16, -18)
	rs.color = Color(0.28, 0.06, 0.44)
	add_child(rs)

	# Left horn
	var lh = ColorRect.new()
	lh.size = Vector2(9, 22)
	lh.position = Vector2(-20, -54)
	lh.color = Color(0.42, 0.08, 0.55)
	add_child(lh)

	# Right horn
	var rh = ColorRect.new()
	rh.size = Vector2(9, 22)
	rh.position = Vector2(11, -54)
	rh.color = Color(0.42, 0.08, 0.55)
	add_child(rh)

	# Left eye (glowing red)
	var le = ColorRect.new()
	le.name = "EyeL"
	le.size = Vector2(11, 7)
	le.position = Vector2(-16, -18)
	le.color = Color(0.95, 0.05, 0.05)
	add_child(le)

	# Right eye
	var re = ColorRect.new()
	re.name = "EyeR"
	re.size = Vector2(11, 7)
	re.position = Vector2(5, -18)
	re.color = Color(0.95, 0.05, 0.05)
	add_child(re)

	# HP bar bg
	var hb_bg = ColorRect.new()
	hb_bg.size = Vector2(70, 6)
	hb_bg.position = Vector2(-35, -62)
	hb_bg.color = Color(0.15, 0.15, 0.15)
	add_child(hb_bg)

	var hb = ColorRect.new()
	hb.name = "HPBar"
	hb.size = Vector2(70, 6)
	hb.position = Vector2(-35, -62)
	hb.color = Color(0.6, 0.05, 0.7)
	add_child(hb)

func _build_collision() -> void:
	var col = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(60, 64)
	col.shape = shape
	add_child(col)

func setup(p: Node2D, scene: Node) -> void:
	player = p
	game_scene = scene

func _physics_process(delta: float) -> void:
	if is_dead or player == null:
		return

	# Movement
	var dir = (player.global_position - global_position).normalized()
	velocity = dir * speed
	move_and_slide()

	# Eye pulsing when enraged
	_pulse_eyes(delta)

	# Contact damage
	if global_position.distance_to(player.global_position) < 36:
		contact_timer -= delta
		if contact_timer <= 0.0:
			contact_timer = 0.9
			player.take_damage(CONTACT_DAMAGE)

	# Shockwave ability
	shockwave_timer -= delta
	if shockwave_timer <= 0.0:
		shockwave_timer = SHOCKWAVE_INTERVAL
		_do_shockwave()

	# Enrage at 50% HP
	if not enraged and current_hp < MAX_HP * 0.5:
		enraged = true
		speed = 90.0
		var body = get_node_or_null("Body")
		if body:
			body.color = Color(0.22, 0.0, 0.38)

func _pulse_eyes(delta: float) -> void:
	if enraged:
		var t = sin(Time.get_ticks_msec() * 0.008) * 0.5 + 0.5
		var c = Color(0.95, 0.05, 0.05).lerp(Color(1.0, 0.5, 0.0), t)
		for eye_name in ["EyeL", "EyeR"]:
			var eye = get_node_or_null(eye_name)
			if eye: eye.color = c

func _do_shockwave() -> void:
	# Damage if player is in range
	if global_position.distance_to(player.global_position) <= SHOCKWAVE_RADIUS:
		player.take_damage(SHOCKWAVE_DAMAGE)

	# Visual shockwave ring
	var ring = _ShockwaveVisual.new()
	ring.global_position = global_position
	ring.max_radius = SHOCKWAVE_RADIUS
	game_scene.add_child(ring)

func take_damage(amount: float) -> void:
	if is_dead:
		return
	current_hp -= amount
	current_hp = maxf(current_hp, 0.0)
	boss_health_changed.emit(current_hp, MAX_HP)
	var hb = get_node_or_null("HPBar")
	if hb:
		hb.size.x = 70.0 * (current_hp / MAX_HP)
	if current_hp <= 0.0:
		_die()

func _die() -> void:
	is_dead = true
	boss_died.emit()
	if game_scene and game_scene.has_method("collect_exp"):
		for i in 6:
			var gem = Area2D.new()
			gem.set_script(load("res://scripts/ExperienceGem.gd"))
			gem.global_position = global_position + Vector2(randf_range(-40, 40), randf_range(-40, 40))
			game_scene.add_child(gem)
			gem.setup(player, EXP_DROP / 6)
	queue_free()

# Inner shockwave visual
class _ShockwaveVisual extends Node2D:
	var max_radius: float = 160.0
	var current_radius: float = 10.0
	var alpha: float = 1.0

	func _process(delta: float) -> void:
		current_radius += max_radius * delta * 2.5
		alpha -= delta * 2.8
		queue_redraw()
		if alpha <= 0.0:
			queue_free()

	func _draw() -> void:
		draw_arc(Vector2.ZERO, current_radius, 0.0, TAU, 36,
			Color(0.7, 0.1, 0.9, clampf(alpha, 0.0, 1.0)), 4.0)
		draw_arc(Vector2.ZERO, current_radius * 0.75, 0.0, TAU, 36,
			Color(0.5, 0.05, 0.7, clampf(alpha * 0.6, 0.0, 1.0)), 2.0)
