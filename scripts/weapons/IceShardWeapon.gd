# 얼음 파편 (Ice Shard) — 가장 가까운 적을 향해 관통+슬로우 마름모꼴 파편 발사
# 색상: 청록/하늘색  /  특징: 관통, 이동속도 감소 디버프
extends WeaponBase

var shard_damage: float = 22.0
var fire_rate: float = 1.3
var proj_speed: float = 420.0
var pierce_count: int = 2
var slow_factor: float = 0.45
var slow_duration: float = 2.2
var shard_count: int = 1         # spread shards at higher level
var spread_angle: float = 15.0   # degrees between shards when count > 1
var fire_timer: float = 0.0
var detect_range: float = 500.0

func _on_setup() -> void:
	fire_timer = 0.3

func _physics_process(delta: float) -> void:
	if player == null:
		return
	fire_timer -= delta
	if fire_timer <= 0.0:
		fire_timer = 1.0 / fire_rate
		_fire()

func _fire() -> void:
	var target = _nearest_enemy()
	var base_dir: Vector2
	if target != null:
		base_dir = (target.global_position - player.global_position).normalized()
	else:
		base_dir = Vector2.RIGHT

	if shard_count == 1:
		_spawn_shard(base_dir)
	else:
		var half = (shard_count - 1) * spread_angle * 0.5
		for i in shard_count:
			var angle_deg = -half + i * spread_angle
			_spawn_shard(base_dir.rotated(deg_to_rad(angle_deg)))

func _spawn_shard(dir: Vector2) -> void:
	var proj = CharacterBody2D.new()
	proj.set_script(load("res://scripts/weapons/WeaponProjectile.gd"))
	proj.direction = dir
	proj.proj_speed = proj_speed
	proj.damage = shard_damage
	proj.pierce = pierce_count
	proj.slow_factor = slow_factor
	proj.slow_duration = slow_duration
	proj.proj_color = Color(0.35, 0.8, 1.0)
	proj.proj_size = Vector2(14, 14)
	proj.proj_shape = "diamond"
	proj.proj_rotation_deg = 45.0
	proj.lifetime = 2.0
	proj.global_position = player.global_position
	game_scene.add_child(proj)

func _nearest_enemy() -> Node:
	var best = null
	var best_dist = detect_range
	for body in get_tree().get_nodes_in_group("enemies"):
		var d = player.global_position.distance_to(body.global_position)
		if d < best_dist:
			best_dist = d
			best = body
	return best

func _on_upgrade() -> void:
	match weapon_level:
		2: shard_damage = 30.0; fire_rate = 1.5; slow_duration = 2.6
		3: pierce_count = 3; shard_damage = 36.0; slow_factor = 0.38
		4: shard_count = 2; shard_damage = 42.0; fire_rate = 1.7
		5: shard_count = 3; shard_damage = 50.0; slow_factor = 0.3; slow_duration = 3.0

func get_weapon_name() -> String: return "얼음 파편"
func get_icon_color() -> Color: return Color(0.35, 0.8, 1.0)

func get_next_upgrade_desc() -> String:
	match weapon_level + 1:
		2: return "데미지 +8 / 슬로우 시간 ↑"
		3: return "관통 3개 / 슬로우 강화"
		4: return "2방향 동시 발사"
		5: return "3방향 / 슬로우 70%"
	return "최대 레벨"
