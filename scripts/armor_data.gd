class_name ArmorData
extends Resource

## MapleStory-style wearable clothing & armor item.
## slot_type: "hat", "top", "bottom", "overall", "shoes", "gloves", "cape"
## Equipping an "overall" automatically swaps out both "top" and "bottom" (and vice versa).

@export var armor_id: String = ""
@export var armor_name: String = "Clothing"
@export_enum("hat", "top", "bottom", "overall", "shoes", "gloves", "cape") var slot_type: String = "top"
@export_multiline var description: String = ""
@export var icon: Texture2D = null

## Optional paper-doll overlay sprite (used for Hats & Capes attached to AnimatedSprite2D)
@export var wear_texture: Texture2D = null
@export var wear_offset: Vector2 = Vector2.ZERO

## Cel-shaded clothing colors applied pixel-perfectly across all 120 animation frames (Top/Bottom/Overall/Shoes/Gloves)
@export var primary_color: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var shadow_color: Color = Color(0.82, 0.86, 0.94, 1.0)
## Secondary color for Overalls (lower half pants/skirt tint)
@export var lower_primary_color: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var lower_shadow_color: Color = Color(0.82, 0.86, 0.94, 1.0)

@export_group("Stat Bonuses")
@export var defense: int = 0
@export var bonus_hp: int = 0
@export var bonus_mp: int = 0
@export var bonus_atk: int = 0
@export var bonus_str: int = 0
@export var bonus_dex: int = 0
@export var bonus_int: int = 0
@export var bonus_luk: int = 0
@export var bonus_agi: int = 0
@export var bonus_vit: int = 0
@export var intrinsic_value: int = 60
