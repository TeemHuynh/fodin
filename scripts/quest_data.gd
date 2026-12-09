class_name QuestData
extends RefCounted

## Central registry for Sunshore Island original Shadow-Spirit NPCs, guides, and quests.

const NPCS: Dictionary = {
	"lumi": {
		"name": "Lumi",
		"title": "Shoreline Guide",
		"sheet": "res://sprites/npcs/npc_lumi.png",
		"greeting": [
			"Welcome to Sunshore Island, little spirit! Breathe in that salty ocean breeze — I'm Lumi, the first friend every new traveler meets on the western shore.",
			"MOVING AROUND SUNSHORE ISLAND:\n• Walk left and right with the Arrow Keys, and hop with Alt.\n• Hold Down to crouch Prone, or press Down + Alt to drop straight through wooden boardwalks and pier ledges.\n• See those hanging ship ropes and wooden ladders? Jump underneath one and hold Up to climb!",
			"YOUR MOVEABLE INTERFACE:\n• Drag any floating window by its title bar to arrange your screen.\n• Press M to cycle your Mini-Map (Yellow = You, Red = Players, Green = NPCs, Gold = Portals).\n• Keys: I (Equip/Use/Etc Inventory), E (Equipment & Clothes), S (Stats), K (Novice Skills), Q (Quests), Z (Pick Up Loot)."
		],
		"after_all_done": "You've got your sea legs already! Head east along the beach to say hi to Pip, visit Coral Plaza Market, and train with Kori before sailing from Suncrest Pier.",
		"quests": ["q1_movement"],
	},
	"pip": {
		"name": "Pip",
		"title": "First Aide Tutor",
		"sheet": "res://sprites/npcs/npc_pip.png",
		"greeting": [
			"Heya, friend! Name's Pip — I've been munching crisp island apples and showing fresh spirits how to keep their HP and MP healthy before they tangle with beach crabs!",
			"HP, MP & NOVICE SKILLS (K):\n• Watch the red HP bar and blue MP bar at the bottom of your screen.\n• Every Novice starts with two upgradable skills (up to Lv. 10 in Skills [K]):\n  – First Aide [1]: Converts MP into HP (1:1 at Lv.1, scaling all the way to 10:1 at Lv.10!).\n  – MP Aide [2]: Converts 15 HP into MP (up to 50 MP at Lv.10!).",
			"POTIONS & THE USE TAB:\n• Open Inventory (I) and click the 'Use' tab to drink Red Potions (HP) or Blue Potions (MP) by double-clicking them.\n• Whenever you need potions, outfits, or ammo, Merchant Tilly at Coral Plaza right ahead buys monster shells for Blits!"
		],
		"after_all_done": "Feeling healthy again? Awesome! Keep First Aide [1], MP Aide [2], and a few Red Potions handy whenever you hunt. Head east onto Coral Boardwalk to meet Garrick!",
		"quests": ["q2_pip_lesson"],
	},
	"garrick": {
		"name": "Garrick",
		"title": "Boardwalk Armorer",
		"sheet": "res://sprites/npcs/npc_garrick.png",
		"greeting": [
			"Hah! Welcome to Coral Boardwalk! I'm Garrick. Right below my deck you'll spot Merchant Tilly's market stall — and up here we make sure you're dressed, armed, and stat-ready!",
			"CLOTHES, WEAPONS & 3-TAB INVENTORY:\n• Open Inventory (I) to browse your Equip, Use, and Etc tabs — double-click clothes (Hat, Top, Bottom, Overall, Shoes, Gloves, Cape), weapons, or shields to equip them right onto your spirit!\n• Monsters drop vendorable shells, pearls, and pincers (never raw Blits!) — press Z over drops to scoop them up and sell them to Tilly for Blits with live ±50% dynamic Supply & Demand pricing!",
			"ALLOCATING STAT POINTS (S):\n• You start with 5 Ability Points (AP) and earn +5 AP & +1 Skill Point (SP) every time you Level Up!\n• STR boosts heavy melee  |  DEX boosts bows & crossbows\n• INT boosts Wand/Staff Magic Attack & Max MP  |  LUK boosts daggers, claws & Crit %\n• AGI boosts Attack Speed & Dodge %  |  VIT boosts Max HP (+12) & Defense."
		],
		"after_all_done": "Fine steel and sharp style! Sell your extra beach shells to Tilly down on Coral Plaza whenever her demand spikes, and head east to the Tidepool Shores to train with Kori!",
		"quests": ["q3_gear_stats"],
	},
	"kori": {
		"name": "Kori",
		"title": "Tidepool Trainer",
		"sheet": "res://sprites/npcs/npc_kori.png",
		"greeting": [
			"Eyes sharp, Novice! I'm Kori. These sunlit tidepools and crab coves are the coastal training grounds of Sunshore Island!",
			"COMBAT BASICS:\n• Press Ctrl to perform your Basic Attack. Melee weapons alternate between Swing and Stab, while crouching Prone (Down + Ctrl) delivers a quick low strike.\n• Start on the gentle Beach Snails, Tidepool Clams, and Pearl Oysters right beside us — then push further east to challenge armored Hermit Crabs and snappy Shore Crabs!",
			"LOOT & DYNAMIC BLITS:\n• Press Z to pick up every Snail Shell, Clam Shell, Oyster Shell, Spiral Conch, Crab Pincer, and rare Sea Pearl that drops.\n• Bring your haul back to Merchant Tilly at Coral Plaza to earn Blits and pick up new potions, ammo, or beach outfits!"
		],
		"after_all_done": "You've conquered every critter on Sunshore Island! Head east to Suncrest Harbor Pier and speak with Capt. Brine whenever you're ready to depart for Payon Ant Tunnel I.",
		"quests": ["q4_kori_snails", "q5_kori_crabs"],
	},
	"brine": {
		"name": "Capt. Brine",
		"title": "Harbor Master",
		"sheet": "res://sprites/npcs/npc_brine.png",
		"greeting": [
			"Ahoy there, spirit! Capt. Brine of Suncrest Pier. You've journeyed all the way from Lumi's western shore to our eastern harbor!",
			"SAILING TO VICTORIA ISLAND (PORT BREEZE):\n• Right behind me on the end of this pier shimmers the Golden-White Departure Portal.\n• Stand inside its radiant swirl and press Up to sail across to Port Breeze Harbor — the coastal gateway to all 6 towns and 7 hunting fields of Victoria Island!",
			"HARBOR ADVICE:\n• Make sure you've equipped your gear (I), spent your Stat Points (S), upgraded First Aide or MP Aide (K), and traded your coastal shells with Merchant Tilly for Blits & potions before heading out.\n• A matching golden portal on Port Breeze's west pier lets you sail back to Sunshore Island anytime!"
		],
		"after_all_done": "Fair winds and sharp blades, traveler! Step into the golden-white portal at the end of Suncrest Pier and press Up whenever you want to sail to Port Breeze on Victoria Island.",
		"quests": ["q6_brine_voyage"],
	},
	# --- VICTORIA ISLAND TOWN GUIDES (6 Original Mainland Towns) ---
	"guide_portbreeze": {
		"name": "Harbor Guide Wren",
		"title": "Port Breeze Guide",
		"sheet": "res://sprites/npcs/npc_brine.png",
		"greeting": [
			"Welcome ashore to Port Breeze Harbor, traveler! You've arrived on the main continent of Victoria Island.",
			"ROUTES FROM PORT BREEZE:\n• West Pier Portal -> Sail back to Sunshore Island anytime.\n• East Gate Portal -> Breeze Meadow (Snails & Dew Slimes), leading straight to Cloverton Village!\n• Upper Lighthouse Deck Portal -> Dusk Outskirts (Dew Slimes & Ink Octos), leading north to Shadowport Skyline.",
			"Every town merchant across Victoria Island runs their own independent dynamic Blit market (±50% Supply & Demand, resetting every 30-45 minutes) — so shop around for the highest payout on your loot!"
		],
		"after_all_done": "Fair travels across Victoria Island! Head east to Cloverton or climb to the upper dock for Dusk Outskirts and Shadowport.",
		"quests": [],
	},
	"guide_cloverton": {
		"name": "Elder Rowan",
		"title": "Cloverton Village Guide",
		"sheet": "res://sprites/npcs/npc_lumi.png",
		"greeting": [
			"Warm greetings from Cloverton Village! Our sunny meadow town sits at the southern heart of Victoria Island.",
			"ROUTES FROM CLOVERTON:\n• West Portal -> Breeze Meadow & Port Breeze Harbor.\n• East Portal -> Clover Hunting Ground (our classic 3-tier Dew Slime & Cap Shroom training field!), which continues east into Sunken Woods & Elderwood.\n• Upper Terrace Portal -> Crossroad Basin, the central four-way hub linking Shadowport, Redrock Canyon, and Deephollow Sanctuary!"
		],
		"after_all_done": "Rest easy in Cloverton, check Merchant Daisy's Blit prices, and explore the 3-tier Clover Hunting Ground to the east!",
		"quests": [],
	},
	"guide_elderwood": {
		"name": "Sage Fern",
		"title": "Elderwood Guide",
		"sheet": "res://sprites/npcs/npc_pip.png",
		"greeting": [
			"Breathe deep the emerald canopy air — welcome to Elderwood, Victoria Island's towering treetop town!",
			"ROUTES FROM ELDERWOOD:\n• West Root Portal -> Sunken Woods (Cap Shrooms & Moss Stumps, with a secret descent into Deephollow Sanctuary).\n• Crown Spire Portal (climb the high canopy ropes!) -> Canopy Trail, crossing the ridge up into Cinderholm Mesa!"
		],
		"after_all_done": "Climb high into the glowing boughs — the Crown Spire portal leads straight onto Canopy Trail toward Cinderholm!",
		"quests": [],
	},
	"guide_cinderholm": {
		"name": "Chief Crag",
		"title": "Cinderholm Guide",
		"sheet": "res://sprites/npcs/npc_garrick.png",
		"greeting": [
			"Stand tall, spirit! Welcome to Cinderholm Mesa, the terracotta highland stronghold of northern Victoria Island!",
			"ROUTES FROM CINDERHOLM:\n• East Portal -> Canopy Trail back down toward Elderwood.\n• West Portal -> Redrock Canyon (Moss Stumps & fierce Tusk Boars!), descending into Crossroad Basin."
		],
		"after_all_done": "Stock up with Merchant Flint down in the gorge before tackling the Tusk Boars of Redrock Canyon!",
		"quests": [],
	},
	"guide_shadowport": {
		"name": "Scout Shade",
		"title": "Shadowport Guide",
		"sheet": "res://sprites/npcs/npc_kori.png",
		"greeting": [
			"Keep your footing sharp on these twilight rooftops — welcome to Shadowport Skyline!",
			"ROUTES FROM SHADOWPORT:\n• West Portal -> Dusk Outskirts (marsh boardwalks swarming with Ink Octos & Dew Slimes), leading south to Port Breeze Harbor.\n• East Portal -> Crossroad Basin's western overlook, connecting quickly to Cloverton, Redrock Canyon, and Deephollow!"
		],
		"after_all_done": "Merchant Jinx always pays well for Octo Tentacles when supply runs low — check their stall down on the promenade!",
		"quests": [],
	},
	"guide_deephollow": {
		"name": "Keeper Umbra",
		"title": "Deephollow Guide",
		"sheet": "res://sprites/npcs/npc_lumi.png",
		"greeting": [
			"Peace be with you beneath the island's roots. You have reached Deephollow Sanctuary — the subterranean heart of Victoria Island.",
			"ROUTES FROM DEEPHOLLOW:\n• West Portal -> Ascend to Crossroad Basin.\n• Center-East Portal -> Ascend to Sunken Woods.\n• Far-East Ancient Gate -> Enter Payon Ant Tunnel I, where Soldier Ants and hatching Ant Eggs await brave hunters!"
		],
		"after_all_done": "Whenever the Ant Tunnel wears you down, return here to Deephollow to trade with Merchant Moss and catch your breath!",
		"quests": [],
	},
}

const QUEST_ORDER: Array[String] = [
	"q1_movement",
	"q2_pip_lesson",
	"q3_gear_stats",
	"q4_kori_snails",
	"q5_kori_crabs",
	"q6_brine_voyage",
]

const QUESTS: Dictionary = {
	"q1_movement": {
		"id": "q1_movement",
		"npc_id": "lumi",
		"title": "Welcome to Sunshore Island",
		"exp_reward": 25,
		"summary": "Jump beneath a hanging rope or wooden ladder on the West Beach and press Up to climb.",
		"offer_text": "Let's test your island footing! Walk a few steps east to the starter dock, jump beneath the hanging rope or wooden ladder, and hold Up to climb up. Talk to me again once you've climbed it for your first EXP!",
		"progress_text": "Walk east to the wooden dock just beside us, jump beneath the hanging rope or ladder, and hold Up to climb. Then come right back to me!",
		"complete_text": "Nicely done — smooth climb! Here's your first batch of EXP. Now stroll east along the sand and talk to Pip in the yellow cap; they've got a classic island lesson waiting for you!",
		"objectives": [
			{"key": "climbed", "label": "Climb a hanging rope or ladder", "target": 1},
		],
		"prereq": "",
	},
	"q2_pip_lesson": {
		"id": "q2_pip_lesson",
		"npc_id": "pip",
		"title": "Pip's Apple Lesson",
		"exp_reward": 35,
		"summary": "Heal back up by casting First Aide (1) or drinking a Red Potion from your Use tab (I).",
		"offer_text": "Whoa there — let me show you what happens when a monster bumps you! *BONK!* Haha, don't worry, just 15 HP! I tucked 2 Red Potions into your Inventory's 'Use' tab (I), OR you can press '1' right now to cast your Novice skill First Aide (MP -> HP). Heal yourself back up and talk to me again!",
		"progress_text": "Still got a tiny bump on your HP bar! Press '1' to cast First Aide, or open Inventory (I) -> 'Use' tab and double-click a Red Potion to heal up — then talk to me!",
		"complete_text": "Good as new! Remember: press '1' for First Aide, '2' for MP Aide, and 'K' to level them up as you gain Skill Points. Head east to Coral Boardwalk and visit Garrick and Merchant Tilly!",
		"objectives": [
			{"key": "healed_hp", "label": "Heal HP with First Aide [1] or Red Potion", "target": 1},
		],
		"prereq": "",
	},
	"q3_gear_stats": {
		"id": "q3_gear_stats",
		"npc_id": "garrick",
		"title": "Arms & Potential",
		"exp_reward": 50,
		"summary": "Equip a weapon from Inventory (I) and spend at least 1 Stat Point in Stats (S).",
		"offer_text": "Before you head into Kori's tidepool hunting grounds, let's get you properly geared! Open Inventory (I) -> 'Equip' tab and equip any weapon (and throw on your starter clothes too!), then open Stats (S) and click '+' to invest at least 1 Ability Point. Report back when both are done!",
		"progress_text": "Make sure you complete both steps: equip a weapon in Inventory (I) and spend at least 1 Stat Point in Stats (S). Come talk to me once you're ready!",
		"complete_text": "Now THAT looks like a real adventurer! Don't forget Merchant Tilly runs her dynamic Blit stall right below my deck. Head east along the shore and speak with Kori for live combat training!",
		"objectives": [
			{"key": "equipped_weapon", "label": "Equip a weapon from Inventory (I)", "target": 1},
			{"key": "allocated_stat", "label": "Spend 1+ Stat Point in Stats (S)", "target": 1},
		],
		"prereq": "",
	},
	"q4_kori_snails": {
		"id": "q4_kori_snails",
		"npc_id": "kori",
		"title": "Kori's First Training",
		"exp_reward": 65,
		"summary": "Defeat 3 Beach Snails and 2 Tidepool Clams or Pearl Oysters along the Tidepool Shores.",
		"offer_text": "Welcome to my training beach! First up, warm up your weapon on the gentler coastal critters right ahead of us. Defeat 3 Beach Snails and 2 Tidepool Clams or Pearl Oysters using Ctrl — and press Z to scoop up the shells they drop!",
		"progress_text": "The Tidepool Shores stretch right east of me. Defeat 3 Beach Snails and 2 Clams or Oysters, grab their shells with Z, and report back for your EXP!",
		"complete_text": "Crisp footwork and clean strikes! Those Snail Shells, Clam Shells, and rare Sea Pearls will fetch great Blits at Merchant Tilly's stall. Talk to me once more when you're ready for the tougher crabs!",
		"objectives": [
			{"key": "snails_killed", "label": "Defeat Beach Snails", "target": 3},
			{"key": "shellfish_killed", "label": "Defeat Tidepool Clams or Pearl Oysters", "target": 2},
		],
		"prereq": "",
	},
	"q5_kori_crabs": {
		"id": "q5_kori_crabs",
		"npc_id": "kori",
		"title": "Kori's Shellcracker Test",
		"exp_reward": 95,
		"summary": "Defeat 2 armored Hermit Crabs and 2 fast Shore Crabs in the East Crab Cove.",
		"offer_text": "Ready for the real island exam? Head further east into the Sandy Crab Cove and defeat 2 armored Hermit Crabs (watch their tough spiral shells!) and 2 quick Shore Crabs. Bring back victory and you'll be ready for Suncrest Pier!",
		"progress_text": "Push east past the tidepools into the Crab Cove to defeat 2 Hermit Crabs and 2 Shore Crabs. Watch your HP with First Aide [1] and return when you're done!",
		"complete_text": "Outstanding! You've mastered Sunshore Island's training grounds! Head east onto Suncrest Harbor Pier and speak with Capt. Brine — they'll point you through the golden portal to Payon Ant Tunnel I!",
		"objectives": [
			{"key": "hermit_crabs_killed", "label": "Defeat Hermit Crabs", "target": 2},
			{"key": "crabs_killed", "label": "Defeat Shore Crabs", "target": 2},
		],
		"prereq": "q4_kori_snails",
	},
	"q6_brine_voyage": {
		"id": "q6_brine_voyage",
		"npc_id": "brine",
		"title": "Voyage to Victoria Island",
		"exp_reward": 60,
		"summary": "Step into the Golden-White Departure Portal at Suncrest Pier (press Up) to sail to Port Breeze Harbor.",
		"offer_text": "You've got the grit of a true explorer! Walk to the far east end of Suncrest Pier, step into the shimmering Golden-White Portal, and press Up to sail across to Port Breeze Harbor on Victoria Island. Your graduation EXP will trigger the instant you step ashore!",
		"progress_text": "Walk right past me to the end of Suncrest Pier, stand inside the radiant golden-white portal, and press Up to sail to Port Breeze Harbor!",
		"complete_text": "Welcome ashore to Victoria Island! Explore all 6 towns, hunt across 7 main fields, and descend through Deephollow Sanctuary whenever you're ready for Payon Ant Tunnel I!",
		"objectives": [
			{"key": "entered_payon", "label": "Sail to Port Breeze (Victoria Island)", "target": 1},
		],
		"prereq": "q4_kori_snails",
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
