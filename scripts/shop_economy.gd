class_name ShopEconomy
extends RefCounted

## Logical Supply & Demand Dynamic Economy Engine (instantiated per Vendor!).
## Every vendor in the game automatically receives ALL dynamic pricing rules:
##   1. Strict ±50% max price swing from intrinsic_value (0.50x to 1.50x) on both Buy & Sell.
##   2. Exact-quantity purchasing & selling of any item (1..max_stack) along the live curve.
##   3. Automatic dynamic pricing reset every 30-45 minutes (1800s - 2700s) back to equilibrium
##      so players can always get great prices when selling loot or buying supplies!

const MAX_SWING: float = 0.50          # Strict ±50% max swing from intrinsic_value!
const RESET_MIN_SECONDS: float = 1800.0  # 30 minutes
const RESET_MAX_SECONDS: float = 2700.0  # 45 minutes

const CATALOG: Dictionary = {
	# --- SHOP SUPPLIES (Sold individually so players can buy ANY exact quantity!) ---
	"red_potion": {
		"id": "red_potion",
		"name": "Red Potion",
		"res_path": "res://resources/items/red_potion.tres",
		"shop_buyable": true,
		"intrinsic_value": 30,
		"base_stock": 40.0,
		"sensitivity": 22.0,
		"max_buy_qty": 200,
		"subtitle": "Restores 45 HP",
	},
	"blue_potion": {
		"id": "blue_potion",
		"name": "Blue Potion",
		"res_path": "res://resources/items/blue_potion.tres",
		"shop_buyable": true,
		"intrinsic_value": 36,
		"base_stock": 40.0,
		"sensitivity": 22.0,
		"max_buy_qty": 200,
		"subtitle": "Restores 35 MP",
	},
	"arrow": {
		"id": "arrow",
		"name": "Arrows for Bow",
		"res_path": "res://resources/ammo/arrow.tres",
		"shop_buyable": true,
		"intrinsic_value": 2,
		"base_stock": 1200.0,
		"sensitivity": 700.0,
		"max_buy_qty": 2000,
		"subtitle": "Bow Ammo (+1 ATK)",
	},
	"crossbow_bolt": {
		"id": "crossbow_bolt",
		"name": "Arrows for Crossbow",
		"res_path": "res://resources/ammo/crossbow_bolt.tres",
		"shop_buyable": true,
		"intrinsic_value": 2,
		"base_stock": 1200.0,
		"sensitivity": 700.0,
		"max_buy_qty": 2000,
		"subtitle": "Crossbow Ammo (+1 ATK)",
	},
	"throwing_star": {
		"id": "throwing_star",
		"name": "Subi Throwing Stars",
		"res_path": "res://resources/ammo/throwing_star.tres",
		"shop_buyable": true,
		"intrinsic_value": 4,
		"base_stock": 400.0,
		"sensitivity": 240.0,
		"max_buy_qty": 500,
		"subtitle": "Claw Ammo (+1 ATK)",
	},
	"throwing_knife": {
		"id": "throwing_knife",
		"name": "Throwing Knives",
		"res_path": "res://resources/ammo/throwing_knife.tres",
		"shop_buyable": true,
		"intrinsic_value": 4,
		"base_stock": 400.0,
		"sensitivity": 240.0,
		"max_buy_qty": 500,
		"subtitle": "Claw Ammo (+1 ATK)",
	},
	# --- COASTAL TUTORIAL ISLAND LOOT DROPS ---
	"snail_shell": {
		"id": "snail_shell",
		"name": "Snail Shell",
		"res_path": "res://resources/items/snail_shell.tres",
		"shop_buyable": false,
		"intrinsic_value": 8,
		"base_stock": 24.0,
		"sensitivity": 16.0,
		"max_buy_qty": 999,
		"subtitle": "Beach Snail Drop",
	},
	"clam_shell": {
		"id": "clam_shell",
		"name": "Clam Shell",
		"res_path": "res://resources/items/clam_shell.tres",
		"shop_buyable": false,
		"intrinsic_value": 14,
		"base_stock": 20.0,
		"sensitivity": 14.0,
		"max_buy_qty": 999,
		"subtitle": "Tidepool Clam Drop",
	},
	"oyster_shell": {
		"id": "oyster_shell",
		"name": "Oyster Shell",
		"res_path": "res://resources/items/oyster_shell.tres",
		"shop_buyable": false,
		"intrinsic_value": 18,
		"base_stock": 18.0,
		"sensitivity": 12.0,
		"max_buy_qty": 999,
		"subtitle": "Pearl Oyster Drop",
	},
	"spiral_conch": {
		"id": "spiral_conch",
		"name": "Spiral Conch",
		"res_path": "res://resources/items/spiral_conch.tres",
		"shop_buyable": false,
		"intrinsic_value": 24,
		"base_stock": 15.0,
		"sensitivity": 11.0,
		"max_buy_qty": 999,
		"subtitle": "Hermit Crab Drop",
	},
	"crab_pincer": {
		"id": "crab_pincer",
		"name": "Crab Pincer",
		"res_path": "res://resources/items/crab_pincer.tres",
		"shop_buyable": false,
		"intrinsic_value": 32,
		"base_stock": 14.0,
		"sensitivity": 10.0,
		"max_buy_qty": 999,
		"subtitle": "Shore Crab Drop",
	},
	"sea_pearl": {
		"id": "sea_pearl",
		"name": "Sea Pearl",
		"res_path": "res://resources/items/sea_pearl.tres",
		"shop_buyable": false,
		"intrinsic_value": 62,
		"base_stock": 8.0,
		"sensitivity": 7.0,
		"max_buy_qty": 999,
		"subtitle": "Rare Oyster/Crab Drop",
	},
	# --- MONSTER LOOT DROPS (Vendored by players to any Vendor for Blits!) ---
	"jellopy": {
		"id": "jellopy",
		"name": "Jellopy",
		"res_path": "res://resources/items/jellopy.tres",
		"shop_buyable": false,
		"intrinsic_value": 12,
		"base_stock": 20.0,
		"sensitivity": 14.0,
		"max_buy_qty": 999,
		"subtitle": "Ant Drop",
	},
	"sticky_mucus": {
		"id": "sticky_mucus",
		"name": "Sticky Mucus",
		"res_path": "res://resources/items/sticky_mucus.tres",
		"shop_buyable": false,
		"intrinsic_value": 18,
		"base_stock": 18.0,
		"sensitivity": 12.0,
		"max_buy_qty": 999,
		"subtitle": "Ant Drop",
	},
	"cracked_eggshell": {
		"id": "cracked_eggshell",
		"name": "Cracked Eggshell",
		"res_path": "res://resources/items/cracked_eggshell.tres",
		"shop_buyable": false,
		"intrinsic_value": 22,
		"base_stock": 16.0,
		"sensitivity": 11.0,
		"max_buy_qty": 999,
		"subtitle": "Ant Egg Drop",
	},
	"ant_jaw": {
		"id": "ant_jaw",
		"name": "Ant Jaw",
		"res_path": "res://resources/items/ant_jaw.tres",
		"shop_buyable": false,
		"intrinsic_value": 28,
		"base_stock": 14.0,
		"sensitivity": 10.0,
		"max_buy_qty": 999,
		"subtitle": "Ant Drop",
	},
	"chitin_shell": {
		"id": "chitin_shell",
		"name": "Chitin Shell",
		"res_path": "res://resources/items/chitin_shell.tres",
		"shop_buyable": false,
		"intrinsic_value": 46,
		"base_stock": 10.0,
		"sensitivity": 8.0,
		"max_buy_qty": 999,
		"subtitle": "Rare Ant/Egg Drop",
	},
	"amber_yolk": {
		"id": "amber_yolk",
		"name": "Amber Yolk",
		"res_path": "res://resources/items/amber_yolk.tres",
		"shop_buyable": false,
		"intrinsic_value": 54,
		"base_stock": 8.0,
		"sensitivity": 7.0,
		"max_buy_qty": 999,
		"subtitle": "Rare Ant Egg Drop",
	},
	# --- VICTORIA MAINLAND LOOT DROPS (Vendored to any town shop for Blits!) ---
	"slime_dew": {
		"id": "slime_dew",
		"name": "Slime Dew",
		"res_path": "res://resources/items/slime_dew.tres",
		"shop_buyable": false,
		"intrinsic_value": 16,
		"base_stock": 22.0,
		"sensitivity": 14.0,
		"max_buy_qty": 999,
		"subtitle": "Dew Slime Drop",
	},
	"shroom_cap": {
		"id": "shroom_cap",
		"name": "Shroom Cap",
		"res_path": "res://resources/items/shroom_cap.tres",
		"shop_buyable": false,
		"intrinsic_value": 22,
		"base_stock": 18.0,
		"sensitivity": 12.0,
		"max_buy_qty": 999,
		"subtitle": "Cap Shroom Drop",
	},
	"stump_bark": {
		"id": "stump_bark",
		"name": "Stump Bark",
		"res_path": "res://resources/items/stump_bark.tres",
		"shop_buyable": false,
		"intrinsic_value": 26,
		"base_stock": 16.0,
		"sensitivity": 11.0,
		"max_buy_qty": 999,
		"subtitle": "Moss Stump Drop",
	},
	"boar_tusk": {
		"id": "boar_tusk",
		"name": "Boar Tusk",
		"res_path": "res://resources/items/boar_tusk.tres",
		"shop_buyable": false,
		"intrinsic_value": 38,
		"base_stock": 12.0,
		"sensitivity": 9.0,
		"max_buy_qty": 999,
		"subtitle": "Tusk Boar Drop",
	},
	"octo_tentacle": {
		"id": "octo_tentacle",
		"name": "Octo Tentacle",
		"res_path": "res://resources/items/octo_tentacle.tres",
		"shop_buyable": false,
		"intrinsic_value": 34,
		"base_stock": 14.0,
		"sensitivity": 10.0,
		"max_buy_qty": 999,
		"subtitle": "Ink Octo Drop",
	},
	# --- EQUIPMENT (ALL Weapons & Shields are vendorable with full ±50% dynamic pricing!) ---
	"starter_dagger": {
		"id": "starter_dagger", "name": "Novice Dagger",
		"res_path": "res://resources/weapons/starter_dagger.tres",
		"shop_buyable": false, "intrinsic_value": 50, "base_stock": 8.0, "sensitivity": 5.0, "max_buy_qty": 1, "subtitle": "Equipment",
	},
	"one_handed_sword": {
		"id": "one_handed_sword", "name": "Short Sword",
		"res_path": "res://resources/weapons/one_handed_sword.tres",
		"shop_buyable": false, "intrinsic_value": 70, "base_stock": 8.0, "sensitivity": 5.0, "max_buy_qty": 1, "subtitle": "Equipment",
	},
	"one_handed_axe": {
		"id": "one_handed_axe", "name": "Hand Axe",
		"res_path": "res://resources/weapons/one_handed_axe.tres",
		"shop_buyable": false, "intrinsic_value": 72, "base_stock": 8.0, "sensitivity": 5.0, "max_buy_qty": 1, "subtitle": "Equipment",
	},
	"one_handed_mace": {
		"id": "one_handed_mace", "name": "Wooden Club",
		"res_path": "res://resources/weapons/one_handed_mace.tres",
		"shop_buyable": false, "intrinsic_value": 68, "base_stock": 8.0, "sensitivity": 5.0, "max_buy_qty": 1, "subtitle": "Equipment",
	},
	"one_handed_spear": {
		"id": "one_handed_spear", "name": "Short Spear",
		"res_path": "res://resources/weapons/one_handed_spear.tres",
		"shop_buyable": false, "intrinsic_value": 76, "base_stock": 8.0, "sensitivity": 5.0, "max_buy_qty": 1, "subtitle": "Equipment",
	},
	"two_handed_sword": {
		"id": "two_handed_sword", "name": "Two-Handed Sword",
		"res_path": "res://resources/weapons/two_handed_sword.tres",
		"shop_buyable": false, "intrinsic_value": 115, "base_stock": 6.0, "sensitivity": 4.0, "max_buy_qty": 1, "subtitle": "Equipment",
	},
	"two_handed_axe": {
		"id": "two_handed_axe", "name": "Battle Axe",
		"res_path": "res://resources/weapons/two_handed_axe.tres",
		"shop_buyable": false, "intrinsic_value": 120, "base_stock": 6.0, "sensitivity": 4.0, "max_buy_qty": 1, "subtitle": "Equipment",
	},
	"two_handed_mace": {
		"id": "two_handed_mace", "name": "War Hammer",
		"res_path": "res://resources/weapons/two_handed_mace.tres",
		"shop_buyable": false, "intrinsic_value": 118, "base_stock": 6.0, "sensitivity": 4.0, "max_buy_qty": 1, "subtitle": "Equipment",
	},
	"spear": {
		"id": "spear", "name": "Spear",
		"res_path": "res://resources/weapons/spear.tres",
		"shop_buyable": false, "intrinsic_value": 112, "base_stock": 6.0, "sensitivity": 4.0, "max_buy_qty": 1, "subtitle": "Equipment",
	},
	"polearm": {
		"id": "polearm", "name": "Polearm",
		"res_path": "res://resources/weapons/polearm.tres",
		"shop_buyable": false, "intrinsic_value": 125, "base_stock": 6.0, "sensitivity": 4.0, "max_buy_qty": 1, "subtitle": "Equipment",
	},
	"wand": {
		"id": "wand", "name": "Wooden Wand",
		"res_path": "res://resources/weapons/wand.tres",
		"shop_buyable": false, "intrinsic_value": 64, "base_stock": 8.0, "sensitivity": 5.0, "max_buy_qty": 1, "subtitle": "Equipment",
	},
	"staff": {
		"id": "staff", "name": "Wizard Staff",
		"res_path": "res://resources/weapons/staff.tres",
		"shop_buyable": false, "intrinsic_value": 88, "base_stock": 7.0, "sensitivity": 5.0, "max_buy_qty": 1, "subtitle": "Equipment",
	},
	"wooden_shield": {
		"id": "wooden_shield", "name": "Wooden Shield",
		"res_path": "res://resources/shields/wooden_shield.tres",
		"shop_buyable": false, "intrinsic_value": 65, "base_stock": 8.0, "sensitivity": 5.0, "max_buy_qty": 1, "subtitle": "Equipment",
	},
	"bow": {
		"id": "bow", "name": "War Bow",
		"res_path": "res://resources/weapons/bow.tres",
		"shop_buyable": false, "intrinsic_value": 105, "base_stock": 6.0, "sensitivity": 4.0, "max_buy_qty": 1, "subtitle": "Equipment",
	},
	"crossbow": {
		"id": "crossbow", "name": "Light Crossbow",
		"res_path": "res://resources/weapons/crossbow.tres",
		"shop_buyable": false, "intrinsic_value": 92, "base_stock": 7.0, "sensitivity": 5.0, "max_buy_qty": 1, "subtitle": "Equipment",
	},
	"heavy_crossbow": {
		"id": "heavy_crossbow", "name": "Heavy Crossbow",
		"res_path": "res://resources/weapons/heavy_crossbow.tres",
		"shop_buyable": false, "intrinsic_value": 130, "base_stock": 6.0, "sensitivity": 4.0, "max_buy_qty": 1, "subtitle": "Equipment",
	},
	"claw": {
		"id": "claw", "name": "Garnier Claw",
		"res_path": "res://resources/weapons/claw.tres",
		"shop_buyable": false, "intrinsic_value": 110, "base_stock": 6.0, "sensitivity": 4.0, "max_buy_qty": 1, "subtitle": "Equipment",
	},
	# --- MAPLESTORY-STYLE TRICKSTER CLOTHING & ARMOR (ALL vendorable with ±50% dynamic pricing!) ---
	"sunshore_cap": {
		"id": "sunshore_cap", "name": "Sunshore Cap",
		"res_path": "res://resources/armor/sunshore_cap.tres",
		"shop_buyable": false, "intrinsic_value": 60, "base_stock": 8.0, "sensitivity": 5.0, "max_buy_qty": 1, "subtitle": "Hat (+1 DEF, +1 LUK)",
	},
	"coral_straw_hat": {
		"id": "coral_straw_hat", "name": "Coral Straw Hat",
		"res_path": "res://resources/armor/coral_straw_hat.tres",
		"shop_buyable": true, "intrinsic_value": 110, "base_stock": 10.0, "sensitivity": 6.0, "max_buy_qty": 1, "subtitle": "Hat (+2 DEF, +1 AGI)",
	},
	"fox_ears": {
		"id": "fox_ears", "name": "Fox-Ear Headband",
		"res_path": "res://resources/armor/fox_ears.tres",
		"shop_buyable": true, "intrinsic_value": 165, "base_stock": 8.0, "sensitivity": 5.0, "max_buy_qty": 1, "subtitle": "Hat (+2 DEF, +2 LUK)",
	},
	"sailor_tunic": {
		"id": "sailor_tunic", "name": "Coral Sailor Tunic",
		"res_path": "res://resources/armor/sailor_tunic.tres",
		"shop_buyable": false, "intrinsic_value": 75, "base_stock": 8.0, "sensitivity": 5.0, "max_buy_qty": 1, "subtitle": "Top (+2 DEF, +8 HP)",
	},
	"hibiscus_shirt": {
		"id": "hibiscus_shirt", "name": "Hibiscus Tunic",
		"res_path": "res://resources/armor/hibiscus_shirt.tres",
		"shop_buyable": true, "intrinsic_value": 130, "base_stock": 10.0, "sensitivity": 6.0, "max_buy_qty": 1, "subtitle": "Top (+3 DEF, +12 HP, +1 STR)",
	},
	"denim_shorts": {
		"id": "denim_shorts", "name": "Explorer Shorts",
		"res_path": "res://resources/armor/denim_shorts.tres",
		"shop_buyable": false, "intrinsic_value": 65, "base_stock": 8.0, "sensitivity": 5.0, "max_buy_qty": 1, "subtitle": "Bottom (+2 DEF)",
	},
	"island_trousers": {
		"id": "island_trousers", "name": "Island Trousers",
		"res_path": "res://resources/armor/island_trousers.tres",
		"shop_buyable": true, "intrinsic_value": 120, "base_stock": 10.0, "sensitivity": 6.0, "max_buy_qty": 1, "subtitle": "Bottom (+3 DEF, +1 DEX)",
	},
	"trickster_coat": {
		"id": "trickster_coat", "name": "Trickster Coat",
		"res_path": "res://resources/armor/trickster_coat.tres",
		"shop_buyable": true, "intrinsic_value": 240, "base_stock": 6.0, "sensitivity": 4.0, "max_buy_qty": 1, "subtitle": "Overall (+6 DEF, +18 HP, +1 AGI/LUK)",
	},
	"leather_sandals": {
		"id": "leather_sandals", "name": "Leather Sandals",
		"res_path": "res://resources/armor/leather_sandals.tres",
		"shop_buyable": false, "intrinsic_value": 55, "base_stock": 8.0, "sensitivity": 5.0, "max_buy_qty": 1, "subtitle": "Shoes (+1 DEF, +1 AGI)",
	},
	"work_gloves": {
		"id": "work_gloves", "name": "Cloth Work Gloves",
		"res_path": "res://resources/armor/work_gloves.tres",
		"shop_buyable": false, "intrinsic_value": 80, "base_stock": 8.0, "sensitivity": 5.0, "max_buy_qty": 1, "subtitle": "Gloves (+1 DEF, +1 ATK)",
	},
	"sea_breeze_cape": {
		"id": "sea_breeze_cape", "name": "Sea Breeze Cape",
		"res_path": "res://resources/armor/sea_breeze_cape.tres",
		"shop_buyable": true, "intrinsic_value": 150, "base_stock": 8.0, "sensitivity": 5.0, "max_buy_qty": 1, "subtitle": "Cape (+2 DEF, +1 AGI/LUK)",
	},
}

const BUY_ORDER: Array[String] = [
	"red_potion",
	"blue_potion",
	"arrow",
	"crossbow_bolt",
	"throwing_star",
	"throwing_knife",
	"coral_straw_hat",
	"fox_ears",
	"hibiscus_shirt",
	"island_trousers",
	"trickster_coat",
	"sea_breeze_cape",
]

const LOOT_ORDER: Array[String] = [
	"snail_shell",
	"clam_shell",
	"oyster_shell",
	"spiral_conch",
	"crab_pincer",
	"sea_pearl",
	"jellopy",
	"sticky_mucus",
	"cracked_eggshell",
	"ant_jaw",
	"chitin_shell",
	"amber_yolk",
	"slime_dew",
	"shroom_cap",
	"stump_bark",
	"boar_tusk",
	"octo_tentacle",
]

var vendor_id: String = "tilly"
var vendor_name: String = "Merchant Tilly"
var stock: Dictionary = {}
var seconds_until_reset: float = 2100.0  # Randomized in [1800, 2700] (30-45 minutes)


func _init(p_vendor_id: String = "tilly", p_vendor_name: String = "Merchant Tilly") -> void:
	vendor_id = p_vendor_id
	vendor_name = p_vendor_name
	reset_market(true)


func reset_market(add_initial_variance: bool = false) -> void:
	## Resets all stock to equilibrium (base_stock) and schedules the next 30-45 min reset!
	stock.clear()
	for id in CATALOG.keys():
		stock[id] = float(CATALOG[id]["base_stock"])
	if add_initial_variance:
		# Subtle organic town demand variance on fresh reset (well within ±50%)
		stock["sea_pearl"] = maxf(2.0, float(CATALOG["sea_pearl"]["base_stock"]) - 3.0)
		stock["crab_pincer"] = maxf(2.0, float(CATALOG["crab_pincer"]["base_stock"]) - 4.0)
		stock["ant_jaw"] = maxf(2.0, float(CATALOG["ant_jaw"]["base_stock"]) - 4.0)
		stock["amber_yolk"] = maxf(2.0, float(CATALOG["amber_yolk"]["base_stock"]) - 3.0)
	seconds_until_reset = randf_range(RESET_MIN_SECONDS, RESET_MAX_SECONDS)


func advance_reset_timer(delta_seconds: float) -> bool:
	## Called on server; returns true when a 30-45 minute market reset triggers!
	seconds_until_reset -= delta_seconds
	if seconds_until_reset <= 0.0:
		reset_market(false)
		return true
	return false


func get_reset_countdown_text() -> String:
	var rem: int = maxi(0, int(ceil(seconds_until_reset)))
	var mins: int = rem / 60
	var secs: int = rem % 60
	return "%02d:%02d" % [mins, secs]


func get_item_id_for_resource(res: Resource) -> String:
	if res == null:
		return ""
	if res is ItemData:
		var iid: String = (res as ItemData).item_id
		if CATALOG.has(iid):
			return iid
	var rpath: String = res.resource_path
	for id in CATALOG.keys():
		if str(CATALOG[id]["res_path"]) == rpath:
			return id
	return ""


func get_price_multiplier(item_id: String, stock_override: float = -1.0) -> float:
	if not CATALOG.has(item_id):
		return 1.0
	var entry: Dictionary = CATALOG[item_id]
	var base: float = float(entry["base_stock"])
	var sens: float = maxf(1.0, float(entry["sensitivity"]))
	var cur: float = stock_override if stock_override >= 0.0 else float(stock.get(item_id, base))
	# Low stock -> positive pressure -> price rises smoothly toward 1.50x (+50%)
	# High stock -> negative pressure -> price drops smoothly toward 0.50x (-50%)
	var pressure: float = (base - cur) / sens
	return clampf(1.0 + MAX_SWING * tanh(pressure), 1.0 - MAX_SWING, 1.0 + MAX_SWING)


func get_dynamic_unit_price_float(item_id: String, stock_override: float = -1.0) -> float:
	if not CATALOG.has(item_id):
		return 1.0
	var intrinsic: float = float(CATALOG[item_id]["intrinsic_value"])
	var mult: float = get_price_multiplier(item_id, stock_override)
	return clampf(intrinsic * mult, intrinsic * (1.0 - MAX_SWING), intrinsic * (1.0 + MAX_SWING))


func get_dynamic_price(item_id: String, stock_override: float = -1.0) -> int:
	if not CATALOG.has(item_id):
		return 1
	var intrinsic: int = int(CATALOG[item_id]["intrinsic_value"])
	var min_p: int = maxi(1, int(round(float(intrinsic) * (1.0 - MAX_SWING))))
	var max_p: int = maxi(1, int(round(float(intrinsic) * (1.0 + MAX_SWING))))
	return clampi(int(round(get_dynamic_unit_price_float(item_id, stock_override))), min_p, max_p)


func get_vendor_sell_unit_price_float(item_id: String, stock_override: float = -1.0) -> float:
	if not CATALOG.has(item_id):
		return 1.0
	var entry: Dictionary = CATALOG[item_id]
	var intrinsic: float = float(entry["intrinsic_value"])
	var dyn: float = get_dynamic_unit_price_float(item_id, stock_override)
	if bool(entry["shop_buyable"]):
		return clampf(dyn * 0.80, intrinsic * (1.0 - MAX_SWING), intrinsic * (1.0 + MAX_SWING))
	return dyn


func get_vendor_sell_price(item_id: String, stock_override: float = -1.0) -> int:
	if not CATALOG.has(item_id):
		return 1
	var intrinsic: int = int(CATALOG[item_id]["intrinsic_value"])
	var min_p: int = maxi(1, int(round(float(intrinsic) * (1.0 - MAX_SWING))))
	var max_p: int = maxi(1, int(round(float(intrinsic) * (1.0 + MAX_SWING))))
	return clampi(int(round(get_vendor_sell_unit_price_float(item_id, stock_override))), min_p, max_p)


func get_pct_delta(item_id: String) -> int:
	return int(round((get_price_multiplier(item_id) - 1.0) * 100.0))


func get_market_trend_label(item_id: String) -> String:
	var pct: int = get_pct_delta(item_id)
	if pct >= 25:
		return "+%d%% Scarce" % pct
	elif pct >= 5:
		return "+%d%% High Demand" % pct
	elif pct <= -25:
		return "%d%% Flooded" % pct
	elif pct <= -5:
		return "%d%% Oversupplied" % pct
	return "0% Fair Value"


func quote_buy_total(item_id: String, qty: int) -> int:
	## Exact supply-and-demand total cost for purchasing ANY exact quantity (1..max_buy_qty).
	if not CATALOG.has(item_id) or qty <= 0:
		return 0
	var intrinsic: float = float(CATALOG[item_id]["intrinsic_value"])
	var sim_stock: float = float(stock.get(item_id, float(CATALOG[item_id]["base_stock"])))
	var total_f: float = 0.0
	# Fast midpoint Riemann steps for huge stacks (e.g. 2000 arrows), exact unit steps for <= 80
	var steps: int = mini(qty, 80)
	var step_size: float = float(qty) / float(steps)
	for _i in range(steps):
		var mid_stock: float = maxf(0.0, sim_stock - step_size * 0.5)
		total_f += get_dynamic_unit_price_float(item_id, mid_stock) * step_size
		sim_stock = maxf(0.0, sim_stock - step_size)
	var min_tot: int = maxi(1, int(round(intrinsic * float(qty) * (1.0 - MAX_SWING))))
	var max_tot: int = maxi(1, int(round(intrinsic * float(qty) * (1.0 + MAX_SWING))))
	return clampi(int(round(total_f)), min_tot, max_tot)


func commit_buy(item_id: String, qty: int) -> int:
	var total: int = quote_buy_total(item_id, qty)
	if total <= 0:
		return 0
	var cur: float = float(stock.get(item_id, float(CATALOG[item_id]["base_stock"])))
	stock[item_id] = maxf(0.0, cur - float(qty))
	return total


func quote_sell_total(item_id: String, qty: int) -> int:
	## Exact supply-and-demand payout for selling ANY exact quantity to the vendor.
	if not CATALOG.has(item_id) or qty <= 0:
		return 0
	var intrinsic: float = float(CATALOG[item_id]["intrinsic_value"])
	var sim_stock: float = float(stock.get(item_id, float(CATALOG[item_id]["base_stock"])))
	var total_f: float = 0.0
	var steps: int = mini(qty, 80)
	var step_size: float = float(qty) / float(steps)
	for _i in range(steps):
		var mid_stock: float = sim_stock + step_size * 0.5
		total_f += get_vendor_sell_unit_price_float(item_id, mid_stock) * step_size
		sim_stock += step_size
	var min_tot: int = maxi(1, int(round(intrinsic * float(qty) * (1.0 - MAX_SWING))))
	var max_tot: int = maxi(1, int(round(intrinsic * float(qty) * (1.0 + MAX_SWING))))
	return clampi(int(round(total_f)), min_tot, max_tot)


func commit_sell(item_id: String, qty: int) -> int:
	var total: int = quote_sell_total(item_id, qty)
	if total <= 0:
		return 0
	var cur: float = float(stock.get(item_id, float(CATALOG[item_id]["base_stock"])))
	stock[item_id] = cur + float(qty)
	return total


func export_snapshot() -> Dictionary:
	return {
		"vendor_id": vendor_id,
		"vendor_name": vendor_name,
		"stock": stock.duplicate(),
		"seconds_until_reset": seconds_until_reset,
	}


func apply_snapshot(snap: Dictionary) -> void:
	if snap.has("vendor_name"):
		vendor_name = str(snap["vendor_name"])
	if snap.has("seconds_until_reset"):
		seconds_until_reset = float(snap["seconds_until_reset"])
	var st = snap.get("stock", {})
	if st is Dictionary:
		for k in st.keys():
			stock[k] = float(st[k])
