extends Node

enum Voice { PULSE, IMPACT, BRASS, WIND, BAT, BELL, STRIKE, RESONANCE, EXPLOSION, SPRAY, PAPER, RADIO, FROST, HURT }

const SAMPLE_RATE: int = 22050
const MUSIC_RATE: int = 12000
const EFFECT_VOLUME_DB: float = -22.0
const MUSIC_VOLUME_DB: float = -24.0
const MIX_BUSES := [&"Game", &"Music", &"Combat", &"Ambience"]
const CITY_STOPS := ["station", "plaza", "river", "market", "night_market", "park", "museum_plaza", "museum"]
const NIGHT_DISTRICT_STOPS := ["sogo", "dinghe", "executive"]
const WEST_STOPS := {
	3: {"fight": "mitsukoshi", "rest": "top_city", "boss": "skater"},
	4: {"fight": "chaoma", "rest": "chaoma_crossing", "boss": "mechanic"},
	5: {"fight": "chengching", "rest": "veterans", "bridge": "bridge", "boss": "boxer"},
	6: {"fight": "tunghai_market", "rest": "metropolitan", "boss": "wind_spirit"},
	7: {"fight": "providence", "rest": "shalu", "boss": "captain"},
	8: {"outlet": "outlet", "fight": "port_gate", "rest": "warehouse", "boss": "crane"},
}
const BOSS_STOPS := ["market", "museum", "executive", "skater", "mechanic", "boxer", "wind_spirit", "captain", "crane"]
const FINALE_PARTS := ["lead", "bass", "drums", "guitar", "reinforcement", "pulse"]
# Match the five regular stems to the station mix, before adding the low-health pulse.
const FINALE_TRIM_DB := {
	"station": 0.0, "plaza": -1.5, "night_market": 0.5, "museum_plaza": 0.8,
	"sogo": -5.5, "mitsukoshi": -6.5, "chaoma": -8.6, "chengching": -6.3,
	"tunghai_market": -8.1, "providence": -5.2, "outlet": -6.3, "port_gate": -6.2,
}
# Zero-based 4/4 bars in the exported loops.
const SCORES := {
	"battle_fun": {"bpm": 148.0, "trim_db": -6.0, "bars": {
		"station": 0, "plaza": 8, "museum_plaza": 16, "chaoma": 24, "chengching": 32, "providence": 40,
	}},
	"cyberpunk_city": {"bpm": 138.0, "trim_db": -11.0, "bars": {
		"night_market": 8, "sogo": 24, "mitsukoshi": 16, "tunghai_market": 32, "bridge": 40, "outlet": 56, "port_gate": 64,
	}},
	"chinatown": {"bpm": 132.0, "trim_db": -18.0, "bars": {
		"river": 0, "park": 4, "dinghe": 8, "top_city": 12, "chaoma_crossing": 16, "veterans": 2,
		"metropolitan": 20, "shalu": 24, "warehouse": 6,
	}},
	"rapid5": {"bpm": 180.0, "trim_db": -12.0, "bars": {
		"market": 16, "museum": 24, "executive": 8, "skater": 28, "mechanic": 48, "boxer": 36,
		"wind_spirit": 56, "captain": 64, "crane": 72,
	}},
}
const PA_DELAY := 0.6
var _pa_welcome: AudioStream
var _pa_train: AudioStream
const STATION_FOLEY_DB := {
	"tile_1": -25.0, "tile_2": -25.0, "asphalt_1": -24.0, "asphalt_2": -24.0,
	"tunnel_1": -24.0, "tunnel_2": -24.0,
	"crate": -17.0, "parcel": -17.0, "cart": -15.0,
}
const SILENT_DB := -80.0
const WALK_TRIM_DB := -4.0
const FIRST_ACCENT_DB := -14.0
const REPRISE_DUCK_DB := -42.0
enum { SCORE_MASTER, SCORE_ACCENT, SCORE_PULSE }
const LATE_BOSS_CUES := [
	{"peck": [645, 219], "wing_guard": [197, 330, 197], "low_rush": [442, 284, 123], "rampage": [294, 440, 587, 391]},
	{"heavy_slam": [165, 58], "double_slam": [165, 58, 165, 58], "traffic_charge": [98, 147, 196], "gridlock": [109, 196, 244, 398]},
	{"jab": [587], "counter": [880, 880], "horn_charge": [523, 392, 294], "hundred_fists": [523, 659, 784, 1047]},
	{"wind_blade": [689, 539], "tornado": [287, 348, 570], "gust": [236, 389, 171], "turbulence": [311, 494, 695, 361]},
	{"oar_sweep": [211, 161], "anchor": [128, 269, 101], "geyser": [402, 517, 798], "tidal_wave": [98, 156, 220, 447]},
	{"arm_sweep": [249, 125], "container_drop": [147, 103, 72], "hook": [370, 196, 355],
		"twin_containers": [155, 93, 171, 87], "conveyor": [245, 228, 187], "collapse": [82, 129, 187, 329]},
]
const TRANSITION_SECONDS := 0.16
const CITY_VOLUME_DB := -4.0
const VICTORY_DUCK_DB := -80.0
const VICTORY_RELEASE_SECONDS := 0.3

# Each phrase has four bars of eighth notes. Pitches are semitones above the
# tonic and -1 leaves a rest. Bass entries set the root of each bar.
const CHAPTERS: Array[Dictionary] = [
	{"tonic": 67, "bpm": 116, "bass": [0, 5, 9, 7], "lead": [
		0, 2, 4, -1, 7, 4, 2, -1, 0, -1, 4, 7, 9, 7, 4, -1,
		9, 7, 4, -1, 2, 4, 7, -1, 2, -1, 7, 4, 2, 0, -1, -1]},
	{"tonic": 62, "bpm": 120, "bass": [0, 9, 5, 7], "lead": [
		7, -1, 9, 7, 14, -1, 12, -1, 9, 7, -1, 4, 7, -1, 9, -1,
		12, 9, -1, 7, 4, 2, 4, -1, 2, 7, -1, 11, 9, -1, 7, -1]},
	{"tonic": 65, "bpm": 124, "bass": [0, 5, 0, 7], "lead": [
		12, 11, 7, 4, -1, 4, -1, 7, 9, -1, 12, 9, 7, -1, 4, -1,
		0, -1, 4, 7, 11, 12, -1, 16, 14, 12, 11, -1, 7, 2, -1, -1]},
	{"tonic": 64, "bpm": 128, "bass": [0, 2, 5, 7], "lead": [
		4, 4, -1, 2, 0, 2, 4, 7, 2, 2, -1, 5, 9, -1, 5, 2,
		5, -1, 9, 12, -1, 9, 5, 4, 2, 7, 11, -1, 9, 7, 2, -1]},
	{"tonic": 60, "bpm": 112, "bass": [0, 4, 5, 7], "lead": [
		0, -1, 7, -1, 2, -1, 9, -1, 4, 7, 11, -1, 14, 11, 7, -1,
		9, -1, 5, -1, 12, 9, 7, -1, 2, 7, 9, -1, 11, 7, -1, -1]},
	{"tonic": 69, "bpm": 118, "bass": [0, 5, 2, 7], "lead": [
		4, 7, -1, 4, 2, -1, 0, -1, 5, 9, 12, -1, 9, 7, 5, -1,
		2, 5, 9, -1, 12, 9, 14, -1, 11, -1, 7, 2, 7, 11, -1, -1]},
	{"tonic": 58, "bpm": 122, "bass": [0, 9, 2, 7], "lead": [
		12, -1, 7, 12, 16, -1, 14, 9, 12, 9, -1, 4, 7, 9, 12, -1,
		14, -1, 9, 5, 2, -1, 5, 9, 11, 14, 19, -1, 17, 14, 11, -1]},
	{"tonic": 67, "bpm": 126, "bass": [0, 4, 5, 7], "lead": [
		0, 7, 12, -1, 16, 14, 12, 7, 4, 11, 16, -1, 19, 16, 11, -1,
		5, 9, 12, -1, 17, -1, 16, 12, 11, 14, 19, -1, 14, 11, 7, -1]},
]
const BOSS_LEAD: Array[int] = [
	0, 0, -1, 3, 0, -1, 6, 5, 0, 0, 7, -1, 10, 7, 6, -1,
	3, 3, -1, 5, 3, -1, 8, 5, 7, -1, 10, 7, 6, 3, 1, -1,
]
const FINALE_LEAD: Array[int] = [0, 2, 4, 7, 12, -1, 9, 7, 9, 12, 16, 12, 12, -1, -1, -1]

@onready var _music := AudioStreamPlayer.new()
@onready var _ambience := AudioStreamPlayer.new()
@onready var _outgoing := AudioStreamPlayer.new()

var _pa_played: AudioStream
var _pa_wait := PA_DELAY
var _pa_duck_db := 0.0
var _finale: AudioStreamPlayer
var _finale_blend := 0.0
var _egg_score := AudioStreamSynchronized.new()
var _city: Dictionary[String, Dictionary] = {}
var _city_stop := ""
var _chapter := 0
var _score_refs: Dictionary[String, WeakRef] = {}
var _pending_music: Array[AudioStream] = []
var _fade := 0.0
var _outgoing_db := 0.0
var _low_health := false
var _cue_time := 0.0
var _cue_duck_db := 0.0
var _shop_open := false
var _volumes := [100, 100, 100, 100]

var _district_foley: Array[AudioStreamPlayer] = []
var _players: Dictionary[String, AudioStreamPlayer] = {}
var _tracks: Dictionary[String, AudioStreamWAV] = {}
var _scene_key: String = ""
var _quiet: bool = false
var _paused: bool = false
var _boss_duck_db := 0.0
var _reprise: AudioStreamPlayer
var _reprise_requested := false
var _reprise_played := false
var _reprise_blend := 0.0
var _reprise_fade := 0.0
var _outgoing_reprise_db := 0.0
var _victory: AudioStreamPlayer
var _victory_duck_db := 0.0


func _ready() -> void:
	_music.name = "Music"
	_music.bus = &"Music"
	_music.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(_music)
	_ambience.name = "Ambience"
	_ambience.bus = &"Ambience"
	_ambience.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(_ambience)
	_outgoing.bus = &"Music"
	_outgoing.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(_outgoing)
	_egg_score.stream_count = 2
	_egg_score.set_sync_stream_volume(1, SILENT_DB)
	_egg_score.set_sync_stream(0, preload("res://assets/audio/fengchia/lanterns.ogg"))
	_egg_score.set_sync_stream(1, preload("res://assets/audio/fengchia/festival.ogg"))
	for id in ["station_finale", "district_finale"]:
		_register_player(id, null, &"Music")
		_players[id].max_polyphony = 1
	_register_player("crane_reprise", null, &"Music")
	_reprise = _players["crane_reprise"]
	_reprise.max_polyphony = 1
	# Full installations have the reprise ready at startup. Split packs mount it later.
	if ResourceLoader.exists("res://assets/audio/peritune/crane_reprise.ogg"):
		_reprise.stream = _score_audio("crane_reprise")
	for i in MIX_BUSES.size():
		set_volume(i, _volumes[i])
	_apply_music_volume()

	# Each note specifies the starting pitch, ending pitch, and duration in seconds.
	_register_player("egg_0", _effect([Vector3(720, 82, 0.115)], Voice.BAT), &"Combat")
	_register_player("egg_1", _effect([
		Vector3(280, 790, 0.07), Vector3(420, 1260, 0.11),
	], Voice.BELL), &"Combat")
	_register_player("egg_2", _effect([
		Vector3(360, 95, 0.08), Vector3(215, 56, 0.14),
	], Voice.IMPACT), &"Combat")
	_register_player("egg_3", _effect([
		Vector3(890, 310, 0.055), Vector3(1200, 390, 0.05), Vector3(715, 95, 0.12),
	], Voice.BAT), &"Combat")
	_register("egg_warn", [Vector3(740, 880, 0.09), Vector3(740, 988, 0.13)])
	_register("egg_tick", [Vector3(1175, 1175, 0.075)])
	_register("egg_miss", [Vector3(330, 247, 0.1), Vector3(220, 110, 0.2)])
	_register_player("egg_bear", _effect([
		Vector3(587, 587, 0.09), Vector3(740, 740, 0.09), Vector3(880, 880, 0.09),
		Vector3(1175, 1175, 0.46),
	], Voice.BELL), &"Combat")
	_register_player("egg_perfect", _effect([
		Vector3(294, 294, 0.10), Vector3(370, 370, 0.10), Vector3(440, 440, 0.10),
		Vector3(587, 587, 0.22), Vector3(494, 494, 0.10), Vector3(587, 587, 0.55),
	], Voice.BRASS), &"Combat")
	_register_player("menu_move", _effect([Vector3(660, 880, 0.045)]), &"Combat")
	_register_player("menu_accept", _effect([Vector3(660, 660, 0.055), Vector3(990, 990, 0.11)], Voice.BELL), &"Combat")
	_register_player("menu_back", _effect([Vector3(660, 440, 0.09)]), &"Combat")
	_register_player("menu_stamp", _effect([Vector3(300, 55, 0.22)], Voice.IMPACT), &"Combat")
	_register_impact("punch", [
		Vector3(240, 108, 0.11), Vector3(281, 120, 0.105), Vector3(214, 95, 0.12),
	])
	_register_impact("kick", [
		Vector3(158, 59, 0.17), Vector3(180, 65, 0.158), Vector3(143, 51, 0.19),
	])
	_players["punch"].volume_db = -15.0
	_players["kick"].volume_db = -14.0
	_register_player("heavy_hit", _effect([Vector3(175, 48, 0.24)], Voice.BAT), &"Combat")
	_players["heavy_hit"].volume_db = -14.0
	_register_player("boss_hit", _effect([Vector3(112, 58, 0.29)], Voice.RESONANCE), &"Combat")
	_players["boss_hit"].volume_db = -15.0
	_register_impact("ko_pop", [
		Vector3(255, 72, 0.115), Vector3(302, 88, 0.105), Vector3(218, 61, 0.13),
	], Voice.EXPLOSION)
	_players["ko_pop"].volume_db = -16.0
	_register_player("ko_blast", _effect([Vector3(136, 39, 0.48)], Voice.EXPLOSION), &"Combat")
	_players["ko_blast"].volume_db = -12.0
	_register_player("ko_stamp", _effect([Vector3(208, 47, 0.48)], Voice.RESONANCE), &"Combat")
	_players["ko_stamp"].volume_db = -10.0
	_register_player("ko_reward", _effect([
		Vector3(880, 880, 0.065), Vector3(1319, 1319, 0.075), Vector3(1760, 1760, 0.24),
	], Voice.BELL), &"Combat")
	_players["ko_reward"].volume_db = -18.0
	_register_player("boss_land", _effect([Vector3(155, 44, 0.31)], Voice.IMPACT), &"Combat")
	_players["boss_land"].volume_db = -13.0
	_register_player("team_call", _effect([
		Vector3(387, 392, 0.14), Vector3(392, 392, 0.11), Vector3(490, 494, 0.14),
		Vector3(584, 587, 0.18), Vector3(777, 784, 0.45),
	], Voice.BRASS), &"Combat")
	_register_player("team_pitch", _effect([
		Vector3(135, 370, 0.19), Vector3(315, 1050, 0.35),
	], Voice.WIND), &"Combat")
	_register_player("team_impact", _effect([Vector3(105, 38, 0.65)], Voice.BAT), &"Combat")
	_players["team_impact"].volume_db = -13.0
	_register_player("hurt", _effect([Vector3(164, 51, 0.22)], Voice.HURT), &"Combat")
	_players["hurt"].volume_db = -13.0
	_register_player("guard_chip", _effect([Vector3(358, 208, 0.115)], Voice.RESONANCE), &"Combat")
	_players["guard_chip"].volume_db = -17.0
	_register("station_warn", [Vector3(659, 620, 0.12), Vector3(880, 790, 0.15)])
	_register("station_whoosh", [Vector3(135, 405, 0.13)])
	_register("perfect_dodge", [Vector3(880, 1319, 0.055), Vector3(1760, 1661, 0.105)])
	_register("station_dodge", [Vector3(697, 982, 0.10)])
	_register_player("station_pa", null, &"Ambience")
	_players["station_pa"].max_polyphony = 1
	for clip: String in STATION_FOLEY_DB:
		var id := "station_" + clip
		_register_player(id, null, &"Combat")
		_players[id].volume_db = STATION_FOLEY_DB[clip]
		_players[id].max_polyphony = 1
	_prepare_district_foley()
	_register_player("station_enter_left", _arrival_steps(true), &"Combat")
	_register_player("station_enter_right", _arrival_steps(false), &"Combat")
	_register("street_rear", [Vector3(445, 745, 0.12), Vector3(445, 910, 0.17)])
	_register("street_pulse", [Vector3(165, 66, 0.28)])
	_register("station_defeat", [Vector3(440, 104, 0.10), Vector3(200, 78, 0.15)])
	_register_player("special_burst", _effect([Vector3(215, 52, 0.16)], Voice.IMPACT), &"Combat")
	_register_player("power_up", _effect([
		Vector3(220, 440, 0.07), Vector3(440, 880, 0.16),
	], Voice.BRASS), &"Combat")
	_players["power_up"].volume_db = -17.0
	_register("punch_ready", [Vector3(587, 880, 0.06), Vector3(1175, 1397, 0.10)])
	_register("jump", [Vector3(260, 680, 0.13)])
	_register("clear", [Vector3(523, 523, 0.09), Vector3(784, 784, 0.18)])
	_register("station_won", [Vector3(587, 587, 0.11), Vector3(740, 740, 0.11), Vector3(784, 784, 0.26)])
	_register("lost", [
		Vector3(330, 330, 0.28), Vector3(294, 294, 0.28),
		Vector3(247, 247, 0.38), Vector3(196, 196, 1.02),
	], &"Music")
	_register_player("continue", _effect([
		Vector3(523, 523, 0.075), Vector3(784, 784, 0.075), Vector3(1047, 1047, 0.19),
	], Voice.BELL), &"Combat")
	_players["continue"].volume_db = -15.0
	_register("rest", [Vector3(587, 587, 0.1), Vector3(880, 880, 0.24)])
	_register("paid", [Vector3(880, 880, 0.08), Vector3(1319, 1319, 0.17)])
	_register("declined", [Vector3(196, 135, 0.13)])
	_register("market_roundhouse", [Vector3(295, 420, 0.10), Vector3(330, 540, 0.17)])
	_register("market_tornado", [Vector3(123, 180, 0.26), Vector3(210, 311, 0.22), Vector3(262, 524, 0.43)])
	_register("market_enrage", [Vector3(101, 68, 0.19), Vector3(131, 392, 0.35)])
	_register("market_dodge", [Vector3(490, 850, 0.08)])
	_register_player("midnight", _effect([
		Vector3(784, 784, 0.25), Vector3(659, 659, 0.25),
		Vector3(523, 523, 0.32), Vector3(392, 390, 1.05),
	], Voice.BELL), &"Combat")
	_register("order_ready", [Vector3(988, 988, 0.18), Vector3(740, 740, 0.35)])
	_register("hour_chime", [Vector3(784, 780, 0.12), Vector3(523, 520, 0.32)])
	_register("museum_enrage", [Vector3(72, 52, 0.22), Vector3(97, 220, 0.38)])
	_register("museum_stomp_warn", [Vector3(317, 254, 0.15), Vector3(195, 117, 0.21)])
	_register("museum_stomp", [Vector3(86, 42, 0.18), Vector3(131, 52, 0.12)])
	_register("museum_impact", [Vector3(197, 61, 0.12), Vector3(125, 46, 0.18)])
	_register("museum_meteors", [Vector3(198, 306, 0.19), Vector3(245, 510, 0.24), Vector3(430, 540, 0.26)])
	_register("executive_kick", [Vector3(288, 142, 0.11), Vector3(442, 277, 0.14)])
	_register("executive_briefcase", [Vector3(208, 130, 0.15), Vector3(176, 78, 0.22)])
	_register("executive_cards", [Vector3(665, 935, 0.09), Vector3(931, 1260, 0.16)])
	_register("executive_enrage", [Vector3(185, 185, 0.16), Vector3(370, 349, 0.17), Vector3(740, 702, 0.24)])
	_register("executive_ultimate", [Vector3(370, 440, 0.22), Vector3(523, 618, 0.22), Vector3(494, 988, 0.37)])
	_players["executive_ultimate"].volume_db = -15.0
	for i in LATE_BOSS_CUES.size():
		var moves: Dictionary = LATE_BOSS_CUES[i]
		var cowbell := i + 3 == 5
		for move: String in moves:
			var pitches: Array = moves[move]
			var notes: Array[Vector3] = []
			var ultimate := move in ["rampage", "gridlock", "hundred_fists", "turbulence", "tidal_wave", "collapse"]
			for n in pitches.size():
				var pitch: float = pitches[n]
				var length := 0.12 + 0.065 * n if ultimate else 0.10 + 0.02 * n
				if cowbell:
					notes.append(Vector3(pitch, pitch, length + 0.08))
				else:
					notes.append(Vector3(pitch, pitch * (1.15 if ultimate else 0.83), length))
			var key := "chapter_boss_" + move
			_register_player(key, _effect(notes, Voice.BELL if cowbell else Voice.PULSE), &"Combat")
			_players[key].volume_db = -15.0 if ultimate else -19.0
		var base := 141.0 + i * 17.0
		_register("chapter_boss_phase_%d_2" % (i + 3), [
			Vector3(base, base * 0.78, 0.18), Vector3(base * 1.28, base * 2.0, 0.36)])
	_register("chapter_boss_phase_8_3", [Vector3(87, 70, 0.25), Vector3(175, 350, 0.27), Vector3(392, 568, 0.31)])
	_register("boss", [Vector3(147, 147, 0.18), Vector3(110, 73, 0.4)])
	_register("won", [Vector3(523, 523, 0.10), Vector3(659, 659, 0.10), Vector3(784, 784, 0.10), Vector3(1047, 1047, 0.24)])


# Resolve each stop once, after its pack is mounted and before playback starts.
func _prepare_city_score(stop: String) -> void:
	if stop == "crane" and _reprise.stream == null:
		_reprise.stream = _score_audio("crane_reprise")
	for name: String in SCORES:
		var track: Dictionary = SCORES[name]
		if not track.bars.has(stop):
			continue
		var bar_seconds: float = 240.0 / track.bpm
		var start_bar: int = track.bars[stop]
		var retry_bar := 20 if stop == "shalu" else start_bar + 4
		var entry := {
			"ambience": _city_audio("tunghai_market" if stop == "bridge" else stop, "ambience"),
			"start_position": start_bar * bar_seconds,
			"retry_position": retry_bar * bar_seconds,
			"trim_db": track.trim_db,
		}
		if name == "chinatown":
			entry.stream = _score_audio(name)
		else:
			# Retry can reuse a mix still held by a listener without pinning its stems.
			var score: AudioStreamSynchronized
			if _score_refs.has(stop):
				score = _score_refs[stop].get_ref()
			if score == null:
				score = AudioStreamSynchronized.new()
				score.stream_count = 3
				score.set_sync_stream(SCORE_MASTER, _score_audio(name))
				score.set_sync_stream(SCORE_ACCENT, _score_audio(name + "_accent"))
				score.set_sync_stream(SCORE_PULSE, _score_audio(name + "_pulse"))
				_score_refs[stop] = weakref(score)
			entry.stream = score
		if stop in BOSS_STOPS:
			entry.intro = _city_audio(stop, "intro")
			var id := stop + "_victory"
			if not _players.has(id):
				_register_player(id, null, &"Music")
				_players[id].volume_db = CITY_VOLUME_DB
			entry.victory = _city_audio(stop, "victory")
		_city[stop] = entry
		return


func _score_audio(name: String) -> AudioStreamOggVorbis:
	return load("res://assets/audio/peritune/%s.ogg" % name) as AudioStreamOggVorbis


func _city_audio(stop: String, part: String) -> AudioStreamOggVorbis:
	return load("res://assets/audio/%s_%s.ogg" % [stop, part]) as AudioStreamOggVorbis


func _process(dt: float) -> void:
	if _paused:
		return
	if not _pending_music.is_empty() and not _music.playing:
		_music.stream = _pending_music.pop_front()
		var entry: Dictionary = _city.get(_city_stop, {})
		var position: float = entry.get("start_position", 0.0)
		_music.play(position)
		_apply_music_volume()
		_try_crane_reprise()
	if _reprise_fade > 0.0:
		_reprise_fade = maxf(0.0, _reprise_fade - dt)
		if _reprise_fade == 0.0:
			_reprise.stop()
			if _chapter != 8:
				_reprise.stream = null
		else:
			_reprise.volume_db = _outgoing_reprise_db + linear_to_db(_reprise_fade / TRANSITION_SECONDS)
	elif _reprise.playing or _reprise_blend > 0.0:
		_update_crane_reprise(dt)
	if _fade == 0.0 and _cue_duck_db == 0.0 and _victory_duck_db == 0.0:
		return
	if _victory != null and not _victory.playing:
		_victory.stream = null
		_victory = null
	if _victory == null:
		_victory_duck_db = move_toward(_victory_duck_db, 0.0, dt * -VICTORY_DUCK_DB / VICTORY_RELEASE_SECONDS)
	if _fade > 0.0:
		_fade = maxf(0.0, _fade - dt)
		if _fade == 0.0:
			_outgoing.stop()
			_outgoing.stream = null
		else:
			_outgoing.volume_db = _outgoing_db + linear_to_db(_fade / TRANSITION_SECONDS)
	_cue_time = maxf(0.0, _cue_time - dt)
	if _cue_time == 0.0 and _cue_duck_db < 0.0:
		_cue_duck_db = move_toward(_cue_duck_db, 0.0, dt * 7.5)
	_apply_music_volume()


func cue_district_move(move: String, chain: int) -> void:
	if chain == 0 and move in ["captain_radio", "nurse_whistle", "jelly_frost", "club_command"]:
		cue(move)
	else:
		cue("station_whoosh")


func cue(id: String) -> void:
	if id == "won" and _scene_key == "8/won":
		return
	var player: AudioStreamPlayer = _players.get(id)
	if player == null or (_quiet and player.bus != &"Music"):
		return
	if player.stream == null and id.trim_prefix("station_") in STATION_FOLEY_DB:
		player.stream = load("res://assets/audio/station_foley/%s.wav" % id.trim_prefix("station_"))
	if player in _district_foley and (_paused or player.playing):
		return
	if id in ["punch", "kick", "heavy_hit", "boss_hit"]:
		_cue_time = maxf(_cue_time, 0.065)
		_cue_duck_db = minf(_cue_duck_db, -1.5 if id == "punch" else -2.5)
		_apply_music_volume()
	if id in ["clear", "station_won", "boss", "rest", "midnight", "order_ready", "hour_chime", "station_enter_left", "station_enter_right"]:
		_cue_time = player.stream.get_length()
		_cue_duck_db = -3.0
		_apply_music_volume()
	player.play()
	player.stream_paused = _paused


func egg_music(streak: int, paused: bool = false) -> void:
	var drums := 0.0 if streak >= 5 else SILENT_DB
	if _egg_score.get_sync_stream_volume(1) != drums:
		_egg_score.set_sync_stream_volume(1, drums)
	if _music.stream != _egg_score:
		set_scene(1, "fengchia", true)
	var speed := 1.12 if streak >= 8 else 1.0
	if not is_equal_approx(_music.pitch_scale, speed):
		_music.pitch_scale = speed
	if paused != _paused:
		set_paused(paused)


func egg_stop() -> void:
	if _music.stream == _egg_score:
		set_paused(false)
		set_scene(1, "station", true)


func set_scene(chapter: int, mode: String, retry: bool = false) -> void:
	var stop := mode
	var west: bool = WEST_STOPS.has(chapter) and WEST_STOPS[chapter].has(mode)
	if west:
		stop = WEST_STOPS[chapter][mode]
	var city := west or (chapter == 1 and CITY_STOPS.has(mode)) or (chapter == 2 and NIGHT_DISTRICT_STOPS.has(mode))
	if chapter < 1 or chapter > CHAPTERS.size() or (not city and mode not in ["title", "fengchia", "fight", "rest", "boss", "won", "lost"]):
		return
	var key := "%d/%s" % [chapter, mode]
	if key == _scene_key and not retry:
		return
	if retry or mode in ["title", "lost", "won"]:
		if _victory != null:
			_victory.stream = null
		_victory = null
		_victory_duck_db = 0.0
		for player: AudioStreamPlayer in _players.values():
			if player != _reprise:
				player.stop()
	else:
		_players["lost"].stop()
	if _city_stop != "" and not retry and mode != "title":
		_fade_score()
	else:
		_stop_crane_reprise()
		_stop_music()
		_outgoing.stop()
		_outgoing.stream = null
		_fade = 0.0
	for player in _district_foley:
		player.stop()
	if _city_stop == "station":
		_players["station_pa"].stop()
		_pa_played = null
		_pa_wait = PA_DELAY
		_pa_duck_db = 0.0
	if _city_stop in FINALE_TRIM_DB:
		for clip: String in STATION_FOLEY_DB:
			_players["station_" + clip].stop()
		for id in ["order_ready", "station_enter_left", "station_enter_right"]:
			_players[id].stop()
	if _finale != null:
		_finale.stop()
		_finale_blend = 0.0
		if key != _scene_key:
			_finale.stream = null
			_finale = null
	if key != _scene_key:
		# Outgoing music and victory players keep their streams until playback ends.
		_city.clear()
	_music.pitch_scale = 1.0
	_scene_key = key
	_city_stop = stop if city else ""
	_pending_music.clear()
	_reprise_played = false
	_low_health = false
	_boss_duck_db = 0.0
	_cue_time = 0.0
	_cue_duck_db = 0.0
	_shop_open = false
	_ambience.stop()
	_ambience.stream = null
	if _chapter != chapter or mode == "title":
		_release_chapter_audio()
		_chapter = chapter
	if city:
		if not _city.has(stop):
			_prepare_city_score(stop)
		var entry: Dictionary = _city[stop]
		var score := entry.stream as AudioStreamSynchronized
		var boss := entry.has("intro")
		if score != null:
			score.set_sync_stream_volume(SCORE_MASTER, entry.trim_db + (0.0 if boss else WALK_TRIM_DB))
			score.set_sync_stream_volume(SCORE_ACCENT, FIRST_ACCENT_DB if boss else SILENT_DB)
			score.set_sync_stream_volume(SCORE_PULSE, SILENT_DB)
		var position: float = entry.retry_position if retry else entry.start_position
		if boss and not retry:
			_music.stream = entry.intro
			_pending_music.append(entry.stream)
			position = 0.0
		else:
			_music.stream = entry.stream
		_music.play(position)
		_ambience.stream = entry.ambience
		_ambience.play()
		_ambience.stream_paused = _paused
	elif mode == "fengchia":
		_music.stream = _egg_score
		_music.play()
		_ambience.stream = preload("res://assets/audio/fengchia/crowd.ogg")
		_ambience.play()
		_ambience.stream_paused = _paused
	elif key == "8/won":
		_music.stream = _city_audio("crane", "victory")
		_pending_music.assign([_city_audio("ending", "score"), _city_audio("ending", "coda")])
		_music.play()
	elif mode not in ["title", "lost"]:
		if not _tracks.has(key):
			_tracks[key] = _make_track(chapter, mode)
		_music.stream = _tracks[key]
		_music.play()
	_music.stream_paused = _paused
	_apply_music_volume()


func _release_chapter_audio() -> void:
	_tracks.clear()
	if _reprise_fade == 0.0:
		_reprise.stream = null
	_pa_welcome = null
	_pa_train = null
	_players["station_pa"].stream = null
	for clip: String in STATION_FOLEY_DB:
		_players["station_" + clip].stream = null


func _fade_score() -> void:
	if _reprise_blend > 0.0 and (_reprise.playing or _reprise.stream_paused):
		# Fade the current mix of Rapid5 and the reprise, even mid-crossfade.
		_outgoing_reprise_db = _reprise.volume_db
		_reprise_fade = TRANSITION_SECONDS
	elif _reprise_fade == 0.0:
		_reprise.stop()
	_reprise_requested = false
	_reprise_blend = 0.0
	if _music.playing or (_music.stream_paused and _music.get_stream_playback() != null):
		_outgoing.stop()
		_outgoing.stream = _music.stream
		_outgoing_db = _music.volume_db
		_outgoing.volume_db = _outgoing_db
		_outgoing.play(_music.get_playback_position())
		_outgoing.stream_paused = _paused
		_fade = TRANSITION_SECONDS
	_stop_music()


func _stop_music() -> void:
	_music.stop()
	_music.stream = null


func set_street_mix(active: bool, cleared: int, health_ratio: float, dt: float, elite_active: bool = false, wave_count: int = 3) -> void:
	if _paused or _city_stop.is_empty() or _city_stop in BOSS_STOPS or not _music.stream is AudioStreamSynchronized:
		return
	var accent_db := SILENT_DB
	if active:
		if elite_active or cleared >= wave_count - 1:
			accent_db = 0.0
		else:
			accent_db = -8.0 if cleared > 0 else FIRST_ACCENT_DB
	var expanded := wave_count >= 12 and _city_stop in FINALE_TRIM_DB
	var finale := expanded and active and cleared == wave_count - 1
	_mix_score(0.0 if active else WALK_TRIM_DB, accent_db, health_ratio, dt, finale and _city_stop != "station")
	if expanded and _city_stop == "station":
		_update_announcement(active, cleared, dt)
	if expanded and _finale == null:
		_prepare_finale()
	if finale or _finale_blend > 0.0:
		_mix_finale(finale, dt)


# Prepare only this street's stems during the approach, before its last wave.
func _prepare_finale() -> void:
	_finale = _players["station_finale" if _city_stop == "station" else "district_finale"]
	var score := AudioStreamSynchronized.new()
	score.stream_count = FINALE_PARTS.size()
	for i in FINALE_PARTS.size():
		score.set_sync_stream(i, _city_audio(_city_stop, FINALE_PARTS[i]))
	_finale.stream = score


# The title shares the station score. Only gameplay advances the street mix.
func _update_announcement(active: bool, cleared: int, dt: float) -> void:
	var pa := _players["station_pa"]
	var announcement: AudioStream
	if cleared < 3:
		if _pa_welcome == null:
			_pa_welcome = load("res://assets/audio/station_foley/pa.wav")
		announcement = _pa_welcome
	elif cleared >= 6 and cleared < 9:
		if _pa_train == null:
			_pa_train = load("res://assets/audio/station_foley/pa_train.wav")
		announcement = _pa_train
	if announcement == null:
		_pa_wait = PA_DELAY
		if pa.playing:
			pa.stop()
	elif not _quiet:
		pa.volume_db = -13.0 if active else -10.0
		_pa_wait = maxf(0.0, _pa_wait - dt)
		if _pa_played != announcement and _pa_wait == 0.0 and not active and _cue_time == 0.0:
			pa.stream = announcement
			cue("station_pa")
			_pa_played = announcement
	var target := -3.5 if pa.playing and _volumes[3] > 0 else 0.0
	if _pa_duck_db != target:
		_pa_duck_db = move_toward(_pa_duck_db, target, dt * 16.0)
		_apply_music_volume()


func _mix_finale(active: bool, dt: float) -> void:
	var score := _finale.stream as AudioStreamSynchronized
	score.set_sync_stream_volume(score.stream_count - 1, 0.0 if _low_health else SILENT_DB)
	if active and _finale_blend == 0.0:
		_finale.volume_db = SILENT_DB
		_finale.play()
	_finale_blend = move_toward(_finale_blend, 1.0 if active else 0.0, dt / 0.4)
	if _finale_blend == 0.0:
		_finale.stop()
	_apply_music_volume()


func set_boss_mix(enraged: bool, ultimate_warning: bool, health_ratio: float, dt: float) -> void:
	set_chapter_boss_mix(2 if enraged else 1, ultimate_warning, health_ratio, dt)


func set_chapter_boss_mix(tier: int, ultimate_warning: bool, health_ratio: float, dt: float) -> void:
	if _city_stop not in BOSS_STOPS or _music.stream == null:
		return
	var accent_db := FIRST_ACCENT_DB
	if tier == 2:
		accent_db = -3.0
	elif tier >= 3:
		accent_db = 0.0
	_mix_score(0.0, accent_db, health_ratio, dt)
	# Update the queued battle layers during the entrance. Start the reprise once
	# Rapid5 is playing, even if the phase changed before the entrance finished.
	if _city_stop == "crane" and tier >= 3 and not _reprise_played:
		_reprise_requested = true
		_try_crane_reprise()
	_boss_duck_db = -5.0 if ultimate_warning else move_toward(_boss_duck_db, 0.0, dt * 12.5)
	_apply_music_volume()


func _try_crane_reprise() -> void:
	if not _reprise_requested or _paused or not _music.playing or not _music.stream is AudioStreamSynchronized:
		return
	_reprise_requested = false
	_reprise_played = true
	_reprise.volume_db = SILENT_DB
	_reprise.play()
	_apply_music_volume()


func _update_crane_reprise(dt: float) -> void:
	var remaining := _reprise.stream.get_length() - _reprise.get_playback_position()
	var target := 1.0 if _reprise.playing and remaining > TRANSITION_SECONDS else 0.0
	var previous_db := _reprise_duck_db()
	_reprise_blend = move_toward(_reprise_blend, target, dt / TRANSITION_SECONDS)
	var score := _music.stream as AudioStreamSynchronized
	if score != null:
		# Keep the heartbeat audible, and leave all three streams running in phase.
		var change := _reprise_duck_db() - previous_db
		for part in [SCORE_MASTER, SCORE_ACCENT]:
			score.set_sync_stream_volume(part, score.get_sync_stream_volume(part) + change)
	_apply_music_volume()


func _reprise_duck_db() -> float:
	return linear_to_db(lerpf(1.0, db_to_linear(REPRISE_DUCK_DB), _reprise_blend))


func _stop_crane_reprise() -> void:
	_reprise.stop()
	_reprise_requested = false
	_reprise_blend = 0.0
	_reprise_fade = 0.0


func boss_victory() -> void:
	if _city_stop not in BOSS_STOPS:
		return
	_pending_music.clear()
	_fade_score()
	if _victory != null:
		_victory.stream = null
	_victory = _players[_city_stop + "_victory"]
	_victory.stream = _city[_city_stop].victory
	# Keep the fanfare audible if the next stop begins before it finishes.
	_victory_duck_db = VICTORY_DUCK_DB
	_victory.play()
	_victory.stream_paused = _paused
	_apply_music_volume()


func _mix_score(master_db: float, accent_db: float, health_ratio: float, dt: float, guardian := false) -> void:
	if health_ratio < 0.25:
		_low_health = true
	elif health_ratio >= 0.35:
		_low_health = false
	var entry: Dictionary = _city[_city_stop]
	var score := entry.stream as AudioStreamSynchronized
	var reprise_duck := _reprise_duck_db()
	var target := [
		entry.trim_db + master_db + reprise_duck,
		accent_db + reprise_duck,
		0.0 if _low_health else (-9.0 if guardian else SILENT_DB),
	]
	for i in target.size():
		var speed := 16.0 if i == SCORE_MASTER else 210.0
		var before := score.get_sync_stream_volume(i)
		if before != target[i]:
			score.set_sync_stream_volume(i, move_toward(before, target[i], dt * speed))


func set_quiet(quiet: bool) -> void:
	_quiet = quiet
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Game"), _quiet or _volumes[0] == 0)
	if _quiet:
		for player: AudioStreamPlayer in _players.values():
			if player.bus != &"Music":
				player.stop()


func set_paused(paused: bool) -> void:
	_paused = paused
	_music.stream_paused = paused
	_outgoing.stream_paused = paused
	_ambience.stream_paused = paused
	for player: AudioStreamPlayer in _players.values():
		player.stream_paused = paused
	if not paused:
		_try_crane_reprise()


func set_volume(channel: int, percent: int) -> void:
	var value := clampi(percent, 0, 100)
	_volumes[channel] = value
	var bus := AudioServer.get_bus_index(MIX_BUSES[channel])
	AudioServer.set_bus_mute(bus, value == 0 or (channel == 0 and _quiet))
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(0.0001, pow(value / 100.0, 2.0))))


func get_volume(channel: int) -> int:
	return _volumes[channel]


func set_shop_open(open: bool) -> void:
	_shop_open = open
	_apply_music_volume()


func _apply_music_volume() -> void:
	var duck := minf(minf(_boss_duck_db, _cue_duck_db), _victory_duck_db)
	if _shop_open:
		duck = minf(duck, -3.0)
	var base := CITY_VOLUME_DB if _city_stop != "" or _scene_key == "8/won" else MUSIC_VOLUME_DB
	if _music.stream == _egg_score:
		base = -10.0
	var entry: Dictionary = _city.get(_city_stop, {})
	if not entry.is_empty() and _music.stream == entry.stream and not _music.stream is AudioStreamSynchronized:
		base = entry.trim_db
	if _reprise.playing and _reprise_fade == 0.0:
		var reprise_gain := maxf(0.0001, _reprise_blend)
		_reprise.volume_db = CITY_VOLUME_DB + duck + linear_to_db(reprise_gain)
	if _fade > 0.0:
		base += linear_to_db(maxf(0.0001, 1.0 - _fade / TRANSITION_SECONDS))
	if _finale_blend > 0.0:
		_finale.volume_db = base + FINALE_TRIM_DB[_city_stop] + duck + linear_to_db(_finale_blend)
		base += linear_to_db(maxf(0.0001, 1.0 - _finale_blend))
	_music.volume_db = base + minf(duck, _pa_duck_db)

func _make_track(chapter: int, mode: String) -> AudioStreamWAV:
	var score: Dictionary = CHAPTERS[chapter - 1]
	var lead: Array = score["lead"]
	var bass: Array = score["bass"]
	var tonic: int = score["tonic"]
	var bpm: int = score["bpm"]
	match mode:
		"rest":
			bpm = 84
		"boss":
			lead = BOSS_LEAD
			bass = [0, 0, 3, 7]
			tonic -= 12
			bpm += 20
		"won":
			lead = FINALE_LEAD
			bass = [0, 0]
			tonic = 67
			bpm = 144

	var samples := PackedByteArray()
	var frames: int = roundi(MUSIC_RATE * 30.0 / bpm)
	var beat_samples: Dictionary[Vector2i, PackedByteArray] = {}
	for step in range(lead.size()):
		var melody: int = tonic + int(lead[step]) if lead[step] >= 0 else -1
		@warning_ignore("integer_division")
		var low: int = tonic - 24 + int(bass[step / 8])
		match mode:
			"rest":
				if step % 4 != 0:
					low = -1
			"boss":
				low += 12 if step % 4 != 2 else 18
			_:
				if step % 4 == 2:
					low += 7
		var beat := Vector2i(melody, low)
		if not beat_samples.has(beat):
			beat_samples[beat] = _render_beat(beat, frames, mode)
		samples.append_array(beat_samples[beat])
	return _wave(samples, MUSIC_RATE, mode != "won")


func _render_beat(notes: Vector2i, frames: int, mode: String) -> PackedByteArray:
	var samples := PackedByteArray()
	samples.resize(frames * 2)
	var lead_delta: float = _pitch(notes.x) / MUSIC_RATE if notes.x >= 0 else 0.0
	var bass_delta: float = _pitch(notes.y) / MUSIC_RATE if notes.y >= 0 else 0.0
	var lead_gain: float = 0.33
	var bass_gain: float = 0.28
	var pulse_mix: float = 0.4
	if mode == "rest":
		lead_gain = 0.26
		bass_gain = 0.2
		pulse_mix = 0.12
	elif mode == "boss":
		lead_gain = 0.30
		bass_gain = 0.36
		pulse_mix = 0.58

	for frame in range(frames):
		var lead: float = sin(TAU * lead_delta * frame)
		lead = lead_gain * lerpf(lead, signf(lead), pulse_mix)
		var bass: float = bass_gain * (1.0 - 4.0 * absf(0.5 - fposmod(bass_delta * frame + 0.25, 1.0)))
		var envelope: float = minf(1.0, minf(frame / 72.0, (frames - 1 - frame) / 500.0))
		samples.encode_s16(frame * 2, roundi((lead + bass) * envelope * 32767.0))
	return samples


func _pitch(note: int) -> float:
	return 440.0 * pow(2.0, (note - 69) / 12.0)


func _prepare_district_foley() -> void:
	# Latch, can hitting the tray, then two shorter metallic bounces.
	_foley("fixture_vending", Voice.RESONANCE, -19.0, [
		Vector3(195, 88, 0.085), Vector3(740, 645, 0.12), Vector3(980, 920, 0.07), Vector3(830, 810, 0.065)])
	_foley("fixture_cone", Voice.IMPACT, -18.0, [Vector3(325, 114, 0.12), Vector3(230, 142, 0.07)])
	_foley("fixture_scooter", Voice.EXPLOSION, -22.0, [
		Vector3(177, 61, 0.17), Vector3(340, 123, 0.055), Vector3(123, 65, 0.12)])
	_foley("fixture_hydrant", Voice.SPRAY, -22.0, [Vector3(272, 127, 0.45)])
	_foley("fixture_sign", Voice.BELL, -19.0, [
		Vector3(485, 264, 0.09), Vector3(1167, 1120, 0.065), Vector3(753, 733, 0.13)])
	_foley("fixture_bin", Voice.RESONANCE, -19.0, [
		Vector3(134, 84, 0.15), Vector3(292, 243, 0.085), Vector3(194, 155, 0.11)])
	_foley("fixture_cardboard", Voice.PAPER, -18.0, [
		Vector3(250, 100, 0.095), Vector3(312, 144, 0.065), Vector3(170, 93, 0.12)])
	_foley("captain_radio", Voice.RADIO, -29.0, [
		Vector3(822, 821, 0.07), Vector3(1280, 1290, 0.06), Vector3(487, 358, 0.085)])
	_foley("nurse_whistle", Voice.BRASS, -25.0, [Vector3(1720, 2250, 0.085), Vector3(2220, 1830, 0.16)])
	_foley("jelly_frost", Voice.FROST, -21.0, [Vector3(1210, 2610, 0.29)])
	_foley("club_command", Voice.BRASS, -23.0, [
		Vector3(294, 294, 0.065), Vector3(294, 294, 0.065), Vector3(440, 440, 0.15)])


func _foley(id: String, voice: Voice, db: float, notes: Array[Vector3]) -> void:
	_register_player(id, _effect(notes, voice), &"Combat")
	var player := _players[id]
	player.max_polyphony = 1
	player.volume_db = db
	_district_foley.append(player)


func _register(id: String, notes: Array[Vector3], bus: StringName = &"Combat") -> void:
	_register_player(id, _effect(notes), bus)


func _register_impact(id: String, notes: Array[Vector3], voice: Voice = Voice.STRIKE) -> void:
	var takes := AudioStreamRandomizer.new()
	takes.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	for note in notes:
		takes.add_stream(-1, _effect([note], voice))
	_register_player(id, takes, &"Combat")


func _arrival_steps(from_left: bool) -> AudioStreamWAV:
	var clip := _effect([Vector3(245, 95, 0.14), Vector3(205, 72, 0.19)], Voice.IMPACT)
	var mono := clip.data
	var stereo := PackedByteArray()
	stereo.resize(mono.size() * 2)
	for offset in range(0, mono.size(), 2):
		var sample := mono.decode_s16(offset)
		var far := roundi(sample * 0.25)
		stereo.encode_s16(offset * 2, sample if from_left else far)
		stereo.encode_s16(offset * 2 + 2, far if from_left else sample)
	clip.stereo = true
	clip.data = stereo
	return clip


func _effect(notes: Array[Vector3], voice: Voice = Voice.PULSE) -> AudioStreamWAV:
	var samples := PackedByteArray()
	for note in notes:
		var frame_count: int = roundi(note.z * SAMPLE_RATE)
		var offset: int = samples.size()
		samples.resize(offset + frame_count * 2)
		var phase: float = 0.0
		var rumble := 0.0
		for frame in range(frame_count):
			var progress: float = float(frame) / float(frame_count - 1)
			phase += TAU * lerpf(note.x, note.y, progress) / SAMPLE_RATE
			var attack: float = minf(float(frame) / (0.004 * SAMPLE_RATE), 1.0)
			var fade: float = 1.0 - progress
			var sine: float = sin(phase)
			var pulse: float
			var envelope := attack * fade * fade
			match voice:
				Voice.BELL:
					# The bright, slightly detuned partials decay before the bell's body.
					pulse = 0.62 * sine + fade * (0.25 * sin(2.01 * phase) + 0.13 * sin(4.17 * phase))
				Voice.BRASS:
					pulse = 0.46 * sine + 0.26 * sin(2 * phase) + 0.16 * sin(3 * phase) + 0.12 * sin(4 * phase)
					envelope = attack * (1.0 - pow(progress, 3))
				Voice.WIND:
					pulse = 0.32 * sine + 0.68 * sin(frame * frame * 0.31)
					envelope = sin(PI * progress) * progress
				Voice.BAT:
					# Short, bright wooden crack over a sustained descending boom.
					var time := float(frame) / SAMPLE_RATE
					var crack := 0.30 * sin(frame * frame * 0.31) + 0.20 * sin(TAU * 1480 * time)
					pulse = 0.50 * sine * attack + crack * exp(-time * 42.0)
					envelope = fade * fade
				Voice.STRIKE:
					# A short slap leads the descending body. The octave carries on small speakers.
					var t := float(frame) / SAMPLE_RATE
					var snap := sin(frame * frame * 0.31) - sin((frame - 1) * (frame - 1) * 0.31)
					var body := 0.65 * sine + 0.23 * sin(2.0 * phase)
					pulse = tanh(1.65 * body + 0.65 * snap * exp(-t * 95.0))
					envelope = minf(t / 0.0006, 1.0) * fade
				Voice.HURT:
					# A rough midrange crunch falls away before the low thud.
					var t := float(frame) / SAMPLE_RATE
					rumble = lerpf(rumble, sin(frame * frame * 0.31), 0.32)
					var crunch := 2.4 * rumble * exp(-t * 30.0)
					var body := 1.1 * sine + 0.52 * sin(3.18 * phase) * fade
					pulse = tanh(body + crunch)
					envelope = minf(t / 0.0008, 1.0) * fade
				Voice.EXPLOSION:
					# Bright debris dies away first, leaving a low, rough-edged boom.
					var t := float(frame) / SAMPLE_RATE
					var noise := sin(frame * frame * 0.31 + frame * note.x)
					rumble = lerpf(rumble, noise, 0.16)
					var rip := noise * exp(-t * 46.0)
					if note.z > 0.3:
						rip += 0.75 * noise * exp(-absf(t - 0.052) * 52.0)
					pulse = tanh(1.55 * rip + 2.2 * rumble + 0.83 * sine + 0.25 * sin(2.0 * phase))
					envelope = minf(t / 0.0007, 1.0) * fade * fade
				Voice.SPRAY, Voice.PAPER:
					var noise := sin(frame * frame * 0.31 + frame * note.x)
					rumble = lerpf(rumble, noise, 0.38)
					if voice == Voice.SPRAY:
						# A short valve knock leads into a sustained rush of water.
						pulse = tanh(0.50 * sine * exp(-progress * 28.0) + 0.45 * noise + 0.45 * rumble)
						envelope = attack * minf(1.0, fade * 3.0)
					else:
						# Irregular creases over a hollow, collapsing box.
						pulse = tanh(rumble * (0.75 + 0.45 * sin(phase * 0.6)) + 0.23 * sine)
						envelope = minf(float(frame) / 12.0, 1.0) * fade
				Voice.RADIO:
					# Radio confirmation chirps with a short burst of squelch.
					var hiss := sin(frame * frame * 0.31)
					pulse = 0.6 * signf(sine) + 0.4 * hiss
					envelope = attack * minf(1.0, fade * 5.0)
				Voice.FROST:
					var ice := sin(phase * 1.51) + sin(phase * 2.18)
					pulse = 0.55 * sin(frame * frame * 0.31) + 0.20 * ice
					envelope = attack * sqrt(fade)
				Voice.RESONANCE:
					# Low drum with two short, inharmonic overtones for the boss and KO stamp.
					var t := float(frame) / SAMPLE_RATE
					var ring := sin(phase * 4.17) + 0.55 * sin(phase * 7.23)
					pulse = 0.64 * sine + 0.23 * ring * exp(-t * 19.0)
					envelope = attack * fade
				Voice.IMPACT:
					pulse = 0.74 * sine + 0.26 * sin(frame * frame * 0.31) * exp(-progress * 12.0)
				_:
					pulse = 0.62 * signf(sine) + 0.38 * sine
			samples.encode_s16(offset + frame * 2, roundi(32767.0 * pulse * envelope))

	return _wave(samples, SAMPLE_RATE, false)


func _register_player(id: String, stream: AudioStream, bus: StringName) -> void:
	var player := AudioStreamPlayer.new()
	player.name = id
	player.bus = bus
	player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	player.stream = stream
	player.volume_db = EFFECT_VOLUME_DB
	player.max_polyphony = 2
	add_child(player)
	_players[id] = player


func _wave(samples: PackedByteArray, sample_rate: int, looping: bool) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.data = samples
	if looping:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		@warning_ignore("integer_division")
		stream.loop_end = samples.size() / 2
	return stream
