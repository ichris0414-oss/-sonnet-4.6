extends Node2D

# ─── Weapon registry ─────────────────────────────────────────────────────────
const WEAPON_DEFS = [
	{
		"script": "res://scripts/weapons/OrbWeapon.gd",
		"file": "OrbWeapon.gd",
		"name": "마법 구슬",
		"color": Color(1.0, 0.85, 0.1),
		"unlock_desc": "황금 구슬이 궤도를 그리며 적을 타격합니다"
	},
	{
		"script": "res://scripts/weapons/CrossWeapon.gd",
		"file": "CrossWeapon.gd",
		"name": "성십자가",
		"color": Color(0.9, 0.9, 1.0),
		"unlock_desc": "4방향으로 빛의 십자를 발사합니다"
	},
	{
		"script": "res://scripts/weapons/IceShardWeapon.gd",
		"file": "IceShardWeapon.gd",
		"name": "얼음 파편",
		"color": Color(0.35, 0.8, 1.0),
		"unlock_desc": "관통하는 얼음 마름모로 적을 빙결시킵니다"
	},
	{
		"script": "res://scripts/weapons/LightningWeapon.gd",
		"file": "LightningWeapon.gd",
		"name": "번개",
		"color": Color(1.0, 0.95, 0.2),
		"unlock_desc": "번개가 연쇄하여 여러 적을 동시에 타격합니다"
	},
	{
		"script": "res://scripts/weapons/FireAuraWeapon.gd",
		"file": "FireAuraWeapon.gd",
		"name": "화염 오라",
		"color": Color(1.0, 0.4, 0.0),
		"unlock_desc": "주위를 불태워 범위 내 모든 적에게 지속 피해"
	},
]

const STAT_UPGRADES = [
	{"type": "speed",      "name": "질주",        "desc": "이동속도 +35",     "value": 35.0,  "color": Color(0.3, 0.95, 0.3)},
	{"type": "max_health", "name": "강인함",       "desc": "최대 체력 +35 / 즉시 회복", "value": 35.0, "color": Color(0.9, 0.3, 0.4)},
	{"type": "hp_regen",   "name": "생명 재생",    "desc": "초당 HP +2.5 재생", "value": 2.5,  "color": Color(0.25, 0.8, 0.45)},
]

# Boss spawn times (seconds)
const BOSS_SCHEDULE = [
	{"time": 60.0,  "script": "res://scripts/bosses/ShadowTitan.gd",  "name": "그림자 거인"},
	{"time": 180.0, "script": "res://scripts/bosses/BloodWitch.gd",   "name": "피의 마녀"},
	{"time": 300.0, "script": "res://scripts/bosses/PlagueDragon.gd", "name": "역병 용"},
]

# ─── State ────────────────────────────────────────────────────────────────────
var player: CharacterBody2D
var game_time: float = 0.0
var is_game_over: bool = false
var is_level_up_open: bool = false

var current_exp: int = 0
var current_level: int = 1
var exp_to_next: int = 20

var spawn_timer: float = 0.0
var spawn_interval: float = 1.5
var enemies_per_spawn: int = 1

var boss_schedule_index: int = 0
var active_boss = null

# UI refs
var hp_bar: ColorRect
var xp_bar: ColorRect
var level_label: Label
var timer_label: Label
var level_up_panel: Panel
var game_over_panel: Panel
var boss_bar_panel: Panel
var boss_bar_fill: ColorRect
var boss_name_label: Label
var warning_label: Label
var warning_timer: float = 0.0

var _upgrade_options: Array = []

# ─── Init ─────────────────────────────────────────────────────────────────────
func _ready() -> void:
	_create_player()
	_create_ui()
	# Start with Magic Orb
	player.add_weapon("res://scripts/weapons/OrbWeapon.gd", self)

func _create_player() -> void:
	player = CharacterBody2D.new()
	player.set_script(load("res://scripts/Player.gd"))
	player.global_position = Vector2(640, 360)

	# Visual body (blue knight)
	var body = ColorRect.new()
	body.size = Vector2(28, 32)
	body.position = Vector2(-14, -16)
	body.color = Color(0.2, 0.45, 0.9)
	player.add_child(body)

	var chest = ColorRect.new()
	chest.size = Vector2(20, 14)
	chest.position = Vector2(-10, -8)
	chest.color = Color(0.3, 0.6, 1.0)
	player.add_child(chest)

	# Eyes
	var le = ColorRect.new()
	le.size = Vector2(5, 4)
	le.position = Vector2(-8, -12)
	le.color = Color(0.9, 0.95, 1.0)
	player.add_child(le)

	var re = ColorRect.new()
	re.size = Vector2(5, 4)
	re.position = Vector2(3, -12)
	re.color = Color(0.9, 0.95, 1.0)
	player.add_child(re)

	# Collision
	var col = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(22, 28)
	col.shape = shape
	player.add_child(col)
	player.set_collision_layer_value(1, true)
	player.set_collision_mask_value(2, true)

	# Smooth-follow camera
	var cam = Camera2D.new()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 6.0
	cam.zoom = Vector2(1.1, 1.1)
	player.add_child(cam)

	player.health_changed.connect(_on_player_health_changed)
	player.died.connect(_on_player_died)
	add_child(player)

# ─── UI ───────────────────────────────────────────────────────────────────────
func _create_ui() -> void:
	var canvas = CanvasLayer.new()
	canvas.name = "UI"
	add_child(canvas)

	# ── HP bar ──
	var hp_bg = ColorRect.new()
	hp_bg.size = Vector2(280, 18)
	hp_bg.position = Vector2(18, 18)
	hp_bg.color = Color(0.18, 0.18, 0.18)
	canvas.add_child(hp_bg)

	hp_bar = ColorRect.new()
	hp_bar.size = Vector2(280, 18)
	hp_bar.position = Vector2(18, 18)
	hp_bar.color = Color(0.9, 0.18, 0.18)
	canvas.add_child(hp_bar)

	var hp_lbl = Label.new()
	hp_lbl.text = "HP"
	hp_lbl.position = Vector2(20, 2)
	hp_lbl.add_theme_font_size_override("font_size", 12)
	hp_lbl.add_theme_color_override("font_color", Color.WHITE)
	canvas.add_child(hp_lbl)

	# ── XP bar ──
	var xp_bg = ColorRect.new()
	xp_bg.size = Vector2(280, 10)
	xp_bg.position = Vector2(18, 42)
	xp_bg.color = Color(0.08, 0.08, 0.28)
	canvas.add_child(xp_bg)

	xp_bar = ColorRect.new()
	xp_bar.size = Vector2(0, 10)
	xp_bar.position = Vector2(18, 42)
	xp_bar.color = Color(0.25, 0.65, 1.0)
	canvas.add_child(xp_bar)

	level_label = Label.new()
	level_label.text = "Lv.1"
	level_label.position = Vector2(304, 36)
	level_label.add_theme_font_size_override("font_size", 14)
	level_label.add_theme_color_override("font_color", Color(0.8, 0.9, 1.0))
	canvas.add_child(level_label)

	# ── Timer ──
	timer_label = Label.new()
	timer_label.text = "00:00"
	timer_label.position = Vector2(595, 12)
	timer_label.add_theme_font_size_override("font_size", 26)
	timer_label.add_theme_color_override("font_color", Color.WHITE)
	canvas.add_child(timer_label)

	# ── Boss HP bar (hidden until boss appears) ──
	boss_bar_panel = Panel.new()
	boss_bar_panel.size = Vector2(500, 48)
	boss_bar_panel.position = Vector2(390, 650)
	boss_bar_panel.visible = false
	canvas.add_child(boss_bar_panel)

	boss_name_label = Label.new()
	boss_name_label.position = Vector2(10, 4)
	boss_name_label.add_theme_font_size_override("font_size", 13)
	boss_name_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.1))
	boss_bar_panel.add_child(boss_name_label)

	var boss_bg = ColorRect.new()
	boss_bg.size = Vector2(480, 14)
	boss_bg.position = Vector2(10, 26)
	boss_bg.color = Color(0.18, 0.18, 0.18)
	boss_bar_panel.add_child(boss_bg)

	boss_bar_fill = ColorRect.new()
	boss_bar_fill.size = Vector2(480, 14)
	boss_bar_fill.position = Vector2(10, 26)
	boss_bar_fill.color = Color(0.8, 0.15, 0.8)
	boss_bar_panel.add_child(boss_bar_fill)

	# ── Boss warning label ──
	warning_label = Label.new()
	warning_label.text = ""
	warning_label.position = Vector2(350, 120)
	warning_label.add_theme_font_size_override("font_size", 28)
	warning_label.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2))
	warning_label.visible = false
	canvas.add_child(warning_label)

	# ── Level-up panel ──
	level_up_panel = _build_level_up_panel()
	level_up_panel.visible = false
	canvas.add_child(level_up_panel)

	# ── Game-over panel ──
	game_over_panel = _build_game_over_panel()
	game_over_panel.visible = false
	canvas.add_child(game_over_panel)

func _build_level_up_panel() -> Panel:
	var panel = Panel.new()
	panel.size = Vector2(740, 260)
	panel.position = Vector2(270, 230)

	var title = Label.new()
	title.text = "✦  레벨 업!  ✦  업그레이드를 선택하세요"
	title.position = Vector2(180, 14)
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(1.0, 0.9, 0.3))
	panel.add_child(title)

	for i in 3:
		var btn = Button.new()
		btn.name = "Btn%d" % i
		btn.size = Vector2(218, 188)
		btn.position = Vector2(16 + i * 236, 50)
		btn.pressed.connect(_on_upgrade_chosen.bind(i))
		panel.add_child(btn)

	return panel

func _build_game_over_panel() -> Panel:
	var panel = Panel.new()
	panel.size = Vector2(380, 200)
	panel.position = Vector2(450, 260)

	var lbl = Label.new()
	lbl.text = "게임 오버"
	lbl.position = Vector2(100, 44)
	lbl.add_theme_font_size_override("font_size", 36)
	lbl.add_theme_color_override("font_color", Color(0.9, 0.15, 0.15))
	panel.add_child(lbl)

	var sub = Label.new()
	sub.name = "TimeSub"
	sub.text = ""
	sub.position = Vector2(100, 90)
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	panel.add_child(sub)

	var restart = Button.new()
	restart.text = "다시 시작"
	restart.size = Vector2(160, 46)
	restart.position = Vector2(110, 130)
	restart.pressed.connect(func(): get_tree().reload_current_scene())
	panel.add_child(restart)

	return panel

# ─── Main loop ────────────────────────────────────────────────────────────────
func _process(delta: float) -> void:
	if is_game_over or is_level_up_open:
		return

	game_time += delta
	_update_timer_label()
	_handle_enemy_spawn(delta)
	_handle_boss_schedule()
	_handle_warning(delta)

func _update_timer_label() -> void:
	var m = int(game_time) / 60
	var s = int(game_time) % 60
	timer_label.text = "%02d:%02d" % [m, s]

# ─── Enemy spawning ────────────────────────────────────────────────────────────
func _handle_enemy_spawn(delta: float) -> void:
	spawn_timer -= delta
	if spawn_timer > 0.0:
		return
	var t = game_time
	spawn_interval = maxf(0.35, 1.5 - t * 0.008)
	enemies_per_spawn = 1 + int(t / 25.0)
	spawn_timer = spawn_interval
	for _i in enemies_per_spawn:
		_spawn_enemy()

func _spawn_enemy() -> void:
	var enemy = CharacterBody2D.new()
	enemy.set_script(load("res://scripts/Enemy.gd"))
	var scale_f = 1.0 + game_time / 55.0
	enemy.max_health  = 28.0 * scale_f
	enemy.damage      = 8.0 * scale_f
	enemy.base_speed  = 72.0 + game_time * 0.25
	enemy.exp_value   = maxi(4, int(4 * scale_f))
	# Spawn off-screen ring
	var angle = randf() * TAU
	var dist  = randf_range(480, 640)
	enemy.global_position = player.global_position + Vector2(cos(angle), sin(angle)) * dist
	enemy.died.connect(_on_enemy_died)
	add_child(enemy)
	enemy.setup(player)

# ─── Boss schedule ─────────────────────────────────────────────────────────────
func _handle_boss_schedule() -> void:
	if boss_schedule_index >= BOSS_SCHEDULE.size():
		return
	var next = BOSS_SCHEDULE[boss_schedule_index]
	if game_time >= next.time:
		boss_schedule_index += 1
		_spawn_boss(next)

func _spawn_boss(def: Dictionary) -> void:
	var boss = CharacterBody2D.new()
	boss.set_script(load(def.script))
	var angle = randf() * TAU
	boss.global_position = player.global_position + Vector2(cos(angle), sin(angle)) * 560
	boss.died.connect(_on_active_boss_died)
	boss.boss_health_changed.connect(_on_boss_health_changed)
	add_child(boss)
	boss.setup(player, self)
	active_boss = boss

	# Show boss bar
	boss_name_label.text = "⚠  BOSS — " + def.name
	boss_bar_fill.size.x = 480
	boss_bar_panel.visible = true

	# Warning flash
	warning_label.text = "⚠  " + def.name + "  출현!  ⚠"
	warning_label.visible = true
	warning_timer = 3.5

func _handle_warning(delta: float) -> void:
	if warning_timer > 0.0:
		warning_timer -= delta
		var blink = (int(warning_timer * 4) % 2) == 0
		warning_label.visible = blink
		if warning_timer <= 0.0:
			warning_label.visible = false

func _on_boss_health_changed(current: float, max_hp: float) -> void:
	boss_bar_fill.size.x = 480.0 * maxf(0.0, current / max_hp)

func _on_active_boss_died() -> void:
	active_boss = null
	boss_bar_panel.visible = false

# ─── XP / Level ───────────────────────────────────────────────────────────────
func collect_exp(amount: int) -> void:
	current_exp += amount
	while current_exp >= exp_to_next:
		current_exp -= exp_to_next
		current_level += 1
		exp_to_next = int(exp_to_next * 1.38)
		level_label.text = "Lv.%d" % current_level
		_show_level_up()
		break   # handle one level at a time, re-triggers next frame if surplus
	_update_xp_bar()

func _update_xp_bar() -> void:
	xp_bar.size.x = 280.0 * (float(current_exp) / float(exp_to_next))

func _on_enemy_died(exp_val: int, pos: Vector2) -> void:
	_spawn_gem(exp_val, pos)

func _spawn_gem(exp_val: int, pos: Vector2) -> void:
	var gem = Area2D.new()
	gem.set_script(load("res://scripts/ExperienceGem.gd"))
	gem.global_position = pos
	add_child(gem)
	gem.setup(player, exp_val)

# ─── Level-up panel ───────────────────────────────────────────────────────────
func _show_level_up() -> void:
	is_level_up_open = true
	_upgrade_options = _build_upgrade_pool()
	_upgrade_options.shuffle()
	_upgrade_options = _upgrade_options.slice(0, 3)

	for i in 3:
		var btn = level_up_panel.get_node("Btn%d" % i)
		var opt = _upgrade_options[i]
		var top = "[NEW] " if opt.get("is_new", false) else ""
		var lv_str = ""
		if opt.has("weapon_file"):
			if not opt.is_new:
				var w = player.get_weapon(opt.weapon_file)
				lv_str = "\nLv.%d  →  Lv.%d" % [w.weapon_level, w.weapon_level + 1] if w else ""
		btn.text = "%s%s%s\n\n%s" % [top, opt.name, lv_str, opt.desc]
		var style = StyleBoxFlat.new()
		style.bg_color = opt.color.darkened(0.55)
		style.border_color = opt.color
		for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
			style.set_border_width(side, 2)
		style.corner_radius_top_left    = 6
		style.corner_radius_top_right   = 6
		style.corner_radius_bottom_left = 6
		style.corner_radius_bottom_right = 6
		btn.add_theme_stylebox_override("normal", style)

	level_up_panel.visible = true

func _build_upgrade_pool() -> Array:
	var pool: Array = []

	for def in WEAPON_DEFS:
		if not player.has_weapon(def.file):
			pool.append({
				"name": "【신규】" + def.name,
				"desc": def.unlock_desc,
				"color": def.color,
				"weapon_file": def.file,
				"weapon_script": def.script,
				"is_new": true,
			})
		else:
			var w = player.get_weapon(def.file)
			if w and not w.is_max_level():
				pool.append({
					"name": def.name + " 강화",
					"desc": w.get_next_upgrade_desc(),
					"color": def.color,
					"weapon_file": def.file,
					"weapon_script": def.script,
					"is_new": false,
				})

	for stat in STAT_UPGRADES:
		pool.append({
			"name": stat.name,
			"desc": stat.desc,
			"color": stat.color,
			"stat_type": stat.type,
			"stat_value": stat.value,
		})

	if pool.size() < 3:
		# Fallback: heal
		pool.append({
			"name": "응급 회복",
			"desc": "즉시 HP +40 회복",
			"color": Color(0.9, 0.3, 0.4),
			"stat_type": "heal",
			"stat_value": 40.0,
		})
	return pool

func _on_upgrade_chosen(index: int) -> void:
	var opt = _upgrade_options[index]

	if opt.has("weapon_file"):
		if opt.is_new:
			player.add_weapon(opt.weapon_script, self)
		else:
			var w = player.get_weapon(opt.weapon_file)
			if w:
				w.upgrade()
	elif opt.has("stat_type"):
		if opt.stat_type == "heal":
			player.heal(opt.stat_value)
		else:
			player.apply_stat_upgrade({"type": opt.stat_type, "value": opt.stat_value})

	level_up_panel.visible = false
	is_level_up_open = false

	# If surplus XP, level up again
	if current_exp >= exp_to_next:
		collect_exp(0)

# ─── Player signals ────────────────────────────────────────────────────────────
func _on_player_health_changed(current: float, max_hp: float) -> void:
	hp_bar.size.x = 280.0 * maxf(0.0, current / max_hp)

func _on_player_died() -> void:
	is_game_over = true
	var sub = game_over_panel.get_node_or_null("TimeSub")
	if sub:
		var m = int(game_time) / 60
		var s = int(game_time) % 60
		sub.text = "생존 시간: %02d:%02d   /   레벨: %d" % [m, s, current_level]
	game_over_panel.visible = true
