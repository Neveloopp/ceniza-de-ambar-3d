extends Node
## Estado de la partida 3D: progreso, banderas y punto de control.
## Cualquier sistema que cambie el progreso pasa por estos métodos.

const SAVE_VERSION := 1
const MAX_HP := 100
const QUEST_TALK := "hablar_maren"
const QUEST_SHRINE := "santuario"
const QUEST_CRYPT := "cripta"
const QUEST_BOSS := "jefe"
const QUEST_VICTORY := "victoria"
const QUESTS := [QUEST_TALK, QUEST_SHRINE, QUEST_CRYPT, QUEST_BOSS, QUEST_VICTORY]
const CHECKPOINTS := ["village", "shrine", "crypt"]

var started := false
var in_game := false
var prologue_seen := false
var quest := QUEST_TALK
var pulse_unlocked := false
var shrine_lit := false
var gate_open := false
var crypt_entered := false
var boss_defeated := false
var player_hp := 100
var checkpoint := "village"
var deaths := 0
var kills := 0
var play_time := 0.0
var run_seed := 20261206


func _process(delta: float) -> void:
	if started and in_game and not get_tree().paused:
		play_time += delta


func new_game(seed_value: int = 20261206) -> void:
	started = true
	in_game = false
	prologue_seen = false
	quest = QUEST_TALK
	pulse_unlocked = false
	shrine_lit = false
	gate_open = false
	crypt_entered = false
	boss_defeated = false
	player_hp = MAX_HP
	checkpoint = "village"
	deaths = 0
	kills = 0
	play_time = 0.0
	run_seed = seed_value
	EventBus.stats_changed.emit()
	EventBus.objective_changed.emit(objective_text())


func mark_prologue_seen() -> void:
	prologue_seen = true
	EventBus.stats_changed.emit()


func accept_maren_quest() -> void:
	if quest != QUEST_TALK:
		return
	quest = QUEST_SHRINE
	EventBus.objective_changed.emit(objective_text())
	EventBus.stats_changed.emit()
	EventBus.notification.emit("Objetivo: despierta la brasa del santuario.")


func activate_shrine() -> void:
	if shrine_lit:
		return
	shrine_lit = true
	pulse_unlocked = true
	gate_open = true
	if quest == QUEST_TALK or quest == QUEST_SHRINE:
		quest = QUEST_CRYPT
	checkpoint = "shrine"
	EventBus.objective_changed.emit(objective_text())
	EventBus.stats_changed.emit()
	EventBus.notification.emit("Has despertado la brasa. Pulso de Eco disponible.")


func open_gate() -> void:
	gate_open = true
	EventBus.stats_changed.emit()


func mark_crypt_entered() -> void:
	if crypt_entered:
		return
	crypt_entered = true
	checkpoint = "crypt"
	EventBus.stats_changed.emit()


func start_boss() -> void:
	if quest == QUEST_VICTORY:
		return
	quest = QUEST_BOSS
	EventBus.objective_changed.emit(objective_text())
	EventBus.stats_changed.emit()


func mark_boss_defeated() -> void:
	boss_defeated = true
	quest = QUEST_VICTORY
	EventBus.objective_changed.emit(objective_text())
	EventBus.stats_changed.emit()


func register_death() -> void:
	deaths += 1
	EventBus.stats_changed.emit()


func register_kill() -> void:
	kills += 1
	EventBus.stats_changed.emit()


func set_player_hp(value: int) -> void:
	player_hp = clampi(value, 0, MAX_HP)


func heal_player(value: int) -> void:
	set_player_hp(player_hp + maxi(0, value))


func objective_text() -> String:
	match quest:
		QUEST_SHRINE:
			return "Despierta la brasa del santuario, al oeste del bosque."
		QUEST_CRYPT:
			return "Cruza la puerta de la Cripta, al norte del robledal."
		QUEST_BOSS:
			return "Derrota a La Raíz que Sueña."
		QUEST_VICTORY:
			return "El valle vuelve a recordar su nombre."
		_:
			return "Habla con Maren junto a la fuente de Robledal."


func checkpoint_position() -> Vector3:
	match checkpoint:
		"shrine":
			return Vector3(-21.0, 0.08, -6.5)
		"crypt":
			return Vector3(0.0, 0.08, -37.0)
		_:
			return Vector3(0.0, 0.08, 10.5)


func is_valid_quest(value: String) -> bool:
	return QUESTS.has(value)


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"started": started,
		"prologue_seen": prologue_seen,
		"quest": quest,
		"pulse_unlocked": pulse_unlocked,
		"shrine_lit": shrine_lit,
		"gate_open": gate_open,
		"crypt_entered": crypt_entered,
		"boss_defeated": boss_defeated,
		"player_hp": player_hp,
		"checkpoint": checkpoint,
		"deaths": deaths,
		"kills": kills,
		"play_time": play_time,
		"run_seed": run_seed,
	}


func from_dict(data: Dictionary) -> bool:
	if data.is_empty():
		return false
	var loaded_quest := str(data.get("quest", QUEST_TALK))
	if not is_valid_quest(loaded_quest):
		loaded_quest = QUEST_TALK
	var loaded_checkpoint := str(data.get("checkpoint", "village"))
	if not CHECKPOINTS.has(loaded_checkpoint):
		loaded_checkpoint = "village"
	started = bool(data.get("started", true))
	prologue_seen = bool(data.get("prologue_seen", true))
	quest = loaded_quest
	pulse_unlocked = bool(data.get("pulse_unlocked", loaded_quest != QUEST_TALK))
	shrine_lit = bool(data.get("shrine_lit", pulse_unlocked))
	gate_open = bool(data.get("gate_open", shrine_lit))
	crypt_entered = bool(data.get("crypt_entered", loaded_checkpoint == "crypt"))
	boss_defeated = bool(data.get("boss_defeated", loaded_quest == QUEST_VICTORY))
	player_hp = clampi(int(data.get("player_hp", MAX_HP)), 1, MAX_HP)
	checkpoint = loaded_checkpoint
	deaths = maxi(0, int(data.get("deaths", 0)))
	kills = maxi(0, int(data.get("kills", 0)))
	play_time = maxf(0.0, float(data.get("play_time", 0.0)))
	run_seed = int(data.get("run_seed", 20261206))
	if boss_defeated:
		quest = QUEST_VICTORY
	EventBus.stats_changed.emit()
	EventBus.objective_changed.emit(objective_text())
	return true
