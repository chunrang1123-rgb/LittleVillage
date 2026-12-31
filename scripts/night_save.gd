extends RefCounted
## One automatic slot independent of SaveStore.DEFAULT_PATH. The world calls
## save_game after sleep and after returning a player from an expedition.
## Reuse the exact manual save serialization, validation and atomic rotation.
const GameState = preload("res://scripts/game_state.gd")
const Store = preload("res://scripts/save_store.gd")
const DEFAULT_PATH := "user://littlevillage_night_v1.json"
const GENERATIONS := ["", ".rollback", ".bak"]

static func _slot_allowed(path: String) -> bool:
	# Restrict custom test slots to simple user-data filenames. Windows resolves
	# case differences and path aliases, including trailing dots and slashes.
	if not path.begins_with("user://") or not path.ends_with(".json"):
		return false
	var file := path.substr(7)
	return file.length() > 5 and file.is_valid_filename() and not file.contains("..") and path.to_lower() != Store.DEFAULT_PATH.to_lower()

static func save_game(state, player: Vector2, path: String = DEFAULT_PATH) -> String:
	if not _slot_allowed(path) or not state is GameState:
		return "자동 저장 경로나 농장 상태를 확인해 주세요."
	# Don't rotate away the previous night if the same wake event is delivered
	# twice. A new farm can legitimately reach the same calendar day.
	if FileAccess.file_exists(path):
		var current := GameState.new()
		var prior := Store.load_game(current, path)
		if prior.ok and player == prior.position and current.snapshot() == state.snapshot():
			return ""
		if not prior.ok and prior.error == "Save version is not supported.":
			return "다른 버전의 자동 저장을 보존했습니다. K로 수동 저장해 주세요."
	var error := Store.save_game(state, player, path)
	if not error.is_empty():
		return "자동 저장 실패 · 저장 공간을 확인하고 K로 수동 저장해 주세요."
	return ""

static func load_game(state, path: String = DEFAULT_PATH) -> Dictionary:
	if not _slot_allowed(path) or not state is GameState:
		return _failure("자동 저장 경로나 농장 상태를 확인해 주세요.")
	var found := false
	for suffix in GENERATIONS:
		var file := path + str(suffix)
		if not FileAccess.file_exists(file):
			continue
		found = true
		# Store validates a candidate atomically, so failure leaves live state
		# unchanged. Never promote or overwrite a candidate while reading.
		var result := Store.load_game(state, file)
		if result.ok:
			result.recovered = not suffix.is_empty()
			result.day = state.day
			result.minute_of_day = state.minute_of_day
			return result
	return _failure("자동 저장과 백업을 읽을 수 없어요. 수동 저장을 확인해 주세요." if found else "아직 취침 후 자동 저장된 기록이 없어요.")

static func inspect_slot(path: String = DEFAULT_PATH) -> Dictionary:
	# A separate instance prevents the title preview touching the live farm.
	return load_game(GameState.new(), path)

static func exists(path: String = DEFAULT_PATH) -> bool:
	return inspect_slot(path).ok

static func _failure(message: String) -> Dictionary:
	return {"ok":false, "position":Vector2.ZERO, "error":message, "recovered":false, "day":0, "minute_of_day":0}
