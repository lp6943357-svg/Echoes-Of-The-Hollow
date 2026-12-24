extends Node

const SETTINGS_PATH := "user://echoes_audio.cfg"
const SFX_POOL_SIZE := 8

@export var music_track: AudioStream
@export var forest_ambience: AudioStream
@export var light_attack: AudioStream
@export var heavy_attack: AudioStream
@export var hit_confirm: AudioStream
@export var dodge_whoosh: AudioStream
@export var perfect_dodge: AudioStream
@export var player_damage: AudioStream
@export var memory_shard: AudioStream
@export var healing_pickup: AudioStream
@export var boss_awaken: AudioStream
@export var boss_phase_change: AudioStream
@export var boss_defeat: AudioStream

var music_player: AudioStreamPlayer
var ambience_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_cursor := 0
var master_volume := 0.85
var music_volume := 0.65
var ambience_volume := 0.55
var sfx_volume := 0.8

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    _load_settings()
    music_player = _make_player("MusicPlayer")
    ambience_player = _make_player("AmbiencePlayer")
    for index in range(SFX_POOL_SIZE):
        sfx_players.append(_make_player("SFXPlayer" + str(index)))
    _apply_volumes()

func _make_player(player_name: String) -> AudioStreamPlayer:
    var audio_player := AudioStreamPlayer.new()
    audio_player.name = player_name
    audio_player.bus = "Master"
    add_child(audio_player)
    return audio_player

func start_music(stream: AudioStream = null) -> void:
    var selected := stream if stream != null else music_track
    _play_loop(music_player, selected, music_volume)

func start_ambience(stream: AudioStream = null) -> void:
    var selected := stream if stream != null else forest_ambience
    _play_loop(ambience_player, selected, ambience_volume)

func _play_loop(audio_player: AudioStreamPlayer, stream: AudioStream, category_volume: float) -> void:
    if not is_instance_valid(audio_player) or stream == null:
        return
    if audio_player.stream == stream and audio_player.playing:
        return
    audio_player.stream = stream
    audio_player.volume_db = _volume_to_db(master_volume * category_volume)
    audio_player.play()

func stop_music() -> void:
    if is_instance_valid(music_player):
        music_player.stop()

func stop_ambience() -> void:
    if is_instance_valid(ambience_player):
        ambience_player.stop()

func play_attack(combo_step: int = 1) -> void:
    _play_sfx(heavy_attack if combo_step == 3 else light_attack, -2.0, 0.94, 1.06)

func play_hit_confirm() -> void:
    _play_sfx(hit_confirm, -1.0, 0.96, 1.04)

func play_dodge() -> void:
    _play_sfx(dodge_whoosh, -3.0, 0.95, 1.08)

func play_perfect_dodge() -> void:
    _play_sfx(perfect_dodge, 0.0, 0.98, 1.02)

func play_damage() -> void:
    _play_sfx(player_damage, -1.0, 0.96, 1.04)

func play_memory_shard() -> void:
    _play_sfx(memory_shard, 0.0, 0.98, 1.02)

func play_healing_pickup() -> void:
    _play_sfx(healing_pickup, -1.0, 0.98, 1.02)

func play_boss_awaken() -> void:
    _play_sfx(boss_awaken, 0.0, 0.98, 1.02)

func play_boss_phase_change() -> void:
    _play_sfx(boss_phase_change, 0.0, 0.98, 1.02)

func play_boss_defeat() -> void:
    _play_sfx(boss_defeat, 0.0, 0.98, 1.02)

func _play_sfx(stream: AudioStream, gain_db: float, pitch_min: float, pitch_max: float) -> void:
    if stream == null or sfx_players.is_empty():
        return
    var audio_player := sfx_players[sfx_cursor]
    sfx_cursor = (sfx_cursor + 1) % sfx_players.size()
    audio_player.stop()
    audio_player.stream = stream
    audio_player.volume_db = _volume_to_db(master_volume * sfx_volume) + gain_db
    audio_player.pitch_scale = randf_range(pitch_min, pitch_max)
    audio_player.play()

func set_master_volume(value: float) -> void:
    master_volume = clampf(value, 0.0, 1.0)
    _apply_volumes()
    _save_settings()

func set_music_volume(value: float) -> void:
    music_volume = clampf(value, 0.0, 1.0)
    if is_instance_valid(music_player) and music_player.playing:
        music_player.volume_db = _volume_to_db(master_volume * music_volume)
    _save_settings()

func set_ambience_volume(value: float) -> void:
    ambience_volume = clampf(value, 0.0, 1.0)
    if is_instance_valid(ambience_player) and ambience_player.playing:
        ambience_player.volume_db = _volume_to_db(master_volume * ambience_volume)
    _save_settings()

func set_sfx_volume(value: float) -> void:
    sfx_volume = clampf(value, 0.0, 1.0)
    _save_settings()

func get_volume(category: String) -> float:
    match category:
        "master": return master_volume
        "music": return music_volume
        "ambience": return ambience_volume
        "sfx": return sfx_volume
    return 0.0

func _apply_volumes() -> void:
    if is_instance_valid(music_player):
        music_player.volume_db = _volume_to_db(master_volume * music_volume)
    if is_instance_valid(ambience_player):
        ambience_player.volume_db = _volume_to_db(master_volume * ambience_volume)
    for audio_player in sfx_players:
        audio_player.volume_db = _volume_to_db(master_volume * sfx_volume)

func _volume_to_db(value: float) -> float:
    return linear_to_db(maxf(value, 0.0001))

func _load_settings() -> void:
    var config := ConfigFile.new()
    if config.load(SETTINGS_PATH) != OK:
        return
    master_volume = clampf(float(config.get_value("audio", "master", master_volume)), 0.0, 1.0)
    music_volume = clampf(float(config.get_value("audio", "music", music_volume)), 0.0, 1.0)
    ambience_volume = clampf(float(config.get_value("audio", "ambience", ambience_volume)), 0.0, 1.0)
    sfx_volume = clampf(float(config.get_value("audio", "sfx", sfx_volume)), 0.0, 1.0)

func _save_settings() -> void:
    var config := ConfigFile.new()
    config.set_value("audio", "master", master_volume)
    config.set_value("audio", "music", music_volume)
    config.set_value("audio", "ambience", ambience_volume)
    config.set_value("audio", "sfx", sfx_volume)
    var result := config.save(SETTINGS_PATH)
    if result != OK:
        push_warning("Could not save audio settings: " + error_string(result))
