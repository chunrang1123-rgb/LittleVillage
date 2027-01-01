extends RefCounted
## A voluntary breakfast, separate from cooking commissions and sale stock.
const GARDEN:=["carrot","potato","onion","tomato","cucumber","corn","springbell","honeybean","ember_pumpkin","frostleaf","zucchini","lettuce","pepper"]
const RESTORE:=[32,8,6]

static func available(f)->Array:
	var result:=[]
	for id in GARDEN:
		if id in f.CROPS and f.item_count(id)>0:result.append(id)
	return result

static func reason(f,id:String)->String:
	if not f.frontier:return "텃밭이 있는 농장에서 차릴 수 있어요."
	if f.table_day==f.day:return "오늘 밥상은 잘 먹었어요. 내일 또 차려요."
	if not id in available(f) or f.item_count("egg")<1:return "달걀 한 알과 텃밭 채소 한 개를 준비해 주세요."
	var v=f.vitals
	if v.stamina==v.max_stamina and v.health==v.max_health and v.mana==v.max_mana:
		return "지금은 든든해요. 일하고 돌아와서 먹어요."
	return ""

static func eat(f,id:String)->String:
	var blocked:=reason(f,id)
	if not blocked.is_empty():return blocked
	if not f._exchange({"egg":1,id:1},{}):return "재료를 다시 확인해 주세요."
	f.table_day=f.day
	f.vitals.recover(RESTORE[0],RESTORE[1],RESTORE[2])
	return "달걀과 %s 한 상  ·  잘 먹었습니다!"%f.CROPS[id].label
