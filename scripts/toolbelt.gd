extends RefCounted
## Client-side tool preferences; no world resources or progression are stored.

const SLOT_COUNT := 10
const ROW_COUNT := 2
const DEFAULT_PATH := "user://littlevillage_toolbelt_v1.json"
const FORMAT_VERSION := 1
const DEFAULT_ROWS := [
	["hand", "seed", "water", "sickle", "feed", "collect", "axe", "sapling", "fertilizer", "pickaxe"],
	["mill", "compost", "build", "pickaxe", "hand", "hoe", "", "", "", ""]
]
const NAMES := {
	"hand":"손", "seed":"씨앗", "water":"물뿌리개", "sickle":"손낫",
	"feed":"사료", "collect":"수확통", "axe":"도끼", "sapling":"묘목",
	"fertilizer":"비료", "pickaxe":"곡괭이", "mill":"사료기", "compost":"퇴비통",
	"build":"망치", "hoe":"작은 호미", "":"빈 칸",
	"milk_pail":"착유통", "shears":"털가위", "egg_basket":"달걀 바구니",
	"saw":"철제 톱", "basket":"채집 바구니", "rod":"낚싯대",
	"shovel":"삽", "knife":"수확칼", "woodpack":"지게", "grain_scoop":"사료 바가지"
}
const TOOL_IDS := ["hand", "seed", "water", "sickle", "feed", "collect", "axe",
	"sapling", "fertilizer", "pickaxe", "mill", "compost", "build", "", "hoe",
	"milk_pail", "shears", "egg_basket", "grain_scoop", "rod",
	"saw", "woodpack", "basket", "shovel", "knife"]
# The atlas is independent of slot ordering and saved layouts. A missing art
# index falls through to a hand-drawn glyph in the tool strip.
const IMPLEMENTS := ["hoe","sickle","water","axe","saw","milk_pail","shears","egg_basket",
	"basket","woodpack","shovel","grain_scoop","rod","pickaxe","knife","seed"]

static func art_index(id: String) -> int:
	return IMPLEMENTS.find(id)

var _rows: Array = DEFAULT_ROWS.duplicate(true)
var active_row := 0
var selected_index := 0

func select(index: int) -> bool:
	if index < 0 or index >= SLOT_COUNT:
		return false
	selected_index = index
	return true

func swap() -> void:
	active_row = 1 - active_row

func select_row(row: int) -> bool:
	if row < 0 or row >= ROW_COUNT:
		return false
	active_row = row
	return true

func selected_tool() -> String:
	return _rows[active_row][selected_index]

func assign(row: int, index: int, id: String) -> bool:
	if row < 0 or row >= ROW_COUNT or index < 0 or index >= SLOT_COUNT or not NAMES.has(id):
		return false
	_rows[row][index] = id
	return true

func row_slots(row: int) -> Array:
	if row < 0 or row >= ROW_COUNT:
		return []
	return _rows[row].duplicate()

static func name_for(id: String) -> String:
	return NAMES.get(id, "알 수 없는 도구")

func save_layout(path: String = DEFAULT_PATH) -> bool:
	# Commit the new preferences only once a complete temporary file exists.
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"version": FORMAT_VERSION, "rows": _rows}))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return false
	var result := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))
	if result != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return false
	return true

func load_layout(path: String = DEFAULT_PATH) -> bool:
	# Missing, corrupted or unsupported preferences never replace usable slots.
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary or parsed.get("version") != FORMAT_VERSION:
		return false
	var rows: Variant = parsed.get("rows")
	if not rows is Array or rows.size() != ROW_COUNT:
		return false
	for row in rows:
		if not row is Array or row.size() != SLOT_COUNT:
			return false
		for id in row:
			if not id is String or not NAMES.has(id):
				return false
	_rows = rows.duplicate(true)
	return true
