extends RefCounted
## Original baby spirits. Only committed activities grant growth and trial credit.
const IDS := ["cheongryong","baekho","jujak","hyeonmu"]
const SPECS := {
	"cheongryong":{"name":"청룡","role":"낚시","color":"#70c9ac","description":"계곡의 물결과 물고기 기척을 읽는 동쪽 수호신.","trial":"서로 다른 날 3번 물고기 낚기","activity":"물고기 낚기"},
	"baekho":{"name":"백호","role":"전투","color":"#e9e3d4","description":"광산의 어둠을 함께 헤쳐 나가는 서쪽 수호신.","trial":"서로 다른 날 3번 광산 수호자 격파","activity":"광산 수호자 격파"},
	"jujak":{"name":"주작","role":"축산","color":"#e7a063","description":"따뜻한 기운으로 가축을 보살피는 남쪽 수호신.","trial":"서로 다른 날 3번 가축 생산품 수집","activity":"가축 생산품 수집"},
	"hyeonmu":{"name":"현무","role":"농사","color":"#90aac1","description":"텃밭의 흙과 씨앗에 생기를 나누는 북쪽 수호신.","trial":"서로 다른 날 3번 작물 수확","activity":"작물 수확"},
}
const MAX_DAY := 4_000_000
const JUVENILE_XP := 6
const ADULT_XP := 18
const TRIAL_DAYS := 3
const DAILY_CARE := 2
const DAILY_ACTIVITY := 1
# The original farm format is still supported. Modern farms set this to
# the second spring, without invalidating any already-hatched spirits.
var first_spring := 1
var starter := ""
var active := ""
var _pets: Dictionary = {}
var _trials: Dictionary = {}

func has_pet(id: String) -> bool:
	return _pets.has(id)

func stage(id: String) -> int:
	if not has_pet(id):
		return -1
	var value := xp(id)
	return 2 if value >= ADULT_XP else (1 if value >= JUVENILE_XP else 0)

func stage_name(id: String) -> String:
	var value := stage(id)
	return ["아기", "성장기", "성체"][value] if value >= 0 else "미획득"

func xp(id: String) -> int:
	return int(_pets[id].xp) if has_pet(id) else 0

func next_xp(id: String) -> int:
	var tier := stage(id)
	return JUVENILE_XP if tier == 0 else (ADULT_XP if tier == 1 else 0)

func available(day: int) -> bool:
	return not starter.is_empty() or day >= first_spring

func choose(id: String, day: int = 1) -> bool:
	if not starter.is_empty() or not SPECS.has(id) or day < first_spring or day > MAX_DAY:
		return false
	starter = id
	_hatch(id, day)
	active = id
	return true

func _hatch(id: String, day: int) -> void:
	_pets[id] = {"born":day,"xp":0,"care_day":0,"activity_day":0}

func activate(id: String) -> bool:
	if not has_pet(id):
		return false
	active = id
	return true

func can_care(day: int) -> bool:
	if not has_pet(active):
		return false
	var pet: Dictionary = _pets[active]
	return day >= int(pet.born) and day <= MAX_DAY and day > int(pet.care_day)

func care(day: int) -> String:
	if not available(day):
		return "두 번째 봄에 마당에서 새 친구를 만날 수 있어요."
	if not has_pet(active):
		return "마당에서 P를 눌러 아기 사방신을 만나 보세요."
	if not can_care(day):
		return "오늘은 이미 %s의 머리를 쓰다듬었어요." % SPECS[active].name
	var pet: Dictionary = _pets[active]
	pet.care_day = day
	var before := stage(active)
	var prior := xp(active)
	_gain(active, DAILY_CARE)
	var message := "%s의 머리를 쓰다듬고 마음을 나누었어요." % SPECS[active].name
	if stage(active) > before:
		message += " · %s로 성장!" % stage_name(active)
	elif xp(active) > prior:
		message += " · 성장 %d/%d" % [xp(active),next_xp(active)]
	return message

func _gain(id: String, amount: int) -> void:
	_pets[id].xp = mini(ADULT_XP,xp(id)+amount)

func trial_text(id: String) -> String:
	if not SPECS.has(id):
		return ""
	if has_pet(id):
		return "%s · %s" % [stage_name(id),"가호를 받는 중" if active == id else "휴식 중"]
	if not _trials.has(id):
		return "수호석에서 시련 받기 · %s" % SPECS[id].trial
	var count: int = _trials[id].days.size()
	return "%s · %d/%d일" % [SPECS[id].activity,count,TRIAL_DAYS] if count < TRIAL_DAYS else "시련 완료 · 수호석에서 아기 수호신 만나기"

func trial(id: String, farm) -> String:
	if not SPECS.has(id):
		return "알 수 없는 수호석이에요."
	var day: int = farm.day
	if day < 1 or day > MAX_DAY or not available(day):
		return "지금은 수호석의 소리를 들을 수 없어요."
	if starter.is_empty():
		return "먼저 나와 함께 성장할 첫 수호신을 선택하세요."
	if has_pet(id):
		activate(id)
		return "%s의 가호를 받아요. %s" % [SPECS[id].name,stage_name(id)]
	if not _trials.has(id):
		_trials[id] = {"start":day,"days":[]}
		return "“%s의 기운을 느껴 보렴.” %s. 시련을 마치면 다시 이곳으로 오세요." % [SPECS[id].name,SPECS[id].trial]
	var log: Dictionary = _trials[id]
	if log.days.size() < TRIAL_DAYS or day < int(log.days.back()):
		return "%s의 시련 · %s · %d/%d일" % [SPECS[id].name,SPECS[id].activity,log.days.size(),TRIAL_DAYS]
	_trials.erase(id)
	_hatch(id,day)
	return "아기 %s의 탄생을 축하해요. P로 가호를 선택하세요." % SPECS[id].name

func record(id: String, day: int) -> String:
	if starter.is_empty() or not SPECS.has(id) or day < 1 or day > MAX_DAY:
		return ""
	var notes := PackedStringArray()
	if _trials.has(id):
		var log: Dictionary = _trials[id]
		if day >= int(log.start) and log.days.size() < TRIAL_DAYS and (log.days.is_empty() or day > int(log.days.back())):
			log.days.append(day)
			notes.append("%s 시련 %d/%d일" % [SPECS[id].name,log.days.size(),TRIAL_DAYS])
	if active == id and has_pet(id):
		var pet: Dictionary = _pets[id]
		if day >= int(pet.born) and day > int(pet.activity_day):
			pet.activity_day = day
			var before := stage(id)
			var prior := xp(id)
			_gain(id, DAILY_ACTIVITY)
			if stage(id) > before:
				notes.append("%s %s로 성장!" % [SPECS[id].name,stage_name(id)])
			elif xp(id) > prior:
				notes.append("%s 성장 +1" % SPECS[id].name)
	return " · ".join(notes)

func pet_count() -> int:
	return _pets.size()

func bonus(id: String) -> int:
	return stage(id) + 1 if active == id and has_pet(id) else 0

func farming_yield() -> int:
	return maxi(0,bonus("hyeonmu")-1)

func ranch_yield() -> int:
	return maxi(0,bonus("jujak")-1)

func work_discount(tool: String, is_crop: bool, is_animal: bool) -> int:
	if is_crop and bonus("hyeonmu") > 0 and tool in ["hoe","seed","water","sickle","fertilizer"]:
		return 1
	if is_animal and bonus("jujak") > 0 and tool in ["feed","collect"]:
		return 1
	return 0

func fishing_chance() -> int:
	return 5*bonus("cheongryong")

func rare_weight_extra() -> int:
	return bonus("cheongryong")

func attack_bonus() -> int:
	return bonus("baekho")

func ability_text(id: String) -> String:
	var tier := maxi(0,stage(id))
	match id:
		"cheongryong": return "낚시 보정 +%d%% · 희귀 어종 가중치 +%d배" % [5*(tier+1),tier+1]
		"baekho": return "광산 전투 공격력 +%d" % (tier+1)
		"jujak": return "먹이·수집 기력 -1%s" % (" · 주요 생산품 +%d" % tier if tier > 0 else "")
		"hyeonmu": return "농사 기력 -1%s" % (" · 작물 수확량 +%d" % tier if tier > 0 else "")
	return ""

func snapshot() -> Dictionary:
	return {"starter":starter,"active":active,"pets":_pets.duplicate(true),"trials":_trials.duplicate(true)}

static func _whole(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= low and value <= high and floorf(float(value)) == float(value)

func restore(data: Variant, day: int) -> bool:
	if not data is Dictionary or data.size() != 4 or not _whole(day,1,MAX_DAY):
		return false
	if not data.get("starter") is String or not data.get("active") is String or not data.get("pets") is Dictionary or not data.get("trials") is Dictionary:
		return false
	if not SPECS.has(data.starter) or not data.pets.has(data.starter) or not data.pets.has(data.active):
		return false
	if data.pets.size()+data.trials.size() > IDS.size():
		return false
	var first: Variant = data.pets[data.starter]
	if not first is Dictionary or not _whole(first.get("born"),1,day):
		return false
	var first_day := int(first.born)
	var next_pets := {}
	var next_trials := {}
	for id in data.pets:
		if not SPECS.has(id) or data.trials.has(id):
			return false
		var entry: Variant = data.pets[id]
		if not entry is Dictionary or entry.size() != 4 or not _whole(entry.get("born"),first_day,day) or not _whole(entry.get("xp"),0,ADULT_XP):
			return false
		var born := int(entry.born)
		for key in ["care_day","activity_day"]:
			if not _whole(entry.get(key),0,day) or (int(entry[key]) != 0 and int(entry[key]) < born):
				return false
		var care_days := 0 if int(entry.care_day) == 0 else int(entry.care_day)-born+1
		var work_days := 0 if int(entry.activity_day) == 0 else int(entry.activity_day)-born+1
		if int(entry.xp) > care_days*DAILY_CARE + work_days*DAILY_ACTIVITY:
			return false
		if id != data.starter and born < first_day+TRIAL_DAYS-1:
			return false
		next_pets[id] = {"born":born,"xp":int(entry.xp),"care_day":int(entry.care_day),"activity_day":int(entry.activity_day)}
	for id in data.trials:
		if not SPECS.has(id):
			return false
		var entry: Variant = data.trials[id]
		if not entry is Dictionary or entry.size() != 2 or not _whole(entry.get("start"),first_day,day) or not entry.get("days") is Array or entry.days.size() > TRIAL_DAYS:
			return false
		var days: Array[int] = []
		var prior := int(entry.start)-1
		for d in entry.days:
			if not _whole(d,prior+1,day):
				return false
			days.append(int(d))
			prior = int(d)
		next_trials[id] = {"start":int(entry.start),"days":days}
	starter = data.starter
	active = data.active
	_pets = next_pets
	_trials = next_trials
	return true
