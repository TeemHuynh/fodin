class_name ShieldData
extends Resource

## Defines an off-hand Shield that pairs with unarmed or 1-handed weapons.

@export var shield_name: String = "Wooden Shield"
@export_multiline var description: String = "A sturdy round wooden buckler. Reduces incoming damage when paired with a 1-handed weapon."
@export var icon: Texture2D = null
@export var held_texture: Texture2D = null
@export var defense: int = 5
