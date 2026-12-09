extends Node

## Trickster Online-inspired SFX Manager (Autoload: SoundManager)
## Pools 12 AudioStreamPlayers for crisp, non-clipping retro-anime sound effects
## and safely no-ops on dedicated headless servers.

const POOL_SIZE: int = 20

const SFX_PATHS: Dictionary = {
	"ui_click": "res://audio/sfx/custom/ui_click.wav",
	"ui_open": "res://audio/sfx/custom/ui_open.wav",
	"ui_close": "res://audio/sfx/custom/ui_close.wav",
	"equip": "res://audio/sfx/custom/equip.wav",
	"unequip": "res://audio/sfx/custom/unequip.wav",
	"jump": "res://audio/sfx/custom/jump.wav",
	"swing_light": "res://audio/sfx/custom/swing_light.wav",
	"swing_heavy": "res://audio/sfx/custom/swing_heavy.wav",
	"ranged_shot": "res://audio/sfx/custom/ranged_shot.wav",
	"hit": "res://audio/sfx/custom/hit.wav",
	"crit": "res://audio/sfx/custom/crit.wav",
	"dodge_miss": "res://audio/sfx/custom/dodge_miss.wav",
	"block": "res://audio/sfx/custom/block.wav",
	"player_hurt": "res://audio/sfx/custom/player_hurt.wav",
	"mob_defeat": "res://audio/sfx/custom/mob_defeat.wav",
	"loot_drop": "res://audio/sfx/custom/loot_drop.wav",
	"loot_pickup": "res://audio/sfx/custom/loot_pickup.wav",
	"skill_first_aide": "res://audio/sfx/custom/skill_first_aide.wav",
	"skill_mp_aide": "res://audio/sfx/custom/skill_mp_aide.wav",
	"potion_use": "res://audio/sfx/custom/potion_use.wav",
	"shop_coin": "res://audio/sfx/custom/shop_coin.wav",
	"portal_warp": "res://audio/sfx/custom/portal_warp.wav",
	"level_up": "res://audio/sfx/custom/level_up.wav",
	"quest_accept": "res://audio/sfx/custom/quest_accept.wav",
	"quest_complete": "res://audio/sfx/custom/quest_complete.wav",
	"wep_bare_fists": "res://audio/sfx/custom/wep_bare_fists.wav",
	"wep_starter_dagger": "res://audio/sfx/custom/wep_starter_dagger.wav",
	"wep_one_handed_sword": "res://audio/sfx/custom/wep_one_handed_sword.wav",
	"wep_one_handed_axe": "res://audio/sfx/custom/wep_one_handed_axe.wav",
	"wep_one_handed_mace": "res://audio/sfx/custom/wep_one_handed_mace.wav",
	"wep_one_handed_spear": "res://audio/sfx/custom/wep_one_handed_spear.wav",
	"wep_two_handed_sword": "res://audio/sfx/custom/wep_two_handed_sword.wav",
	"wep_two_handed_axe": "res://audio/sfx/custom/wep_two_handed_axe.wav",
	"wep_two_handed_mace": "res://audio/sfx/custom/wep_two_handed_mace.wav",
	"wep_spear": "res://audio/sfx/custom/wep_spear.wav",
	"wep_polearm": "res://audio/sfx/custom/wep_polearm.wav",
	"wep_wand": "res://audio/sfx/custom/wep_wand.wav",
	"wep_staff": "res://audio/sfx/custom/wep_staff.wav",
	"wep_bow": "res://audio/sfx/custom/wep_bow.wav",
	"wep_crossbow": "res://audio/sfx/custom/wep_crossbow.wav",
	"wep_heavy_crossbow": "res://audio/sfx/custom/wep_heavy_crossbow.wav",
	"wep_claw": "res://audio/sfx/custom/wep_claw.wav",
}

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0
var _enabled: bool = true
var master_volume_db: float = -4.0


func _ready() -> void:
	if DisplayServer.get_name() == "headless" or OS.has_feature("dedicated_server"):
		_enabled = false
		return

	for key in SFX_PATHS.keys():
		var loaded_stream: AudioStream = _try_load_custom_override(str(key))
		if loaded_stream == null:
			var path: String = str(SFX_PATHS[key])
			if ResourceLoader.exists(path):
				var res := load(path)
				if res is AudioStream:
					loaded_stream = res
		if loaded_stream != null:
			_streams[key] = loaded_stream

	for _i in range(POOL_SIZE):
		var ap := AudioStreamPlayer.new()
		ap.bus = &"Master"
		add_child(ap)
		_pool.append(ap)


func _try_load_custom_override(key: String) -> AudioStream:
	# Lets you drop your own Trickster Online .wav/.ogg files into audio/sfx/custom/<key>.wav
	for ext in ["wav", "ogg"]:
		var rpath: String = "res://audio/sfx/custom/%s.%s" % [key, ext]
		if ResourceLoader.exists(rpath):
			var res := load(rpath)
			if res is AudioStream:
				return res
		var abs_path: String = ProjectSettings.globalize_path(rpath)
		if FileAccess.file_exists(abs_path):
			if ext == "wav" and ClassDB.class_has_method(&"AudioStreamWAV", &"load_from_file"):
				return AudioStreamWAV.load_from_file(abs_path)
			if ext == "ogg" and ClassDB.class_has_method(&"AudioStreamOggVorbis", &"load_from_file"):
				return AudioStreamOggVorbis.load_from_file(abs_path)
	return null


func play(sfx_name: String, volume_db: float = 0.0, pitch_jitter: float = 0.04) -> void:
	if not _enabled or _pool.is_empty():
		return
	var stream: AudioStream = _streams.get(sfx_name, null)
	if stream == null:
		return

	var chosen: AudioStreamPlayer = null
	for ap in _pool:
		if not ap.playing:
			chosen = ap
			break
	if chosen == null:
		chosen = _pool[_pool_cursor]
		_pool_cursor = (_pool_cursor + 1) % _pool.size()

	chosen.stream = stream
	chosen.volume_db = master_volume_db + volume_db
	if pitch_jitter > 0.0:
		chosen.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	else:
		chosen.pitch_scale = 1.0
	chosen.play()
