class_name WeaponBase
extends Node2D

var weapon_level: int = 1
var max_level: int = 5
var player: CharacterBody2D = null
var game_scene: Node = null

func setup(p: CharacterBody2D, scene: Node) -> void:
	player = p
	game_scene = scene
	_on_setup()

func _on_setup() -> void:
	pass

func upgrade() -> void:
	if weapon_level < max_level:
		weapon_level += 1
		_on_upgrade()

func _on_upgrade() -> void:
	pass

func get_weapon_name() -> String:
	return "무기"

func get_next_upgrade_desc() -> String:
	if weapon_level >= max_level:
		return "최대 레벨"
	return "업그레이드"

func get_icon_color() -> Color:
	return Color.WHITE

func is_max_level() -> bool:
	return weapon_level >= max_level
