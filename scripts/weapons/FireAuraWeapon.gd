# 화염 오라 (Fire Aura) — 플레이어 주변 범위 내 모든 적에게 지속 데미지
# 색상: 주황/빨강  /  특징: 범위형, 무적권 클리어
extends WeaponBase

var aura_dps: float = 10.0
var aura_radius: float = 90.0
var tick_rate: float = 0.25   # damage tick every 0.25s
var tick_timer: float = 0.0
var pulse_timer: float = 0.0  # for visual pulsing

# Visual node drawn via _draw()
var visual: Node2D

func _on_setup() -> void:
	visual = Node2D.new()
	visual.set_script(null)
	visual.set_meta("aura_ref", self)
	# Use a custom draw script approach via a child Node2D
	var drawer = _AuraDrawer.new()
	drawer.aura_weapon = self
	visual.add_child(drawer)
	game_scene.add_child(visual)

func _physics_process(delta: float) -> void:
	if player == null:
		return

	# Keep visual on player
	if is_instance_valid(visual):
		visual.global_position = player.global_position

	pulse_timer += delta
	if is_instance_valid(visual) and visual.get_child_count() > 0:
		visual.get_child(0).queue_redraw()

	# Damage tick
	tick_timer -= delta
	if tick_timer <= 0.0:
		tick_timer = tick_rate
		_deal_tick_damage()

func _deal_tick_damage() -> void:
	var dmg_per_tick = aura_dps * tick_rate
	for body in get_tree().get_nodes_in_group("enemies"):
		var d = player.global_position.distance_to(body.global_position)
		if d <= aura_radius:
			body.take_damage(dmg_per_tick)

func _on_upgrade() -> void:
	match weapon_level:
		2: aura_dps = 14.0; aura_radius = 105.0
		3: aura_dps = 19.0; tick_rate = 0.2
		4: aura_dps = 25.0; aura_radius = 125.0
		5: aura_dps = 34.0; aura_radius = 150.0; tick_rate = 0.15

func get_weapon_name() -> String: return "화염 오라"
func get_icon_color() -> Color: return Color(1.0, 0.4, 0.0)

func get_next_upgrade_desc() -> String:
	match weapon_level + 1:
		2: return "DPS +4 / 범위 ↑"
		3: return "DPS +5 / 틱 속도 ↑"
		4: return "DPS +6 / 범위 ↑"
		5: return "DPS +9 / 범위 최대"
	return "최대 레벨"

# Inner class for drawing (must be at bottom of file)
class _AuraDrawer extends Node2D:
	var aura_weapon: WeaponBase = null

	func _draw() -> void:
		if aura_weapon == null:
			return
		var r = aura_weapon.aura_radius
		var pulse = sin(aura_weapon.pulse_timer * 3.5) * 0.08 + 0.92

		# Outer glow rings
		draw_circle(Vector2.ZERO, r * pulse, Color(1.0, 0.25, 0.0, 0.12))
		draw_circle(Vector2.ZERO, r * pulse * 0.85, Color(1.0, 0.4, 0.05, 0.12))
		draw_circle(Vector2.ZERO, r * pulse * 0.65, Color(1.0, 0.55, 0.1, 0.10))

		# Rim arc
		draw_arc(Vector2.ZERO, r * pulse, 0.0, TAU, 48, Color(1.0, 0.45, 0.0, 0.85), 2.5)
		draw_arc(Vector2.ZERO, r * pulse * 0.82, 0.0, TAU, 48, Color(1.0, 0.6, 0.1, 0.5), 1.5)
