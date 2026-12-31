extends RefCounted
## Travel preferences and owned mount. The farm applies movement through its
## existing collision map; getting on or off never changes the player's position.
const WALK := 86.0
const RUN := 144.0
const TROT := 198.0
const GALLOP := 248.0
var owned := false
var mounted := false
var running := false

func unlock() -> bool:
	if owned:
		return false
	owned = true
	return true

func toggle_run() -> bool:
	running = not running
	return running

func toggle_mount() -> String:
	if not owned:
		mounted = false
		return "축사를 보강한 뒤 목장에서 조랑말을 만나 보세요."
	mounted = not mounted
	return "조랑말에 올라탔어요! Shift 달리기 · Z 속도 전환" if mounted else "조랑말에서 내렸어요."

func dismount() -> void:
	mounted = false

func speed(shift_held: bool) -> float:
	var fast := running or shift_held
	if mounted and owned:
		return GALLOP if fast else TROT
	return RUN if fast else WALK

func animation_rate(shift_held: bool) -> float:
	var fast := running or shift_held
	if mounted and owned:
		return 19.0 if fast else 14.0
	return 16.0 if fast else 12.0

func snapshot() -> bool:
	return owned

func restore(value: Variant) -> bool:
	if not value is bool:
		return false
	owned = value
	mounted = false
	running = false
	return true
