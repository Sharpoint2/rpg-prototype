extends Node

# Autoload: AudioManager.
#
# One owner for every sound in the game. Scenes ask for a named track or effect
# instead of carrying their own AudioStreamPlayer nodes, so music survives scene
# changes and volume settings apply everywhere at once.

signal music_changed(track: StringName)

const MUSIC: Dictionary = {
	&"overworld": "res://library/sounds/game-music/Apple Cider.mp3",
	&"battle": "res://library/sounds/game-music/Insect Factory.mp3",
}

const SFX: Dictionary = {
	&"hit": "res://library/sounds/rpg-sound-effects/impactWood_light_002.ogg",
	&"skill": "res://audio/moon_slash.wav",
	&"victory": "res://audio/victory.wav",
	&"defeat": "res://audio/defeat.wav",
	&"pickup": "res://library/sounds/rpg-sound-effects/confirmation_002.ogg",
	&"confirm": "res://library/sounds/rpg-sound-effects/confirmation_002.ogg",
	&"move": "res://library/sounds/rpg-sound-effects/drop_002.ogg",
	&"error": "res://library/sounds/rpg-sound-effects/error_006.ogg",
	&"dialogue": "res://library/sounds/rpg-sound-effects/drop_002.ogg",
	&"footstep": "res://audio/footstep_grass.wav",
	&"forge": "res://library/sounds/rpg-sound-effects/chop.ogg",
	&"door_open": "res://library/sounds/rpg-sound-effects/doorOpen_2.ogg",
	&"door_close": "res://library/sounds/rpg-sound-effects/doorClose_1.ogg",
}

const SFX_POOL_SIZE: int = 8
const MUSIC_FADE: float = 0.55

const MIN_DB: float = -40.0
const MAX_DB: float = 0.0

@export_range(-40.0, 0.0) var music_volume_db: float = -14.0
@export_range(-40.0, 0.0) var sfx_volume_db: float = -4.0

var _music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _current_music: StringName = &""
var _music_tween: Tween
var _streams: Dictionary = {}
var _music_bus: int = 0
var _sfx_bus: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_bus = _ensure_bus(&"Music")
	_sfx_bus = _ensure_bus(&"SFX")
	AudioServer.set_bus_volume_db(_music_bus, music_volume_db)
	AudioServer.set_bus_volume_db(_sfx_bus, sfx_volume_db)
	_cache_streams()

	_music_player = AudioStreamPlayer.new()
	_music_player.name = "Music"
	_music_player.bus = &"Music"
	add_child(_music_player)

	for i in SFX_POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.name = "SFX%d" % i
		player.bus = &"SFX"
		add_child(player)
		_sfx_players.append(player)

func _ensure_bus(bus_name: StringName) -> int:
	var index := AudioServer.get_bus_index(bus_name)
	if index != -1:
		return index
	AudioServer.add_bus()
	index = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, &"Master")
	return index

func _cache_streams() -> void:
	for path in MUSIC.values():
		_load_stream(String(path), true)
	for path in SFX.values():
		_load_stream(String(path))

func _load_stream(path: String, loop: bool = false) -> AudioStream:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var key := path + ("|loop" if loop else "")
	if _streams.has(key):
		return _streams[key] as AudioStream
	var stream := load(path) as AudioStream
	if loop and stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif loop and stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_streams[key] = stream
	return stream

# --- Music --------------------------------------------------------------------

func play_music(track: StringName) -> void:
	if _current_music == track:
		return
	var path: String = String(MUSIC.get(track, ""))
	if path.is_empty():
		push_warning("AudioManager: unknown music track '%s'" % track)
		return
	var stream := _load_stream(path, true)
	if stream == null:
		push_warning("AudioManager: missing music file %s" % path)
		return
	_current_music = track
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = create_tween()
	if _music_player.playing:
		_music_tween.tween_property(_music_player, "volume_db", MIN_DB, MUSIC_FADE * 0.5)
		_music_tween.tween_callback(_music_player.stop)
	_music_tween.tween_callback(func() -> void:
		_music_player.stream = stream
		_music_player.volume_db = MIN_DB
		_music_player.play()
	)
	_music_tween.tween_property(_music_player, "volume_db", 0.0, MUSIC_FADE)
	music_changed.emit(track)

func stop_music() -> void:
	_current_music = &""
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_player.stop()

# --- SFX ----------------------------------------------------------------------

func play_sfx(sfx_id: StringName, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var path: String = String(SFX.get(sfx_id, ""))
	if path.is_empty():
		push_warning("AudioManager: unknown SFX '%s'" % sfx_id)
		return
	var stream := _load_stream(path)
	if stream == null:
		return
	var player := _next_sfx_player()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = maxf(0.1, pitch)
	player.play()

func _next_sfx_player() -> AudioStreamPlayer:
	for i in _sfx_players.size():
		var index := (_sfx_cursor + i) % _sfx_players.size()
		if not _sfx_players[index].playing:
			_sfx_cursor = (index + 1) % _sfx_players.size()
			return _sfx_players[index]
	# All voices busy: steal the next one rather than dropping the sound.
	var player := _sfx_players[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_players.size()
	player.stop()
	return player

func play_hit(pitch: float = 1.0) -> void:
	play_sfx(&"hit", -2.0, pitch * randf_range(0.94, 1.06))

# --- Volume -------------------------------------------------------------------

func set_music_volume_db(value: float) -> void:
	music_volume_db = clampf(value, MIN_DB, MAX_DB)
	AudioServer.set_bus_volume_db(_music_bus, music_volume_db)

func set_sfx_volume_db(value: float) -> void:
	sfx_volume_db = clampf(value, MIN_DB, MAX_DB)
	AudioServer.set_bus_volume_db(_sfx_bus, sfx_volume_db)
