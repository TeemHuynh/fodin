class_name ItemData
extends Resource

## Stackable Monster Loot Drops & Consumables (Potions) with intrinsic Blit value
## for the dynamic Supply & Demand Shop Economy!

@export var item_id: String = "jellopy"
@export var item_name: String = "Jellopy"
## "loot" (monster drops vendored at shop) or "consumable" (HP/MP potions)
@export var category: String = "loot"
@export_multiline var description: String = "A translucent blob dropped by tunnel critters."
@export var icon: Texture2D = null
@export var intrinsic_value: int = 12
@export var max_stack: int = 999
@export var restore_hp: int = 0
@export var restore_mp: int = 0
