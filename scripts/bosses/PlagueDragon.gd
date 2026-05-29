# 역병 용 (Plague Dragon) — 5분 등장
# 빠르고 독 공격. 돌진기로 플레이어를 기습하고 독 웅덩이를 남김
# 시각: 병든 초록 몸통, 날개, 큰 머리, 독 눈
extends CharacterBody2D

signal boss_health_changed(current, max_hp)
signal boss_died

const MAX_HP: float = 1400.0
const BASE_SPEED: float = 130.0
const CONTACT_DAMAGE: float = 20.0
const POISON_DPS: float = 6.0
const POISON_RADIUS: float = 110.0
const SPIT_DAMAGE: float = 22.0
const SPIT_POISON_DPS: float = 8.0
const SPIT_INTERVAL: float = 2.5
const DASH_SPEED: float = 620.0
const DASH_INTERVAL: float = 4.0
const DASH_DURATION: float = 0.38
const EXP_DROP: int = 350

var current_hp: float = MAX_HP
var player: Node2D = null
var game_scene: Node = null
var contact_timer: float = 0.0
var poison_tick_timer: float = 0.0
var spit_timer: float = 2.0
var dash_timer: float = 3.0
var is_dashing: bool = false
var dash_time_left: float = 0.0
var dash_direction: Vector2 = Vector2.ZERO
var is_dead: bool = false
var flap_timer: float = 0.0

func _ready() -> void:
	add_to_group("enemies")
	add_to_group("bosses")
	_build_visuals()
	_build_collision()
	set_collision_layer_value(2, true)
	set_collision_mask_value(1, true)

func _build_visuals() -> void:
	# Main body (elongated dragon body)
	var body = ColorRect.new()
	body.name = "Body"
	body.size = Vector2(80, 32)
	body.position = Vector2(-40, -16)
	body.color = Color(0.12, 0.32, 0.06)
	add_child(body)

	# Belly (lighter underside)
	var belly = ColorRect.new()
	belly.size = Vector2(56, 16)
	belly.position = Vector2(-28, 0)
	belly.color = Color(0.22, 0.44, 0.12)
	add_child(belly)

	# Head (larger block at front/right)
	var head = ColorRect.new()
	head.name = "Head"
	head.size = Vector2(32, 30)
	head.position = Vector2(32, -18)
	head.color = Color(0.16, 0.40, 0.08)
	add_child(head)

	# Snout
	var snout = ColorRect.new()
	snout.size = Vector2(16, 14)
	snout.position = Vector2(56, -12)
	snout.color = Color(0.14, 0.36, 0.07)
	add_child(snout)

	# Left wing (top)
	var lw = ColorRect.new()
	lw.name = "WingL"
	lw.size = Vector2(40, 22)
	lw.position = Vector2(-30, -34)
	lw.color = Color(0.18, 0.42, 0.09, 0.85)
	add_child(lw)

	# Right wing (bottom, mirrored slightly)
	var rw = ColorRect.new()
	rw.name = "WingR"
	rw.size = Vector2(40, 22)
	rw.position = Vector2(-30, 16)
	rw.color = Color(0.18, 0.42, 0.09, 0.85)
	add_child(rw)

	# Wing membrane detail lines (dark strips)
	for i in 3:
		var mem = ColorRect.new()
		mem.size = Vector2(3, 20)
		mem.position = Vector2(-24 + i * 12, -32)
		mem.color = Color(0.10, 0.28, 0.05)
		add_child(mem)

	# Eye (toxic yellow-green)
	var eye = ColorRect.new()
	eye.name = "Eye"
	eye.size = Vector2(10, 8)
	eye.position = Vector2(50, -14)
	eye.color = Color(0.6, 0.95, 0.05)
	add_child(eye)

	# Pupil
	var pupil = ColorRect.new()
	pupil.size = Vector2(4, 6)
	pupil.position = Vector2(53, -13)
	pupil.color = Color(0.05, 0.05, 0.05)
	add_child(pupil)

	# Tail tip
	var tail = ColorRect.new()
	tail.size = Vector2(20, 14)
	tail.position = Vector2(-58, -7)
	tail.color = Color(0.10, 0.28, 0.05)
	add_child(tail)

	var tail_tip = ColorRect.new()
	tail_tip.size = Vector2(10, 8)
	tail_tip.position = Vector2(-66, -4)
	tail_tip.color = Color(0.08, 0.22, 0.04)
	add_child(tail_tip)

	# HP bar
	var hb_bg = ColorRect.new()
	hb_bg.size = Vector2(84, 7)
	hb_bg.position = Vector2(-42, -28)
	hb_bg.color = Color(0.12, 0.12, 0.12)
	add_child(hb_bg)

	var hb = ColorRect.new()
	hb.name = "HPBar"
	hb.size = Vector2(84, 7)
	hb.position = Vector2(-42, -28)
	hb.color = Color(0.2, 0.7, 0.1)
	add_child(hb)

func _build_collision() -> void:
	var col = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(76, 28)
	col.shape = shape
	add_child(col)

func setup(p: Node2D, scene: Node) -> void:
	player = p
	game_scene = scene

func _physics_process(delta: float) -> void:
	if is_dead or player == null:
		return

	flap_timer += delta

	# Flap wings visually
	var flap = sin(flap_timer * 8.0) * 3.0
	var wl = get_node_or_null("WingL")
	var wr = get_node_or_null("WingR")
	if wl: wl.position.y = -34 + flap
	if wr: wr.position.y = 16 - flap

	# Face toward player
	var dir_to_player = player.global_position - global_position
	scale.x = 1.0 if dir_to_player.x >= 0 else -1.0

	if is_dashing:
		dash_time_left -= delta
		velocity = dash_direction * DASH_SPEED
		if dash_time_left <= 0.0:
			is_dashing = false
	else:
		var dir = dir_to_player.normalized()
		velocity = dir * BASE_SPEED
		move_and_slide()

		# Poison aura damage
		if dir_to_player.length() <= POISON_RADIUS:
			poison_tick_timer -= delta
			if poison_tick_timer <= 0.0:
				poison_tick_timer = 0.5
				player.take_damage(POISON_DPS * 0.5)

		# Contact
		if dir_to_player.length() < 30:
			contact_timer -= delta
			if contact_timer <= 0.0:
				contact_timer = 0.8
				player.take_damage(CONTACT_DAMAGE)

		# Spit
		spit_timer -= delta
		if spit_timer <= 0.0:
			spit_timer = SPIT_INTERVAL
			_spit_poison()

		# Dash
		dash_timer -= delta
		if dash_timer <= 0.0:
			dash_timer = DASH_INTERVAL
			_start_dash()

	if is_dashing:
		move_and_slide()

func _spit_poison() -> void:
	var dir = (player.global_position - global_position).normalized()
	var proj = CharacterBody2D.new()
	proj.set_script(load("res://scripts/bosses/PoisonSpit.gd"))
	proj.direction = dir
	proj.damage = SPIT_DAMAGE
	proj.poison_dps = SPIT_POISON_DPS
	proj.global_position = global_position + dir * 50
	game_scene.add_child(proj)

func _start_dash() -> void:
	var dir = (player.global_position - global_position).normalized()
	dash_direction = dir
	dash_time_left = DASH_DURATION
	is_dashing = true

	# Flash effect
	var body = get_node_or_null("Body")
	if body: body.color = Color(0.4, 0.9, 0.1)
	var t = get_tree().create_timer(DASH_DURATION + 0.1)
	t.timeout.connect(func():
		if is_instance_valid(self) and not is_dead:
			var b = get_node_or_null("Body")
			if b: b.color = Color(0.12, 0.32, 0.06)
	)
	# Leave poison pool at start position
	_spawn_poison_pool(global_position)

func _spawn_poison_pool(pos: Vector2) -> void:
	var pool = _PoisonPool.new()
	pool.player_ref = player
	pool.global_position = pos
	game_scene.add_child(pool)

func take_damage(amount: float) -> void:
	if is_dead:
		return
	current_hp -= amount
	current_hp = maxf(current_hp, 0.0)
	boss_health_changed.emit(current_hp, MAX_HP)
	var hb = get_node_or_null("HPBar")
	if hb:
		hb.size.x = 84.0 * (current_hp / MAX_HP)
	if current_hp <= 0.0:
		_die()

func _die() -> void:
	is_dead = true
	boss_died.emit()
	for i in 8:
		var gem = Area2D.new()
		gem.set_script(load("res://scripts/ExperienceGem.gd"))
		gem.global_position = global_position + Vector2(randf_range(-60, 60), randf_range(-40, 40))
		game_scene.add_child(gem)
		gem.setup(player, EXP_DROP / 8)
	queue_free()

# Poison pool left on ground
class _PoisonPool extends Node2D:
	var player_ref: Node = null
	var radius: float = 55.0
	var duration: float = 4.5
	var tick_timer: float = 0.0
	var alpha: float = 0.7

	func _process(delta: float) -> void:
		duration -= delta
		alpha = clampf(duration / 4.5 * 0.7, 0.0, 0.7)
		tick_timer -= delta
		if tick_timer <= 0.0:
			tick_timer = 0.4
			if player_ref != null and is_instance_valid(player_ref):
				var d = global_position.distance_to(player_ref.global_position)
				if d <= radius and player_ref.has_method("take_damage"):
					player_ref.take_damage(8.0 * 0.4)
		queue_redraw()
		if duration <= 0.0:
			queue_free()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, radius, Color(0.15, 0.55, 0.05, alpha))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(0.25, 0.75, 0.08, alpha + 0.15), 2.5)
