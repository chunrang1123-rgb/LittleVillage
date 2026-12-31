extends RefCounted
## One golden squirrel per farm. The map owns proximity and interaction.
## Repeat visits never depend on a successful seed pickup at the nearby tree.

const FINAL_STAGE := 4
const MAX_DAY := 4_000_000
const DAYS_PER_SEASON := 28
const GIFT := {"moonroot_seed":1, "springbell_seed":1}
const INTRO := [
	"황금빛 꼬리가 휙! 다람쥐가 잣나무 뒤로 숨었어요.",
	"다람쥐가 가지에 앉아 고개를 갸웃합니다. 오늘은 달아나지 않네요.",
	"“또 왔구나! 네 발소리는 알아. 다음엔 내 비밀을 알려 줄게.”",
]

var stage := 0
var last_day := 0
var gift_claimed := false

func eligible(farm) -> bool:
	if gift_claimed or farm.day < 1 or farm.day > MAX_DAY or farm.day < last_day:
		return false
	if farm.minute_of_day < 360 or farm.minute_of_day >= 720:
		return false
	if farm.season_name() != "Autumn" or farm.weather_name() not in ["Clear", "Wind"]:
		return false
	# If the pouch was full, the fourth visit has already counted. Allow an
	# immediate retry of just the gift after making room.
	return last_day < farm.day or stage == FINAL_STAGE

func hint(farm) -> String:
	if gift_claimed:
		return "황금 다람쥐의 비밀 창고 · 산더덕은 가을에도 심을 수 있어요."
	if eligible(farm):
		if stage == FINAL_STAGE:
			return "황금 다람쥐가 맡아 둔 씨앗 꾸러미가 있어요."
		return ["잣나무 뒤에서 황금빛 꼬리가 보입니다.", "나뭇가지 위에 작은 손자국이 남아 있어요.", "익숙한 금빛 꼬리가 살랑입니다.", "다람쥐가 낙엽 쌓인 둔덕을 가리킵니다."][stage]
	if farm.day == last_day and stage < FINAL_STAGE:
		return "오늘은 이미 만났어요. 다음 맑거나 바람 부는 아침에 다시 들러요."
	return "가을의 맑거나 바람 부는 날, 아침 6시부터 정오 전까지 찾아오세요."

func encounter(farm) -> String:
	if not eligible(farm):
		return hint(farm)
	if stage < FINAL_STAGE:
		last_day = farm.day
		stage += 1
		if stage < FINAL_STAGE:
			return INTRO[stage-1]
	# All-or-nothing grant. Leave the friendship intact if either stack is full.
	if not farm._exchange({}, GIFT):
		return "“여기가 내 비밀 창고야! 자리를 비우고 오면 씨앗을 줄게.”"
	gift_claimed = true
	return "다람쥐가 낙엽 속 비밀 창고를 열었어요. 산더덕과 냉이 씨앗을 하나씩 받았습니다."

func snapshot() -> Dictionary:
	return {"stage":stage, "last_day":last_day, "gift_claimed":gift_claimed}

static func _whole(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= low and value <= high and floorf(float(value)) == float(value)

func restore(data: Variant, current_day: int) -> bool:
	if current_day < 1 or current_day > MAX_DAY or not data is Dictionary or data.size() != 3:
		return false
	if not _whole(data.get("stage"), 0, FINAL_STAGE) or not _whole(data.get("last_day"), 0, current_day) or not data.get("gift_claimed") is bool:
		return false
	var progress := int(data.stage)
	var visit := int(data.last_day)
	if (progress == 0) != (visit == 0) or (data.gift_claimed and progress != FINAL_STAGE):
		return false
	if visit > 0:
		# Trust can span years. Never require consecutive mornings, or infer
		# historical weather from a potentially rebalanced forecast.
		var season := floori(float(visit - 1) / DAYS_PER_SEASON) % 4
		if season != 2 or visit < 2 * DAYS_PER_SEASON + progress:
			return false
	stage = progress
	last_day = visit
	gift_claimed = data.gift_claimed
	return true
