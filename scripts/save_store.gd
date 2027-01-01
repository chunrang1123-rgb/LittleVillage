extends RefCounted
## Versioned, local save storage. A valid primary save is never replaced until
## its replacement is fully written and its original has been staged for recovery.

const GameState := preload("res://scripts/game_state.gd")
# Preserve the original slot path to automatically discover existing v0.0.3 saves.
const DEFAULT_PATH := "user://littlevillage_save_v1.json"
const FORMAT_VERSION := 10
const LIFESTYLE_FORMAT_VERSION := 9
const CALENDAR_FORMAT_VERSION := 8
const VITALS_FORMAT_VERSION := 7
const CROP_FORMAT_VERSION := 6
const MINE_FORMAT_VERSION := 5
const ORDER_FORMAT_VERSION := 4
const LEGACY_FORMAT_VERSION := 1
const INDUSTRY_FORMAT_VERSION := 2
const LIVESTOCK_FORMAT_VERSION := 3
const MAX_BYTES := 1024 * 1024
const MAX_COORDINATE := 100000.0
const FRONTIER_MIN := Vector2(-265, -164)
const FRONTIER_MAX := Vector2(1460, 640)

static func save_game(state, player: Vector2, path: String = DEFAULT_PATH) -> String:
	if not _valid_path(path):
		return "Invalid save path."
	if not (state is Object) or not state.has_method("snapshot"):
		return "Game state is unavailable."
	var data = state.snapshot()
	if not (data is Dictionary):
		return "Game state is not a dictionary."

	var position := {"x": player.x, "y": player.y}
	if not _valid_position(position, data):
		return "Cannot save an invalid player position."
	var envelope := {
		"version": FORMAT_VERSION,
		"position": position,
		"state": data,
	}
	var encoded := JSON.stringify(envelope, "", true, true)
	if encoded.to_utf8_buffer().size() > MAX_BYTES:
		return "Save exceeds the maximum file size."
	var temp := path + ".tmp"
	var rollback := path + ".rollback"
	var backup := path + ".bak"

	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return "Could not write a temporary save."
	file.store_string(encoded)
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		_remove(temp)
		return "Could not finish writing the temporary save."
	# Verify that serialization and the temporary write are readable.
	if not _is_valid_generation(temp):
		_remove(temp)
		return "Temporary save failed verification."

	var had_primary := FileAccess.file_exists(path)
	if had_primary:
		# Clear any leftover rollback only after the replacement is complete
		# and validated. If it is valid, preserve it before touching primary.
		if FileAccess.file_exists(rollback) and not _rotate_rollback(rollback, backup):
			_remove(temp)
			return "Could not preserve earlier recovery data; save unchanged."
		if _rename(path, rollback) != OK:
			_remove(temp)
			return "Could not stage the original save; save unchanged."

	if _rename(temp, path) != OK:
		# The original is still recoverable at rollback even if restoration
		# fails. It is intentionally not removed in that situation.
		if had_primary:
			_rename(rollback, path)
		_remove(temp)
		return "Could not replace the save; recovery data was preserved."

	# Commit succeeded. Rotate only a fully valid prior generation. If the
	# prior primary was corrupt, do not overwrite a known-good backup.
	# If there was no primary, an interrupted-save rollback can be rotated
	# now that the new save is safely installed.
	if FileAccess.file_exists(rollback):
		if not _rotate_rollback(rollback, backup):
			push_warning("LittleVillage: save succeeded; recovery data remains at rollback.")
	return ""

static func load_game(state, path: String = DEFAULT_PATH) -> Dictionary:
	if not _valid_path(path):
		return _failure("Invalid save path.")
	if not (state is Object) or not state.has_method("restore"):
		return _failure("Game state is unavailable.")
	# A present but malformed primary is not silently replaced or loaded
	# from an older backup. Report the error and keep the current game.
	if FileAccess.file_exists(path):
		return _restore_file(state, path)

	# During an interrupted rename the primary may be missing. Recover the
	# immediately preceding generation first, then the retained backup.
	for candidate in [path + ".rollback", path + ".bak"]:
		if FileAccess.file_exists(candidate):
			var recovered := _restore_file(state, candidate)
			if recovered.ok:
				return recovered
	return _failure("No valid save was found.")

# The previous standalone Windows demo deliberately used its own directory.
# Read only these known filenames. Never write, rotate or move a prior demo.
static func previous_demo_path() -> String:
	return OS.get_user_data_dir().get_base_dir().path_join("LittleVillage_Test_007").path_join(DEFAULT_PATH.get_file())

static func previous_demo_available() -> bool:
	for suffix in ["", ".rollback", ".bak"]:
		if FileAccess.file_exists(previous_demo_path()+suffix):
			return true
	return false

static func load_previous_demo(state) -> Dictionary:
	if not state is GameState:
		return _failure("농장 상태를 읽을 수 없습니다.")
	for suffix in ["", ".rollback", ".bak"]:
		var file: String = previous_demo_path()+suffix
		if FileAccess.file_exists(file):
			var result := _restore_file(state,file)
			if result.ok:
				result.recovered = not suffix.is_empty()
				return result
	return _failure("v0.0.7 저장 파일을 확인해 주세요.")

static func _restore_file(state, path: String) -> Dictionary:
	var parsed := _read_envelope(path)
	if not parsed.ok:
		return parsed
	# GameState.restore validates all game contents before any mutation.
	if not state.restore(parsed.state):
		return _failure("Save contains invalid game state.")
	return {"ok": true, "position": parsed.position, "error": ""}

static func _read_envelope(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _failure("Could not open the save.")
	var length := file.get_length()
	if length <= 0 or length > MAX_BYTES:
		file.close()
		return _failure("Save file size is invalid.")
	var contents := file.get_as_text()
	file.close()
	var parser := JSON.new()
	if parser.parse(contents) != OK:
		return _failure("Save is not valid JSON.")
	var value = parser.data
	if not (value is Dictionary):
		return _failure("Save format is invalid.")
	var version = value.get("version")
	if not _is_number(version) or float(version) not in [float(LEGACY_FORMAT_VERSION), float(INDUSTRY_FORMAT_VERSION), float(LIVESTOCK_FORMAT_VERSION), float(ORDER_FORMAT_VERSION), float(MINE_FORMAT_VERSION), float(CROP_FORMAT_VERSION), float(VITALS_FORMAT_VERSION), float(CALENDAR_FORMAT_VERSION), float(LIFESTYLE_FORMAT_VERSION), float(FORMAT_VERSION)]:
		return _failure("Save version is not supported.")
	var position = value.get("position")
	var data = value.get("state")
	if not (data is Dictionary):
		return _failure("Saved game state is invalid.")
	if not _valid_position(position, data):
		return _failure("Saved player position is invalid.")
	# A genuine v1 file has neither schema nor industry. A v2 file has
	# the original industry dictionary but no livestock dictionary.
	# v3 adds livestock, v4 community orders, v5 mine progression, and
	# v6 expands crop plots and adds species, seed selection mastery and recurring commissions.
	# Require exact generational boundaries before considering migration.
	if int(version) >= FORMAT_VERSION:
		if not data.get("crop_care") is Array:
			return _failure("Saved crop care is missing or invalid.")
	elif data.has("crop_care"):
		return _failure("Previous save does not match crop care schema.")
	if int(version) >= LIFESTYLE_FORMAT_VERSION:
		if not data.get("kitchen") is Dictionary or not data.get("fishing") is Dictionary:
			return _failure("Saved kitchen or fishing state is missing or invalid.")
	elif data.has("kitchen") or data.has("fishing"):
		return _failure("Previous save does not match the lifestyle schema.")
	if int(version) >= MINE_FORMAT_VERSION:
		if not (data.get("mine") is Dictionary):
			return _failure("Saved mine progress is missing or invalid.")
	elif data.has("mine"):
		return _failure("Previous save does not match its mine schema.")
	if int(version) >= CROP_FORMAT_VERSION:
		if not (data.get("crop_ids") is Array) or not (data.get("selected_crop") is String) or not (data.get("progress") is Dictionary) or not (data.get("seasonal_claims") is Dictionary):
			return _failure("Saved crop, profession or commission state is missing or invalid.")
	elif data.has("crop_ids") or data.has("selected_crop") or data.has("progress") or data.has("seasonal_claims"):
		return _failure("Previous save does not match its crop/profession/commission schema.")
	if int(version) >= VITALS_FORMAT_VERSION:
		if not (data.get("vitals") is Dictionary) or not (data.get("tilled") is Array) or not (data.get("forage_claims") is Dictionary):
			return _failure("Saved farm/vitals/forage state is missing or invalid.")
	elif data.has("vitals") or data.has("tilled") or data.has("forage_claims"):
		return _failure("Previous save does not match its vitals schema.")
	if int(version) >= ORDER_FORMAT_VERSION:
		if not (data.get("completed_orders") is Array):
			return _failure("Saved community orders are missing or invalid.")
	elif data.has("completed_orders"):
		return _failure("Previous save does not match its order schema.")
	if int(version) == LEGACY_FORMAT_VERSION:
		if data.has("schema_version") or data.has("industry"):
			return _failure("Legacy save does not match its state schema.")
	else:
		var schema = data.get("schema_version")
		if not _is_number(schema) or float(schema) != float(version):
			return _failure("Saved state schema is not supported.")
		var industry = data.get("industry")
		if not (industry is Dictionary):
			return _failure("Saved industry state is missing or invalid.")
		if int(version) == INDUSTRY_FORMAT_VERSION:
			if industry.has("livestock"):
				return _failure("Previous industry save does not match its state schema.")
		elif not (industry.get("livestock") is Dictionary):
			return _failure("Saved livestock state is missing or invalid.")
	return {
		"ok": true,
		"position": Vector2(float(position.x), float(position.y)),
		"state": data,
		"error": "",
	}

static func _is_valid_generation(path: String) -> bool:
	var parsed := _read_envelope(path)
	if not parsed.ok:
		return false
	# All supported game-state schemas are checked with a fresh, independent
	# instance so validation can never mutate the running game.
	var validator := GameState.new()
	return validator.restore(parsed.state)

static func _rotate_rollback(rollback: String, backup: String) -> bool:
	if not FileAccess.file_exists(rollback):
		return true
	if not _is_valid_generation(rollback):
		# An invalid old primary must not become the retained backup.
		return _remove(rollback)
	# The rollback is fully valid. Only now remove an existing destination
	# explicitly; do not depend on OS-specific rename-over-existing behavior.
	# A crash or rename failure leaves the valid rollback recoverable.
	if not _remove(backup):
		return false
	return _rename(rollback, backup) == OK

static func _valid_position(value, data: Dictionary) -> bool:
	if not (value is Dictionary):
		return false
	var x = value.get("x")
	var y = value.get("y")
	if not _is_number(x) or not _is_number(y):
		return false
	# The file, not the currently running farm, decides the coordinate space.
	# Old games keep their original validation even when loaded from a new farm.
	if data.get("farm_buildings") is Dictionary and data.get("homestead") is Dictionary:
		return float(x) >= FRONTIER_MIN.x and float(y) >= FRONTIER_MIN.y \
			and float(x) <= FRONTIER_MAX.x and float(y) <= FRONTIER_MAX.y
	return float(x) >= 0.0 and float(y) >= 0.0 and float(x) <= MAX_COORDINATE and float(y) <= MAX_COORDINATE

static func _is_number(value) -> bool:
	return (value is int or value is float) and is_finite(float(value))

static func _valid_path(path: String) -> bool:
	# Save slots are local to the game's user-data directory.
	return path.begins_with("user://") and path.length() > 7 and not path.contains("..") and not path.ends_with("/") and not path.contains("\\")

static func _rename(from: String, to: String) -> Error:
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(from), ProjectSettings.globalize_path(to))

static func _remove(path: String) -> bool:
	if FileAccess.file_exists(path):
		return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK
	return true

static func _failure(message: String) -> Dictionary:
	return {"ok": false, "error": message}
