extends Node
## 3 save slots as JSON in user:// (same code on Android and PC). The game
## also autosaves into your current slot on every map change, heal and battle.

const SLOT_COUNT := 3


func _path(slot) -> String:
	return "user://save_%s.json" % str(slot)


func save(slot) -> bool:
	var f := FileAccess.open(_path(slot), FileAccess.WRITE)
	if f == null:
		push_error("Can't write save %s: %s" % [slot, FileAccess.get_open_error()])
		return false
	var data := GameState.to_dict()
	data["saved_at"] = Time.get_datetime_string_from_system()
	f.store_string(JSON.stringify(data, "\t"))
	return true


func autosave() -> void:
	if GameState.party.is_empty():
		return
	save(GameState.slot)


func exists(slot) -> bool:
	return FileAccess.file_exists(_path(slot))


## Summary for the slot picker without loading the game: {} if empty or broken.
func peek(slot) -> Dictionary:
	if not exists(slot):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(_path(slot)))
	return parsed if parsed is Dictionary else {}


func load_slot(slot) -> bool:
	var data := peek(slot)
	if data.is_empty():
		return false
	GameState.from_dict(data)
	GameState.slot = slot
	return true


func delete(slot) -> void:
	if exists(slot):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_path(slot)))
