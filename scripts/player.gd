extends CharacterBody2D

signal stats_changed
signal weapon_changed(weapon: WeaponData)
signal shield_changed(shield: ShieldData)
signal armor_changed
signal inventory_changed
signal quests_changed
signal npc_dialogue_requested(npc_id: String)
signal shop_requested(npc_id: String)
signal buyback_changed
signal zone_changed(zone_name: String)

const PROJECTILE_SCRIPT = preload("res://scripts/projectile.gd")
const FX_SWING_ARC = preload("res://sprites/effects/fx_swing_arc.png")
const FX_STAB_STREAK = preload("res://sprites/effects/fx_stab_streak.png")
const HELD_BOW_DRAWN = preload("res://sprites/weapons/held_bow_drawn.png")
const PROJ_ARROW_TEX = preload("res://sprites/weapons/proj_arrow.png")
const PROJ_BOLT_TEX = preload("res://sprites/weapons/proj_bolt.png")

const CLOTHING_SHADER = preload("res://shaders/player_clothing.gdshader")
const CLOTHING_MASK_TEX = preload("res://sprites/base_sheet_mask.png")
const ARMOR_SLOTS: Array[String] = ["hat", "top", "bottom", "overall", "shoes", "gloves", "cape"]

const BASE_ATTACK_COOLDOWN_MS: float = 643.0  # Matches 8-frame attack animation at 12.6 FPS
const BARE_FISTS_PATH: String = "res://resources/weapons/bare_fists.tres"
const INV_TAB_SIZE: int = 24
const INV_TAB_EQUIP: int = 0   # Slots  0..23: Weapons & Shields
const INV_TAB_USE: int = 1     # Slots 24..47: Potions & Ammo
const INV_TAB_ETC: int = 2     # Slots 48..71: Monster Loot & Misc
const INVENTORY_SIZE: int = 72
const FIRST_AID_MAX_LEVEL: int = 10
const FIRST_AID_MP_PER_CAST: int = 10
# HP healed per 1 MP spent: Lv.1 = 1:1 -> Lv.10 = 10:1 (1 HP/MP per skill level!)
const FIRST_AID_HP_PER_MP: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const MANA_CONVERT_MAX_LEVEL: int = 10
const MANA_CONVERT_HP_COST: int = 15
# MP gained per 15 HP spent: Lv.1 = 5 MP -> Lv.10 = 50 MP (15 HP -> 50 MP at max level!)
const MANA_CONVERT_MP_GAIN: Array[int] = [5, 10, 15, 20, 25, 30, 35, 40, 45, 50]

const STARTER_ITEM_LOADOUT: Array = [
	["res://resources/weapons/starter_dagger.tres", 1],
	["res://resources/weapons/one_handed_sword.tres", 1],
	["res://resources/weapons/one_handed_axe.tres", 1],
	["res://resources/weapons/one_handed_mace.tres", 1],
	["res://resources/weapons/one_handed_spear.tres", 1],
	["res://resources/weapons/two_handed_sword.tres", 1],
	["res://resources/weapons/two_handed_axe.tres", 1],
	["res://resources/weapons/two_handed_mace.tres", 1],
	["res://resources/weapons/spear.tres", 1],
	["res://resources/weapons/polearm.tres", 1],
	["res://resources/weapons/wand.tres", 1],
	["res://resources/weapons/staff.tres", 1],
	["res://resources/shields/wooden_shield.tres", 1],
	["res://resources/weapons/bow.tres", 1],
	["res://resources/weapons/crossbow.tres", 1],
	["res://resources/weapons/heavy_crossbow.tres", 1],
	["res://resources/weapons/claw.tres", 1],
	["res://resources/armor/sunshore_cap.tres", 1],
	["res://resources/armor/sailor_tunic.tres", 1],
	["res://resources/armor/denim_shorts.tres", 1],
	["res://resources/armor/leather_sandals.tres", 1],
	["res://resources/armor/work_gloves.tres", 1],
	["res://resources/ammo/arrow.tres", 2000],
	["res://resources/ammo/crossbow_bolt.tres", 2000],
	["res://resources/ammo/throwing_star.tres", 500],
	["res://resources/ammo/throwing_knife.tres", 500],
]

# Exact near-hand anchor per animation frame (x, y relative to 48x48 sprite center, rotation_deg facing right)
const HAND_ANCHORS: Dictionary = {
	&"idle": [
		Vector3(-6.2, 10.0, 22.0), Vector3(-6.2, 10.0, 22.0),
		Vector3(-6.6,  8.3, 18.0), Vector3(-6.7,  8.0, 16.0),
		Vector3(-6.6,  8.3, 18.0), Vector3(-6.2, 10.0, 22.0),
		Vector3(-6.2, 10.0, 22.0), Vector3(-6.2, 10.0, 22.0),
	],
	&"walk": [
		Vector3(-9.3,  9.5,  40.0), Vector3(-10.3, 9.8,  46.0),
		Vector3(-6.0, 10.5,  24.0), Vector3(  0.5, 8.5,  -8.0),
		Vector3( 2.5,  8.5, -18.0), Vector3(  3.3, 8.8, -24.0),
		Vector3(-1.3, 10.5,   4.0), Vector3( -7.0, 9.0,  28.0),
	],
	&"jump": [
		Vector3(-10.0, 10.0, 42.0), Vector3(-10.0, 5.0, 32.0),
		Vector3(-10.5,  5.5, 32.0), Vector3(-10.5, 3.5, 22.0),
	],
	&"fall": [
		Vector3(-10.0,  0.0, -25.0), Vector3(-10.0, -1.5, -45.0),
	],
	&"land": [
		Vector3(-10.5,  9.5, 36.0), Vector3( -8.5, 10.5, 28.0),
	],
	# Overhead-to-low melee weapon swing (matches Row 8 attack_swing frames 0..7)
	&"attack_swing": [
		Vector3(-8.5, -2.5, -115.0), Vector3(-10.5, -4.0, -135.0),
		Vector3( 7.5,  0.5,  -16.0), Vector3(  9.5,  6.5,   28.0),
		Vector3( 7.5,  9.0,   48.0), Vector3(  3.0,  4.0,  -22.0),
		Vector3(-3.5,  9.0,   10.0), Vector3( -6.0, 10.0,   18.0),
	],
	# Straight thrust / shoot / throw (matches Row 4 attack frames 0..7)
	&"attack": [
		Vector3(-6.0,  6.5,  10.0), Vector3(-9.0,  6.5,  12.0),
		Vector3( 9.5,  3.0,   0.0), Vector3(12.5,  3.0,   0.0),
		Vector3(11.2,  3.0,   0.0), Vector3( 4.5,  4.5,  -6.0),
		Vector3(-2.5,  8.5,  12.0), Vector3(-6.0, 10.0,  18.0),
	],
	# Bow nock -> draw -> aim -> release (matches Row 9 attack_bow frames 0..7)
	&"attack_bow": [
		Vector3( 9.5, 4.0,  6.0), Vector3(11.0, 3.0,  0.0),
		Vector3(11.0, 3.0,  0.0), Vector3(10.5, 3.0,  0.0),
		Vector3(10.5, 3.0,  0.0), Vector3(11.0, 3.0, -3.0),
		Vector3( 7.5, 7.0, 18.0), Vector3( 3.5, 10.5, 38.0),
	],
	# Light Crossbow load -> lock -> aim -> fire + recoil (matches Row 10 attack_crossbow frames 0..7)
	&"attack_crossbow": [
		Vector3(5.5, 5.5, 14.0), Vector3(6.0, 5.0, 10.0),
		Vector3(6.0, 5.0,  6.0), Vector3(7.0, 4.0,  0.0),
		Vector3(7.0, 4.0,  0.0), Vector3(4.5, 3.5, -8.0),
		Vector3(5.5, 5.0, -2.0), Vector3(5.5, 6.0,  4.0),
	],
	# Professional 2H martial cleave (German Longsword Vom Tag / Battle Axe / War Hammer / Halberd / Staff)
	&"attack_2h_swing": [
		Vector3( -9.0, -4.0, -142.0), Vector3(-12.5, -6.0, -162.0),
		Vector3(  5.5, -0.5,  -45.0), Vector3( 10.0,  6.5,   18.0),
		Vector3(  7.5, 11.0,   52.0), Vector3(  4.0,  8.5,   28.0),
		Vector3( -2.0,  9.0,   38.0), Vector3( -2.5,  3.0,   50.0),
	],
	# Professional fencing / spear / longsword thrust (chamber -> explosive horizontal lunge -> withdraw)
	&"attack_thrust": [
		Vector3( -9.5, 6.0, -4.0), Vector3(-12.5, 5.5, -2.0),
		Vector3( 10.5, 4.5,  0.0), Vector3( 14.5, 4.5,  0.0),
		Vector3( 13.5, 4.5,  0.0), Vector3(  3.5, 5.5, -2.0),
		Vector3( -3.5, 8.0, 12.0), Vector3( -5.5, 9.5, 20.0),
	],
	# Shinobi / MapleStory Assassin throwing-star & knife whip-flick (Row 13)
	&"attack_claw_throw": [
		Vector3( -8.5,  0.0, -110.0), Vector3(-10.5, -1.5, -130.0),
		Vector3(  9.5,  1.5,  -15.0), Vector3( 10.5,  6.0,   25.0),
		Vector3(  5.5,  9.0,   42.0), Vector3(  1.0,  6.5,   10.0),
		Vector3( -4.5,  8.5,   20.0), Vector3( -6.0, 10.0,   22.0),
	],
	# Climbing right-hand rung anchors (used so Claw stays mounted right on the climbing hand!)
	&"climb": [
		Vector3(10.3, -10.0, -78.0), Vector3(9.8, -8.5, -72.0),
		Vector3( 9.2,  -4.5, -62.0), Vector3(8.5, -1.5, -52.0),
		Vector3( 8.5,  -2.5, -52.0), Vector3(9.2, -5.5, -62.0),
		Vector3( 9.8,  -7.5, -72.0), Vector3(10.3, -8.5, -78.0),
	],
	# Rope climbing near-hand anchors (back-facing centered hand-over-hand along rope!)
	&"climb_rope": [
		Vector3(0.5, -10.5, -90.0), Vector3(0.5, -9.0, -88.0),
		Vector3(0.5,  -7.5, -86.0), Vector3(0.5, -6.5, -84.0),
		Vector3(0.5,  -7.0, -86.0), Vector3(0.5, -8.5, -88.0),
		Vector3(0.5, -10.0, -90.0), Vector3(0.5, -11.0, -90.0),
	],
	# Prone & Prone Attack near-fist anchors (used so Claw stays on the hand while prone/jabbing!)
	&"prone": [
		Vector3(8.0, 20.0, 0.0), Vector3(8.0, 20.0, 0.0),
		Vector3(8.0, 19.5, 0.0), Vector3(8.0, 20.0, 0.0),
	],
	&"prone_attack": [
		Vector3(-6.0, 19.0, 0.0), Vector3(14.0, 19.0, 0.0),
		Vector3(16.0, 19.0, 0.0), Vector3(16.0, 19.0, 0.0),
		Vector3(11.0, 19.0, 0.0), Vector3( 8.0, 20.0, 0.0),
	],
}

# Heavy Crossbow frame anchors during attack_crossbow (raises from low-ready -> loads -> aims -> fires -> lowers)
const HEAVY_CROSSBOW_ATTACK_ANCHORS: Array = [
	Vector3(4.0, 7.0, 18.0), Vector3(7.0, 5.0,  8.0),
	Vector3(7.0, 5.0,  4.0), Vector3(8.0, 4.0,  0.0),
	Vector3(8.0, 4.0,  0.0), Vector3(5.5, 3.5, -9.0),
	Vector3(4.0, 6.5, 10.0), Vector3(0.5, 8.5, 26.0),
]

# Pixel-measured per-frame HEAD crown anchors (head_cx, head_top_y, natural_tilt_deg) across all 17 animations!
const HEAD_ANCHORS: Dictionary = {
	&"idle": [Vector3(-1.0, -20.0, 0.0), Vector3(-1.0, -20.0, 0.0), Vector3(-1.0, -20.0, 0.0), Vector3(-1.0, -21.0, 0.0), Vector3(-1.0, -21.0, 0.0), Vector3(-1.0, -21.0, 0.0), Vector3(-1.0, -20.0, 0.0), Vector3(-1.0, -20.0, 0.0)],
	&"walk": [Vector3(0.0, -21.0, 1.5), Vector3(0.0, -20.0, 1.5), Vector3(0.0, -19.0, 1.0), Vector3(0.0, -20.0, 0.0), Vector3(0.0, -21.0, 0.0), Vector3(0.0, -20.0, 0.0), Vector3(0.0, -19.0, 0.0), Vector3(0.0, -20.0, 1.0)],
	&"jump": [Vector3(0.0, -18.0, 1.5), Vector3(0.0, -22.0, 1.0), Vector3(0.0, -22.0, 1.0), Vector3(-1.0, -21.0, 0.0)],
	&"fall": [Vector3(-1.0, -21.0, 0.0), Vector3(-1.5, -21.0, 0.0)],
	&"land": [Vector3(0.0, -17.0, 2.5), Vector3(-1.0, -19.0, 0.0)],
	&"climb": [Vector3(0.0, -22.0, 0.0), Vector3(-0.5, -23.0, 0.0), Vector3(-1.5, -22.0, 0.0), Vector3(-2.0, -21.0, 0.0), Vector3(-2.0, -22.0, 0.0), Vector3(-1.5, -23.0, 0.0), Vector3(-0.5, -22.0, 0.0), Vector3(0.0, -21.0, 0.0)],
	&"attack": [Vector3(-1.0, -20.0, 0.0), Vector3(-2.0, -19.0, -2.0), Vector3(1.0, -19.0, 2.5), Vector3(2.0, -19.0, 3.5), Vector3(1.0, -19.0, 2.0), Vector3(0.0, -20.0, 0.0), Vector3(0.0, -20.0, 0.0), Vector3(-1.0, -20.0, 0.0)],
	&"attack_dagger": [Vector3(-1.5, -20.0, -2.0), Vector3(-2.5, -19.0, -3.5), Vector3(0.5, -19.0, 2.5), Vector3(1.5, -19.0, 4.0), Vector3(1.5, -19.0, 3.0), Vector3(0.5, -20.0, 1.0), Vector3(0.0, -20.0, 0.0), Vector3(-1.0, -20.0, 0.0)],
	&"prone": [Vector3(7.5, -3.0, 14.0), Vector3(7.5, -3.0, 14.0), Vector3(7.5, -4.0, 14.0), Vector3(7.5, -3.0, 14.0)],
	&"prone_attack": [Vector3(7.0, -3.0, 14.0), Vector3(8.0, -3.0, 15.0), Vector3(8.5, -3.0, 16.0), Vector3(8.0, -3.0, 15.0), Vector3(7.5, -3.0, 14.0), Vector3(7.5, -3.0, 14.0)],
	&"attack_swing": [Vector3(-1.0, -20.0, -1.5), Vector3(-2.0, -19.0, -3.0), Vector3(0.0, -19.0, 1.5), Vector3(1.0, -19.0, 3.0), Vector3(1.0, -19.0, 2.5), Vector3(0.0, -20.0, 0.5), Vector3(0.0, -20.0, 0.0), Vector3(-1.0, -20.0, 0.0)],
	&"attack_bow": [Vector3(-1.0, -20.0, 0.0), Vector3(-1.0, -20.0, -1.0), Vector3(-1.0, -20.0, -1.0), Vector3(-2.0, -20.0, -2.0), Vector3(-2.0, -20.0, -2.0), Vector3(-2.0, -20.0, -2.0), Vector3(-1.0, -20.0, 0.0), Vector3(-1.0, -20.0, 0.0)],
	&"attack_crossbow": [Vector3(-1.0, -20.0, 0.0), Vector3(-1.0, -20.0, 0.0), Vector3(-1.0, -20.0, 0.0), Vector3(0.0, -20.0, 1.5), Vector3(0.0, -20.0, 1.5), Vector3(-2.0, -20.0, -2.5), Vector3(-1.0, -20.0, -1.0), Vector3(-1.0, -20.0, 0.0)],
	&"attack_2h_swing": [Vector3(-2.0, -20.0, -2.5), Vector3(-4.0, -20.0, -5.0), Vector3(1.0, -19.0, 2.0), Vector3(2.0, -18.0, 4.5), Vector3(2.0, -18.0, 4.0), Vector3(1.0, -19.0, 2.0), Vector3(0.0, -20.0, 0.0), Vector3(-1.0, -20.0, 0.0)],
	&"attack_thrust": [Vector3(-2.0, -19.0, -2.5), Vector3(-2.0, -19.0, -3.0), Vector3(1.0, -18.0, 3.0), Vector3(2.0, -18.0, 4.5), Vector3(2.0, -18.0, 4.0), Vector3(0.0, -19.0, 1.5), Vector3(-1.0, -20.0, 0.0), Vector3(-1.0, -20.0, 0.0)],
	&"attack_claw_throw": [Vector3(-1.0, -19.0, -1.5), Vector3(-2.0, -18.0, -3.0), Vector3(0.5, -19.0, 2.0), Vector3(1.0, -19.0, 3.0), Vector3(0.0, -19.0, 1.5), Vector3(0.0, -20.0, 0.0), Vector3(-1.0, -20.0, 0.0), Vector3(-1.0, -20.0, 0.0)],
	&"climb_rope": [Vector3(0.5, -22.0, 0.0), Vector3(1.5, -21.0, 0.0), Vector3(1.5, -22.0, 0.0), Vector3(1.5, -23.0, 0.0), Vector3(0.5, -22.0, 0.0), Vector3(-0.5, -21.0, 0.0), Vector3(-0.5, -22.0, 0.0), Vector3(-0.5, -23.0, 0.0)],
}

# Pixel-measured per-frame TORSO anchors (shoulder_x, shoulder_y, torso_cx, torso_cy) for Capes, Shields & Back Weapons!
const TORSO_ANCHORS: Dictionary = {
	&"idle": [Vector4(-4.5, 1.5, -1.0, 4.5), Vector4(-4.5, 1.5, -1.0, 4.5), Vector4(-4.5, 1.5, -1.0, 4.0), Vector4(-5.5, 0.5, -1.5, 3.5), Vector4(-4.5, 0.5, -1.0, 3.5), Vector4(-4.5, 1.5, -1.0, 4.5), Vector4(-4.5, 1.5, -1.0, 4.5), Vector4(-4.5, 1.5, -1.0, 4.5)],
	&"walk": [Vector4(-3.5, 1.5, -0.5, 4.5), Vector4(-3.5, 2.5, -0.5, 5.5), Vector4(-3.5, 2.5, -0.5, 5.0), Vector4(-2.5, 1.5, 0.0, 4.0), Vector4(-2.5, 1.5, 0.0, 4.5), Vector4(-2.5, 2.5, 0.0, 5.5), Vector4(-2.5, 2.5, 0.0, 5.0), Vector4(-3.5, 1.5, -0.5, 4.0)],
	&"jump": [Vector4(-3.5, 3.5, -0.5, 6.5), Vector4(-3.5, -0.5, -0.5, 2.5), Vector4(-3.5, -0.5, -0.5, 2.5), Vector4(-4.5, 0.5, -1.0, 3.5)],
	&"fall": [Vector4(-4.5, 0.5, -1.0, 3.5), Vector4(-4.5, 1.5, -1.5, 4.5)],
	&"land": [Vector4(-4.5, 4.5, -1.0, 7.5), Vector4(-3.5, 2.5, -1.0, 5.5)],
	&"climb": [Vector4(-1.0, -1.0, -1.0, 1.5), Vector4(-1.0, -2.0, -1.0, 0.5), Vector4(-1.0, -1.0, -1.0, 1.5), Vector4(-1.0, 0.0, -1.0, 2.5), Vector4(-1.0, -1.0, -1.0, 1.5), Vector4(-1.0, -2.0, -1.0, 0.5), Vector4(-1.0, -1.0, -1.0, 1.5), Vector4(-1.0, 0.0, -1.0, 2.5)],
	&"attack": [Vector4(-3.5, 1.5, -1.0, 4.5), Vector4(-4.5, 2.5, -2.0, 5.5), Vector4(-1.5, 2.5, 1.0, 5.5), Vector4(-0.5, 2.5, 2.0, 5.5), Vector4(-0.5, 2.5, 2.0, 5.5), Vector4(-1.5, 1.5, 1.0, 4.5), Vector4(-2.5, 1.5, -0.5, 4.5), Vector4(-3.5, 1.5, -1.0, 4.5)],
	&"attack_dagger": [Vector4(-3.5, 1.5, -1.0, 4.5), Vector4(-4.5, 2.5, -2.0, 5.5), Vector4(-1.5, 2.5, 1.5, 5.5), Vector4(-0.5, 2.5, 2.5, 5.5), Vector4(-0.5, 2.5, 2.5, 5.5), Vector4(-1.5, 1.5, 1.0, 4.5), Vector4(-2.5, 1.5, -0.5, 4.5), Vector4(-3.5, 1.5, -1.0, 4.5)],
	&"prone": [Vector4(1.0, 14.5, -0.5, 16.5), Vector4(1.0, 14.5, -0.5, 16.5), Vector4(1.0, 13.5, -0.5, 15.5), Vector4(1.0, 14.5, -0.5, 16.5)],
	&"prone_attack": [Vector4(1.0, 14.5, -0.5, 16.5), Vector4(1.5, 14.5, 0.0, 16.5), Vector4(2.0, 14.5, 0.5, 16.5), Vector4(1.5, 14.5, 0.0, 16.5), Vector4(1.0, 14.5, -0.5, 16.5), Vector4(1.0, 14.5, -0.5, 16.5)],
	&"attack_swing": [Vector4(-3.5, 1.5, -1.0, 4.5), Vector4(-4.5, 2.5, -2.0, 5.5), Vector4(-1.5, 2.5, 1.5, 5.5), Vector4(-0.5, 2.5, 2.5, 5.5), Vector4(-0.5, 2.5, 2.5, 5.5), Vector4(-1.5, 1.5, 1.0, 4.5), Vector4(-2.5, 1.5, -0.5, 4.5), Vector4(-3.5, 1.5, -1.0, 4.5)],
	&"attack_bow": [Vector4(-3.5, 1.5, -1.0, 4.5), Vector4(-2.5, 1.5, -0.5, 4.5), Vector4(-3.5, 1.5, -1.0, 4.5), Vector4(-4.5, 1.5, -2.0, 4.5), Vector4(-4.5, 1.5, -2.0, 4.5), Vector4(-4.5, 1.5, -2.0, 4.5), Vector4(-3.5, 1.5, -1.0, 4.5), Vector4(-3.5, 1.5, -1.0, 4.5)],
	&"attack_crossbow": [Vector4(-3.5, 1.5, -1.0, 4.5), Vector4(-2.5, 1.5, 0.0, 4.5), Vector4(-2.5, 1.5, 0.0, 4.5), Vector4(-1.5, 1.5, 1.0, 4.5), Vector4(-1.5, 1.5, 1.0, 4.5), Vector4(-4.5, 1.5, -2.0, 4.5), Vector4(-2.5, 1.5, -0.5, 4.5), Vector4(-3.5, 1.5, -1.0, 4.5)],
	&"attack_2h_swing": [Vector4(-4.5, 1.5, -2.0, 4.5), Vector4(-6.5, 1.5, -3.5, 4.5), Vector4(-1.5, 2.5, 1.0, 5.5), Vector4(0.5, 3.5, 3.5, 6.5), Vector4(0.5, 3.5, 3.5, 6.5), Vector4(-0.5, 2.5, 2.0, 5.5), Vector4(-1.5, 1.5, 0.5, 4.5), Vector4(-3.5, 1.5, -1.0, 4.5)],
	&"attack_thrust": [Vector4(-4.5, 2.5, -2.0, 5.5), Vector4(-5.5, 2.5, -3.0, 5.5), Vector4(-0.5, 3.5, 2.5, 6.5), Vector4(0.5, 3.5, 3.5, 6.5), Vector4(0.5, 3.5, 3.5, 6.5), Vector4(-1.5, 2.5, 1.0, 5.5), Vector4(-2.5, 1.5, -0.5, 4.5), Vector4(-3.5, 1.5, -1.0, 4.5)],
	&"attack_claw_throw": [Vector4(-4.5, 2.5, -2.0, 5.5), Vector4(-4.5, 3.5, -2.0, 6.5), Vector4(-1.5, 2.5, 1.5, 5.5), Vector4(-0.5, 2.5, 2.5, 5.5), Vector4(-1.5, 2.5, 1.0, 5.5), Vector4(-1.5, 1.5, 1.0, 4.5), Vector4(-2.5, 1.5, -0.5, 4.5), Vector4(-3.5, 1.5, -1.0, 4.5)],
	&"climb_rope": [Vector4(0.0, -2.0, 0.0, 2.0), Vector4(1.0, -3.0, 1.0, 2.0), Vector4(1.5, -4.0, 1.5, 1.0), Vector4(1.5, -5.0, 1.5, 0.0), Vector4(0.0, -2.0, 0.0, 2.0), Vector4(-1.0, -3.0, -1.0, 2.0), Vector4(-1.5, -4.0, -1.5, 1.0), Vector4(-1.5, -5.0, -1.5, 0.0)],
}

# Shield anchors: strapped on the player's back when idle/moving (z=-2), brought forward when attacking/blocking (z=-1)
const SHIELD_ANCHOR_BACK := Vector2(-5.5, 4.5)
const SHIELD_ANCHOR_GUARD := Vector2(6.5, 6.0)

@export_group("MapleStory Physics")
@export var move_speed: float = 170.0
@export var ground_accel: float = 2000.0
@export var ground_friction: float = 1950.0
@export var jump_velocity: float = -485.0
@export var rise_gravity: float = 1950.0
@export var fall_gravity: float = 2350.0
@export var max_fall_speed: float = 670.0
@export var allow_variable_jump: bool = false
@export var jump_cut_multiplier: float = 0.5
@export var air_accel: float = 120.0
@export var air_brake: float = 600.0
@export var air_drag: float = 0.0
@export var climb_speed: float = 160.0

@export_group("Game Feel Timers")
@export var coyote_time: float = 0.08
@export var jump_buffer_time: float = 0.10
@export var ladder_regrab_cooldown: float = 0.22

@export_group("Combat")
@export var equipped_weapon: WeaponData = null:
	set(value):
		equipped_weapon = value
		if is_node_ready():
			_on_weapon_updated()
@export var equipped_shield: ShieldData = null:
	set(value):
		equipped_shield = value
		if is_node_ready():
			_on_shield_updated()
@export var attack_cooldown_ms: int = 1286
@export var attack_box_size: Vector2 = Vector2(22.0, 8.0)
@export var attack_box_offset: Vector2 = Vector2(18.0, -3.0)
@export var min_damage: int = 1
@export var max_damage: int = 1
@export var crit_chance: float = 0.1

@export_group("Defense")
@export var iframe_duration_ms: int = 1200
@export var knockback_velocity: Vector2 = Vector2(260.0, -240.0)
@export var knockback_lock_time: float = 0.22
@export_range(0.0, 1.0, 0.01) var dodge_chance: float = 0.01  # 1% base dodge chance

# Server-authoritative stats, Novice job, MP, skills, Blits currency & allocatable attributes
const BASE_ATTRIBUTE_VALUE: int = 4
var job_name: String = "Novice"
var level: int = 1
var max_hp: int = 100
var current_hp: int = 100
var max_mp: int = 50
var current_mp: int = 50
var current_exp: int = 0
var exp_to_next: int = 45
var stat_points: int = 5
var skill_points: int = 0
var first_aid_level: int = 1
var mana_convert_level: int = 1
var blits: int = 0
var shop_buyback_entries: Array = []  # Session-only Buy-Back stack (wiped whenever shop closes!)
var stat_str: int = BASE_ATTRIBUTE_VALUE
var stat_dex: int = BASE_ATTRIBUTE_VALUE
var stat_int: int = BASE_ATTRIBUTE_VALUE
var stat_luk: int = BASE_ATTRIBUTE_VALUE
var stat_agi: int = BASE_ATTRIBUTE_VALUE
var stat_vit: int = BASE_ATTRIBUTE_VALUE
var _level_min_damage_bonus: int = 0
var _level_max_damage_bonus: int = 0
var _default_weapon: WeaponData = null
var _mp_regen_accum: float = 0.0
# MapleStory-style wearable clothing slots (unequipped = crisp all-white pajamas!)
var equipped_armor: Dictionary = {
	"hat": null,
	"top": null,
	"bottom": null,
	"overall": null,
	"shoes": null,
	"gloves": null,
	"cape": null,
}
var _clothing_mat: ShaderMaterial = null
var _worn_hat: Sprite2D = null
var _worn_cape: Sprite2D = null
var _applied_armor_hp_bonus: int = 0
var _applied_armor_mp_bonus: int = 0
var _last_first_aid_ms: int = 0
var _last_mana_convert_ms: int = 0
var _last_pickup_ms: int = 0

# Inventory: Array of null OR { "item": Resource, "count": int }
var inventory: Array = []

# Synced animation state (replicated via MultiplayerSynchronizer)
var synced_anim: String = "idle":
	set(value):
		if synced_anim == value:
			return
		synced_anim = value
		if is_node_ready() and not is_multiplayer_authority():
			_apply_synced_animation()

var synced_anim_paused: bool = false:
	set(value):
		if synced_anim_paused == value:
			return
		synced_anim_paused = value
		if is_node_ready() and not is_multiplayer_authority():
			_apply_synced_animation()

@onready var camera: Camera2D = $Camera2D
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var held_weapon: Sprite2D = $AnimatedSprite2D/HeldWeapon
@onready var held_shield: Sprite2D = $AnimatedSprite2D/HeldShield
@onready var nocked_ammo: Sprite2D = $AnimatedSprite2D/NockedAmmo
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _overlapping_ladders: Array[Area2D] = []
var _overlapping_npcs: Array[Area2D] = []
var _overlapping_portals: Array[Area2D] = []
var _current_ladder: Area2D = null
var _is_climbing: bool = false
var _is_prone: bool = false
var _is_attacking: bool = false
var _is_prone_attacking: bool = false
var _is_landing: bool = false
var _was_on_floor: bool = true
var _last_attack_ms: int = 0
var _last_damaged_ms: int = 0
var _last_ammo_warn_ms: int = 0
var _last_portal_ms: int = 0
var _shield_guard_until_ms: int = 0
var _ranged_shot_token: int = 0
var _knockback_timer: float = 0.0
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _ladder_regrab_timer: float = 0.0

# Zone & Tutorial Quest State (server-authoritative rewards!)
var current_zone_name: String = "SunshoreBeach"
var active_quests: Array = []
var completed_quests: Array = []
var quest_progress: Dictionary = {
	"climbed": 0,
	"healed_hp": 0,
	"equipped_weapon": 0,
	"allocated_stat": 0,
	"snails_killed": 0,
	"shellfish_killed": 0,
	"hermit_crabs_killed": 0,
	"crabs_killed": 0,
	"ants_killed": 0,
	"eggs_killed": 0,
	"entered_payon": 0,
}


func _enter_tree() -> void:
	if name.is_valid_int():
		set_multiplayer_authority(name.to_int())


func _ready() -> void:
	add_to_group("players")
	# Smooth slope traversal (glides over slope-to-flat seams and stays snapped downhill!)
	floor_snap_length = 16.0
	floor_constant_speed = true
	floor_stop_on_slope = true
	floor_max_angle = deg_to_rad(50.0)
	_init_starter_inventory()
	_setup_clothing_rig()
	_on_weapon_updated()
	_on_shield_updated()
	_apply_clothing_shader()
	sprite.animation_finished.connect(_on_sprite_animation_finished)
	sprite.frame_changed.connect(_update_held_gear)
	sprite.animation_changed.connect(_update_held_gear)
	camera.enabled = is_multiplayer_authority()
	if is_multiplayer_authority():
		camera.make_current()
		_set_animation(&"idle", false)
		# Safety net: if client spawned before remote position arrived, place at far-left zone spawn immediately
		if global_position.length_squared() < 4.0:
			var wm_init := _get_world_map()
			if wm_init and wm_init.has_method("get_zone_spawn_position"):
				global_position = wm_init.get_zone_spawn_position(current_zone_name)
		call_deferred("_apply_zone_visuals_and_camera")
		camera.call_deferred("reset_smoothing")
	else:
		set_physics_process(false)
		_apply_synced_animation()
	_update_held_gear()


func _process(delta: float) -> void:
	_update_held_gear()
	# Gentle server-authoritative natural MP regeneration (+2 MP every 2.5s)
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		if current_mp < max_mp and current_hp > 0:
			_mp_regen_accum += delta
			if _mp_regen_accum >= 2.5:
				_mp_regen_accum = 0.0
				current_mp = mini(max_mp, current_mp + 2)
				_sync_vitals_and_economy()
		else:
			_mp_regen_accum = 0.0


func set_ladder_overlap(ladder: Area2D, is_entering: bool) -> void:
	if not is_multiplayer_authority():
		return

	if is_entering:
		if not _overlapping_ladders.has(ladder):
			_overlapping_ladders.append(ladder)
	else:
		_overlapping_ladders.erase(ladder)
		if ladder == _current_ladder:
			_stop_climbing()


func set_npc_overlap(npc: Area2D, is_entering: bool) -> void:
	if not is_multiplayer_authority():
		return
	if is_entering:
		if not _overlapping_npcs.has(npc):
			_overlapping_npcs.append(npc)
	else:
		_overlapping_npcs.erase(npc)


func set_portal_overlap(portal: Area2D, is_entering: bool) -> void:
	if not is_multiplayer_authority():
		return
	if is_entering:
		if not _overlapping_portals.has(portal):
			_overlapping_portals.append(portal)
	else:
		_overlapping_portals.erase(portal)


func open_npc_dialogue(npc_id: String, is_vendor_npc: bool = false) -> void:
	if not is_multiplayer_authority():
		return
	if is_vendor_npc or npc_id == "tilly":
		shop_requested.emit(npc_id)
		return
	npc_dialogue_requested.emit(npc_id)


func _find_nearest_npc() -> Area2D:
	if not _overlapping_npcs.is_empty():
		var cand: Area2D = _overlapping_npcs.back()
		if is_instance_valid(cand):
			return cand
	var best: Area2D = null
	var best_dx: float = 68.0
	for n in get_tree().get_nodes_in_group("tutorial_npcs"):
		if n is Area2D and is_instance_valid(n):
			var diff: Vector2 = global_position - n.global_position
			if absf(diff.x) <= best_dx and diff.y >= -92.0 and diff.y <= 36.0:
				best_dx = absf(diff.x)
				best = n
	return best


func _find_nearest_portal() -> Area2D:
	if not _overlapping_portals.is_empty():
		var cand: Area2D = _overlapping_portals.back()
		if is_instance_valid(cand):
			return cand
	var best: Area2D = null
	var best_dx: float = 62.0
	for pt in get_tree().get_nodes_in_group("map_portals"):
		if pt is Area2D and is_instance_valid(pt):
			var diff: Vector2 = global_position - pt.global_position
			if absf(diff.x) <= best_dx and diff.y >= -104.0 and diff.y <= 36.0:
				best_dx = absf(diff.x)
				best = pt
	return best


func _physics_process(delta: float) -> void:
	if _knockback_timer > 0.0:
		_knockback_timer -= delta
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
		_is_prone = false
		_is_attacking = false
		_is_prone_attacking = false
		_is_landing = false
		if not is_on_floor():
			var kb_grav: float = rise_gravity if velocity.y < 0.0 else fall_gravity
			velocity.y = minf(velocity.y + kb_grav * delta, max_fall_speed)
		velocity.x = move_toward(velocity.x, 0.0, 450.0 * delta)
		move_and_slide()
		_update_animation()
		return

	if _is_climbing:
		_is_prone = false
		_process_climbing()
	else:
		_process_normal_movement(delta)

	# Pick up nearby ground loot with 'Z' (rebindable 'pickup' action)
	if Input.is_action_pressed("pickup"):
		var now_z: int = Time.get_ticks_msec()
		if now_z - _last_pickup_ms >= 180:
			_last_pickup_ms = now_z
			try_pickup_loot()

	# Cast Novice skill First Aid with '1' and Mana Convert with '2'
	if Input.is_action_just_pressed("skill_first_aid"):
		cast_first_aid()
	if Input.is_action_just_pressed("skill_mana_convert"):
		cast_mana_convert()

	if not _is_climbing and not _is_attacking and Input.is_action_pressed("attack"):
		var now: int = Time.get_ticks_msec()
		if _is_prone:
			# Prone attack is ALWAYS barefisted and uses Bare Fists cooldown & stats!
			var prone_cd: int = _get_bare_fists().get_effective_cooldown_ms()
			if now - _last_attack_ms >= prone_cd:
				_last_attack_ms = now
				_start_prone_attack_animation()
				request_attack.rpc_id(1, true, "prone")
		else:
			var weapon: WeaponData = _get_active_weapon()
			# Bows & Crossbows cannot attack while jumping/airborne (must be grounded like MapleStory!)
			if not is_on_floor() and not weapon.can_attack_in_air:
				pass
			elif now - _last_attack_ms >= get_attack_cooldown_ms():
				_last_attack_ms = now
				if weapon.is_ranged:
					var facing: float = -1.0 if sprite.flip_h else 1.0
					var out_of_ammo: bool = weapon.ammo_type != "" and get_ammo_count(weapon.ammo_type) <= 0
					var point_blank: bool = _has_point_blank_enemy(weapon, facing)
					if out_of_ammo or point_blank:
						# Swing the Bow / Crossbow / Claw in melee (99% weaker than ammo attack!)
						if out_of_ammo and now - _last_ammo_warn_ms >= 1200:
							_last_ammo_warn_ms = now
							_spawn_floating_notice("Out of %s!" % _ammo_label(weapon.ammo_type), Color(1.0, 0.55, 0.35))
						_start_ranged_melee_animation()
						request_attack.rpc_id(1, false, "whack")
					else:
						if weapon.ammo_type != "" and not multiplayer.is_server():
							consume_ammo(weapon.ammo_type)
						_start_attack_animation(weapon.attack_animation)
						request_attack.rpc_id(1, false, "ranged")
				elif weapon.has_swing_and_stab:
					# Randomly choose Swing or Stab on every melee attack (classic MapleStory!)
					var is_swing: bool = randf() < weapon.swing_weight
					var variant: String = "swing" if is_swing else "stab"
					var anim_to_play: StringName = weapon.swing_animation if is_swing else weapon.stab_animation
					_start_attack_animation(anim_to_play)
					request_attack.rpc_id(1, false, variant)
				else:
					_start_attack_animation(weapon.attack_animation)
					request_attack.rpc_id(1, false, "punch")

	move_and_slide()
	_update_animation()


func _process_normal_movement(delta: float) -> void:
	# 1. Update coyote time, jump buffer, and ladder re-grab timers
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)

	if Input.is_action_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)

	if _ladder_regrab_timer > 0.0:
		_ladder_regrab_timer = maxf(_ladder_regrab_timer - delta, 0.0)

	# 2. Asymmetric MapleStory gravity with terminal velocity
	if not is_on_floor():
		var current_gravity: float = rise_gravity if velocity.y < 0.0 else fall_gravity
		velocity.y = minf(velocity.y + current_gravity * delta, max_fall_speed)

	# 2b. Lock all player movement, turning, jumping, and ladder grabs until attack animation completes!
	if _is_attacking:
		_jump_buffer_timer = 0.0
		if is_on_floor():
			velocity.x = 0.0
		return

	# 2c. Press Up to enter a glowing Map Portal or talk to a nearby Tutorial NPC!
	if Input.is_action_just_pressed("move_up"):
		var target_portal: Area2D = _find_nearest_portal()
		if target_portal != null:
			var now_p: int = Time.get_ticks_msec()
			if now_p - _last_portal_ms >= 650:
				_last_portal_ms = now_p
				var tz: String = str(target_portal.get("target_zone_name"))
				var tpos: Vector2 = target_portal.get("target_spawn_pos")
				travel_to_zone(tz, tpos)
				return
		var target_npc: Area2D = _find_nearest_npc()
		if target_npc != null:
			var nid: String = str(target_npc.get("npc_id"))
			var is_v: bool = bool(target_npc.get("is_vendor")) or nid == "tilly"
			if nid != "":
				open_npc_dialogue(nid, is_v)
				return

	# 3. Grab a hanging rope or ladder if overlapping, off cooldown, and pressing Up or Down cleanly
	if _ladder_regrab_timer <= 0.0 and not _overlapping_ladders.is_empty():
		var vertical_input: float = Input.get_axis("move_up", "move_down")
		if vertical_input != 0.0:
			var target_climb: Area2D = _overlapping_ladders.back()
			var bounds: Vector2 = _get_climb_bounds(target_climb)
			var feet_y: float = global_position.y + _get_player_half_height()
			var can_grab: bool = false
			if vertical_input > 0.0:
				# Only grab downward when the rope/ladder actually extends below our feet (never on the bottom floor!)
				can_grab = bounds.y > feet_y + 12.0
			else:
				# Grab upward when the rope/ladder rises above our center and is within reach (hop up to grab hanging ropes!)
				can_grab = (bounds.x < global_position.y - 6.0) and ((not is_on_floor()) or (bounds.y >= global_position.y - 12.0))
			if can_grab:
				if vertical_input > 0.0 and is_on_floor():
					position.y += 2.0
				_is_prone = false
				_start_climbing(target_climb)
				return

	# 4. MapleStory Prone: holding Down while grounded (and not climbing a ladder)
	var holding_down: bool = Input.is_action_pressed("move_down")
	_is_prone = is_on_floor() and holding_down

	# 5. Horizontal movement: locked to smooth stop while prone, snappy on ground, momentum-locked in air
	var direction: float = Input.get_axis("move_left", "move_right")
	if is_on_floor():
		if _is_prone:
			velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
			if direction != 0.0 and not _is_prone_attacking:
				sprite.flip_h = direction < 0.0
		elif direction != 0.0:
			velocity.x = move_toward(velocity.x, direction * move_speed, ground_accel * delta)
			sprite.flip_h = direction < 0.0
		else:
			velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
	else:
		if direction != 0.0:
			var is_braking: bool = velocity.x != 0.0 and signf(direction) != signf(velocity.x)
			if is_braking:
				velocity.x = move_toward(velocity.x, 0.0, air_brake * delta)
			else:
				velocity.x = move_toward(velocity.x, direction * move_speed, air_accel * delta)
		elif air_drag > 0.0:
			velocity.x = move_toward(velocity.x, 0.0, air_drag * delta)

	# 6. Drop through one-way platforms (Down + Jump) or execute buffered/coyote jump
	if is_on_floor() and holding_down and Input.is_action_just_pressed("jump"):
		position.y += 2.0
		_is_prone = false
		_is_prone_attacking = false
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
	elif not holding_down and _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = jump_velocity
		SoundManager.play("jump", -4.0, 0.06)
		_is_prone = false
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0

	# 7. Optional variable jump height
	if allow_variable_jump and Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut_multiplier


func _process_climbing() -> void:
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0

	var vertical_input: float = Input.get_axis("move_up", "move_down")
	velocity.x = 0.0
	velocity.y = vertical_input * climb_speed

	var horizontal_input: float = Input.get_axis("move_left", "move_right")
	if Input.is_action_pressed("jump") and horizontal_input != 0.0:
		_stop_climbing()
		_ladder_regrab_timer = ladder_regrab_cooldown
		velocity.x = horizontal_input * move_speed
		velocity.y = jump_velocity * 0.85
		SoundManager.play("jump", -4.0, 0.06)
		sprite.flip_h = horizontal_input < 0.0
		return

	if _current_ladder != null:
		var bounds: Vector2 = _get_climb_bounds(_current_ladder)
		if vertical_input > 0.0 and (is_on_floor() or global_position.y >= bounds.y):
			_stop_climbing()
			_ladder_regrab_timer = 0.18
			return
		if vertical_input < 0.0 and (global_position.y + _get_player_half_height()) <= bounds.x + 6.0:
			_stop_climbing()
			_ladder_regrab_timer = 0.16
			return
	elif is_on_floor() and vertical_input > 0.0:
		_stop_climbing()


func _get_climb_bounds(climb: Area2D) -> Vector2:
	if climb.has_method("get_climb_top_y") and climb.has_method("get_climb_bottom_y"):
		return Vector2(climb.get_climb_top_y(), climb.get_climb_bottom_y())
	var col := climb.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col and col.shape is RectangleShape2D:
		var half_h: float = (col.shape as RectangleShape2D).size.y * col.global_scale.y * 0.5
		return Vector2(col.global_position.y - half_h, col.global_position.y + half_h)
	return Vector2(climb.global_position.y - 80.0, climb.global_position.y + 80.0)


func _start_climbing(ladder: Area2D) -> void:
	_is_climbing = true
	_is_prone = false
	_is_attacking = false
	_is_prone_attacking = false
	_is_landing = false
	_current_ladder = ladder
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	velocity = Vector2.ZERO
	global_position.x = ladder.global_position.x
	report_tutorial_progress("climbed")


func _stop_climbing() -> void:
	_is_climbing = false
	_current_ladder = null


# --- ANIMATION & HELD GEAR STATE MACHINE ---

func _start_attack_animation(anim_override: StringName = &"") -> void:
	_is_attacking = true
	_is_prone_attacking = false
	_is_landing = false
	if is_on_floor():
		velocity.x = 0.0
	var chosen: StringName = anim_override if anim_override != &"" else _get_attack_animation()
	if not sprite or not sprite.sprite_frames or not sprite.sprite_frames.has_animation(chosen):
		chosen = &"attack"
	_set_animation(chosen, false, true)
	var active_w: WeaponData = _get_active_weapon()
	var wep_key: String = ""
	if active_w and active_w.resource_path != "":
		wep_key = "wep_" + active_w.resource_path.get_file().get_basename()
	if wep_key != "" and SoundManager.SFX_PATHS.has(wep_key):
		SoundManager.play(wep_key, -1.5, 0.05)
	elif chosen in [&"attack_bow", &"attack_crossbow", &"attack_claw_throw"]:
		SoundManager.play("ranged_shot", -2.0, 0.05)
	elif active_w and active_w.is_two_handed:
		SoundManager.play("swing_heavy", -2.0, 0.05)
	else:
		SoundManager.play("swing_light", -3.0, 0.05)


func _start_prone_attack_animation() -> void:
	_is_attacking = true
	_is_prone_attacking = true
	_is_landing = false
	if is_on_floor():
		velocity.x = 0.0
	_set_animation(&"prone_attack", false, true)
	SoundManager.play("wep_bare_fists", -2.5, 0.06)


func _start_ranged_melee_animation() -> void:
	_is_attacking = true
	_is_prone_attacking = false
	_is_landing = false
	if is_on_floor():
		velocity.x = 0.0
	_set_animation(&"attack_swing", false, true)


func _get_attack_animation() -> StringName:
	var anim: StringName = _get_active_weapon().attack_animation
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation(anim):
		return anim
	return &"attack"


func _is_attack_animation(anim_name: StringName) -> bool:
	return anim_name == &"attack" or anim_name == &"prone_attack" or String(anim_name).begins_with("attack_")


func _update_held_gear() -> void:
	_update_held_weapon()
	_update_held_shield()
	_update_nocked_ammo()
	_update_worn_accessories()


func _setup_clothing_rig() -> void:
	if not sprite:
		return
	_clothing_mat = ShaderMaterial.new()
	_clothing_mat.shader = CLOTHING_SHADER
	_clothing_mat.set_shader_parameter("mask_tex", CLOTHING_MASK_TEX)
	sprite.material = _clothing_mat

	_worn_hat = Sprite2D.new()
	_worn_hat.name = "WornHat"
	_worn_hat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_worn_hat.z_index = 4
	_worn_hat.visible = false
	sprite.add_child(_worn_hat)

	_worn_cape = Sprite2D.new()
	_worn_cape.name = "WornCape"
	_worn_cape.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_worn_cape.z_index = -3
	_worn_cape.visible = false
	sprite.add_child(_worn_cape)


func _apply_clothing_shader() -> void:
	if not _clothing_mat:
		return
	var overall: ArmorData = equipped_armor.get("overall", null) as ArmorData
	var top_a: ArmorData = equipped_armor.get("top", null) as ArmorData
	var bot_a: ArmorData = equipped_armor.get("bottom", null) as ArmorData
	var shoe_a: ArmorData = equipped_armor.get("shoes", null) as ArmorData
	var glove_a: ArmorData = equipped_armor.get("gloves", null) as ArmorData

	if overall != null:
		_clothing_mat.set_shader_parameter("top_equipped", true)
		_clothing_mat.set_shader_parameter("top_primary", overall.primary_color)
		_clothing_mat.set_shader_parameter("top_shadow", overall.shadow_color)
		_clothing_mat.set_shader_parameter("bottom_equipped", true)
		_clothing_mat.set_shader_parameter("bottom_primary", overall.lower_primary_color)
		_clothing_mat.set_shader_parameter("bottom_shadow", overall.lower_shadow_color)
	else:
		_clothing_mat.set_shader_parameter("top_equipped", top_a != null)
		if top_a != null:
			_clothing_mat.set_shader_parameter("top_primary", top_a.primary_color)
			_clothing_mat.set_shader_parameter("top_shadow", top_a.shadow_color)
		_clothing_mat.set_shader_parameter("bottom_equipped", bot_a != null)
		if bot_a != null:
			_clothing_mat.set_shader_parameter("bottom_primary", bot_a.primary_color)
			_clothing_mat.set_shader_parameter("bottom_shadow", bot_a.shadow_color)

	_clothing_mat.set_shader_parameter("shoes_equipped", shoe_a != null)
	if shoe_a != null:
		_clothing_mat.set_shader_parameter("shoes_primary", shoe_a.primary_color)
		_clothing_mat.set_shader_parameter("shoes_shadow", shoe_a.shadow_color)

	_clothing_mat.set_shader_parameter("gloves_equipped", glove_a != null)
	if glove_a != null:
		_clothing_mat.set_shader_parameter("gloves_primary", glove_a.primary_color)
		_clothing_mat.set_shader_parameter("gloves_shadow", glove_a.shadow_color)


func _get_head_anchor(anim: StringName, frame: int) -> Vector3:
	var arr: Array = HEAD_ANCHORS.get(anim, HEAD_ANCHORS[&"idle"])
	return arr[clampi(frame, 0, arr.size() - 1)]


func _get_torso_anchor(anim: StringName, frame: int) -> Vector4:
	var arr: Array = TORSO_ANCHORS.get(anim, TORSO_ANCHORS[&"idle"])
	return arr[clampi(frame, 0, arr.size() - 1)]


func _update_worn_accessories() -> void:
	if not sprite:
		return
	var anim: StringName = sprite.animation
	var f: int = sprite.frame
	var head_a: Vector3 = _get_head_anchor(anim, f)
	var torso_a: Vector4 = _get_torso_anchor(anim, f)

	var hat: ArmorData = equipped_armor.get("hat", null) as ArmorData
	if _worn_hat:
		if hat != null and hat.wear_texture != null:
			_worn_hat.texture = hat.wear_texture
			_worn_hat.visible = true
			var hpos := Vector2(head_a.x + hat.wear_offset.x, head_a.y + hat.wear_offset.y)
			var hrot: float = head_a.z
			if anim == &"climb" or anim == &"climb_rope":
				hpos = Vector2(head_a.x, head_a.y + hat.wear_offset.y)
				hrot = 0.0
			_worn_hat.flip_h = sprite.flip_h
			if sprite.flip_h:
				_worn_hat.position = Vector2(-hpos.x, hpos.y)
				_worn_hat.rotation_degrees = -hrot
			else:
				_worn_hat.position = hpos
				_worn_hat.rotation_degrees = hrot
		else:
			_worn_hat.visible = false

	var cape: ArmorData = equipped_armor.get("cape", null) as ArmorData
	if _worn_cape:
		if cape != null and cape.wear_texture != null:
			_worn_cape.texture = cape.wear_texture
			_worn_cape.visible = true
			# Pin rotation pivot (0,0) directly onto the shoulder clasp so the cape NEVER detaches or floats!
			_worn_cape.offset = Vector2(5.5, 6.5) if sprite.flip_h else Vector2(-5.5, 6.5)
			var cpos := Vector2(torso_a.x + cape.wear_offset.x, torso_a.y + cape.wear_offset.y)
			var crot: float = 0.0
			var cz: int = -3
			if anim == &"prone" or anim == &"prone_attack":
				crot = 62.0
				cz = 2
			elif anim == &"climb" or anim == &"climb_rope":
				crot = -16.0
				cz = 1
			elif anim == &"walk":
				crot = [6.0, 11.0, 8.0, 5.0, 7.0, 12.0, 9.0, 6.0][clampi(f, 0, 7)]
			elif anim == &"jump":
				crot = [4.0, 18.0, 20.0, 16.0][clampi(f, 0, 3)]
			elif anim == &"fall":
				crot = 24.0
			elif anim == &"land":
				crot = 8.0
			elif _is_attack_animation(anim):
				crot = [2.0, -4.0, 14.0, 20.0, 16.0, 8.0, 4.0, 1.0][clampi(f, 0, 7)]
			else:
				crot = [0.0, 1.0, 2.0, 3.0, 2.0, 1.0, 0.0, 0.0][clampi(f, 0, 7)]
			_worn_cape.z_index = cz
			_worn_cape.flip_h = sprite.flip_h
			if sprite.flip_h:
				_worn_cape.position = Vector2(-cpos.x, cpos.y)
				_worn_cape.rotation_degrees = -crot
			else:
				_worn_cape.position = cpos
				_worn_cape.rotation_degrees = crot
		else:
			_worn_cape.visible = false


func _update_held_weapon() -> void:
	if not held_weapon or not sprite:
		return
	var weapon: WeaponData = _get_active_weapon()
	var tex: Texture2D = weapon.held_texture
	var anim: StringName = sprite.animation
	var is_claw: bool = weapon.wield_stance == &"2h_claw"

	# Hide held weapon when unarmed or during baked dagger slash animation
	if tex == null or weapon.is_unarmed:
		held_weapon.visible = false
		return
	if anim == &"attack_dagger":
		held_weapon.visible = false
		return

	var anchors: Array = HAND_ANCHORS.get(anim, [])
	if anchors.is_empty():
		held_weapon.visible = false
		return

	var idx: int = clampi(sprite.frame, 0, anchors.size() - 1)
	var a: Vector3 = anchors[idx]
	var pos := Vector2(a.x, a.y)
	var rot_deg: float = a.z
	var z_ord: int = 1

	# Exact per-frame torso center for back-slung weapons so they stay glued to the body!
	var torso_a: Vector4 = _get_torso_anchor(anim, idx)
	var body_bob: float = torso_a.w - 4.5

	if anim == &"climb" or anim == &"climb_rope":
		if is_claw:
			# Claw ALWAYS stays mounted right on the player's climbing hand!
			pos = Vector2(a.x, a.y)
			rot_deg = a.z
			z_ord = 1
		else:
			# ALL other weapons (including Staff) strap diagonally onto the player's back (on top of Shield z=1)!
			pos = Vector2(torso_a.z, torso_a.w + 1.5)
			rot_deg = 0.0 if weapon.wield_stance == &"2h_bow" else 50.0
			z_ord = 2
	elif anim == &"prone" or anim == &"prone_attack":
		if is_claw:
			# Claw ALWAYS stays mounted on the player's hand while prone & prone-attacking!
			pos = Vector2(a.x, a.y)
			rot_deg = a.z
			z_ord = 1
		else:
			# ALL other weapons rest flat along the player's horizontal back (on top of Shield z=1)!
			pos = Vector2(torso_a.z - 5.5, torso_a.w - 1.5)
			rot_deg = 178.0
			z_ord = 2
	elif anim == &"attack_2h_swing":
		# Professional two-handed Vom Tag overhead cleave (behind head on wind-up/re-sling, sweeping in front on cleave!)
		pos = Vector2(a.x, a.y)
		rot_deg = a.z
		z_ord = -1 if idx in [0, 1, 7] else 1
	elif anim == &"attack_thrust":
		# Professional fencing / spear / longsword horizontal lunge!
		var slide_extra: float = 0.0
		if weapon.wield_stance in [&"2h_heavy", &"2h_pole", &"1h_staff"]:
			slide_extra = [-1.0, -1.0, 1.5, 2.0, 1.5, 0.0, -0.5, 0.0][idx]
		pos = Vector2(a.x + slide_extra, a.y)
		rot_deg = a.z
		if idx == 7 and weapon.wield_stance in [&"2h_heavy", &"2h_pole"]:
			pos = Vector2(-2.5, 3.0)
			rot_deg = 50.0
			z_ord = -1
		else:
			z_ord = 1
	elif anim == &"attack_claw_throw":
		# Authentic Shinobi / MapleStory Assassin throwing-star & knife whip-flick!
		pos = Vector2(a.x, a.y)
		rot_deg = a.z
		z_ord = 1
	elif anim == &"attack_swing":
		# Professional 1H martial diagonal cut (or ranged melee whack!)
		pos = Vector2(a.x, a.y)
		rot_deg = a.z
		z_ord = 1
	elif anim == &"attack_bow":
		# Bow draw & release: swap to taut drawn-string bow on frames 2..4!
		pos = Vector2(a.x, a.y)
		rot_deg = a.z
		z_ord = 1
		if sprite.frame in [2, 3, 4]:
			tex = HELD_BOW_DRAWN
	elif anim == &"attack_crossbow":
		# Light Crossbow & Heavy Crossbow bolt-nock, aim, and recoil cycle!
		if weapon.wield_stance == &"2h_crossbow":
			var ha: Vector3 = HEAVY_CROSSBOW_ATTACK_ANCHORS[clampi(sprite.frame, 0, HEAVY_CROSSBOW_ATTACK_ANCHORS.size() - 1)]
			pos = Vector2(ha.x, ha.y)
			rot_deg = ha.z
		else:
			pos = Vector2(a.x, a.y)
			rot_deg = a.z
		z_ord = 1
	elif anim == &"attack":
		# Straight forward lunge/jab
		pos = Vector2(a.x, a.y)
		rot_deg = 0.0
		z_ord = 1
	else:
		# Authentic idle / walk / jump wielding stance per weapon category!
		match weapon.wield_stance:
			&"1h_blade":
				# Held casually in near hand, sits cleanly on top of back shield
				pos = Vector2(a.x, a.y)
				rot_deg = a.z
				z_ord = 1
			&"1h_staff":
				# Gripped at the middle of the shaft; rests upright on the ground when idle, lifts while moving!
				if anim == &"idle" or anim == &"land":
					pos = Vector2(8.0, 9.5 + body_bob * 0.2)
					rot_deg = -88.0
				else:
					pos = Vector2(7.5, 6.0 + body_bob)
					rot_deg = -74.0 + (a.z - 22.0) * 0.25
				z_ord = 1
			&"2h_heavy", &"2h_pole":
				# All 2H melee weapons (2H Sword/Axe/Hammer/Spear/Polearm) slung diagonally snug against the back!
				var walk_sway: float = (a.z - 22.0) * 0.14 if anim == &"walk" else 0.0
				pos = Vector2(torso_a.z - 1.5, torso_a.w - 1.2)
				rot_deg = 50.0 + walk_sway
				z_ord = -1
			&"2h_bow":
				# Bow straps cleanly right onto the player's back when not attacking!
				var bow_sway: float = (a.z - 22.0) * 0.12 if anim == &"walk" else 0.0
				pos = Vector2(torso_a.z - 2.2, torso_a.w - 1.2)
				rot_deg = -18.0 + bow_sway
				z_ord = -1
			&"1h_crossbow":
				# Compact 1-Handed Light Crossbow held at the near hand (leaves off-hand free for Shield!)
				pos = Vector2(a.x + 2.5, a.y - 1.5)
				rot_deg = 6.0 + (a.z - 22.0) * 0.25
				z_ord = 1
			&"2h_crossbow":
				# 2-Handed Heavy Crossbow straps diagonally snug onto the player's back when not attacking!
				var xb_sway: float = (a.z - 22.0) * 0.12 if anim == &"walk" else 0.0
				pos = Vector2(torso_a.z - 2.2, torso_a.w - 0.8)
				rot_deg = 48.0 + xb_sway
				z_ord = -1
			&"2h_claw":
				# MapleStory Assassin claw: ALWAYS sits directly over the near hand!
				# Points straight down toward the ground (90 deg) when idle, and swings naturally with the arm!
				if anim == &"idle":
					pos = Vector2(a.x + 0.2, a.y - 0.2)
					rot_deg = 90.0
				elif anim == &"walk":
					pos = Vector2(a.x, a.y)
					rot_deg = 90.0 + (a.z - 22.0) * 0.75
				elif anim == &"jump" or anim == &"land":
					pos = Vector2(a.x + 0.2, a.y)
					rot_deg = 90.0 + (a.z - 22.0) * 0.55
				elif anim == &"fall":
					pos = Vector2(a.x, a.y)
					rot_deg = 74.0 + (a.z + 25.0) * 0.40
				else:
					pos = Vector2(a.x, a.y)
					rot_deg = 90.0
				z_ord = 1

	held_weapon.texture = tex
	held_weapon.z_index = z_ord
	held_weapon.visible = true
	if sprite.flip_h:
		held_weapon.flip_h = true
		held_weapon.position = Vector2(-pos.x, pos.y)
		held_weapon.rotation_degrees = -rot_deg
	else:
		held_weapon.flip_h = false
		held_weapon.position = pos
		held_weapon.rotation_degrees = rot_deg


func _update_held_shield() -> void:
	if not held_shield or not sprite:
		return
	var anim: StringName = sprite.animation
	if equipped_shield == null or equipped_shield.held_texture == null:
		held_shield.visible = false
		return

	held_shield.texture = equipped_shield.held_texture
	held_shield.visible = true
	var torso_a: Vector4 = _get_torso_anchor(anim, sprite.frame)
	var dx_body: float = torso_a.z - (-1.0)
	var dy_body: float = torso_a.w - 4.5

	var pos := Vector2.ZERO
	var rot_deg: float = 0.0
	if anim == &"climb" or anim == &"climb_rope":
		# Strapped visibly right on the climbing character's back (underneath weapon at z=2!)
		pos = Vector2(torso_a.z, torso_a.w + 2.0)
		rot_deg = 0.0
		held_shield.z_index = 1
	elif anim == &"prone" or anim == &"prone_attack":
		# Resting flat along the character's horizontal back (underneath weapon at z=2!)
		pos = Vector2(torso_a.z - 4.5, torso_a.w - 0.5)
		rot_deg = 86.0
		held_shield.z_index = 1
	else:
		# Shield hugs the player's back (z=-2) when idle/moving, and moves cleanly with the torso into guard!
		var in_use: bool = _is_attack_animation(anim) or (Time.get_ticks_msec() < _shield_guard_until_ms)
		var base_anchor: Vector2 = SHIELD_ANCHOR_GUARD if in_use else SHIELD_ANCHOR_BACK
		held_shield.z_index = -1 if in_use else -2
		pos = Vector2(base_anchor.x + dx_body, base_anchor.y + dy_body)
		rot_deg = 0.0

	if sprite.flip_h:
		held_shield.flip_h = true
		held_shield.position = Vector2(-pos.x, pos.y)
		held_shield.rotation_degrees = -rot_deg
	else:
		held_shield.flip_h = false
		held_shield.position = pos
		held_shield.rotation_degrees = rot_deg


func _update_nocked_ammo() -> void:
	if not nocked_ammo or not sprite:
		return
	var anim: StringName = sprite.animation
	var f: int = sprite.frame

	if anim == &"attack_bow" and f in [1, 2, 3, 4]:
		# Visible nocked arrow pulling smoothly back with the bowstring before release on frame 5!
		var arrow_offsets: Dictionary = {
			1: Vector2(10.0, 2.5),
			2: Vector2( 8.2, 2.5),
			3: Vector2( 6.0, 2.5),
			4: Vector2( 5.5, 2.5),
		}
		var pos: Vector2 = arrow_offsets[f]
		nocked_ammo.texture = PROJ_ARROW_TEX
		nocked_ammo.z_index = 2
		nocked_ammo.visible = true
		if sprite.flip_h:
			nocked_ammo.flip_h = true
			nocked_ammo.position = Vector2(-pos.x, pos.y)
			nocked_ammo.rotation_degrees = 0.0
		else:
			nocked_ammo.flip_h = false
			nocked_ammo.position = pos
			nocked_ammo.rotation_degrees = 0.0
		return

	if anim == &"attack_crossbow" and f in [1, 2, 3, 4]:
		# Visible steel bolt dropping onto the crossbow rail, locking in, and aiming before fire on frame 5!
		var is_heavy: bool = _get_active_weapon().wield_stance == &"2h_crossbow"
		var bolt_poses: Dictionary = {
			1: Vector3( 8.5, 2.0, 16.0) if is_heavy else Vector3(7.0, 2.0, 18.0),
			2: Vector3( 9.5, 4.5,  4.0) if is_heavy else Vector3(7.5, 4.5,  6.0),
			3: Vector3(12.0, 3.5,  0.0) if is_heavy else Vector3(9.5, 3.5,  0.0),
			4: Vector3(12.0, 3.5,  0.0) if is_heavy else Vector3(9.5, 3.5,  0.0),
		}
		var bp: Vector3 = bolt_poses[f]
		nocked_ammo.texture = PROJ_BOLT_TEX
		nocked_ammo.z_index = 2
		nocked_ammo.visible = true
		if sprite.flip_h:
			nocked_ammo.flip_h = true
			nocked_ammo.position = Vector2(-bp.x, bp.y)
			nocked_ammo.rotation_degrees = -bp.z
		else:
			nocked_ammo.flip_h = false
			nocked_ammo.position = Vector2(bp.x, bp.y)
			nocked_ammo.rotation_degrees = bp.z
		return

	nocked_ammo.visible = false


func _update_animation() -> void:
	var on_floor: bool = is_on_floor()

	if _is_climbing:
		_is_prone = false
		_is_attacking = false
		_is_prone_attacking = false
		_is_landing = false
		_was_on_floor = false
		var on_rope: bool = _current_ladder != null and bool(_current_ladder.get("is_rope"))
		_set_animation(&"climb_rope" if on_rope else &"climb", absf(velocity.y) <= 1.0)
		return

	if _is_attacking:
		# If player stood up mid-prone-attack, cancel prone attack cleanly
		if _is_prone_attacking and not _is_prone:
			_is_attacking = false
			_is_prone_attacking = false
		else:
			_was_on_floor = on_floor
			return

	if not on_floor:
		if velocity.y < 0.0:
			_is_prone = false
			_is_landing = false
			_was_on_floor = false
			_set_animation(&"jump", false)
			return
		# Ignore tiny 1-2 frame crest detachments when walking onto a downhill slope
		if _coyote_timer <= 0.02 or velocity.y > 140.0:
			_is_prone = false
			_is_landing = false
			_was_on_floor = false
			_set_animation(&"fall", false)
			return

	if _is_prone:
		_is_landing = false
		_was_on_floor = true
		_set_animation(&"prone", false)
		return

	if not _was_on_floor:
		_was_on_floor = true
		if absf(velocity.x) <= 15.0:
			_is_landing = true
			_set_animation(&"land", false, true)
			return

	if absf(velocity.x) > 10.0:
		_is_landing = false
		_set_animation(&"walk", false)
	elif not _is_landing:
		_set_animation(&"idle", false)


func _set_animation(anim_name: StringName, paused: bool, restart: bool = false) -> void:
	synced_anim = String(anim_name)
	synced_anim_paused = paused
	if not sprite or not sprite.sprite_frames or not sprite.sprite_frames.has_animation(anim_name):
		return

	if anim_name == &"prone_attack":
		sprite.speed_scale = get_prone_anim_speed_scale()  # Prone attack always plays at Bare Fists speed!
	elif _is_attack_animation(anim_name):
		sprite.speed_scale = get_attack_anim_speed_scale()
	else:
		sprite.speed_scale = 1.0

	if restart:
		sprite.stop()
		sprite.play(anim_name)
	elif sprite.animation != anim_name:
		sprite.play(anim_name)

	if paused:
		sprite.pause()
	elif not sprite.is_playing() and sprite.sprite_frames.get_animation_loop(anim_name):
		sprite.play(anim_name)
	_update_held_gear()


func _apply_synced_animation() -> void:
	var anim_name := StringName(synced_anim)
	if not sprite or not sprite.sprite_frames or not sprite.sprite_frames.has_animation(anim_name):
		return

	if anim_name == &"prone_attack":
		sprite.speed_scale = get_prone_anim_speed_scale()
	elif _is_attack_animation(anim_name):
		sprite.speed_scale = get_attack_anim_speed_scale()
	else:
		sprite.speed_scale = 1.0

	if sprite.animation != anim_name:
		sprite.play(anim_name)

	if synced_anim_paused:
		sprite.pause()
	elif not sprite.is_playing() and sprite.sprite_frames.get_animation_loop(anim_name):
		sprite.play(anim_name)
	_update_held_gear()


func _on_sprite_animation_finished() -> void:
	if _is_attack_animation(sprite.animation):
		_is_attacking = false
		_is_prone_attacking = false
		if is_multiplayer_authority():
			_update_animation()
		else:
			_apply_synced_animation()
	elif sprite.animation == &"land":
		_is_landing = false
		if is_multiplayer_authority():
			_update_animation()


# --- INVENTORY, AMMO, SHIELD & WEAPON SYSTEM ---

static func get_item_tab(res: Resource) -> int:
	if res is WeaponData or res is ShieldData or res is ArmorData:
		return INV_TAB_EQUIP
	if res is AmmoData:
		return INV_TAB_USE
	if res is ItemData and (res as ItemData).category == "consumable":
		return INV_TAB_USE
	return INV_TAB_ETC


func _init_starter_inventory() -> void:
	inventory.clear()
	inventory.resize(INVENTORY_SIZE)
	for entry in STARTER_ITEM_LOADOUT:
		var path: String = entry[0]
		var cnt: int = entry[1]
		if ResourceLoader.exists(path):
			var res := load(path)
			if res is Resource:
				if res is AmmoData:
					cnt = mini(cnt, (res as AmmoData).max_stack)
				var tab: int = get_item_tab(res)
				var slot_i: int = _find_empty_slot_for_tab(tab)
				if slot_i != -1:
					inventory[slot_i] = {"item": res, "count": cnt}
	inventory_changed.emit()


func _get_bare_fists() -> WeaponData:
	if _default_weapon == null:
		if ResourceLoader.exists(BARE_FISTS_PATH):
			var loaded := load(BARE_FISTS_PATH)
			if loaded is WeaponData:
				_default_weapon = loaded
		if _default_weapon == null:
			_default_weapon = WeaponData.new()
			_default_weapon.weapon_name = "Bare Fists"
			_default_weapon.is_unarmed = true
			_default_weapon.attack_cooldown_ms = 720
			_default_weapon.attack_speed = 1.0
			_default_weapon.attack_speed_label = "Fast (5)"
			_default_weapon.attack_box_size = Vector2(22.0, 8.0)
			_default_weapon.attack_box_offset = Vector2(18.0, -3.0)
			_default_weapon.min_damage = 1
			_default_weapon.max_damage = 1
			_default_weapon.level_damage_scale = 0.05
			_default_weapon.crit_chance = 0.1
	return _default_weapon


func _get_active_weapon() -> WeaponData:
	if equipped_weapon != null:
		return equipped_weapon
	return _get_bare_fists()


func is_unarmed() -> bool:
	return _get_active_weapon().is_unarmed


func get_armor_bonus(field: String) -> int:
	var total: int = 0
	for k in ARMOR_SLOTS:
		var a = equipped_armor.get(k, null)
		if a is ArmorData:
			total += int(a.get(field))
	return total


func get_total_defense() -> int:
	var shield_def: int = equipped_shield.defense if equipped_shield != null else 0
	var armor_def: int = get_armor_bonus("defense")
	var vit_def: int = int(floor(float(maxi(0, stat_vit + get_armor_bonus("bonus_vit") - BASE_ATTRIBUTE_VALUE)) / 3.0))
	return shield_def + armor_def + vit_def


func get_total_dodge_chance() -> float:
	var agi_bonus: float = float(maxi(0, stat_agi + get_armor_bonus("bonus_agi") - BASE_ATTRIBUTE_VALUE)) * 0.0025
	return clampf(dodge_chance + agi_bonus, 0.0, 0.40)


func get_total_crit_chance() -> float:
	var luk_bonus: float = float(maxi(0, stat_luk + get_armor_bonus("bonus_luk") - BASE_ATTRIBUTE_VALUE)) * 0.003
	return clampf(_get_active_weapon().crit_chance + luk_bonus, 0.0, 0.85)


func get_stat_damage_bonus(weapon: WeaponData) -> int:
	if weapon == null or weapon.is_unarmed or weapon.magic_attack > 0:
		return 0
	var atk_b: int = get_armor_bonus("bonus_atk")
	if weapon.ammo_type in ["arrow", "bolt"]:
		return atk_b + int(floor(float(maxi(0, stat_dex + get_armor_bonus("bonus_dex") - BASE_ATTRIBUTE_VALUE)) * 0.3))
	if weapon.wield_stance == &"2h_claw" or weapon.swing_animation == &"attack_dagger":
		return atk_b + int(floor(float(maxi(0, stat_luk + get_armor_bonus("bonus_luk") - BASE_ATTRIBUTE_VALUE)) * 0.3))
	return atk_b + int(floor(float(maxi(0, stat_str + get_armor_bonus("bonus_str") - BASE_ATTRIBUTE_VALUE)) * 0.3))


func get_total_magic_attack() -> int:
	var w: WeaponData = _get_active_weapon()
	if w.magic_attack <= 0:
		return 0
	return w.magic_attack + int(floor(float(maxi(0, stat_int + get_armor_bonus("bonus_int") - BASE_ATTRIBUTE_VALUE)) * 0.6))


func allocate_stat(stat_key: String) -> void:
	if stat_points <= 0:
		return
	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			_apply_stat_allocation(stat_key)
		elif is_multiplayer_authority():
			request_allocate_stat.rpc_id(1, stat_key)
	else:
		_apply_stat_allocation(stat_key)


@rpc("any_peer", "reliable")
func request_allocate_stat(stat_key: String) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	_apply_stat_allocation(stat_key)


func _apply_stat_allocation(stat_key: String) -> void:
	if stat_points <= 0:
		return
	match stat_key:
		"str":
			stat_str += 1
		"dex":
			stat_dex += 1
		"int":
			stat_int += 1
			max_mp += 6
			current_mp = mini(max_mp, current_mp + 6)
		"luk":
			stat_luk += 1
		"agi":
			stat_agi += 1
		"vit":
			stat_vit += 1
			max_hp += 12
			current_hp = mini(max_hp, current_hp + 12)
		_:
			return
	stat_points -= 1
	_on_weapon_updated()
	_record_progress_server("allocated_stat", 1)
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_sync_stats.rpc(level, current_hp, max_hp, current_exp, exp_to_next)
		_sync_attributes.rpc(stat_points, stat_str, stat_dex, stat_int, stat_luk, stat_agi, stat_vit)
		_sync_vitals_and_economy()
	else:
		stats_changed.emit()


@rpc("any_peer", "call_local", "reliable")
func _sync_attributes(p_pts: int, p_str: int, p_dex: int, p_int: int, p_luk: int, p_agi: int, p_vit: int) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	stat_points = p_pts
	stat_str = p_str
	stat_dex = p_dex
	stat_int = p_int
	stat_luk = p_luk
	stat_agi = p_agi
	stat_vit = p_vit
	_on_weapon_updated()
	stats_changed.emit()


func get_shield_block_chance(monster_attack: int = 12) -> float:
	if equipped_shield == null:
		return 0.0
	# Flat 3% base block chance while wearing a shield, scaling with DEF vs monster attack, capped at 20%!
	var ratio: float = float(get_total_defense()) / maxf(1.0, float(monster_attack))
	return clampf(0.03 + ratio * 0.17, 0.03, 0.20)


func get_ammo_count(ammo_type: String) -> int:
	if ammo_type == "":
		return 0
	var total: int = 0
	for slot in inventory:
		if slot is Dictionary and slot.get("item") is AmmoData:
			var a := slot["item"] as AmmoData
			if a.ammo_type == ammo_type:
				total += int(slot.get("count", 0))
	return total


func consume_ammo(ammo_type: String) -> AmmoData:
	if ammo_type == "":
		return null
	for i in range(inventory.size()):
		var slot = inventory[i]
		if slot is Dictionary and slot.get("item") is AmmoData:
			var a := slot["item"] as AmmoData
			if a.ammo_type == ammo_type and int(slot.get("count", 0)) > 0:
				slot["count"] = int(slot["count"]) - 1
				if slot["count"] <= 0:
					inventory[i] = null
				inventory_changed.emit()
				return a
	return null


func get_active_ammo(ammo_type: String) -> AmmoData:
	if ammo_type == "":
		return null
	for slot in inventory:
		if slot is Dictionary and slot.get("item") is AmmoData:
			var a := slot["item"] as AmmoData
			if a.ammo_type == ammo_type and int(slot.get("count", 0)) > 0:
				return a
	return null


func prioritize_ammo_slot(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= inventory.size():
		return false
	var slot = inventory[slot_index]
	if not (slot is Dictionary) or not (slot.get("item") is AmmoData):
		return false
	var target_ammo := slot["item"] as AmmoData
	# Swap with the earliest slot of the same ammo_type so this stack is consumed first!
	for i in range(slot_index):
		var other = inventory[i]
		if other is Dictionary and other.get("item") is AmmoData:
			if (other["item"] as AmmoData).ammo_type == target_ammo.ammo_type:
				inventory[i] = slot
				inventory[slot_index] = other
				inventory_changed.emit()
				if multiplayer.has_multiplayer_peer() and not multiplayer.is_server() and is_multiplayer_authority():
					request_prioritize_ammo.rpc_id(1, slot_index)
				return true
	return false


@rpc("any_peer", "reliable")
func request_prioritize_ammo(slot_index: int) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	prioritize_ammo_slot(slot_index)


func _ammo_label(ammo_type: String) -> String:
	match ammo_type:
		"arrow": return "Arrows"
		"bolt": return "Crossbow Bolts"
		"star": return "Stars / Knives"
		_: return "Ammo"


func _find_empty_slot() -> int:
	return _find_empty_slot_for_tab(INV_TAB_EQUIP)


func _find_empty_slot_for_tab(tab_idx: int) -> int:
	var start_i: int = clampi(tab_idx, 0, 2) * INV_TAB_SIZE
	var end_i: int = mini(inventory.size(), start_i + INV_TAB_SIZE)
	for i in range(start_i, end_i):
		if inventory[i] == null:
			return i
	return -1


func _on_weapon_updated() -> void:
	_ranged_shot_token += 1
	var weapon: WeaponData = _get_active_weapon()
	var stat_dmg: int = get_stat_damage_bonus(weapon)
	attack_cooldown_ms = get_attack_cooldown_ms()
	attack_box_size = weapon.attack_box_size
	attack_box_offset = weapon.attack_box_offset
	min_damage = weapon.get_effective_min_damage(_level_min_damage_bonus) + stat_dmg
	max_damage = weapon.get_effective_max_damage(_level_max_damage_bonus) + stat_dmg
	crit_chance = get_total_crit_chance()
	_update_held_gear()
	weapon_changed.emit(weapon)


func _on_shield_updated() -> void:
	_update_held_gear()
	shield_changed.emit(equipped_shield)


func equip_from_inventory(slot_index: int) -> bool:
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server() and is_multiplayer_authority():
		request_equip_slot.rpc_id(1, slot_index)
		return true
	return _equip_from_inventory_server(slot_index)


@rpc("any_peer", "reliable")
func request_equip_slot(slot_index: int) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	_equip_from_inventory_server(slot_index)


func _equip_from_inventory_server(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= inventory.size():
		return false
	var slot = inventory[slot_index]
	if not (slot is Dictionary):
		return false
	var item: Resource = slot.get("item")

	if item is WeaponData:
		var new_weapon := item as WeaponData
		var previous: WeaponData = _get_active_weapon()
		var extra_synced: int = -1
		# 2-Handed weapons cannot be used with a Shield -> auto-unequip Shield into Equip tab!
		if new_weapon.is_two_handed and equipped_shield != null:
			var prev_shield: ShieldData = equipped_shield
			var empty_for_shield: int = _find_empty_slot_for_tab(INV_TAB_EQUIP)
			if empty_for_shield == -1 and previous != null and not previous.is_unarmed:
				return false
			if previous != null and not previous.is_unarmed:
				inventory[slot_index] = {"item": previous, "count": 1}
				inventory[empty_for_shield] = {"item": prev_shield, "count": 1}
				extra_synced = empty_for_shield
			else:
				inventory[slot_index] = {"item": prev_shield, "count": 1}
			equip_shield(null)
		else:
			if previous != null and not previous.is_unarmed:
				inventory[slot_index] = {"item": previous, "count": 1}
			else:
				inventory[slot_index] = null

		equip_weapon(new_weapon)
		_sync_slot_to_owner(slot_index)
		if extra_synced != -1:
			_sync_slot_to_owner(extra_synced)
		inventory_changed.emit()
		return true

	if item is ShieldData:
		var new_shield := item as ShieldData
		var cur_weapon: WeaponData = _get_active_weapon()
		var prev_shield: ShieldData = equipped_shield
		var extra_synced: int = -1

		# Equipping a Shield while holding a 2H weapon auto-unequips the 2H weapon!
		if cur_weapon.is_two_handed:
			if prev_shield != null:
				var extra_slot: int = _find_empty_slot_for_tab(INV_TAB_EQUIP)
				if extra_slot == -1:
					return false
				inventory[slot_index] = {"item": prev_shield, "count": 1}
				inventory[extra_slot] = {"item": cur_weapon, "count": 1}
				extra_synced = extra_slot
			else:
				inventory[slot_index] = {"item": cur_weapon, "count": 1}
			equip_weapon(_get_bare_fists())
		else:
			if prev_shield != null:
				inventory[slot_index] = {"item": prev_shield, "count": 1}
			else:
				inventory[slot_index] = null

		equip_shield(new_shield)
		_sync_slot_to_owner(slot_index)
		if extra_synced != -1:
			_sync_slot_to_owner(extra_synced)
		inventory_changed.emit()
		return true

	if item is ArmorData:
		var new_armor := item as ArmorData
		var skey: String = new_armor.slot_type
		if not ARMOR_SLOTS.has(skey):
			return false
		var to_return: Array[ArmorData] = []
		if skey == "overall":
			if equipped_armor.get("overall") is ArmorData:
				to_return.append(equipped_armor["overall"])
			if equipped_armor.get("top") is ArmorData:
				to_return.append(equipped_armor["top"])
			if equipped_armor.get("bottom") is ArmorData:
				to_return.append(equipped_armor["bottom"])
		elif skey == "top" or skey == "bottom":
			if equipped_armor.get(skey) is ArmorData:
				to_return.append(equipped_armor[skey])
			if equipped_armor.get("overall") is ArmorData:
				to_return.append(equipped_armor["overall"])
		else:
			if equipped_armor.get(skey) is ArmorData:
				to_return.append(equipped_armor[skey])

		# Ensure enough room in Equip tab for any swapped-out items
		var extra_needed: int = maxi(0, to_return.size() - 1)
		var extra_slots: Array[int] = []
		if extra_needed > 0:
			var tab_start: int = INV_TAB_EQUIP * INV_TAB_SIZE
			for i in range(tab_start, tab_start + INV_TAB_SIZE):
				if i != slot_index and inventory[i] == null:
					extra_slots.append(i)
					if extra_slots.size() >= extra_needed:
						break
			if extra_slots.size() < extra_needed:
				return false

		# Place returned item(s) back into Equip tab
		if to_return.is_empty():
			inventory[slot_index] = null
		else:
			inventory[slot_index] = {"item": to_return[0], "count": 1}
			for j in range(1, to_return.size()):
				inventory[extra_slots[j - 1]] = {"item": to_return[j], "count": 1}

		# Clear conflicting slots and equip the new piece!
		if skey == "overall":
			_set_armor_slot_server("top", null)
			_set_armor_slot_server("bottom", null)
		elif skey == "top" or skey == "bottom":
			_set_armor_slot_server("overall", null)
		_set_armor_slot_server(skey, new_armor)

		_sync_slot_to_owner(slot_index)
		for es in extra_slots:
			_sync_slot_to_owner(es)
		inventory_changed.emit()
		return true

	return false


func unequip_armor(slot_key: String) -> bool:
	if not ARMOR_SLOTS.has(slot_key):
		return false
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server() and is_multiplayer_authority():
		request_unequip_armor.rpc_id(1, slot_key)
		return true
	return _unequip_armor_server(slot_key)


@rpc("any_peer", "reliable")
func request_unequip_armor(slot_key: String) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	_unequip_armor_server(slot_key)


func _unequip_armor_server(slot_key: String) -> bool:
	if not ARMOR_SLOTS.has(slot_key):
		return false
	var cur = equipped_armor.get(slot_key, null)
	if not (cur is ArmorData):
		return false
	var empty_idx: int = _find_empty_slot_for_tab(INV_TAB_EQUIP)
	if empty_idx == -1:
		return false
	inventory[empty_idx] = {"item": cur, "count": 1}
	_set_armor_slot_server(slot_key, null)
	_sync_slot_to_owner(empty_idx)
	inventory_changed.emit()
	return true


func _set_armor_slot_server(slot_key: String, armor: ArmorData) -> void:
	equipped_armor[slot_key] = armor
	_reapply_armor_vital_bonuses_server()
	_on_armor_updated()
	var apath: String = armor.resource_path if armor != null else ""
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_sync_armor_slot.rpc(slot_key, apath)


func _reapply_armor_vital_bonuses_server() -> void:
	var new_hp_b: int = get_armor_bonus("bonus_hp")
	var new_mp_b: int = get_armor_bonus("bonus_mp")
	var d_hp: int = new_hp_b - _applied_armor_hp_bonus
	var d_mp: int = new_mp_b - _applied_armor_mp_bonus
	_applied_armor_hp_bonus = new_hp_b
	_applied_armor_mp_bonus = new_mp_b
	if d_hp != 0:
		max_hp = maxi(20, max_hp + d_hp)
		current_hp = clampi(current_hp + maxi(0, d_hp), 1, max_hp)
	if d_mp != 0:
		max_mp = maxi(10, max_mp + d_mp)
		current_mp = clampi(current_mp + maxi(0, d_mp), 0, max_mp)
	if d_hp != 0 or d_mp != 0:
		if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
			_sync_stats.rpc(level, current_hp, max_hp, current_exp, exp_to_next)
			_sync_vitals_and_economy()


func _on_armor_updated() -> void:
	_apply_clothing_shader()
	_update_worn_accessories()
	armor_changed.emit()
	stats_changed.emit()


@rpc("any_peer", "call_local", "reliable")
func _sync_armor_slot(slot_key: String, armor_res_path: String) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if not ARMOR_SLOTS.has(slot_key):
		return
	if armor_res_path != "" and ResourceLoader.exists(armor_res_path):
		var loaded := load(armor_res_path)
		if loaded is ArmorData:
			equipped_armor[slot_key] = loaded
			_on_armor_updated()
			return
	equipped_armor[slot_key] = null
	_on_armor_updated()


func unequip_weapon() -> bool:
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server() and is_multiplayer_authority():
		request_unequip_weapon.rpc_id(1)
		return true
	return _unequip_weapon_server()


@rpc("any_peer", "reliable")
func request_unequip_weapon() -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	_unequip_weapon_server()


func _unequip_weapon_server() -> bool:
	var current: WeaponData = _get_active_weapon()
	if current.is_unarmed:
		return false
	var empty_idx: int = _find_empty_slot_for_tab(INV_TAB_EQUIP)
	if empty_idx == -1:
		return false
	inventory[empty_idx] = {"item": current, "count": 1}
	equip_weapon(_get_bare_fists())
	_sync_slot_to_owner(empty_idx)
	inventory_changed.emit()
	return true


func unequip_shield() -> bool:
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server() and is_multiplayer_authority():
		request_unequip_shield.rpc_id(1)
		return true
	return _unequip_shield_server()


@rpc("any_peer", "reliable")
func request_unequip_shield() -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	_unequip_shield_server()


func _unequip_shield_server() -> bool:
	if equipped_shield == null:
		return false
	var empty_idx: int = _find_empty_slot_for_tab(INV_TAB_EQUIP)
	if empty_idx == -1:
		return false
	inventory[empty_idx] = {"item": equipped_shield, "count": 1}
	equip_shield(null)
	_sync_slot_to_owner(empty_idx)
	inventory_changed.emit()
	return true


func equip_weapon(weapon: WeaponData) -> void:
	equipped_weapon = weapon if weapon != null else _get_bare_fists()
	var active: WeaponData = _get_active_weapon()
	if not active.is_unarmed:
		if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
			_record_progress_server("equipped_weapon", 1)
		elif is_multiplayer_authority():
			report_tutorial_progress("equipped_weapon")
	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			_sync_weapon_path.rpc(active.resource_path)
		elif is_multiplayer_authority() and active.resource_path != "":
			request_equip_weapon.rpc_id(1, active.resource_path)


func equip_shield(shield: ShieldData) -> void:
	equipped_shield = shield
	var spath: String = shield.resource_path if shield != null else ""
	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			_sync_shield_path.rpc(spath)
		elif is_multiplayer_authority():
			request_equip_shield.rpc_id(1, spath)


@rpc("any_peer", "reliable")
func request_equip_weapon(weapon_resource_path: String) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	if not weapon_resource_path.begins_with("res://") or not ResourceLoader.exists(weapon_resource_path):
		return
	var loaded := load(weapon_resource_path)
	if loaded is WeaponData:
		if (loaded as WeaponData).is_two_handed and equipped_shield != null:
			equip_shield(null)
		equip_weapon(loaded)


@rpc("any_peer", "reliable")
func request_equip_shield(shield_resource_path: String) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	if shield_resource_path == "":
		equip_shield(null)
		return
	if not shield_resource_path.begins_with("res://") or not ResourceLoader.exists(shield_resource_path):
		return
	var loaded := load(shield_resource_path)
	if loaded is ShieldData:
		if _get_active_weapon().is_two_handed:
			equip_weapon(_get_bare_fists())
		equip_shield(loaded)


@rpc("any_peer", "call_local", "reliable")
func _sync_weapon_path(weapon_resource_path: String) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if weapon_resource_path != "" and ResourceLoader.exists(weapon_resource_path):
		var loaded := load(weapon_resource_path)
		if loaded is WeaponData:
			equipped_weapon = loaded
			return
	equipped_weapon = _get_bare_fists()


@rpc("any_peer", "call_local", "reliable")
func _sync_shield_path(shield_resource_path: String) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if shield_resource_path != "" and ResourceLoader.exists(shield_resource_path):
		var loaded := load(shield_resource_path)
		if loaded is ShieldData:
			equipped_shield = loaded
			return
	equipped_shield = null


func get_weapon_attack() -> int:
	return _get_active_weapon().weapon_attack


func get_magic_attack() -> int:
	return _get_active_weapon().magic_attack


func get_attack_cooldown_ms() -> int:
	var base_cd: int = _get_active_weapon().get_effective_cooldown_ms()
	var agi_mult: float = 1.0 + float(maxi(0, stat_agi - BASE_ATTRIBUTE_VALUE)) * 0.005
	return maxi(100, int(round(float(base_cd) / agi_mult)))


func get_attack_anim_speed_scale() -> float:
	return clampf(BASE_ATTACK_COOLDOWN_MS / float(get_attack_cooldown_ms()), 0.25, 3.0)


func get_prone_anim_speed_scale() -> float:
	return clampf(BASE_ATTACK_COOLDOWN_MS / float(_get_bare_fists().get_effective_cooldown_ms()), 0.25, 3.0)


func _get_player_half_height() -> float:
	if collision_shape and collision_shape.shape is CapsuleShape2D:
		return (collision_shape.shape as CapsuleShape2D).height * 0.5
	if collision_shape and collision_shape.shape is RectangleShape2D:
		return (collision_shape.shape as RectangleShape2D).size.y * 0.5
	return 40.0


func _get_enemy_world_rect(enemy: Node2D) -> Rect2:
	var col := enemy.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col and col.shape is RectangleShape2D:
		var sz: Vector2 = (col.shape as RectangleShape2D).size * col.global_scale
		return Rect2(col.global_position - sz * 0.5, sz)
	return Rect2(enemy.global_position - Vector2(16.0, 16.0), Vector2(32.0, 32.0))


func _get_weapon_melee_hit_rect(weapon: WeaponData, facing: float, is_stab: bool = false) -> Rect2:
	var box_offset: Vector2 = weapon.stab_box_offset if is_stab else weapon.attack_box_offset
	var box_size: Vector2 = weapon.stab_box_size if is_stab else weapon.attack_box_size
	var box_x: float = global_position.x + box_offset.x if facing > 0.0 else global_position.x - box_offset.x - box_size.x
	var box_y: float = global_position.y + box_offset.y
	var hit_bottom: float = maxf(box_y + box_size.y, global_position.y + _get_player_half_height())
	return Rect2(Vector2(box_x, box_y), Vector2(box_size.x, hit_bottom - box_y))


func _has_point_blank_enemy(weapon: WeaponData, facing: float) -> bool:
	var hit_rect: Rect2 = _get_weapon_melee_hit_rect(weapon, facing, false)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not (enemy is Node2D) or not enemy.has_method("take_damage"):
			continue
		if hit_rect.intersects(_get_enemy_world_rect(enemy)):
			return true
	return false


# --- SERVER-AUTHORITATIVE COMBAT, PROJECTILES, DAMAGE & LEVELING ---

@rpc("any_peer", "reliable")
func request_attack(is_prone_attack: bool = false, attack_variant: String = "swing") -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return

	# Prone attacks ALWAYS use Bare Fists stats & cooldown!
	var weapon: WeaponData = _get_bare_fists() if is_prone_attack else _get_active_weapon()

	# Server-side ground-only guard for Bows & Crossbows
	if not is_prone_attack and not weapon.can_attack_in_air:
		if (is_multiplayer_authority() and not is_on_floor()) or (synced_anim in ["jump", "fall"]):
			return

	var cooldown_ms: int = weapon.get_effective_cooldown_ms()
	var now: int = Time.get_ticks_msec()
	if now - _last_attack_ms < cooldown_ms - 50:
		return
	_last_attack_ms = now

	var facing: float = -1.0 if sprite.flip_h else 1.0

	# --- RANGED WEAPON (Bow / Crossbow / Claw) ---
	if not is_prone_attack and weapon.is_ranged:
		var has_ammo: bool = (weapon.ammo_type == "") or (get_ammo_count(weapon.ammo_type) > 0)
		var do_melee_whack: bool = (attack_variant == "whack") or (not has_ammo) or _has_point_blank_enemy(weapon, facing)

		if do_melee_whack:
			# Swing the Bow / Crossbow / Claw in melee for 1% damage (99% weaker than ammo attack!)
			var anim_speed_scale: float = get_attack_anim_speed_scale()
			_play_attack_effect.rpc(
				facing,
				"attack_swing",
				"swing",
				weapon.attack_box_size,
				weapon.attack_box_offset,
				weapon.attack_effect_color,
				anim_speed_scale
			)
			var whack_rect: Rect2 = _get_weapon_melee_hit_rect(weapon, facing, false)
			var closest_whack: Node2D = null
			var closest_whack_dist_sq: float = INF
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if not (enemy is Node2D) or not enemy.has_method("take_damage"):
					continue
				if whack_rect.intersects(_get_enemy_world_rect(enemy)):
					var dist_sq: float = (enemy.global_position - global_position).length_squared()
					if dist_sq < closest_whack_dist_sq:
						closest_whack_dist_sq = dist_sq
						closest_whack = enemy
			if closest_whack:
				var ref_ammo: AmmoData = get_active_ammo(weapon.ammo_type)
				var ammo_bonus: int = ref_ammo.bonus_damage if ref_ammo != null else 0
				var is_crit: bool = randf() < get_total_crit_chance()
				var stat_dmg_b: int = get_stat_damage_bonus(weapon)
				var full_ranged_dmg: int = randi_range(
					weapon.get_effective_min_damage(_level_min_damage_bonus) + ammo_bonus + stat_dmg_b,
					weapon.get_effective_max_damage(_level_max_damage_bonus) + ammo_bonus + stat_dmg_b
				)
				if is_crit:
					full_ranged_dmg = maxi(1, int(round(full_ranged_dmg * 1.6)))
				# 99% weaker than attacking with ammunition (1% of ranged damage, minimum 1)
				var whack_dmg: int = maxi(1, int(round(float(full_ranged_dmg) * weapon.melee_whack_damage_scale)))
				closest_whack.take_damage(whack_dmg, is_crit, self)
			return

		var ammo_used: AmmoData = null
		if weapon.ammo_type != "":
			ammo_used = consume_ammo(weapon.ammo_type)
			if ammo_used == null:
				return

		var proj_tex_path: String = ""
		var bonus_dmg: int = 0
		var spin_deg: float = weapon.projectile_spin_speed
		if ammo_used != null:
			bonus_dmg = ammo_used.bonus_damage
			if ammo_used.projectile_texture:
				proj_tex_path = ammo_used.projectile_texture.resource_path
			if ammo_used.spin_speed != 0.0:
				spin_deg = ammo_used.spin_speed
		elif weapon.projectile_texture != null:
			proj_tex_path = weapon.projectile_texture.resource_path

		var is_crit: bool = randf() < get_total_crit_chance()
		var stat_dmg_r: int = get_stat_damage_bonus(weapon)
		var dmg: int = randi_range(
			weapon.get_effective_min_damage(_level_min_damage_bonus) + bonus_dmg + stat_dmg_r,
			weapon.get_effective_max_damage(_level_max_damage_bonus) + bonus_dmg + stat_dmg_r
		)
		if is_crit:
			dmg = maxi(1, int(round(dmg * 1.6)))

		var anim_speed_scale: float = get_attack_anim_speed_scale()
		_play_attack_effect.rpc(
			facing,
			String(weapon.attack_animation),
			"none",
			weapon.attack_box_size,
			weapon.attack_box_offset,
			weapon.attack_effect_color,
			anim_speed_scale
		)

		# Bows & Crossbows nock/draw rapidly during frames 0..4 (5 * 0.30 = 1.50 frame-units, +233% faster!)
		# and release right on frame 5; Claws whip-flick on frame 2!
		if weapon.attack_animation in [&"attack_bow", &"attack_crossbow", &"attack_claw_throw"]:
			_ranged_shot_token += 1
			var token: int = _ranged_shot_token
			var release_frame: float = 2.0 if weapon.attack_animation == &"attack_claw_throw" else 1.5
			var release_delay: float = (release_frame / 12.6) / maxf(anim_speed_scale, 0.25)
			var proj_spd: float = weapon.projectile_speed
			var proj_rng: float = weapon.projectile_range
			get_tree().create_timer(release_delay).timeout.connect(func() -> void:
				if not is_inside_tree() or token != _ranged_shot_token or current_hp <= 0:
					return
				var release_pos: Vector2 = global_position + Vector2(24.0 * facing, 2.0)
				_spawn_projectile_rpc.rpc(
					release_pos,
					facing,
					proj_tex_path,
					proj_spd,
					proj_rng,
					spin_deg,
					dmg,
					is_crit
				)
			)
		else:
			var spawn_pos: Vector2 = global_position + Vector2(22.0 * facing, 2.0)
			_spawn_projectile_rpc.rpc(
				spawn_pos,
				facing,
				proj_tex_path,
				weapon.projectile_speed,
				weapon.projectile_range,
				spin_deg,
				dmg,
				is_crit
			)
		return

	# --- MELEE WEAPON (RANDOM SWING OR STAB) OR PRONE BAREFIST ATTACK ---
	var is_stab: bool = (not is_prone_attack) and weapon.has_swing_and_stab and (attack_variant == "stab")
	var anim_name_str: String
	var fx_kind: String
	var variant_mult: float = 1.0

	if is_prone_attack:
		anim_name_str = "prone_attack"
		fx_kind = "stab"
	elif weapon.has_swing_and_stab:
		if is_stab:
			anim_name_str = String(weapon.stab_animation)
			fx_kind = "stab"
			variant_mult = weapon.stab_damage_mult
		else:
			anim_name_str = String(weapon.swing_animation)
			# Novice Dagger's attack_dagger already has its baked steel crescent!
			fx_kind = "none" if weapon.swing_animation == &"attack_dagger" else "swing"
			variant_mult = weapon.swing_damage_mult
	else:
		anim_name_str = String(weapon.attack_animation)
		fx_kind = "stab"

	var box_size: Vector2 = weapon.stab_box_size if is_stab else weapon.attack_box_size
	var box_offset: Vector2 = Vector2(22.0, 22.0) if is_prone_attack else (weapon.stab_box_offset if is_stab else weapon.attack_box_offset)
	var anim_speed_scale: float = get_prone_anim_speed_scale() if is_prone_attack else get_attack_anim_speed_scale()

	_play_attack_effect.rpc(
		facing,
		anim_name_str,
		fx_kind,
		box_size,
		box_offset,
		weapon.attack_effect_color,
		anim_speed_scale
	)

	var box_x: float = global_position.x + box_offset.x if facing > 0.0 else global_position.x - box_offset.x - box_size.x
	var box_y: float = global_position.y + box_offset.y
	var hit_bottom: float = maxf(box_y + box_size.y, global_position.y + _get_player_half_height())
	var hit_rect := Rect2(Vector2(box_x, box_y), Vector2(box_size.x, hit_bottom - box_y))

	var closest_enemy: Node2D = null
	var closest_dist_sq: float = INF
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy is Node2D or not enemy.has_method("take_damage"):
			continue
		if hit_rect.intersects(_get_enemy_world_rect(enemy)):
			var dist_sq: float = (enemy.global_position - global_position).length_squared()
			if dist_sq < closest_dist_sq:
				closest_dist_sq = dist_sq
				closest_enemy = enemy

	if closest_enemy:
		var is_crit: bool = randf() < get_total_crit_chance()
		var stat_dmg_m: int = get_stat_damage_bonus(weapon)
		var base_dmg: int = randi_range(
			weapon.get_effective_min_damage(_level_min_damage_bonus) + stat_dmg_m,
			weapon.get_effective_max_damage(_level_max_damage_bonus) + stat_dmg_m
		)
		var dmg: int = maxi(1, int(round(float(base_dmg) * variant_mult)))
		if is_crit:
			dmg = maxi(1, int(round(dmg * 1.6)))
		closest_enemy.take_damage(dmg, is_crit, self)


@rpc("any_peer", "call_local", "reliable")
func _spawn_projectile_rpc(
	spawn_pos: Vector2,
	facing: float,
	tex_path: String,
	p_speed: float,
	p_range: float,
	p_spin: float,
	dmg: int,
	is_crit: bool
) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if tex_path == "" or not ResourceLoader.exists(tex_path):
		return
	var tex := load(tex_path)
	if not (tex is Texture2D):
		return

	var proj := Node2D.new()
	proj.set_script(PROJECTILE_SCRIPT)
	get_tree().current_scene.add_child(proj)
	proj.setup(
		spawn_pos,
		facing,
		tex,
		p_speed,
		p_range,
		p_spin,
		dmg,
		is_crit,
		multiplayer.is_server(),
		self
	)


func take_contact_damage(amount: int, from_pos: Vector2) -> void:
	if not multiplayer.is_server():
		return

	var now: int = Time.get_ticks_msec()
	if now - _last_damaged_ms < iframe_duration_ms:
		return
	_last_damaged_ms = now

	# 1. Player Dodge check (1% base + AGI scaling -> 0 damage + i-frame)
	if randf() < get_total_dodge_chance():
		_on_dodged_effect.rpc()
		return

	# 2. Shield Block check (3% base + scales with DEF vs monster attack, capped at 20% + full i-frame!)
	var block_chance: float = get_shield_block_chance(amount)
	if block_chance > 0.0 and randf() < block_chance:
		_on_blocked_effect.rpc()
		return

	# 3. Apply Shield Defense reduction (minimum 1 damage)
	var mitigated: int = maxi(1, amount - get_total_defense())
	current_hp = maxi(0, current_hp - mitigated)
	var knock_dir: float = -1.0 if global_position.x < from_pos.x else 1.0

	if current_hp <= 0:
		_ranged_shot_token += 1
		current_hp = max_hp
		current_mp = max_mp
		_sync_stats.rpc(level, current_hp, max_hp, current_exp, exp_to_next)
		_sync_vitals_and_economy()
		var respawn_pos := Vector2(-1635.0, 70.0)
		var wm := _get_world_map()
		if wm and wm.has_method("get_zone_spawn_position"):
			respawn_pos = wm.get_zone_spawn_position(current_zone_name)
		_respawn_client.rpc_id(get_multiplayer_authority(), respawn_pos)
		return

	_sync_stats.rpc(level, current_hp, max_hp, current_exp, exp_to_next)
	_on_damaged_effect.rpc(mitigated, knock_dir)


@rpc("any_peer", "call_local", "reliable")
func _on_blocked_effect() -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	_shield_guard_until_ms = Time.get_ticks_msec() + 700
	_update_held_shield()
	_spawn_floating_notice("BLOCK!", Color(0.45, 0.88, 1.0))
	SoundManager.play("block", -1.0, 0.05)
	_play_iframe_blink()


@rpc("any_peer", "call_local", "reliable")
func _on_dodged_effect() -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	_spawn_floating_notice("MISS!", Color(0.85, 0.95, 1.0))
	SoundManager.play("dodge_miss", -2.0, 0.06)
	_play_iframe_blink()


@rpc("any_peer", "call_local", "reliable")
func _on_damaged_effect(amount: int, knock_dir: float) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return

	_ranged_shot_token += 1
	if is_multiplayer_authority():
		if not _is_climbing:
			_is_prone = false
			_is_attacking = false
			_is_prone_attacking = false
			_is_landing = false
			_knockback_timer = knockback_lock_time
			_coyote_timer = 0.0
			_jump_buffer_timer = 0.0
			velocity = Vector2(knock_dir * knockback_velocity.x, knockback_velocity.y)

	_spawn_player_damage_number(amount)
	SoundManager.play("player_hurt", -2.0, 0.05)
	_play_iframe_blink()


@rpc("any_peer", "call_local", "reliable")
func _respawn_client(spawn_pos: Vector2) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if is_multiplayer_authority():
		_stop_climbing()
		_is_prone = false
		_is_attacking = false
		_is_prone_attacking = false
		_is_landing = false
		_was_on_floor = false
		_knockback_timer = 0.0
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
		_ladder_regrab_timer = 0.0
		velocity = Vector2.ZERO
		global_position = spawn_pos
		_set_animation(&"idle", false)


func _play_iframe_blink() -> void:
	if not sprite:
		return
	var blink_count: int = 6
	var step_time: float = (iframe_duration_ms / 1000.0) / float(blink_count * 2)
	var tween := create_tween()
	for i in range(blink_count):
		tween.tween_property(sprite, "modulate:a", 0.35, step_time)
		tween.tween_property(sprite, "modulate:a", 1.0, step_time)


func _spawn_player_damage_number(amount: int) -> void:
	var label := Label.new()
	label.text = str(amount)
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_constant_override("outline_size", 5)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_color_override("font_color", Color(0.95, 0.2, 0.85))
	label.z_index = 110

	get_tree().current_scene.add_child(label)
	label.global_position = global_position + Vector2(-12.0, -52.0)

	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position:y", label.global_position.y - 38.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.25).set_delay(0.3)
	tween.chain().tween_callback(label.queue_free)


func _spawn_floating_notice(msg: String, color: Color) -> void:
	var label := Label.new()
	label.text = msg
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_color_override("font_color", color)
	label.z_index = 115

	get_tree().current_scene.add_child(label)
	label.global_position = global_position + Vector2(-46.0, -58.0)

	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position:y", label.global_position.y - 30.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.3).set_delay(0.4)
	tween.chain().tween_callback(label.queue_free)


func grant_exp(amount: int) -> void:
	if not multiplayer.is_server():
		return

	current_exp += amount
	var leveled_up: bool = false

	while current_exp >= exp_to_next:
		current_exp -= exp_to_next
		level += 1
		exp_to_next = int(round(exp_to_next * 1.45))
		max_hp += 25
		current_hp = max_hp
		max_mp += 10
		current_mp = max_mp
		stat_points += 5
		skill_points += 1
		_level_min_damage_bonus += 1
		_level_max_damage_bonus += 2
		_on_weapon_updated()
		leveled_up = true

	_sync_stats.rpc(level, current_hp, max_hp, current_exp, exp_to_next)
	if leveled_up:
		_sync_attributes.rpc(stat_points, stat_str, stat_dex, stat_int, stat_luk, stat_agi, stat_vit)
		_sync_vitals_and_economy()
		_show_level_up_effect.rpc()


@rpc("any_peer", "call_local", "reliable")
func _sync_stats(new_lvl: int, new_hp: int, new_max_hp: int, new_exp: int, new_exp_next: int) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return

	level = new_lvl
	current_hp = new_hp
	max_hp = new_max_hp
	current_exp = new_exp
	exp_to_next = new_exp_next
	stats_changed.emit()


@rpc("any_peer", "call_local", "reliable")
func _show_level_up_effect() -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	SoundManager.play("level_up", 1.0, 0.0)

	var label := Label.new()
	label.text = "LEVEL UP! (Lv.%d)" % level
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.25))
	label.z_index = 120
	get_tree().current_scene.add_child(label)
	label.global_position = global_position + Vector2(-70.0, -75.0)

	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position:y", label.global_position.y - 55.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.4).set_delay(0.7)
	tween.chain().tween_callback(label.queue_free)


@rpc("any_peer", "call_local", "reliable")
func _play_attack_effect(
	facing: float,
	attack_anim: String = "attack",
	fx_kind: String = "swing",
	box_size: Vector2 = Vector2(22.0, 8.0),
	box_offset: Vector2 = Vector2(18.0, -3.0),
	effect_color: Color = Color(0.9, 0.96, 1.0, 0.9),
	anim_speed_scale: float = 1.0
) -> void:
	var anim_name := StringName(attack_anim)
	if not is_multiplayer_authority() and sprite and sprite.sprite_frames:
		var play_anim: StringName = anim_name if sprite.sprite_frames.has_animation(anim_name) else &"attack"
		sprite.flip_h = facing < 0.0
		sprite.speed_scale = anim_speed_scale
		sprite.stop()
		sprite.play(play_anim)
		_update_held_gear()

	if fx_kind == "none":
		return

	# Crisp pixel-art curved SWING crescent or sharp STAB thrust streak (sized to the exact weapon swing/stab reach!)
	var fx_spr := Sprite2D.new()
	fx_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx_spr.flip_h = facing < 0.0
	fx_spr.modulate = effect_color
	fx_spr.z_index = 15

	var center_x: float = (box_offset.x + box_size.x * 0.5) * facing
	var center_y: float = box_offset.y + box_size.y * 0.5
	fx_spr.position = Vector2(center_x, center_y)

	var effect_duration: float = clampf(0.18 / maxf(anim_speed_scale, 0.35), 0.08, 0.46)
	if fx_kind == "swing":
		fx_spr.texture = FX_SWING_ARC
		var tex_sz: Vector2 = FX_SWING_ARC.get_size()
		fx_spr.scale = Vector2(box_size.x / tex_sz.x, maxf(box_size.y, 24.0) / tex_sz.y)
		fx_spr.rotation_degrees = -22.0 * facing
		add_child(fx_spr)
		var tw := fx_spr.create_tween()
		tw.set_parallel(true)
		tw.tween_property(fx_spr, "rotation_degrees", 18.0 * facing, effect_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(fx_spr, "modulate:a", 0.0, effect_duration * 0.65).set_delay(effect_duration * 0.35)
		tw.chain().tween_callback(fx_spr.queue_free)
	else:
		fx_spr.texture = FX_STAB_STREAK
		var tex_sz: Vector2 = FX_STAB_STREAK.get_size()
		fx_spr.scale = Vector2(box_size.x / tex_sz.x, maxf(box_size.y, 10.0) / tex_sz.y)
		fx_spr.position.x -= 6.0 * facing
		add_child(fx_spr)
		var tw := fx_spr.create_tween()
		tw.set_parallel(true)
		tw.tween_property(fx_spr, "position:x", center_x + 4.0 * facing, effect_duration * 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(fx_spr, "modulate:a", 0.0, effect_duration * 0.55).set_delay(effect_duration * 0.4)
		tw.chain().tween_callback(fx_spr.queue_free)


# --- MULTI-ZONE PORTAL TRAVEL & CAMERA BOUNDS ---

func _get_world_map() -> Node2D:
	var anc := get_parent()
	while anc != null:
		if anc.has_method("get_zone_bounds"):
			return anc as Node2D
		anc = anc.get_parent()
	var cs := get_tree().current_scene
	if cs is Node2D and cs.has_method("get_zone_bounds"):
		return cs as Node2D
	return null


func _send_initial_spawn_to_owner(zone_name: String, spawn_pos: Vector2) -> void:
	if not (multiplayer.has_multiplayer_peer() and multiplayer.is_server()):
		return
	var owner_id: int = get_multiplayer_authority()
	if owner_id != 1:
		_apply_initial_spawn.rpc_id(owner_id, zone_name, spawn_pos)


@rpc("any_peer", "call_local", "reliable")
func _apply_initial_spawn(zone_name: String, spawn_pos: Vector2) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if not is_multiplayer_authority():
		return
	current_zone_name = zone_name
	global_position = spawn_pos
	velocity = Vector2.ZERO
	_apply_zone_visuals_and_camera()
	if camera:
		camera.reset_smoothing()


func _apply_zone_visuals_and_camera() -> void:
	if not is_multiplayer_authority():
		return
	var wm := _get_world_map()
	if not wm:
		return
	if wm.has_method("set_active_visual_zone"):
		wm.set_active_visual_zone(current_zone_name)
	if camera and wm.has_method("get_zone_bounds"):
		var b: Rect2 = wm.get_zone_bounds(current_zone_name)
		camera.limit_left = int(floor(b.position.x - 40.0))
		camera.limit_right = int(ceil(b.position.x + b.size.x + 40.0))
		camera.limit_top = int(floor(b.position.y - 120.0))
		camera.limit_bottom = int(ceil(b.position.y + b.size.y + 180.0))
	zone_changed.emit(current_zone_name)


func travel_to_zone(zone_name: String, dest_pos: Vector2) -> void:
	if not is_multiplayer_authority() or zone_name == "":
		return
	_stop_climbing()
	_is_prone = false
	_is_attacking = false
	_is_prone_attacking = false
	_is_landing = false
	_was_on_floor = false
	_overlapping_npcs.clear()
	_overlapping_portals.clear()
	_overlapping_ladders.clear()
	velocity = Vector2.ZERO
	current_zone_name = zone_name
	global_position = dest_pos
	_set_animation(&"idle", false)
	_apply_zone_visuals_and_camera()

	var wm := _get_world_map()
	var banner: String = zone_name
	if wm and wm.has_method("get_zone_display_name"):
		banner = wm.get_zone_display_name(zone_name)
	_spawn_floating_notice("Entered %s" % banner, Color(0.55, 0.96, 1.0))
	SoundManager.play("portal_warp", 0.0, 0.02)

	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			_handle_zone_travel_server(zone_name, dest_pos)
		else:
			request_zone_travel.rpc_id(1, zone_name, dest_pos)
	else:
		_handle_zone_travel_server(zone_name, dest_pos)


@rpc("any_peer", "reliable")
func request_zone_travel(zone_name: String, dest_pos: Vector2) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	_handle_zone_travel_server(zone_name, dest_pos)


func _handle_zone_travel_server(zone_name: String, dest_pos: Vector2) -> void:
	current_zone_name = zone_name
	global_position = dest_pos
	if zone_name == "PortBreeze" or zone_name == "PayonAntTunnel":
		_record_progress_server("entered_payon", 1)
		if active_quests.has("q6_brine_voyage") and not completed_quests.has("q6_brine_voyage"):
			_complete_quest_server("q6_brine_voyage")


# --- SERVER-AUTHORITATIVE TUTORIAL QUEST SYSTEM ---

func accept_quest(quest_id: String) -> void:
	if not QuestData.QUESTS.has(quest_id):
		return
	SoundManager.play("quest_accept", 0.0, 0.0)
	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			_accept_quest_server(quest_id)
		elif is_multiplayer_authority():
			request_accept_quest.rpc_id(1, quest_id)
	else:
		_accept_quest_server(quest_id)


@rpc("any_peer", "reliable")
func request_accept_quest(quest_id: String) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	_accept_quest_server(quest_id)


func _accept_quest_server(quest_id: String) -> void:
	if not QuestData.QUESTS.has(quest_id):
		return
	if active_quests.has(quest_id) or completed_quests.has(quest_id):
		return
	var q: Dictionary = QuestData.QUESTS[quest_id]
	var prereq: String = str(q.get("prereq", ""))
	if prereq != "" and not completed_quests.has(prereq):
		return
	active_quests.append(quest_id)
	# Pip's Apple Lesson: gently nibbles 15 HP and hands you 2 Red Potions so you can test healing!
	if quest_id == "q2_pip_lesson":
		if current_hp > 20:
			current_hp = maxi(20, current_hp - 15)
		server_give_item("res://resources/items/red_potion.tres", 2)
		if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
			_sync_stats.rpc(level, current_hp, max_hp, current_exp, exp_to_next)
		else:
			stats_changed.emit()
	_sync_quests_to_owner()


func complete_quest(quest_id: String) -> void:
	if not QuestData.QUESTS.has(quest_id):
		return
	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			_complete_quest_server(quest_id)
		elif is_multiplayer_authority():
			request_complete_quest.rpc_id(1, quest_id)
	else:
		_complete_quest_server(quest_id)


@rpc("any_peer", "reliable")
func request_complete_quest(quest_id: String) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	_complete_quest_server(quest_id)


func _complete_quest_server(quest_id: String) -> void:
	if not active_quests.has(quest_id) or completed_quests.has(quest_id):
		return
	if not QuestData.is_quest_complete(quest_id, quest_progress):
		return
	var q: Dictionary = QuestData.QUESTS[quest_id]
	var reward_exp: int = int(q.get("exp_reward", 0))
	var q_title: String = str(q.get("title", "Quest"))
	active_quests.erase(quest_id)
	completed_quests.append(quest_id)
	if reward_exp > 0:
		grant_exp(reward_exp)
	_sync_quests_to_owner()
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_show_quest_complete_banner.rpc(q_title, reward_exp)
	else:
		_spawn_floating_notice("QUEST COMPLETE! +%d EXP" % reward_exp, Color(1.0, 0.90, 0.25))


func report_tutorial_progress(step_key: String) -> void:
	if not quest_progress.has(step_key):
		return
	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			_record_progress_server(step_key, 1)
		elif is_multiplayer_authority():
			request_report_tutorial_progress.rpc_id(1, step_key)
	else:
		_record_progress_server(step_key, 1)


@rpc("any_peer", "reliable")
func request_report_tutorial_progress(step_key: String) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	if step_key in ["climbed", "equipped_weapon"]:
		_record_progress_server(step_key, 1)


func notify_enemy_defeated(enemy_kind: String) -> void:
	if not multiplayer.is_server():
		return
	match enemy_kind:
		"snail":
			_record_progress_server("snails_killed", 1)
		"clam", "oyster":
			_record_progress_server("shellfish_killed", 1)
		"hermit_crab":
			_record_progress_server("hermit_crabs_killed", 1)
		"crab":
			_record_progress_server("crabs_killed", 1)
		"ant":
			_record_progress_server("ants_killed", 1)
		"ant_egg":
			_record_progress_server("eggs_killed", 1)


func _record_progress_server(step_key: String, delta_amount: int) -> void:
	if not quest_progress.has(step_key):
		return
	var prev: int = int(quest_progress[step_key])
	quest_progress[step_key] = prev + delta_amount
	_sync_quests_to_owner()


func _sync_quests_to_owner() -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		var owner_id: int = get_multiplayer_authority()
		if owner_id == 1:
			quests_changed.emit()
		else:
			_sync_quest_state.rpc_id(owner_id, active_quests, completed_quests, quest_progress)
	else:
		quests_changed.emit()


@rpc("any_peer", "call_local", "reliable")
func _sync_quest_state(p_active: Array, p_completed: Array, p_progress: Dictionary) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	active_quests = p_active.duplicate()
	completed_quests = p_completed.duplicate()
	quest_progress = p_progress.duplicate()
	quests_changed.emit()


@rpc("any_peer", "call_local", "reliable")
func _show_quest_complete_banner(quest_title: String, reward_exp: int) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	_spawn_floating_notice("%s Complete! +%d EXP" % [quest_title, reward_exp], Color(1.0, 0.90, 0.25))
	SoundManager.play("quest_complete", 1.0, 0.0)


# --- NOVICE JOB, FIRST AID SKILL (LV 1..5 -> 1:1 TO 10:1 MP-TO-HP), BLITS & LOOT PICKUP ---

static func format_blits(amount: int) -> String:
	return "1 Blit" if amount == 1 else "%d Blits" % amount


func get_first_aid_hp_per_mp(lvl: int = -1) -> int:
	var use_lvl: int = first_aid_level if lvl < 0 else lvl
	var idx: int = clampi(use_lvl - 1, 0, FIRST_AID_HP_PER_MP.size() - 1)
	return FIRST_AID_HP_PER_MP[idx]


func upgrade_first_aid() -> void:
	if skill_points <= 0 or first_aid_level >= FIRST_AID_MAX_LEVEL:
		return
	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			_upgrade_first_aid_server()
		elif is_multiplayer_authority():
			request_upgrade_first_aid.rpc_id(1)
	else:
		_upgrade_first_aid_server()


@rpc("any_peer", "reliable")
func request_upgrade_first_aid() -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	_upgrade_first_aid_server()


func _upgrade_first_aid_server() -> void:
	if skill_points <= 0 or first_aid_level >= FIRST_AID_MAX_LEVEL:
		return
	skill_points -= 1
	first_aid_level += 1
	_sync_vitals_and_economy()


func cast_first_aid() -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_first_aid_ms < 900:
		return
	if current_hp >= max_hp:
		_last_first_aid_ms = now
		_spawn_floating_notice("HP is already full!", Color(0.76, 0.94, 0.80))
		return
	if current_mp <= 0:
		_last_first_aid_ms = now
		_spawn_floating_notice("Not enough MP!", Color(0.48, 0.76, 1.0))
		return
	_last_first_aid_ms = now
	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			_cast_first_aid_server()
		elif is_multiplayer_authority():
			request_cast_first_aid.rpc_id(1)
	else:
		_cast_first_aid_server()


@rpc("any_peer", "reliable")
func request_cast_first_aid() -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	_cast_first_aid_server()


func _cast_first_aid_server() -> void:
	if current_hp <= 0 or current_hp >= max_hp or current_mp <= 0:
		return
	var rate: int = get_first_aid_hp_per_mp()
	var missing_hp: int = max_hp - current_hp
	var mp_needed: int = int(ceil(float(missing_hp) / float(rate)))
	var mp_spent: int = clampi(mp_needed, 1, mini(FIRST_AID_MP_PER_CAST, current_mp))
	var heal_amount: int = mini(missing_hp, mp_spent * rate)
	if heal_amount <= 0:
		return
	current_mp = maxi(0, current_mp - mp_spent)
	current_hp = mini(max_hp, current_hp + heal_amount)
	_record_progress_server("healed_hp", 1)
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_sync_stats.rpc(level, current_hp, max_hp, current_exp, exp_to_next)
		_sync_vitals_and_economy()
		_show_heal_effect.rpc(heal_amount, mp_spent)
	else:
		stats_changed.emit()
		_spawn_floating_notice("+%d HP (-%d MP)" % [heal_amount, mp_spent], Color(0.42, 0.98, 0.56))


@rpc("any_peer", "call_local", "reliable")
func _show_heal_effect(heal_amount: int, mp_spent: int) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if sprite:
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color(0.65, 1.35, 0.78, 1.0), 0.12)
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.24)
	var txt: String = ("+%d HP (-%d MP)" % [heal_amount, mp_spent]) if mp_spent > 0 else ("+%d HP" % heal_amount)
	_spawn_floating_notice(txt, Color(0.42, 0.98, 0.56))
	SoundManager.play("skill_first_aide" if mp_spent > 0 else "potion_use", 0.0, 0.03)


func _sync_vitals_and_economy() -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_sync_mp_and_economy_rpc.rpc(current_mp, max_mp, skill_points, first_aid_level, mana_convert_level, blits, job_name)
	else:
		stats_changed.emit()


@rpc("any_peer", "call_local", "reliable")
func _sync_mp_and_economy_rpc(p_mp: int, p_max_mp: int, p_sp: int, p_fa_lvl: int, p_mc_lvl: int, p_blits: int, p_job: String) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	current_mp = p_mp
	max_mp = p_max_mp
	skill_points = p_sp
	first_aid_level = p_fa_lvl
	mana_convert_level = p_mc_lvl
	blits = p_blits
	job_name = p_job
	stats_changed.emit()


# --- NOVICE SKILL: MANA CONVERT (LV 1..10 -> 15 HP TO 5..50 MP) ---

func get_mana_convert_mp_gain(lvl: int = -1) -> int:
	var use_lvl: int = mana_convert_level if lvl < 0 else lvl
	var idx: int = clampi(use_lvl - 1, 0, MANA_CONVERT_MP_GAIN.size() - 1)
	return MANA_CONVERT_MP_GAIN[idx]


func upgrade_mana_convert() -> void:
	if skill_points <= 0 or mana_convert_level >= MANA_CONVERT_MAX_LEVEL:
		return
	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			_upgrade_mana_convert_server()
		elif is_multiplayer_authority():
			request_upgrade_mana_convert.rpc_id(1)
	else:
		_upgrade_mana_convert_server()


@rpc("any_peer", "reliable")
func request_upgrade_mana_convert() -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	_upgrade_mana_convert_server()


func _upgrade_mana_convert_server() -> void:
	if skill_points <= 0 or mana_convert_level >= MANA_CONVERT_MAX_LEVEL:
		return
	skill_points -= 1
	mana_convert_level += 1
	_sync_vitals_and_economy()


func cast_mana_convert() -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_mana_convert_ms < 900:
		return
	if current_mp >= max_mp:
		_last_mana_convert_ms = now
		_spawn_floating_notice("MP is already full!", Color(0.56, 0.84, 1.0))
		return
	if current_hp <= MANA_CONVERT_HP_COST:
		_last_mana_convert_ms = now
		_spawn_floating_notice("HP too low for MP Aide!", Color(1.0, 0.45, 0.45))
		return
	_last_mana_convert_ms = now
	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			_cast_mana_convert_server()
		elif is_multiplayer_authority():
			request_cast_mana_convert.rpc_id(1)
	else:
		_cast_mana_convert_server()


@rpc("any_peer", "reliable")
func request_cast_mana_convert() -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	_cast_mana_convert_server()


func _cast_mana_convert_server() -> void:
	if current_hp <= MANA_CONVERT_HP_COST or current_mp >= max_mp:
		return
	var mp_gain: int = mini(max_mp - current_mp, get_mana_convert_mp_gain())
	if mp_gain <= 0:
		return
	current_hp = maxi(1, current_hp - MANA_CONVERT_HP_COST)
	current_mp = mini(max_mp, current_mp + mp_gain)
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_sync_stats.rpc(level, current_hp, max_hp, current_exp, exp_to_next)
		_sync_vitals_and_economy()
		_show_mana_convert_effect.rpc(mp_gain, MANA_CONVERT_HP_COST)
	else:
		stats_changed.emit()
		_spawn_floating_notice("+%d MP (-%d HP)" % [mp_gain, MANA_CONVERT_HP_COST], Color(0.45, 0.82, 1.0))


@rpc("any_peer", "call_local", "reliable")
func _show_mana_convert_effect(mp_gained: int, hp_spent: int) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if sprite:
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color(0.62, 0.84, 1.45, 1.0), 0.12)
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.24)
	_spawn_floating_notice("+%d MP (-%d HP)" % [mp_gained, hp_spent], Color(0.45, 0.82, 1.0))
	SoundManager.play("skill_mp_aide", 0.0, 0.03)


# --- Z KEY LOOT PICKUP ---

func try_pickup_loot() -> void:
	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			_try_pickup_loot_server()
		elif is_multiplayer_authority():
			request_pickup_loot.rpc_id(1)
	else:
		_try_pickup_loot_server()


@rpc("any_peer", "reliable")
func request_pickup_loot() -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	_try_pickup_loot_server()


func _try_pickup_loot_server() -> void:
	var closest: Node2D = null
	var best_d2: float = 96.0 * 96.0
	for drop in get_tree().get_nodes_in_group("loot_drops"):
		if not (drop is Node2D) or not is_instance_valid(drop):
			continue
		if drop.get("_is_collected"):
			continue
		var diff: Vector2 = drop.global_position - global_position
		if absf(diff.x) <= 78.0 and absf(diff.y) <= 74.0:
			var d2: float = diff.length_squared()
			if d2 < best_d2:
				best_d2 = d2
				closest = drop
	if closest and closest.has_method("try_collect"):
		closest.try_collect(self)


# --- SERVER-AUTHORITATIVE INVENTORY GIVE/REMOVE, POTIONS & DYNAMIC SHOP ---

func server_give_item(res_path: String, qty: int) -> bool:
	if qty <= 0 or res_path == "" or not ResourceLoader.exists(res_path):
		return false
	var res := load(res_path)
	if not (res is Resource):
		return false
	var max_stk: int = 1
	if res is ItemData:
		max_stk = (res as ItemData).max_stack
	elif res is AmmoData:
		max_stk = (res as AmmoData).max_stack

	var tab: int = get_item_tab(res)
	var tab_start: int = tab * INV_TAB_SIZE
	var tab_end: int = mini(inventory.size(), tab_start + INV_TAB_SIZE)
	var remaining: int = qty
	var touched_slots: Array[int] = []

	# 1. Stack into existing matching slots within the item's MapleStory tab first
	if max_stk > 1:
		for i in range(tab_start, tab_end):
			var slot = inventory[i]
			if slot is Dictionary and slot.get("item") == res:
				var cur_c: int = int(slot.get("count", 0))
				if cur_c < max_stk:
					var add_n: int = mini(remaining, max_stk - cur_c)
					slot["count"] = cur_c + add_n
					remaining -= add_n
					touched_slots.append(i)
					if remaining <= 0:
						break

	# 2. Fill empty slots in the matching tab for any remainder
	while remaining > 0:
		var empty_i: int = _find_empty_slot_for_tab(tab)
		if empty_i == -1:
			break
		var put_n: int = mini(remaining, max_stk)
		inventory[empty_i] = {"item": res, "count": put_n}
		remaining -= put_n
		touched_slots.append(empty_i)

	if touched_slots.is_empty():
		return false

	for si in touched_slots:
		_sync_slot_to_owner(si)
	inventory_changed.emit()
	return remaining < qty


func server_remove_slot_item(slot_idx: int, qty: int) -> bool:
	if slot_idx < 0 or slot_idx >= inventory.size() or qty <= 0:
		return false
	var slot = inventory[slot_idx]
	if not (slot is Dictionary):
		return false
	var cur_c: int = int(slot.get("count", 0))
	if cur_c < qty:
		return false
	cur_c -= qty
	if cur_c <= 0:
		inventory[slot_idx] = null
	else:
		slot["count"] = cur_c
	_sync_slot_to_owner(slot_idx)
	inventory_changed.emit()
	return true


func _sync_slot_to_owner(slot_idx: int) -> void:
	if not (multiplayer.has_multiplayer_peer() and multiplayer.is_server()):
		return
	var owner_id: int = get_multiplayer_authority()
	if owner_id == 1:
		return
	var slot = inventory[slot_idx]
	var rpath: String = ""
	var cnt: int = 0
	if slot is Dictionary and slot.get("item") is Resource:
		rpath = (slot["item"] as Resource).resource_path
		cnt = int(slot.get("count", 0))
	_sync_inventory_slot.rpc_id(owner_id, slot_idx, rpath, cnt)


@rpc("any_peer", "call_local", "reliable")
func _sync_inventory_slot(slot_idx: int, res_path: String, count: int) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if slot_idx < 0 or slot_idx >= inventory.size():
		return
	if res_path == "" or count <= 0 or not ResourceLoader.exists(res_path):
		inventory[slot_idx] = null
	else:
		var res := load(res_path)
		if res is Resource:
			inventory[slot_idx] = {"item": res, "count": count}
		else:
			inventory[slot_idx] = null
	inventory_changed.emit()


func use_consumable_slot(slot_idx: int) -> bool:
	if slot_idx < 0 or slot_idx >= inventory.size():
		return false
	var slot = inventory[slot_idx]
	if not (slot is Dictionary) or not (slot.get("item") is ItemData):
		return false
	var it := slot["item"] as ItemData
	if it.category != "consumable":
		return false
	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			return _use_consumable_server(slot_idx)
		elif is_multiplayer_authority():
			request_use_consumable.rpc_id(1, slot_idx)
			return true
	return _use_consumable_server(slot_idx)


@rpc("any_peer", "reliable")
func request_use_consumable(slot_idx: int) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	_use_consumable_server(slot_idx)


func _use_consumable_server(slot_idx: int) -> bool:
	if slot_idx < 0 or slot_idx >= inventory.size():
		return false
	var slot = inventory[slot_idx]
	if not (slot is Dictionary) or not (slot.get("item") is ItemData):
		return false
	var it := slot["item"] as ItemData
	if it.category != "consumable":
		return false
	var did_heal: bool = false
	if it.restore_hp > 0 and current_hp < max_hp:
		current_hp = mini(max_hp, current_hp + it.restore_hp)
		_record_progress_server("healed_hp", 1)
		did_heal = true
	if it.restore_mp > 0 and current_mp < max_mp:
		current_mp = mini(max_mp, current_mp + it.restore_mp)
		did_heal = true
	if not did_heal:
		return false
	server_remove_slot_item(slot_idx, 1)
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_sync_stats.rpc(level, current_hp, max_hp, current_exp, exp_to_next)
		_sync_vitals_and_economy()
		if it.restore_hp > 0:
			_show_heal_effect.rpc(it.restore_hp, 0)
		elif it.restore_mp > 0:
			_show_mp_restore_effect.rpc(it.restore_mp)
	else:
		stats_changed.emit()
	return true


@rpc("any_peer", "call_local", "reliable")
func _show_mp_restore_effect(mp_amount: int) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	_spawn_floating_notice("+%d MP" % mp_amount, Color(0.45, 0.80, 1.0))
	SoundManager.play("potion_use", 0.0, 0.03)


func buy_from_shop(vendor_id: String, item_id: String, qty: int = 1) -> void:
	if qty <= 0 or vendor_id == "":
		return
	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			_buy_from_shop_server(vendor_id, item_id, qty)
		elif is_multiplayer_authority():
			request_buy_from_shop.rpc_id(1, vendor_id, item_id, qty)
	else:
		_buy_from_shop_server(vendor_id, item_id, qty)


@rpc("any_peer", "reliable")
func request_buy_from_shop(vendor_id: String, item_id: String, qty: int) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	_buy_from_shop_server(vendor_id, item_id, qty)


func _buy_from_shop_server(vendor_id: String, item_id: String, qty: int) -> void:
	var wm := _get_world_map()
	if not wm or not wm.has_method("server_process_shop_buy"):
		return
	wm.server_process_shop_buy(self, vendor_id, item_id, qty)


func sell_to_shop(vendor_id: String, slot_idx: int, qty: int = 1) -> void:
	if qty <= 0 or vendor_id == "":
		return
	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			_sell_to_shop_server(vendor_id, slot_idx, qty)
		elif is_multiplayer_authority():
			request_sell_to_shop.rpc_id(1, vendor_id, slot_idx, qty)
	else:
		_sell_to_shop_server(vendor_id, slot_idx, qty)


@rpc("any_peer", "reliable")
func request_sell_to_shop(vendor_id: String, slot_idx: int, qty: int) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	_sell_to_shop_server(vendor_id, slot_idx, qty)


func _sell_to_shop_server(vendor_id: String, slot_idx: int, qty: int) -> void:
	var wm := _get_world_map()
	if not wm or not wm.has_method("server_process_shop_sell"):
		return
	wm.server_process_shop_sell(self, vendor_id, slot_idx, qty)


# --- SESSION-ONLY SHOP BUY-BACK (RESETS EVERY TIME SHOP CLOSES!) ---

func buyback_from_shop(vendor_id: String, buyback_idx: int) -> void:
	if buyback_idx < 0 or vendor_id == "":
		return
	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			_buyback_from_shop_server(vendor_id, buyback_idx)
		elif is_multiplayer_authority():
			request_buyback_from_shop.rpc_id(1, vendor_id, buyback_idx)
	else:
		_buyback_from_shop_server(vendor_id, buyback_idx)


@rpc("any_peer", "reliable")
func request_buyback_from_shop(vendor_id: String, buyback_idx: int) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	_buyback_from_shop_server(vendor_id, buyback_idx)


func _buyback_from_shop_server(vendor_id: String, buyback_idx: int) -> void:
	var wm := _get_world_map()
	if not wm or not wm.has_method("server_process_shop_buyback"):
		return
	wm.server_process_shop_buyback(self, vendor_id, buyback_idx)


func close_shop_session() -> void:
	# Wipe local Buy-Back list immediately and instruct server to wipe its copy too!
	if not shop_buyback_entries.is_empty():
		shop_buyback_entries.clear()
		buyback_changed.emit()
	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			_clear_buyback_server()
		elif is_multiplayer_authority():
			request_close_shop_session.rpc_id(1)
	else:
		_clear_buyback_server()


@rpc("any_peer", "reliable")
func request_close_shop_session() -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	_clear_buyback_server()


func _clear_buyback_server() -> void:
	shop_buyback_entries.clear()
	_sync_buyback_to_owner()


func _sync_buyback_to_owner() -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		var owner_id: int = get_multiplayer_authority()
		if owner_id == 1:
			buyback_changed.emit()
		else:
			_sync_buyback_rpc.rpc_id(owner_id, shop_buyback_entries)
	else:
		buyback_changed.emit()


@rpc("any_peer", "call_local", "reliable")
func _sync_buyback_rpc(entries: Array) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	shop_buyback_entries = entries.duplicate(true)
	buyback_changed.emit()


# --- PLAYER ITEM & EQUIPMENT DROPPING (MULTIPLAYER FLOOR PICKUP!) ---

func drop_item_slot(slot_idx: int, qty: int = 1) -> void:
	if slot_idx < 0 or slot_idx >= inventory.size() or qty <= 0:
		return
	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			_drop_item_slot_server(slot_idx, qty)
		elif is_multiplayer_authority():
			request_drop_item.rpc_id(1, slot_idx, qty)
	else:
		_drop_item_slot_server(slot_idx, qty)


@rpc("any_peer", "reliable")
func request_drop_item(slot_idx: int, qty: int) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	_drop_item_slot_server(slot_idx, qty)


func _drop_item_slot_server(slot_idx: int, qty: int) -> void:
	if slot_idx < 0 or slot_idx >= inventory.size() or qty <= 0:
		return
	var slot = inventory[slot_idx]
	if not (slot is Dictionary) or not (slot.get("item") is Resource):
		return
	var res: Resource = slot["item"]
	var rpath: String = res.resource_path
	if rpath == "":
		return
	var avail: int = int(slot.get("count", 1))
	var drop_qty: int = clampi(qty, 1, avail)
	if not server_remove_slot_item(slot_idx, drop_qty):
		return
	var wm := _get_world_map()
	if wm and wm.has_method("spawn_loot_drop"):
		var facing: float = -1.0 if (sprite and sprite.flip_h) else 1.0
		var drop_pos: Vector2 = global_position + Vector2(facing * 26.0, -10.0)
		wm.spawn_loot_drop(drop_pos, rpath, drop_qty)
