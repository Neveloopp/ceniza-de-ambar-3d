extends Node
## Música, efectos y voces con carga perezosa y un pequeño pool de canales.

const MUSIC_DIR := "res://assets/audio/music/"
const SFX_DIR := "res://assets/audio/sfx/"
const TRACKS := ["title", "valle", "dungeon", "boss", "ending"]

var music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _next_sfx := 0
var _cache: Dictionary = {}
var _current := ""
var _tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Música"
	add_child(music_player)
	music_player.finished.connect(_on_music_finished)
	for i in 8:
		var player := AudioStreamPlayer.new()
		player.bus = "Efectos"
		add_child(player)
		_sfx_players.append(player)


func play_music(track: String, fade: float = 0.6) -> void:
	track = normalize_track(track)
	if track == _current and music_player.playing:
		return
	_current = track
	var stream := _load_stream(MUSIC_DIR + track + ".wav")
	if stream == null:
		return
	if _tween and _tween.is_valid():
		_tween.kill()
	if music_player.playing:
		_tween = create_tween()
		_tween.tween_property(music_player, "volume_db", -38.0, fade * 0.45)
		_tween.tween_callback(func() -> void:
			music_player.stream = stream
			music_player.volume_db = -38.0
			music_player.play()
		)
		_tween.tween_property(music_player, "volume_db", 0.0, fade * 0.55)
	else:
		music_player.stream = stream
		music_player.volume_db = 0.0
		music_player.play()


func stop_music(fade: float = 0.5) -> void:
	_current = ""
	if not music_player.playing:
		return
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(music_player, "volume_db", -40.0, fade)
	_tween.tween_callback(music_player.stop)


func play_sfx(sfx_name: String, volume_db: float = 0.0, pitch_variation: float = 0.06) -> void:
	var stream := _load_stream(SFX_DIR + sfx_name + ".wav")
	if stream == null:
		return
	var player := _sfx_players[_next_sfx]
	_next_sfx = (_next_sfx + 1) % _sfx_players.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	player.play()


func normalize_track(track: String) -> String:
	if TRACKS.has(track):
		return track
	match track:
		"robledal":
			return "valle"
		"cripta", "boss_raiz":
			return "dungeon"
		"victoria":
			return "ending"
	return "valle"


func _load_stream(path: String) -> AudioStream:
	if _cache.has(path):
		return _cache[path]
	if not ResourceLoader.exists(path):
		push_warning("[AudioManager] Falta audio: %s" % path)
		_cache[path] = null
		return null
	var stream: AudioStream = load(path)
	if stream is AudioStreamWAV:
		# La música se repite mediante la señal finished para no depender del
		# bucle interno del importador.
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
	_cache[path] = stream
	return stream


func clear_cache() -> void:
	_current = ""
	music_player.stop()
	music_player.stream = null
	for player in _sfx_players:
		player.stop()
		player.stream = null
	_cache.clear()


func _on_music_finished() -> void:
	if _current != "" and music_player.stream != null:
		music_player.play()
