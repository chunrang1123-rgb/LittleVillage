extends RefCounted
## Permanent profession mastery. Only a successful authoritative game-state
## transaction should award XP; previews, failed actions and UI must not.
## This model deliberately has no inventory, payout or presentation dependency.

const SKILL_IDS := ["farm", "ranch", "forest", "explore"]
const SKILL_NAMES := {
	"farm": "농업", "ranch": "축산업", "forest": "임업", "explore": "탐험"
}
const THRESHOLDS := [0, 20, 60, 120, 200]
const MAX_LEVEL := 5
const MAX_XP := 200

var _xp: Dictionary = {"farm": 0, "ranch": 0, "forest": 0, "explore": 0}

func record(skill: String, amount: int = 1) -> bool:
	if not _xp.has(skill) or amount <= 0:
		return false
	var current: int = _xp[skill]
	if current >= MAX_XP:
		return false
	# Bound the increment before addition, even if a broken caller gives a
	# very large amount. This prevents integer rollover.
	_xp[skill] = current + mini(amount, MAX_XP - current)
	return true

func xp(skill: String) -> int:
	return int(_xp.get(skill, 0))

func level(skill: String) -> int:
	if not _xp.has(skill):
		return 0
	var value := xp(skill)
	for index in range(THRESHOLDS.size() - 1, -1, -1):
		if value >= int(THRESHOLDS[index]):
			return index + 1
	return 1

## Absolute XP needed to reach the next level; zero for maxed/invalid skills.
func next_threshold(skill: String) -> int:
	var current := level(skill)
	return int(THRESHOLDS[current]) if current > 0 and current < MAX_LEVEL else 0

## Apply only to the principal item yield, not bonus/special/byproduct items.
func yield_bonus(skill: String) -> int:
	var mastery := level(skill)
	if mastery >= 5:
		return 2
	if mastery >= 3:
		return 1
	return 0

## Production duration multiplier, snapshotted at the time production begins.
func speed_multiplier(skill: String) -> float:
	var mastery := level(skill)
	if mastery >= 4:
		return 0.70
	if mastery >= 2:
		return 0.85
	return 1.0

func total_level() -> int:
	var total := 0
	for skill in SKILL_IDS:
		total += level(skill)
	return total

## Rank milestones describe overall development, without a one-time payout
## that could be duplicated by reloading old save data.
func rank_name() -> String:
	var total := total_level()
	if total >= 20:
		return "마을의 달인"
	if total >= 16:
		return "시골의 장인"
	if total >= 12:
		return "숙련된 개척자"
	if total >= 8:
		return "든든한 일꾼"
	return "새내기 개척자"

func snapshot() -> Dictionary:
	return _xp.duplicate()

## A save must contain exactly the four known skill counters. JSON int-like
## floats are accepted; malformed/extreme values cause no partial changes.
func restore(data: Variant) -> bool:
	if not data is Dictionary or data.size() != SKILL_IDS.size():
		return false
	var next: Dictionary = {}
	for skill in SKILL_IDS:
		if not data.has(skill):
			return false
		var value: Variant = data[skill]
		if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
			return false
		var numeric := float(value)
		if not is_finite(numeric) or numeric < 0.0 or numeric > float(MAX_XP) or floorf(numeric) != numeric:
			return false
		next[skill] = int(numeric)
	_xp = next
	return true
