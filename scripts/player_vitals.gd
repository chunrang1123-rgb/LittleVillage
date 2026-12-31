extends RefCounted
## Player pools are independent: work uses stamina, danger uses health, and
## special skills use mana. Only committed game transactions spend a pool.
const MAX_STAMINA := 100
const MAX_HEALTH := 30
const MAX_MANA := 40

var stamina: int = MAX_STAMINA:
	set(value):
		stamina = clampi(value, 0, MAX_STAMINA)
var health: int = MAX_HEALTH:
	set(value):
		health = clampi(value, 0, MAX_HEALTH)
var mana: int = MAX_MANA:
	set(value):
		mana = clampi(value, 0, MAX_MANA)

func can_spend(stamina_cost: int, mana_cost: int = 0) -> bool:
	return stamina_cost >= 0 and mana_cost >= 0 and stamina >= stamina_cost and mana >= mana_cost

func spend(stamina_cost: int, mana_cost: int = 0) -> bool:
	if not can_spend(stamina_cost, mana_cost):
		return false
	stamina -= stamina_cost
	mana -= mana_cost
	return true

func damage(amount: int) -> int:
	var actual := mini(health, maxi(0, amount))
	health -= actual
	return actual

func recover(stamina_amount: int, health_amount: int, mana_amount: int) -> void:
	# Bound increments before addition, including untrusted large integers.
	stamina += clampi(stamina_amount, 0, MAX_STAMINA - stamina)
	health += clampi(health_amount, 0, MAX_HEALTH - health)
	mana += clampi(mana_amount, 0, MAX_MANA - mana)

func refill() -> void:
	stamina = MAX_STAMINA
	health = MAX_HEALTH
	mana = MAX_MANA

func snapshot() -> Dictionary:
	return {"stamina":stamina, "health":health, "mana":mana}

func _valid(value: Variant, maximum: int) -> bool:
	if not (value is int or value is float):
		return false
	return is_finite(float(value)) and value >= 0 and value <= maximum and floorf(float(value)) == float(value)

func restore(data: Variant) -> bool:
	if not data is Dictionary or data.size() != 3 or not _valid(data.get("stamina"), MAX_STAMINA) or not _valid(data.get("health"), MAX_HEALTH) or not _valid(data.get("mana"), MAX_MANA):
		return false
	stamina = int(data.stamina)
	health = int(data.health)
	mana = int(data.mana)
	return true
