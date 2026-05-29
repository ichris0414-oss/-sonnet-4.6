# 피의 마녀 (Blood Witch) — 3분 등장
# 소환사 타입. 마법진으로 하수인을 소환하고 추적 혈구를 발사
# 시각: 혈적색 몸체, 뾰족한 마녀 모자, 지팡이, 주변 떠도는 혈방울
extends CharacterBody2D

signal boss_health_changed(current, max_hp)
signal boss_died

const MAX_HP: float = 650.0
const BASE_SPEED: float = 90.0
const CONTACT_DAMAGE: float = 15.0
const BOLT_DAMAGE: float = 18.0
const BOLT_SPEED: float = 280.0
const BOLT_COUNT: int = 3
const BOLT_INTERVAL: float = 3.0
const SUMMON_INTERVAL: float = 5.5
const EXP_DROP: int = 180

var current_hp: float = MAX_HP
var player: Node2D = null
var game_scene: Node = null
var bolt_timer: float = 2.0
var summon_timer: float = 3.5
var contact_timer: float = 0.0
var is_dead: bool = false
var orbit_angle: float = 0.0

# Blood drop visuals orbiting the witch
var blood_drops: Array = []

func _ready() -> void:
	add_to_group("enemies")
	add_to_group("bosses")
	_build_visuals()
	_build_collision()
	set_collision_layer_value(2, true)
	set_collision_mask_value(1, true)

func _build_visuals() -> void:
	# Body robe
	var robe = ColorRect.new()
	robe.size = Vector2(38, 50)
	robe.position = Vector2(-19, -18)
	robe.color = Color(0.55, 0.04, 0.10)
	add_child(robe)

	# Robe bottom flare (wider)
	var flare = ColorRect.new()
	flare.size = Vector2(50, 18)
	flare.position = Vector2(-25, 22)
	flare.color = Color(0.45, 0.03, 0.08)
	add_child(flare)

	# Hat brim
	var brim = ColorRect.new()
	brim.size = Vector2(52, 10)
	brim.position = Vector2(-26, -28)
	brim.color = Color(0.18, 0.02, 0.04)
	add_child(brim)

	# Hat cone
	var hat = ColorRect.new()
	hat.size = Vector2(26, 32)
	hat.position = Vector2(-13, -58)
	hat.color = Color(0.14, 0.02, 0.03)
	add_child(hat)

	# Hat tip
	var tip = ColorRect.new()
	tip.size = Vector2(10, 12)
	tip.position = Vector2(-5, -68)
	tip.color = Color(0.10, 0.01, 0.02)
	add_child(tip)

	# Staff
	var staff = ColorRect.new()
	staff.size = Vector2(6, 52)
	staff.position = Vector2(20, -40)
	staff.color = Color(0.45, 0.28, 0.08)
	add_child(staff)

	# Staff orb
	var orb = ColorRect.new()
	orb.size = Vector2(14, 14)
	orb.position = Vector2(16, -52)
	orb.color = Color(0.85, 0.08, 0.15)
	add_child(orb)

	# Eyes
	var le = ColorRect.new()
	le.size = Vector2(8, 5)
	le.position = Vector2(-10, -12)
	le.color = Color(0.95, 0.85, 0.1)
	add_child(le)

	var re = ColorRect.new()
	re.size = Vector2(8, 5)
	re.position = Vector2(2, -12)
	re.color = Color(0.95, 0.85, 0.1)
	add_child(re)

	# HP bar
	var hb_bg = ColorRect.new()
	hb_bg.size = Vector2(60, 6)
	hb_bg.position = Vector2(-30, -78)
	hb_bg.color = Color(0.15, 0.15, 0.15)
	add_child(hb_bg)

	var hb = ColorRect.new()
	hb.name = "HPBar"
	hb.size = Vector2(60, 6)
	hb.position = Vector2(-30, -78)
	hb.color = Color(0.85, 0.08, 0.15)
	add_child(hb)

	# Orbiting blood drops (created as children of game_scene later in setup)

func _build_collision() -> void:
	var col = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(36, 48)
	col.shape = shape
	add_child(col)

func setup(p: Node2D, scene: Node) -> void:
	player = p
	game_scene = scene
	_create_blood_drops()

func _create_blood_drops() -> void:
	for drop in blood_drops:
		if is_instance_valid(drop): drop.queue_free()
	blood_drops.clear()
	for i in 4:
		var drop = ColorRect.new()
		drop.size = Vector2(8, 10)
		drop.color = Color(0.75, 0.05, 0.1)
		game_scene.add_child(drop)
		blood_drops.append(drop)

func _physics_process(delta: float) -> void:
	if is_dead or player == null:
		return

	# Move toward player but keep some distance
	var dist = global_position.distance_to(player.global_position)
	if dist > 180:
		var dir = (player.global_position - global_position).normalized()
		velocity = dir * BASE_SPEED
	else:
		velocity = Vector2.ZERO
	move_and_slide()

	# Animate orbiting blood drops
	orbit_angle += delta * 1.8
	for i in blood_drops.size():
		var drop = blood_drops[i]
		if not is_instance_valid(drop):
			continue
		var a = orbit_angle + (TAU / blood_drops.size()) * i
		drop.global_position = global_position + Vector2(cos(a), sin(a)) * 52 - Vector2(4, 5)

	# Contact
	if dist < 24:
		contact_timer -= delta
		if contact_timer <= 0.0:
			contact_timer = 1.0
			player.take_damage(CONTACT_DAMAGE)

	# Blood bolt barrage
	bolt_timer -= delta
	if bolt_timer <= 0.0:
		bolt_timer = BOLT_INTERVAL
		_fire_bolts()

	# Summon minions
	summon_timer -= delta
	if summon_timer <= 0.0:
		summon_timer = SUMMON_INTERVAL
		_summon_minions()

func _fire_bolts() -> void:
	var dir_to_player = (player.global_position - global_position).normalized()
	for i in BOLT_COUNT:
		var angle_offset = deg_to_rad(-20.0 + i * 20.0)
		var dir = dir_to_player.rotated(angle_offset)

		var proj = CharacterBody2D.new()
		proj.set_script(load("res://scripts/weapons/WeaponProjectile.gd"))

		# Repurpose projectile as enemy bolt (damage player)
		proj.set_script(load("res://scripts/bosses/BloodBolt.gd"))
		proj.direction = dir
		proj.proj_speed = BOLT_SPEED
		proj.damage = BOLT_DAMAGE
		proj.global_position = global_position
		game_scene.add_child(proj)

func _summon_minions() -> void:
	for i in 3:
		var enemy = CharacterBody2D.new()
		enemy.set_script(load("res://scripts/Enemy.gd"))
		enemy.max_health = 35.0
		enemy.damage = 8.0
		enemy.base_speed = 95.0
		var angle = randf() * TAU
		enemy.global_position = global_position + Vector2(cos(angle), sin(angle)) * 80
		enemy.died.connect(game_scene._on_enemy_died)
		game_scene.add_child(enemy)
		enemy.setup(player)

func take_damage(amount: float) -> void:
	if is_dead:
		return
	current_hp -= amount
	current_hp = maxf(current_hp, 0.0)
	boss_health_changed.emit(current_hp, MAX_HP)
	var hb = get_node_or_null("HPBar")
	if hb:
		hb.size.x = 60.0 * (current_hp / MAX_HP)
	if current_hp <= 0.0:
		_die()

func _die() -> void:
	is_dead = true
	for drop in blood_drops:
		if is_instance_valid(drop): drop.queue_free()
	boss_died.emit()
	for i in 5:
		var gem = Area2D.new()
		gem.set_script(load("res://scripts/ExperienceGem.gd"))
		gem.global_position = global_position + Vector2(randf_range(-30, 30), randf_range(-30, 30))
		game_scene.add_child(gem)
		gem.setup(player, EXP_DROP / 5)
	queue_free()
