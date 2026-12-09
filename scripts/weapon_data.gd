class_name WeaponData
extends Resource

## Defines weapon stats that dynamically control the player's MapleStory wielding stance,
## random swing/stab animations and damage multipliers, swing-matched hitboxes,
## attack speed, ranged projectiles, ammo consumption, and 1H/2H shield compatibility.

@export var weapon_name: String = "Bare Fists"
@export var weapon_category: String = "Unarmed"
@export_multiline var description: String = "Unarmed strike with very low attack power."
@export var icon: Texture2D = null
## Pixel-art weapon sprite held in the player's hand(s).
@export var held_texture: Texture2D = null
## MapleStory wielding posture: "1h_blade", "1h_staff", "2h_heavy", "2h_pole", "2h_bow", "1h_crossbow", "2h_crossbow", "2h_claw".
@export var wield_stance: StringName = &"1h_blade"
## Primary attack animation (for ranged/barefist) and melee swing/stab pair.
@export var attack_animation: StringName = &"attack"
@export var swing_animation: StringName = &"attack_swing"
@export var stab_animation: StringName = &"attack"
@export var attack_style: StringName = &"melee_punch"
## Whether melee attacks randomly alternate between Swing and Stab with distinct multipliers.
@export var has_swing_and_stab: bool = false
@export var is_unarmed: bool = false
@export var is_two_handed: bool = false

@export_group("Attack Speed")
@export var attack_cooldown_ms: int = 810
@export_range(0.2, 3.0, 0.05) var attack_speed: float = 1.0
## Authentic MapleStory attack speed tier label (e.g. "Fast (4)", "Fast (5)", "Normal (6)", "Slow (7)").
@export var attack_speed_label: String = "Normal (6)"

@export_group("Attack Reach & Slash Effect")
## Swing arc / hitbox reach (width, height) in pixels.
@export var attack_box_size: Vector2 = Vector2(22.0, 8.0)
## Offset of the swing hitbox from player center when facing right.
@export var attack_box_offset: Vector2 = Vector2(16.0, -4.0)
## Stab thrust / hitbox reach (width, height) in pixels (typically slightly longer & narrower than swing).
@export var stab_box_size: Vector2 = Vector2(26.0, 10.0)
@export var stab_box_offset: Vector2 = Vector2(16.0, -3.0)
## Tint color for the curved pixel-art swing crescent / stab thrust streak.
@export var attack_effect_color: Color = Color(0.88, 0.95, 1.0, 0.9)

@export_group("Damage")
## Weapon Attack stat (associated with every weapon in the game).
@export var weapon_attack: int = 1
## Magic Attack stat (associated ONLY with Wands and Staves; 0 on all other weapons).
@export var magic_attack: int = 0
@export var min_damage: int = 1
@export var max_damage: int = 1
@export_range(0.0, 2.0, 0.05) var level_damage_scale: float = 1.0
@export_range(0.0, 1.0, 0.01) var crit_chance: float = 0.2
## Damage multiplier when performing a Swing vs Stab animation (classic MapleStory weapon formulas!).
@export_range(0.2, 2.0, 0.05) var swing_damage_mult: float = 1.0
@export_range(0.2, 2.0, 0.05) var stab_damage_mult: float = 1.0
@export_range(0.0, 1.0, 0.05) var swing_weight: float = 0.5

@export_group("Ranged & Ammo")
@export var is_ranged: bool = false
## Whether this weapon can attack while airborne (false for Bows & Crossbows like MapleStory).
@export var can_attack_in_air: bool = true
## Required ammo_type in Inventory ("arrow", "bolt", "star", or "" if no ammo needed).
@export var ammo_type: String = ""
## Damage multiplier when swinging a ranged weapon in melee (0.01 = 99% weaker than ranged ammo attack).
@export_range(0.0, 1.0, 0.01) var melee_whack_damage_scale: float = 0.01
@export var projectile_texture: Texture2D = null
@export var projectile_speed: float = 540.0
@export var projectile_range: float = 108.0
@export var projectile_spin_speed: float = 0.0


func get_effective_cooldown_ms() -> int:
	return maxi(100, int(round(float(attack_cooldown_ms) / maxf(attack_speed, 0.1))))


func get_effective_min_damage(level_bonus: int = 0) -> int:
	return maxi(1, min_damage + int(floor(float(level_bonus) * level_damage_scale)))


func get_effective_max_damage(level_bonus: int = 0) -> int:
	return maxi(get_effective_min_damage(level_bonus), max_damage + int(floor(float(level_bonus) * level_damage_scale)))


func get_attack_box_rect(origin: Vector2, facing: float, is_stab: bool = false) -> Rect2:
	var sz: Vector2 = stab_box_size if is_stab else attack_box_size
	var off: Vector2 = stab_box_offset if is_stab else attack_box_offset
	var pos_x: float = origin.x + off.x if facing > 0.0 else origin.x - off.x - sz.x
	var pos_y: float = origin.y + off.y
	return Rect2(Vector2(pos_x, pos_y), sz)
