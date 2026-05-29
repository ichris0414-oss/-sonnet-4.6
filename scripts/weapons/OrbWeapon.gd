# 마법 구슬 (Magic Orb) — 플레이어 주위를 궤도 회전하며 적 접촉 시 데미지
# 색상: 황금빛  /  특징: 회전 궤도, 다수 구슬
extends WeaponBase

var orb_damage: float = 18.0
var orb_count: int = 1
var orbit_radius: float = 72.0
var orbit_speed: float = 2.0   # rad/s
var orb_size: float = 16.0
var angle_offset: float = 0.0
var orbs: Array = []
var hit_cooldowns: Dictionary = {}  # enemy → remaining cooldown

func _on_setup() -> void:
	_rebuild_orbs()

func _rebuild_orbs() -> void:
	for o in orbs:
		if is_instance_valid(o):
			o.queue_free()
	orbs.clear()
	for i in orb_count:
		var orb = _make_orb()
		game_scene.add_child(orb)
		orbs.append(orb)

func _make_orb() -> Node2D:
	var root = Node2D.new()

	# Outer glow
	var glow = ColorRect.new()
	glow.size = Vector2(orb_size + 8, orb_size + 8)
	glow.position = Vector2(-(orb_size + 8) * 0.5, -(orb_size + 8) * 0.5)
	glow.color = Color(1.0, 0.85, 0.1, 0.35)
	root.add_child(glow)

	# Core
	var core = ColorRect.new()
	core.size = Vector2(orb_size, orb_size)
	core.position = Vector2(-orb_size * 0.5, -orb_size * 0.5)
	core.color = Color(1.0, 0.88, 0.15)
	root.add_child(core)

	# Inner highlight
	var hl = ColorRect.new()
	hl.size = Vector2(orb_size * 0.45, orb_size * 0.45)
	hl.position = Vector2(-orb_size * 0.35, -orb_size * 0.35)
	hl.color = Color(1.0, 1.0, 0.7)
	root.add_child(hl)

	# Area2D for hit detection
	var area = Area2D.new()
	area.collision_layer = 0
	area.set_collision_mask_value(2, true)
	var col = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = orb_size * 0.55
	col.shape = shape
	area.add_child(col)
	area.body_entered.connect(func(body): _on_orb_hit(body))
	root.add_child(area)

	return root

func _physics_process(delta: float) -> void:
	if player == null:
		return
	angle_offset += orbit_speed * delta

	# Decay hit cooldowns
	for enemy in hit_cooldowns.keys():
		hit_cooldowns[enemy] -= delta
		if hit_cooldowns[enemy] <= 0.0:
			hit_cooldowns.erase(enemy)

	for i in orbs.size():
		var orb = orbs[i]
		if not is_instance_valid(orb):
			continue
		var angle = angle_offset + (TAU / orbs.size()) * i
		orb.global_position = player.global_position + Vector2(cos(angle), sin(angle)) * orbit_radius

func _on_orb_hit(body: Node) -> void:
	if not body.is_in_group("enemies"):
		return
	if body in hit_cooldowns:
		return
	body.take_damage(orb_damage)
	hit_cooldowns[body] = 0.45

func _on_upgrade() -> void:
	match weapon_level:
		2: orb_damage = 24.0; orbit_speed = 2.3
		3: orb_count = 2; orb_damage = 30.0; _rebuild_orbs()
		4: orb_damage = 38.0; orbit_radius = 88.0; orbit_speed = 2.7
		5: orb_count = 3; orb_damage = 46.0; orbit_speed = 3.0; _rebuild_orbs()

func get_weapon_name() -> String: return "마법 구슬"
func get_icon_color() -> Color: return Color(1.0, 0.85, 0.1)

func get_next_upgrade_desc() -> String:
	match weapon_level + 1:
		2: return "데미지 +6 / 속도 ↑"
		3: return "구슬 2개 / 데미지 +6"
		4: return "데미지 +8 / 범위 ↑"
		5: return "구슬 3개 / 데미지 +8"
	return "최대 레벨"
