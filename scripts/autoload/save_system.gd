extends Node
## Guardado único con checksum y respaldo .bak. La ruta es configurable para
## que las pruebas headless nunca toquen la partida real.

const VERSION := 1
const DEFAULT_PATH := "user://ceniza_ambar_3d_save.json"

var save_path := DEFAULT_PATH


func save_game(silent: bool = false) -> bool:
	if not GameState.started:
		return false
	GameState.set_player_hp(GameState.player_hp)
	var data := GameState.to_dict()
	var payload := JSON.stringify(data, "", true, true)
	var record := {
		"version": VERSION,
		"saved_at": Time.get_datetime_string_from_system(false, true),
		"timestamp": Time.get_unix_time_from_system(),
		"quest": GameState.quest,
		"checkpoint": GameState.checkpoint,
		"checksum": payload.sha256_text(),
		"payload": payload,
		"data": data,
	}
	if FileAccess.file_exists(save_path):
		var old := FileAccess.get_file_as_string(save_path)
		if not old.is_empty():
			var backup := FileAccess.open(save_path + ".bak", FileAccess.WRITE)
			if backup:
				backup.store_string(old)
				backup.close()
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		if not silent:
			EventBus.notification.emit("No se pudo guardar la partida.")
		return false
	file.store_string(JSON.stringify(record, "  ", true, true))
	file.close()
	if not silent:
		EventBus.notification.emit("Progreso guardado.")
		AudioManager.play_sfx("save")
	return true


func load_game() -> bool:
	var record := _read_record(save_path)
	if record.is_empty():
		if FileAccess.file_exists(save_path + ".bak"):
			record = _read_record(save_path + ".bak")
			if not record.is_empty():
				push_warning("[SaveSystem] Se recuperó el respaldo del guardado.")
		if record.is_empty():
			return false
	var data: Variant = record.get("data", {})
	if typeof(data) != TYPE_DICTIONARY:
		return false
	return GameState.from_dict(data as Dictionary)


func has_save() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	return not _read_record(save_path).is_empty() or not _read_record(save_path + ".bak").is_empty()


func delete_save() -> void:
	for path in [save_path, save_path + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func save_info() -> Dictionary:
	var info := {"exists": false, "corrupt": false, "quest": "", "checkpoint": "",
		"deaths": 0, "kills": 0, "saved_at": "", "victory": false}
	if not FileAccess.file_exists(save_path):
		return info
	info["exists"] = true
	var raw := FileAccess.get_file_as_string(save_path)
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		info["corrupt"] = true
		return info
	var record: Dictionary = parsed
	info["quest"] = str(record.get("quest", ""))
	info["checkpoint"] = str(record.get("checkpoint", ""))
	info["victory"] = str(record.get("quest", "")) == GameState.QUEST_VICTORY
	info["saved_at"] = str(record.get("saved_at", ""))
	var data: Variant = record.get("data", {})
	if typeof(data) == TYPE_DICTIONARY:
		info["deaths"] = int((data as Dictionary).get("deaths", 0))
		info["kills"] = int((data as Dictionary).get("kills", 0))
	if record.has("payload"):
		var payload := str(record.get("payload", ""))
		if payload.sha256_text() != str(record.get("checksum", "")):
			info["corrupt"] = true
	elif not _checksum(data as Dictionary) == str(record.get("checksum", "")):
		info["corrupt"] = true
	return info


func _read_record(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var record: Dictionary = parsed
	if int(record.get("version", 0)) > VERSION:
		return {}
	var data: Variant = null
	if record.has("payload"):
		var payload := str(record.get("payload", ""))
		if payload.is_empty() or payload.sha256_text() != str(record.get("checksum", "")):
			push_warning("[SaveSystem] Checksum incorrecto.")
			return {}
		data = JSON.parse_string(payload)
	else:
		# Compatibilidad con un formato plano inicial.
		data = record.get("data", {})
		if typeof(data) != TYPE_DICTIONARY or _checksum(data as Dictionary) != str(record.get("checksum", "")):
			return {}
	if typeof(data) != TYPE_DICTIONARY:
		return {}
	record["data"] = data
	return record


func _checksum(data: Dictionary) -> String:
	return JSON.stringify(_canonical(data), "", true, true).sha256_text()


func _canonical(value: Variant) -> Variant:
	match typeof(value):
		TYPE_DICTIONARY:
			var out := {}
			var src: Dictionary = value
			for key in src.keys():
				out[str(key)] = _canonical(src[key])
			return out
		TYPE_ARRAY:
			var arr: Array = []
			for item in value:
				arr.append(_canonical(item))
			return arr
		TYPE_FLOAT:
			var number := float(value)
			if is_finite(number) and is_equal_approx(number, roundf(number)) and absf(number) < 9.0e15:
				return int(roundf(number))
			return number
		TYPE_INT, TYPE_BOOL, TYPE_STRING, TYPE_NIL:
			return value
		_:
			return str(value)
