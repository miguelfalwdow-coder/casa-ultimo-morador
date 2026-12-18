extends Node

class_name SaveManager

static var instance: SaveManager

const SAVE_SLOTS = 3
const SAVE_FILE_PREFIX = "save_slot_"
const SAVE_EXTENSION = ".save"
const METADATA_FILE = "save_metadata.json"

var _current_slot: int = 0

func _ready() -> void:
	instance = self
	# Garantir que o diretório de saves existe
	DirAccess.make_dir_recursive_absolute("user://saves/")

## Configurações
func load_settings() -> Dictionary:
	var file_path = "user://settings.json"
	if not FileAccess.file_exists(file_path):
		return {"difficulty": "normal", "master_volume": 1.0, "music_volume": 0.7, "sfx_volume": 1.0, "vibration_enabled": true, "language": "pt_BR"}
	var file = FileAccess.open(file_path, FileAccess.READ)
	if not file:
		return {"difficulty": "normal", "master_volume": 1.0, "music_volume": 0.7, "sfx_volume": 1.0, "vibration_enabled": true, "language": "pt_BR"}
	var json_string = file.get_as_text()
	file.close()
	var result = JSON.parse_string(json_string)
	return result if result is Dictionary else {"difficulty": "normal", "master_volume": 1.0, "music_volume": 0.7, "sfx_volume": 1.0, "vibration_enabled": true, "language": "pt_BR"}

func save_settings(settings: Dictionary) -> void:
	var file_path = "user://settings.json"
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	if not file:
		return
	var json_string = JSON.stringify(settings, "\t")
	file.store_string(json_string)
	file.close()

## Salvamento
func save_game(data: Dictionary, slot: int = -1) -> bool:
	if slot == -1:
		slot = _current_slot
	if slot < 0 or slot >= SAVE_SLOTS:
		push_error("Slot de save inválido: %d" % slot)
		return false

	var file_path = "user://saves/%s%d%s" % [SAVE_FILE_PREFIX, slot, SAVE_EXTENSION]
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	if not file:
		push_error("Falha ao abrir arquivo para escrita: %s" % file_path)
		return false

	# Adicionar metadados
	data.save_timestamp = Time.get_unix_time_from_system()
	data.save_date = Time.get_datetime_dict_from_system()
	data.game_version = "1.0.0"
	data.slot = slot

	# Serializar para JSON
	var json_string = JSON.stringify(data, "\t")
	file.store_string(json_string)
	file.close()

	# Atualizar metadados
	_update_metadata(slot, data)
	_current_slot = slot
	return true

func save_current_game() -> bool:
	return save_game(GameManager.instance._get_save_data(), _current_slot)

## Carregamento
func load_game(slot: int = -1) -> Dictionary:
	if slot == -1:
		slot = _current_slot
	if slot < 0 or slot >= SAVE_SLOTS:
		push_error("Slot de save inválido: %d" % slot)
		return {}

	var file_path = "user://saves/%s%d%s" % [SAVE_FILE_PREFIX, slot, SAVE_EXTENSION]
	if not FileAccess.file_exists(file_path):
		return {}

	var file = FileAccess.open(file_path, FileAccess.READ)
	if not file:
		push_error("Falha ao abrir arquivo para leitura: %s" % file_path)
		return {}

	var json_string = file.get_as_text()
	file.close()

	var parse_result = JSON.parse_string(json_string)
	if parse_result is Dictionary:
		_current_slot = slot
		return parse_result
	else:
		push_error("Falha ao parsear save: %s" % file_path)
		return {}

func load_latest_save() -> Dictionary:
	var latest_slot = -1
	var latest_time = 0

	for i in range(SAVE_SLOTS):
		var meta = get_save_metadata(i)
		if meta and meta.timestamp > latest_time:
			latest_time = meta.timestamp
			latest_slot = i

	if latest_slot >= 0:
		return load_game(latest_slot)
	return {}

## Metadados
func _update_metadata(slot: int, data: Dictionary) -> void:
	var metadata = _load_metadata()
	metadata[slot] = {
		"timestamp": data.save_timestamp,
		"date": data.save_date,
		"playtime": data.get("playtime", 0),
		"scene": data.get("current_scene", ""),
		"ending": data.get("current_ending", 0),
		"completion": GameManager.instance.get_completion_percentage() if GameManager.instance else 0
	}
	_save_metadata(metadata)

func _load_metadata() -> Dictionary:
	var file_path = "user://saves/%s" % METADATA_FILE
	if not FileAccess.file_exists(file_path):
		return {}
	var file = FileAccess.open(file_path, FileAccess.READ)
	if not file:
		return {}
	var json_string = file.get_as_text()
	file.close()
	var result = JSON.parse_string(json_string)
	return result if result is Dictionary else {}

func _save_metadata(metadata: Dictionary) -> void:
	var file_path = "user://saves/%s" % METADATA_FILE
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	if not file:
		return
	var json_string = JSON.stringify(metadata, "\t")
	file.store_string(json_string)
	file.close()

func get_save_metadata(slot: int) -> Dictionary:
	var metadata = _load_metadata()
	return metadata.get(str(slot), {})

func get_all_saves_metadata() -> Array[Dictionary]:
	var metadata = _load_metadata()
	var result = []
	for i in range(SAVE_SLOTS):
		var slot_meta = metadata.get(str(i), {})
		slot_meta.slot = i
		slot_meta.exists = bool(slot_meta)
		result.append(slot_meta)
	return result

func has_save(slot: int) -> bool:
	var file_path = "user://saves/%s%d%s" % [SAVE_FILE_PREFIX, slot, SAVE_EXTENSION]
	return FileAccess.file_exists(file_path)

func delete_save(slot: int) -> bool:
	if slot < 0 or slot >= SAVE_SLOTS:
		return false
	var file_path = "user://saves/%s%d%s" % [SAVE_FILE_PREFIX, slot, SAVE_EXTENSION]
	if FileAccess.file_exists(file_path):
		DirAccess.remove_absolute(file_path)
	var metadata = _load_metadata()
	metadata.erase(str(slot))
	_save_metadata(metadata)
	return true

func set_current_slot(slot: int) -> void:
	if slot >= 0 and slot < SAVE_SLOTS:
		_current_slot = slot

func get_current_slot() -> int:
	return _current_slot

## Auto-save
func create_autosave(data: Dictionary) -> void:
	data.is_autosave = true
	save_game(data, SAVE_SLOTS) # Usa último slot como autosave

func load_autosave() -> Dictionary:
	var file_path = "user://saves/%s%d%s" % [SAVE_FILE_PREFIX, SAVE_SLOTS, SAVE_EXTENSION]
	if not FileAccess.file_exists(file_path):
		return {}
	var file = FileAccess.open(file_path, FileAccess.READ)
	if not file:
		return {}
	var json_string = file.get_as_text()
	file.close()
	var result = JSON.parse_string(json_string)
	return result if result is Dictionary else {}

## Exportar/Importar (para backup)
func export_save(slot: int, destination_path: String) -> bool:
	var source_path = "user://saves/%s%d%s" % [SAVE_FILE_PREFIX, slot, SAVE_EXTENSION]
	if not FileAccess.file_exists(source_path):
		return false
	return DirAccess.copy_absolute(source_path, destination_path)

func import_save(source_path: String, slot: int) -> bool:
	if slot < 0 or slot >= SAVE_SLOTS:
		return false
	if not FileAccess.file_exists(source_path):
		return false
	var dest_path = "user://saves/%s%d%s" % [SAVE_FILE_PREFIX, slot, SAVE_EXTENSION]
	return DirAccess.copy_absolute(source_path, dest_path)

## Limpeza
func clear_all_saves() -> void:
	for i in range(SAVE_SLOTS):
		delete_save(i)
	# Limpar autosave também
	var autosave_path = "user://saves/%s%d%s" % [SAVE_FILE_PREFIX, SAVE_SLOTS, SAVE_EXTENSION]
	if FileAccess.file_exists(autosave_path):
		DirAccess.remove_absolute(autosave_path)
	var metadata_path = "user://saves/%s" % METADATA_FILE
	if FileAccess.file_exists(metadata_path):
		DirAccess.remove_absolute(metadata_path)