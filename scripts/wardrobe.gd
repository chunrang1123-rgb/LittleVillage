extends RefCounted
## Index within a slot is also the rural actor's stable sprite variant.
## Zero is original clothing. In the vanity layer -1 follows the gear.
const SLOTS:=["hat","top","pants","shoes","gloves","accessory"]
const LABELS:=["모자","윗옷","바지","신발","장갑","장신구"]
const START:=[3,3,3,3,7,3]
const ITEMS:=[
	[
		{"name":"밀짚모자","color":"d3a762"},
		{"name":"체크 두건","color":"bd4745"},
		{"name":"새벽 야구모자","color":"476c9c","price":440,"tools":["seed"]},
		{"name":"햇살 가리개","color":"ffe9b8","price":1200,"tools":["water","sickle"],"weather":"Clear"},
		{"name":"봄꽃 베레모","color":"f292a6","care":1},
		{"name":"눈꽃 귀달이모자","color":"48827e","tools":["axe","sapling"],"weather":"Snow"},
	],[
		{"name":"황토색 셔츠","color":"c68643"},
		{"name":"앵두 니트","color":"ba4551"},
		{"name":"들녘 작업 조끼","color":"50824e","price":860,"tools":["feed","collect"]},
		{"name":"개나리 우비","color":"ffbc32","price":1550,"tools":["hoe","axe","build"],"weather":"Rain"},
		{"name":"색동 저고리","color":"d4687a","care":1},
		{"name":"밤하늘 누빔옷","color":"35445b","tools":["feed","collect","compost"],"weather":"Snow"},
	],[
		{"name":"면바지","color":"556875"},
		{"name":"미색 주름바지","color":"f1e0b9"},
		{"name":"튼튼한 청바지","color":"355081","price":760,"tools":["sickle"]},
		{"name":"주머니 일바지","color":"717849","price":1800,"tools":["axe","sapling"]},
		{"name":"오디빛 한복바지","color":"8a354c","care":1},
		{"name":"눈밭 방한바지","color":"2c505e","speed":3,"weather":"Snow"},
	],[
		{"name":"농사 신발","color":"825749"},
		{"name":"빨간 운동화","color":"d7453c"},
		{"name":"쑥빛 고무신","color":"627b42","price":1150,"speed":5},
		{"name":"노란 장화","color":"e8b031","price":1680,"speed":10,"weather":"Rain"},
		{"name":"제비꽃 꽃신","color":"86568a","speed":7},
		{"name":"양털 눈장화","color":"69443a","speed":7,"weather":"Snow"},
	],[
		{"name":"맨손","color":"e9b688"},
		{"name":"흰 면장갑","color":"fff5de"},
		{"name":"초록 코팅장갑","color":"568653","tools":["hoe"]},
		{"name":"감귤 고무장갑","color":"eb8134","price":980,"tools":["water","fertilizer"]},
		{"name":"수놓은 꽃토시","color":"f29dad","care":2},
		{"name":"서리 벙어리장갑","color":"719dbe","tools":["hoe","sickle","build"],"weather":"Snow"},
	],[
		{"name":"장신구 없음","color":"d7c5a3"},
		{"name":"동그란 안경","color":"615349"},
		{"name":"가죽 공구띠","color":"93603b","price":2100,"tools":["build","mill"]},
		{"name":"쪽빛 목수건","color":"4984af","price":1220,"tools":["fertilizer","compost"]},
		{"name":"깨비 방울 노리개","color":"e9ad3d","care":2},
		{"name":"동백 목도리","color":"d83c49","tools":["seed","fertilizer","water"],"weather":"Snow"},
	]
]
const TOOL_NAMES:={"hoe":"밭갈이","seed":"파종","water":"물주기","sickle":"수확","feed":"먹이","collect":"축산물 수거","axe":"벌목","sapling":"묘목 심기","fertilizer":"시비","mill":"제분","compost":"퇴비","build":"건축"}
const WEATHER:={"Clear":"맑은 날","Rain":"비 오는 날","Snow":"눈 오는 날"}
const GIFT_HINTS:=["절기 음식을 선물로 받기","재배 단지에서 첫 수확","논에서 첫 벼 수확","감자옹심이 조리법 배우기","황금 다람쥐의 선물 받기","산도깨비 깨비의 선물 받기"]
var owned:=START.duplicate()
var gear:=[0,0,0,0,0,0]
var vanity:=[-1,-1,-1,-1,-1,-1]

static func valid(slot:int,v:int)->bool:
	return slot>=0 and slot<SLOTS.size() and v>=0 and v<ITEMS[slot].size()

func has(slot:int,v:int)->bool:
	return valid(slot,v) and (owned[slot] & (1<<v))!=0

func shown(slot:int)->int:
	return gear[slot] if vanity[slot]<0 else vanity[slot]

func look()->Dictionary:
	var outfit:={}
	for slot in SLOTS.size():
		var v:=shown(slot)
		if v>0:outfit[SLOTS[slot]]=v
	return outfit

func wear(slot:int,v:int,style:=false)->bool:
	if not has(slot,v):return false
	if style:
		vanity[slot]=-1 if gear[slot]==v else v
	else:
		gear[slot]=v
		vanity[slot]=-1
	return true

func earned(f,slot:int,v:int)->bool:
	return valid(slot,v) and not has(slot,v) and _milestone(f,slot,v)

# All conditions here refer to cumulative records. Never require a current
# season, a spent gift in the inventory, or this year's winter score.
static func _milestone(f,slot:int,v:int)->bool:
	if v==5:return f.winter_log.best[slot]>=f.winter_log.TARGET
	if v!=4:return false
	match slot:
		0:return f.letter.last_claim>0
		1:return f.enterprise.cycles>0
		2:return f.paddy.cuts>0
		3:return f.kitchen.learned("cook_ongsimi")
		4:return f.squirrel.gift_claimed
		5:return f.goblin.gift_claimed
	return false

func valid_rewards(letter,enterprise,paddy,kitchen,squirrel,goblin,winter)->bool:
	var staged:={"letter":letter,"enterprise":enterprise,"paddy":paddy,"kitchen":kitchen,"squirrel":squirrel,"goblin":goblin,"winter_log":winter}
	for s in SLOTS.size():
		for v in [4,5]:
			if has(s,v) and not _milestone(staged,s,v):return false
	return true

static func hint(f,slot:int,v:int)->String:
	if v==5:return "%s %d점 달성"%[f.winter_log.TITLES[slot],f.winter_log.TARGET]
	if v==4:return GIFT_HINTS[slot]
	return ""

func claim(f,slot:int,v:int)->bool:
	if f.wardrobe!=self or not earned(f,slot,v):return false
	owned[slot]|=1<<v
	return true

static func in_village(world)->bool:
	return world.state.frontier and world.regions!=null and world.regions.visible and world.regions.id=="village"

func buy(world,slot:int,v:int)->bool:
	if not valid(slot,v) or has(slot,v) or not in_village(world):return false
	var f=world.state
	var cost:int=ITEMS[slot][v].get("price",0)
	if f.wardrobe!=self or cost<=0 or f.coins<cost:return false
	f.coins-=cost
	owned[slot]|=1<<v
	return true

func discount(tool:String,weather:String)->int:
	for s in SLOTS.size():
		var item:Dictionary=ITEMS[s][gear[s]]
		if item.has("tools") and item.get("weather",weather)==weather and tool in item.tools:return 1
	return 0

func speed(weather:String)->float:
	var bonus:=0
	for s in SLOTS.size():
		var item:Dictionary=ITEMS[s][gear[s]]
		if item.get("weather",weather)==weather:bonus+=int(item.get("speed",0))
	return 1.0+0.01*mini(10,bonus)

func quality()->int:
	var bonus:=0
	for s in SLOTS.size():bonus+=int(ITEMS[s][gear[s]].get("care",0))
	return mini(5,bonus)

static func perk(slot:int,v:int)->String:
	var item:Dictionary=ITEMS[slot][v]
	var prefix:String=WEATHER[item.weather]+" · " if item.has("weather") else ""
	if item.has("speed"):return prefix+"도보 속도 +%d%%"%item.speed
	if item.has("care"):return "작물 돌봄 +%d점"%item.care
	if item.has("tools"):
		var names:=PackedStringArray()
		for tool in item.tools:names.append(TOOL_NAMES[tool])
		return prefix+"·".join(names)+" 기력 소모 −1"
	return "효과 없음" if v==0 else "멋내기 전용"

func snapshot()->Dictionary:
	if owned==START and gear==[0,0,0,0,0,0] and vanity==[-1,-1,-1,-1,-1,-1]:return {}
	return {"owned":owned.duplicate(),"gear":gear.duplicate(),"vanity":vanity.duplicate()}

func restore(data)->bool:
	if not data is Dictionary:return false
	if data.is_empty():
		owned=START.duplicate()
		gear.fill(0)
		vanity.fill(-1)
		return true
	if data.size()!=3:return false
	var clean:={}
	for key in ["owned","gear","vanity"]:
		if not data.get(key) is Array or data[key].size()!=SLOTS.size():return false
		clean[key]=[]
		for n in data[key]:
			if not (n is int or n is float) or not is_finite(n) or n< -1 or n>63 or n!=int(n):return false
			clean[key].append(int(n))
	for s in SLOTS.size():
		var mask:int=clean.owned[s]
		if mask<0 or (mask & START[s])!=START[s]:return false
		var g:int=clean.gear[s]
		var v:int=clean.vanity[s]
		if not valid(s,g) or (mask & (1<<g))==0:return false
		if v!=-1 and (not valid(s,v) or (mask & (1<<v))==0):return false
	owned=clean.owned
	gear=clean.gear
	vanity=clean.vanity
	return true
