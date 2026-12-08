class_name QuestData
extends RefCounted

## Central registry for Sunshore Island (Maple Island-inspired Beach Tutorial) NPCs, guides, and quests.

const NPCS: Dictionary = {
	"sera": {
		"name": "Sera",
		"title": "Sunshore Welcome Guide",
		"sheet": "res://sprites/npcs/npc_sera.png",
		"greeting": [
			"Welcome to Sunshore Island, Novice! Breathe in that salty ocean breeze — I'm Sera, the very first friend every adventurer meets on the western sands.",
			"MOVING AROUND SUNSHORE ISLAND:\n• Walk left and right with the Arrow Keys, and hop with Alt.\n• Hold Down to crouch Prone, or press Down + Alt to drop straight through wooden boardwalks and pier ledges.\n• See those hanging ship ropes and wooden ladders? Jump underneath one and hold Up to climb!",
			"YOUR MOVEABLE INTERFACE:\n• Drag any floating window by its title bar to arrange your screen.\n• Press M to cycle your Mini-Map (Yellow = You, Red = Players, Green = NPCs, Gold = Portals).\n• Keys: I (Equip/Use/Etc Inventory), E (Equipment), S (Stats), K (Novice Skills), Q (Quests), Z (Pick Up Loot)."
		],
		"after_all_done": "You've got your sea legs already! Head east along the beach to say hi to Roger, visit Amherst Market, and train with Mai before sailing from Southperry Pier.",
		"quests": ["q1_movement"],
	},
	"roger": {
		"name": "Roger",
		"title": "Beach Explorer & First Aid Tutor",
		"sheet": "res://sprites/npcs/npc_roger.png",
		"greeting": [
			"Heya, rookie! Name's Roger — I've been munching crisp apples and teaching fresh Novices how to stay healthy before they tangle with beach crabs!",
			"HP, MP & NOVICE SKILLS (K):\n• Watch the red HP bar and blue MP bar at the bottom of your screen. If HP hits zero, you'll wipe out!\n• Every Novice starts with two upgradable skills (up to Lv. 10 in Skills [K]):\n  – First Aid [1]: Converts MP into HP (1:1 at Lv.1, scaling all the way to 10:1 at Lv.10!).\n  – Mana Convert [2]: Converts 15 HP into MP (up to 50 MP at Lv.10!).",
			"POTIONS & THE USE TAB:\n• Open Inventory (I) and click the 'Use' tab to drink Red Potions (HP) or Blue Potions (MP) by double-clicking them.\n• Whenever you need more potions or ammo, Merchant Mira at Amherst Plaza right ahead buys monster shells for Blits!"
		],
		"after_all_done": "Feeling healthy again? Good! Keep First Aid [1], Mana Convert [2], and a few Red Potions handy whenever you hunt. Head east onto Amherst Boardwalk to meet Master Bram!",
		"quests": ["q2_roger_apple"],
	},
	"bram": {
		"name": "Master Bram",
		"title": "Amherst Armorer & Stat Trainer",
		"sheet": "res://sprites/npcs/npc_bram.png",
		"greeting": [
			"Hah! Welcome to Amherst Boardwalk! I'm Master Bram. Right below my deck you'll spot Merchant Mira's market stall — and right here we make sure you're armed and stat-ready!",
			"3-TAB INVENTORY, EQUIPMENT & LOOT:\n• Open Inventory (I) to browse your Equip, Use, and Etc tabs — double-click weapons or your Wooden Shield to equip them, or drop spare gear on the sand for fellow players.\n• Monsters drop vendorable shells, pearls, and pincers (never raw Blits!) — press Z over drops to scoop them up and sell them to Mira for Blits with live ±50% dynamic Supply & Demand pricing!",
			"ALLOCATING STAT POINTS (S):\n• You start with 5 Ability Points (AP) and earn +5 AP & +1 Skill Point (SP) every time you Level Up!\n• STR boosts heavy melee  |  DEX boosts bows & crossbows\n• INT boosts Wand/Staff Magic Attack & Max MP  |  LUK boosts daggers, claws & Crit %\n• AGI boosts Attack Speed & Dodge %  |  VIT boosts Max HP (+12) & Defense."
		],
		"after_all_done": "Fine steel and smart stats! Sell your extra beach shells to Mira down on the plaza whenever her demand spikes, and head east to the Tidepool Shores to train with Mai!",
		"quests": ["q3_gear_stats"],
	},
	"mai": {
		"name": "Mai",
		"title": "Tidepool Combat Trainer",
		"sheet": "res://sprites/npcs/npc_mai.png",
		"greeting": [
			"Eyes sharp, Novice! I'm Mai. These sunlit tidepools and crab coves are the classic training grounds of Sunshore Island — just like the old island trails!",
			"COMBAT BASICS:\n• Press Ctrl to perform your Basic Attack. Melee weapons alternate between Swing and Stab, while crouching Prone (Down + Ctrl) delivers a quick low strike.\n• Start on the gentle Beach Snails, Tidepool Clams, and Pearl Oysters right beside us — then push further east to challenge armored Hermit Crabs and snappy Shore Crabs!",
			"LOOT & DYNAMIC BLITS:\n• Press Z to pick up every Snail Shell, Clam Shell, Oyster Shell, Spiral Conch, Crab Pincer, and rare Sea Pearl that drops.\n• Bring your haul back to Merchant Mira at Amherst Plaza to earn Blits and stock up on potions or ammo!"
		],
		"after_all_done": "You've conquered every critter on Sunshore Island! Head east to Southperry Harbor Pier and speak with Captain Shanks whenever you're ready to depart for Payon Ant Tunnel I.",
		"quests": ["q4_mai_snails", "q5_mai_crabs"],
	},
	"shanks": {
		"name": "Captain Shanks",
		"title": "Southperry Harbor Master",
		"sheet": "res://sprites/npcs/npc_shanks.png",
		"greeting": [
			"Ahoy there, traveler! Captain Shanks of Southperry Pier. You've come all the way from Sera's western cove to the far east harbor!",
			"SAILING TO PAYON ANT TUNNEL I:\n• Right behind me on the end of this pier shimmers the Golden-White Departure Portal.\n• Stand inside its radiant swirl and press Up to cross over to Payon Ant Tunnel I — the mainland dungeon where tougher Ants and hatching Ant Eggs await!",
			"HARBOR ADVICE:\n• Make sure you've spent your Stat Points (S), upgraded First Aid or Mana Convert (K), and traded your coastal shells with Merchant Mira for Blits & potions before heading out.\n• A matching golden portal at Payon's entrance lets you sail right back to Sunshore Island anytime!"
		],
		"after_all_done": "Fair winds and sharp blades, adventurer! Step into the golden-white portal at the end of Southperry Pier and press Up whenever you want to visit Payon Ant Tunnel I.",
		"quests": ["q6_shanks_voyage"],
	},
}

const QUEST_ORDER: Array[String] = [
	"q1_movement",
	"q2_roger_apple",
	"q3_gear_stats",
	"q4_mai_snails",
	"q5_mai_crabs",
	"q6_shanks_voyage",
]

const QUESTS: Dictionary = {
	"q1_movement": {
		"id": "q1_movement",
		"npc_id": "sera",
		"title": "Welcome to Sunshore Island",
		"exp_reward": 25,
		"summary": "Jump beneath a hanging rope or wooden ladder on the West Beach and press Up to climb.",
		"offer_text": "Let's test your island footing! Walk a few steps east to the starter dock, jump beneath the hanging rope or wooden ladder, and hold Up to climb up. Talk to me again once you've climbed it for your first EXP!",
		"progress_text": "Walk east to the wooden dock just beside us, jump beneath the hanging rope or ladder, and hold Up to climb. Then come right back to me!",
		"complete_text": "Nicely done — smooth climb! Here's your first batch of EXP. Now stroll east along the sand and talk to Roger in the yellow cap; he's got a classic island lesson waiting for you!",
		"objectives": [
			{"key": "climbed", "label": "Climb a hanging rope or ladder", "target": 1},
		],
		"prereq": "",
	},
	"q2_roger_apple": {
		"id": "q2_roger_apple",
		"npc_id": "roger",
		"title": "Roger's Lesson",
		"exp_reward": 35,
		"summary": "Heal back up by casting First Aid (1) or drinking a Red Potion from your Use tab (I).",
		"offer_text": "Whoa there — let me show you what happens when a monster bumps you! *BONK!* Haha, don't worry, just 15 HP! I tucked 2 Red Potions into your Inventory's 'Use' tab (I), OR you can press '1' right now to cast your Novice skill First Aid (MP -> HP). Heal yourself back up and talk to me again!",
		"progress_text": "Still got a tiny bump on your HP bar! Press '1' to cast First Aid, or open Inventory (I) -> 'Use' tab and double-click a Red Potion to heal up — then talk to me!",
		"complete_text": "Good as new! Remember: press '1' for First Aid, '2' for Mana Convert, and 'K' to level them up as you gain Skill Points. Head east to Amherst Boardwalk and visit Master Bram and Merchant Mira!",
		"objectives": [
			{"key": "healed_hp", "label": "Heal HP with First Aid [1] or Red Potion", "target": 1},
		],
		"prereq": "",
	},
	"q3_gear_stats": {
		"id": "q3_gear_stats",
		"npc_id": "bram",
		"title": "Arms & Potential",
		"exp_reward": 50,
		"summary": "Equip a weapon from Inventory (I) and spend at least 1 Stat Point in Stats (S).",
		"offer_text": "Before you head into Mai's tidepool hunting grounds, let's get you properly geared! Open Inventory (I) -> 'Equip' tab and equip any weapon that feels right, then open Stats (S) and click '+' to invest at least 1 Ability Point. Report back when both are done!",
		"progress_text": "Make sure you complete both steps: equip a weapon in Inventory (I) and spend at least 1 Stat Point in Stats (S). Come talk to me once you're ready!",
		"complete_text": "Now THAT looks like a real adventurer! Don't forget Merchant Mira runs her dynamic Blit stall right below my deck. Head east along the shore and speak with Mai for live combat training!",
		"objectives": [
			{"key": "equipped_weapon", "label": "Equip a weapon from Inventory (I)", "target": 1},
			{"key": "allocated_stat", "label": "Spend 1+ Stat Point in Stats (S)", "target": 1},
		],
		"prereq": "",
	},
	"q4_mai_snails": {
		"id": "q4_mai_snails",
		"npc_id": "mai",
		"title": "Mai's First Training",
		"exp_reward": 65,
		"summary": "Defeat 3 Beach Snails and 2 Tidepool Clams or Pearl Oysters along the Tidepool Shores.",
		"offer_text": "Welcome to my training beach! First up, warm up your weapon on the gentler coastal critters right ahead of us. Defeat 3 Beach Snails and 2 Tidepool Clams or Pearl Oysters using Ctrl — and press Z to scoop up the shells they drop!",
		"progress_text": "The Tidepool Shores stretch right east of me. Defeat 3 Beach Snails and 2 Clams or Oysters, grab their shells with Z, and report back for your EXP!",
		"complete_text": "Crisp footwork and clean strikes! Those Snail Shells, Clam Shells, and rare Sea Pearls will fetch great Blits at Merchant Mira's stall. Talk to me once more when you're ready for the tougher crabs!",
		"objectives": [
			{"key": "snails_killed", "label": "Defeat Beach Snails", "target": 3},
			{"key": "shellfish_killed", "label": "Defeat Tidepool Clams or Pearl Oysters", "target": 2},
		],
		"prereq": "",
	},
	"q5_mai_crabs": {
		"id": "q5_mai_crabs",
		"npc_id": "mai",
		"title": "Mai's Shellcracker Test",
		"exp_reward": 95,
		"summary": "Defeat 2 armored Hermit Crabs and 2 fast Shore Crabs in the East Crab Cove.",
		"offer_text": "Ready for the real island exam? Head further east into the Sandy Crab Cove and defeat 2 armored Hermit Crabs (watch their tough spiral shells!) and 2 quick Shore Crabs. Bring back victory and you'll be ready for Southperry Pier!",
		"progress_text": "Push east past the tidepools into the Crab Cove to defeat 2 Hermit Crabs and 2 Shore Crabs. Watch your HP with First Aid [1] and return when you're done!",
		"complete_text": "Outstanding! You've mastered Sunshore Island's training grounds! Head east onto Southperry Harbor Pier and speak with Captain Shanks — he'll point you through the golden portal to Payon Ant Tunnel I!",
		"objectives": [
			{"key": "hermit_crabs_killed", "label": "Defeat Hermit Crabs", "target": 2},
			{"key": "crabs_killed", "label": "Defeat Shore Crabs", "target": 2},
		],
		"prereq": "q4_mai_snails",
	},
	"q6_shanks_voyage": {
		"id": "q6_shanks_voyage",
		"npc_id": "shanks",
		"title": "Voyage to Payon Cave",
		"exp_reward": 60,
		"summary": "Step into the Golden-White Departure Portal at Southperry Pier (press Up) to enter Payon Ant Tunnel I.",
		"offer_text": "You've got the grit of a true explorer! Walk to the far east end of Southperry Pier, step into the shimmering Golden-White Portal, and press Up to sail across to Payon Ant Tunnel I. Your graduation EXP will trigger the instant you arrive!",
		"progress_text": "Walk right past me to the end of Southperry Pier, stand inside the radiant golden-white portal, and press Up to depart for Payon Ant Tunnel I!",
		"complete_text": "Welcome to Payon Ant Tunnel I! Crack those hatching Ant Eggs fast, loot Jellopies for Blits, and return to Sunshore Island anytime!",
		"objectives": [
			{"key": "entered_payon", "label": "Enter Payon Ant Tunnel I via Harbor Portal", "target": 1},
		],
		"prereq": "q4_mai_snails",
	},
}


static func get_npc(npc_id: String) -> Dictionary:
	return NPCS.get(npc_id, {})


static func get_quest(quest_id: String) -> Dictionary:
	return QUESTS.get(quest_id, {})


static func is_quest_complete(quest_id: String, progress: Dictionary) -> bool:
	var q: Dictionary = QUESTS.get(quest_id, {})
	if q.is_empty():
		return false
	for obj in q.get("objectives", []):
		var key: String = str(obj["key"])
		var target: int = int(obj["target"])
		if int(progress.get(key, 0)) < target:
			return false
	return true


static func get_npc_quest_status(npc_id: String, active_quests: Array, completed_quests: Array, progress: Dictionary) -> Dictionary:
	## Returns { "state": "turnin"|"available"|"in_progress"|"none", "quest_id": String }
	var npc: Dictionary = NPCS.get(npc_id, {})
	if npc.is_empty():
		return {"state": "none", "quest_id": ""}

	var q_list: Array = npc.get("quests", [])
	# Priority 1: Ready to turn in
	for qid in q_list:
		if active_quests.has(qid) and is_quest_complete(qid, progress):
			return {"state": "turnin", "quest_id": qid}
	# Priority 2: Available to accept
	for qid in q_list:
		if not active_quests.has(qid) and not completed_quests.has(qid):
			var prereq: String = str(QUESTS.get(qid, {}).get("prereq", ""))
			if prereq == "" or completed_quests.has(prereq):
				return {"state": "available", "quest_id": qid}
	# Priority 3: Active in progress
	for qid in q_list:
		if active_quests.has(qid):
			return {"state": "in_progress", "quest_id": qid}
	return {"state": "none", "quest_id": ""}
