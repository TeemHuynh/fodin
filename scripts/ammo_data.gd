class_name AmmoData
extends Resource

## Stackable MapleStory-style ranged ammunition (Arrows, Crossbow Bolts, Throwing Stars).

@export var ammo_name: String = "Arrows for Bow"
## Must match WeaponData.ammo_type ("arrow", "bolt", "star").
@export var ammo_type: String = "arrow"
@export_multiline var description: String = "Standard wooden arrows used by Bows."
@export var icon: Texture2D = null
@export var projectile_texture: Texture2D = null
@export var bonus_damage: int = 2
@export var spin_speed: float = 0.0
@export var max_stack: int = 500
