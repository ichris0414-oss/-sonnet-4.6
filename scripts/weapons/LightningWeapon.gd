# 번개 (Chain Lightning) — 무작위 적 1명 타격 후 주변 적에게 연쇄
# 색상: 전기 노란색/흰색  /  특징: 즉발 광역 데미지, 시각적 번개 효과
extends WeaponBase

var base_damage: float = 35.0
var chain_count: int = 2       # additional enemies to chain to
var chain_range: float = 180.0
var detect_range: float = 550.0
var fire_rate: float = 0.85
var fire_timer: float = 0.0

func _on_setup() -> void:
	fire_timer = 0.6

func _physics_process(delta: float) -> void:
	if player == null:
		return
	fire_timer -= delta
	if fire_timer <= 0.0:
		fire_timer = 1.0 / fire_rate
		_strike()

func _strike() -> void:
	var all_enemies: Array = get_tree().get_nodes_in_group("enemies")
	if all_enemies.is_empty():
		return

	# Pick a random enemy within range
	var in_range: Array = []
	for e in all_enemies:
		if player.global_position.distance_to(e.global_position) <= detect_range:
			in_range.append(e)
	if in_range.is_empty():
		return

	var first = in_range[randi() % in_range.size()]
	var hit_list: Array = [first]
	first.take_damage(base_damage)
	_draw_bolt(player.global_position, first.global_position, Color(1.0, 0.95, 0.3, 1.0))

	# Chain
	var last_pos = first.global_position
	for _i in chain_count:
		var next = _find_chain_target(last_pos, hit_list)
		if next == null:
			break
		hit_list.append(next)
		next.take_damage(base_damage * 0.7)
		_draw_bolt(last_pos, next.global_position, Color(0.8, 0.95, 1.0, 0.9))
		last_pos = next.global_position

func _find_chain_target(from_pos: Vector2, excluded: Array) -> Node:
	var best = null
	var best_dist = chain_range
	for e in get_tree().get_nodes_in_group("enemies"):
		if e in excluded:
			continue
		var d = from_pos.distance_to(e.global_position)
		if d < best_dist:
			best_dist = d
			best = e
	return best

func _draw_bolt(from: Vector2, to: Vector2, col: Color) -> void:
	var line = Line2D.new()
	line.width = 3.0
	line.default_color = col
	# Zigzag: 3 intermediate noisy points
	line.add_point(from)
	for k in 3:
		var t = (k + 1.0) / 4.0
		var mid = from.lerp(to, t) + Vector2(randf_range(-18, 18), randf_range(-18, 18))
		line.add_point(mid)
	line.add_point(to)
	game_scene.add_child(line)

	# Flash node at target
	var flash = ColorRect.new()
	flash.size = Vector2(12, 12)
	flash.position = to - Vector2(6, 6)
	flash.color = Color(1.0, 1.0, 0.7, 0.9)
	game_scene.add_child(flash)

	# Auto-remove after 0.15s
	var t = get_tree().create_timer(0.15)
	t.timeout.connect(func():
		if is_instance_valid(line): line.queue_free()
		if is_instance_valid(flash): flash.queue_free()
	)

func _on_upgrade() -> void:
	match weapon_level:
		2: base_damage = 44.0; fire_rate = 1.0
		3: chain_count = 3; base_damage = 52.0
		4: base_damage = 62.0; chain_range = 220.0; fire_rate = 1.2
		5: chain_count = 5; base_damage = 75.0; detect_range = 650.0

func get_weapon_name() -> String: return "번개"
func get_icon_color() -> Color: return Color(1.0, 0.95, 0.2)

func get_next_upgrade_desc() -> String:
	match weapon_level + 1:
		2: return "데미지 +9 / 발사속도 ↑"
		3: return "연쇄 3개 / 데미지 +8"
		4: return "데미지 +10 / 연쇄범위 ↑"
		5: return "연쇄 5개 / 데미지 +13"
	return "최대 레벨"
