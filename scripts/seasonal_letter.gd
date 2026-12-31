extends RefCounted
## The calendar uses absolute lifestyle days, from waking to the next sleep.
## Reading a call never consumes its gift or marks a recipe as cooked.
const Light = preload("res://scripts/seasonal_light.gd")
const MAX_DAY := 4_000_000
const CALLS := {
	14: {
		"item":"cook_naengi_pancake", "label":"냉이전",
		"body":"얘야, 오늘이 춘분이란다. 밭둑에서 갓 캔 냉이로 네가 좋아하는 전을 부쳤어.",
	},
	42: {
		"item":"cook_potato_pancake", "label":"감자전",
		"body":"하지라 해가 참 길지? 그래도 밥때는 지켜야지. 햇감자를 갈아 전을 부쳐 놨다.",
	},
	70: {
		"item":"cook_buckwheat_pancake", "label":"메밀전",
		"body":"벌써 추분이구나. 같이 걷던 메밀꽃 핀 고갯길 기억나니? 그 밭에서 난 메밀이란다.",
	},
	98: {
		"item":"redbean_porridge", "label":"동지팥죽",
		"body":"오늘은 밤이 가장 긴 동지란다. 네 몫의 팥죽엔 새알심을 하나 더 넣었어.",
	},
}

var last_claim: int = 0

func details(farm) -> Dictionary:
	var day: int = farm.day
	if day < 1 or day > MAX_DAY:
		return {}
	var date := Light.year_day(day)
	if not CALLS.has(date):
		return {}
	var call_data: Dictionary = CALLS[date]
	return {
		"author":"할머니",
		"title":"%s · %s" % [Light.term(day),call_data.label],
		"body":call_data.body,
		"item":call_data.item,
		"label":call_data.label,
		"claimed":day <= last_claim,
	}

func claim(farm) -> String:
	var letter := details(farm)
	if letter.is_empty():
		return "오늘은 할머니가 보내신 음식이 없어요."
	if letter.claimed:
		return "오늘 선물은 이미 받았어요."
	if not farm.add_item(letter.item,1):
		return "보관함에 자리를 비우고 오늘 안에 다시 받아 주세요."
	last_claim = farm.day
	return "할머니가 보내신 %s 한 접시를 받았어요." % letter.label if letter.item != "redbean_porridge" else "할머니가 보내신 동지팥죽 한 그릇을 받았어요."

func snapshot() -> int:
	return last_claim

func restore(raw: Variant, current_day: int) -> bool:
	if current_day < 1 or current_day > MAX_DAY or not (raw is int or raw is float):
		return false
	if not is_finite(float(raw)) or floorf(float(raw)) != float(raw) or raw < 0 or raw > current_day:
		return false
	var day := int(raw)
	if day > 0 and not CALLS.has(Light.year_day(day)):
		return false
	last_claim = day
	return true
