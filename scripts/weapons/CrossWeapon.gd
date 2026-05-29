# 성십자가 (Holy Cross) — 4방향(→업 8방향) 십자 투사체 발사
# 색상: 흰색/은색  /  특징: 광역 커버, 높은 단발 데미지
extends WeaponBase

var cross_damage: float = 28.0
var fire_rate: float = 0.9      # shots per second
var proj_speed: float = 340.0
var proj_size: Vector2 = Vector2(18, 7)
var fire_timer: float = 0.0
var eight_dir: bool = false

func _on_setup() -> void:
	fire_timer = 0.5

func _physics_process(delta: float) -> void:
	if player == null:
		return
	fire_timer -= delta
	if fire_timer <= 0.0:
		fire_timer = 1.0 / fire_rate
		_fire()

func _fire() -> void:
	var directions: Array
	if eight_dir:
		directions = [
			Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN,
			Vector2(1, 1).normalized(), Vector2(-1, 1).normalized(),
			Vector2(1, -1).normalized(), Vector2(-1, -1).normalized()
		]
	else:
		directions = [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]

	for dir in directions:
		_spawn_proj(dir)

func _spawn_proj(dir: Vector2) -> void:
	var proj = CharacterBody2D.new()
	proj.set_script(load("res://scripts/weapons/WeaponProjectile.gd"))
	proj.direction = dir
	proj.proj_speed = proj_speed
	proj.damage = cross_damage
	proj.pierce = 2
	proj.proj_color = Color(0.95, 0.95, 1.0)
	proj.proj_size = proj_size
	proj.proj_shape = "cross"
	proj.lifetime = 1.8
	proj.global_position = player.global_position
	game_scene.add_child(proj)

func _on_upgrade() -> void:
	match weapon_level:
		2: cross_damage = 36.0; fire_rate = 1.1
		3: cross_damage = 44.0; proj_speed = 380.0; proj_size = Vector2(20, 8)
		4: eight_dir = true; cross_damage = 50.0
		5: cross_damage = 62.0; fire_rate = 1.4; proj_size = Vector2(24, 9)

func get_weapon_name() -> String: return "성십자가"
func get_icon_color() -> Color: return Color(0.9, 0.9, 1.0)

func get_next_upgrade_desc() -> String:
	match weapon_level + 1:
		2: return "데미지 +8 / 발사속도 ↑"
		3: return "데미지 +8 / 투사체 크기 ↑"
		4: return "8방향 발사 해금"
		5: return "데미지 +12 / 발사속도 ↑"
	return "최대 레벨"
