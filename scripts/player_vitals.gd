extends RefCounted
## Player pools are independent: work uses stamina, danger uses health, and
## special skills use mana. Only committed game transactions spend a pool.
const MAX_STAMINA := 100
const MAX_HEALTH := 30
const MAX_MANA := 40

var max_stamina:=MAX_STAMINA
var max_health:=MAX_HEALTH
var max_mana:=MAX_MANA

# Limits come from validated class experience, never from save-file cap values.
func apply_level(level:int)->void:
	var steps:=clampi(level-1,0,60)
	max_stamina=MAX_STAMINA+steps*3
	max_health=MAX_HEALTH+steps*2
	max_mana=MAX_MANA+steps*2

var stamina: int = max_stamina:
	set(value):
		stamina = clampi(value, 0, max_stamina)
var health: int = max_health:
	set(value):
		health = clampi(value, 0, max_health)
var mana: int = max_mana:
	set(value):
		mana = clampi(value, 0, max_mana)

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
	stamina += clampi(stamina_amount, 0, max_stamina - stamina)
	health += clampi(health_amount, 0, max_health - health)
	mana += clampi(mana_amount, 0, max_mana - mana)

func refill() -> void:
	stamina = max_stamina
	health = max_health
	mana = max_mana

func snapshot() -> Dictionary:
	return {"stamina":stamina, "health":health, "mana":mana}

func _valid(value: Variant, maximum: int) -> bool:
	if not (value is int or value is float):
		return false
	return is_finite(float(value)) and value >= 0 and value <= maximum and floorf(float(value)) == float(value)

func restore(data: Variant) -> bool:
	if not data is Dictionary or data.size() != 3 or not _valid(data.get("stamina"), max_stamina) or not _valid(data.get("health"), max_health) or not _valid(data.get("mana"), max_mana):
		return false
	stamina = int(data.stamina)
	health = int(data.health)
	mana = int(data.mana)
	return true
