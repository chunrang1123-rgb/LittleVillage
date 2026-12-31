extends RefCounted
## Occupational XP is owned by HomesteadProgress. These records add hands-on
## practice, a lesson, a favourite meal and a memorable event per occupation.
const Kitchen = preload("res://scripts/seasonal_kitchen.gd")
const INFO := {
	"farm":{"title":"농사 손길","skill":"밭일 요령","job":"밭일","food":"cook_carrot_omelette","teacher":"농부 만식"},
	"ranch":{"title":"교감","skill":"다정한 손","job":"가축 돌봄","food":"cook_corn_milk_porridge","teacher":"사료 담당 태경"},
	"forest":{"title":"산림 감각","skill":"옹이 읽기","job":"임업","food":"cook_shiitake_rice","teacher":"약초꾼 순덕"},
	"explore":{"title":"집중력","skill":"길눈","job":"채집·채광","food":"cook_trout_grill","teacher":"집배원 현우"},
}
const LIMIT := 8
var _practice := {"farm":0,"ranch":0,"forest":0,"explore":0}
var _lessons:Array[String]=[]
var _tasted:Array[String]=[]
var _memories:Array[String]=[]
var active := ""

func learned(id:String)->bool:
	return id in _lessons

func remembered(id:String)->bool:
	return id in _memories

func remember(id:String)->bool:
	if not INFO.has(id) or remembered(id): return false
	_memories.append(id)
	return true

func points(id:String,progress)->int:
	if not INFO.has(id): return 0
	var base:=int(progress.level(id))+floori(float(_practice[id])/4.0)
	return mini(10,base+int(learned(id))+int(id in _tasted)+int(remembered(id)))

func record(id:String,count:=1)->void:
	if count<=0 or not INFO.has(id): return
	_practice[id]=mini(LIMIT,int(_practice[id])+mini(count,LIMIT))

func lesson(id:String)->String:
	if not INFO.has(id): return "여기서 배울 수 있는 일이 없어요."
	if learned(id): return "이미 배운 요령이에요."
	_lessons.append(id)
	return "%s에게 배웠어요 · %s +1" % [INFO[id].teacher,INFO[id].title]

func taste(food_id:String)->String:
	for id in INFO:
		if INFO[id].food==food_id and not id in _tasted:
			_tasted.append(id)
			return " · %s +1" % INFO[id].title
	return ""

func toggle(id:String,progress)->String:
	if not INFO.has(id): return "알 수 없는 생활 기술입니다."
	if active==id:
		active=""
		return "%s 사용을 멈췄어요." % INFO[id].skill
	if points(id,progress)<2: return "%s 2부터 사용할 수 있어요." % INFO[id].title
	active=id
	return "%s 사용 중 · %s" % [INFO[id].skill,_effect(id,progress)]

func _discount(id:String,progress)->int:
	var value:=points(id,progress)
	return 3 if value>=7 else (2 if value>=4 else (1 if value>=2 else 0))

func _effect(id:String,progress)->String:
	return "%s 기력 최대 %d 절약" % [INFO[id].job,maxi(1,_discount(id,progress))]

func cost(id:String,base:int,progress)->int:
	# Preserve existing free actions, never discount a paid action below 1.
	if id!=active or id.is_empty() or base<=1: return maxi(0,base)
	return maxi(1,base-_discount(id,progress))

func rows(farm)->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	for id in INFO:
		var row:Dictionary=INFO[id]
		var value:=points(id,farm.progress)
		var count:int=_practice[id]
		var practice:="일손 8회 완료" if count==LIMIT else "일손 %d/%d회" % [count,4 if count<4 else LIMIT]
		result.append({"id":id,"title":row.title,"value":value,
			"detail":"%s · 숙련 %d단계" % [practice,farm.progress.level(id)],
			"skill":row.skill,"effect":_effect(id,farm.progress),
			"requirement":"사용 중" if active==id else ("사용 가능" if value>=2 else "능력 2부터 사용"),
			"food":Kitchen.RECIPES[row.food].label,"teacher":row.teacher,
			"lesson":learned(id),"tasted":id in _tasted,"memory":remembered(id),
			"active":active==id,"unlocked":value>=2})
	return result

func empty()->bool:
	return _lessons.is_empty() and _tasted.is_empty() and _memories.is_empty() and active=="" and _practice.values().max()==0

func snapshot()->Dictionary:
	var data:={"practice":_practice.duplicate(),"lessons":_lessons.duplicate(),"tasted":_tasted.duplicate(),"active":active}
	if not _memories.is_empty(): data.memories=_memories.duplicate()
	return data

func restore(data:Variant,progress)->bool:
	if not data is Dictionary or not data.get("practice") is Dictionary: return false
	if data.size()!=4+int(data.has("memories")): return false
	if data.practice.size()!=INFO.size() or not data.get("active") is String: return false
	var counters:Dictionary={}
	for id in INFO:
		var n:Variant=data.practice.get(id)
		if not (n is int or n is float) or not is_finite(n) or n<0 or n>LIMIT or floorf(n)!=n: return false
		counters[id]=int(n)
	var flags:={"lessons":[],"tasted":[],"memories":[]}
	for field in flags:
		if field=="memories" and not data.has(field): continue
		if not data.get(field) is Array or data[field].size()>INFO.size(): return false
		for id in data[field]:
			if not id is String or not INFO.has(id) or id in flags[field]: return false
			flags[field].append(id)
	var selected:String=data.active
	if not selected.is_empty():
		if not INFO.has(selected): return false
		if progress.level(selected)<2 and counters[selected]<4 and selected not in flags.lessons and selected not in flags.tasted and selected not in flags.memories: return false
	_practice=counters
	_lessons.assign(flags.lessons)
	_tasted.assign(flags.tasted)
	_memories.assign(flags.memories)
	active=selected
	return true
