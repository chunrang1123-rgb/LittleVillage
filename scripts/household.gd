extends RefCounted
## The four original beds and the first hen only. A successful action consumes
## one helper slot. Rejected exchanges and rain never cost money or time.
const WAGE:=65
const LIMIT:=4
const RESERVES:=[500,2000,5000]
const TASKS:=["달걀 줍기","사료 주기","수확하기","물 주기"]
const ALL:=15
const BAG:=1
const FEED:=2
const FENCE:=4
const BUDGET:=8
const SHORT:=16
const HEN:=12
const NONE:=-3
const HAND:=-2
const SPOUSE:=-1

var sow:=""
var sown:=0
var tomorrow:=-1
var family_on:=false
var hired:=false
var reserve:=500
var tasks:=ALL
var last_day:=0
var child_mask:=0
var watered:=0
var harvested:=0
var eggs:=0
var fed:=0
var paid:=0
var issues:=0

func set_family(f,on:bool)->String:
	if on and f.family.spouse<0:return "혼례를 올린 뒤에 함께할 수 있어요."
	family_on=on
	return "내일 아침부터 가족과 일을 나눠요." if on else "내일부터 가족은 아침에 쉬어요."

func toggle_task(i:int)->void:
	if i>=0 and i<TASKS.size():tasks^=1<<i

func toggle_seed(f)->String:
	if sow!="":
		sow=""
		return "다음 아침부터 빈자리는 남겨 둘게요."
	if f.CROPS[f.selected_crop].source!="shop":return "귀한 채집 씨앗은 직접 심어 주세요."
	sow=f.selected_crop
	return "%s 씨앗으로 처음 네 칸의 빈자리를 채워요. 마트에서 대신 사지는 않아요."%f.CROPS[sow].label

func seed_hint(f)->String:
	if sow=="":return ""
	if not f.can_plant(sow):return "%s 심는 철이 아니에요."%f.CROPS[sow].label
	if f.item_count(f.CROPS[sow].seed)==0:return "%s 씨앗이 떨어졌어요."%f.CROPS[sow].label
	return ""

func busy(f,i:int)->bool:
	return i>=0 and i<=1 and last_day==f.day and (child_mask & (1<<i))!=0

func _reset(day:int)->void:
	last_day=day
	child_mask=0
	sown=0
	watered=0
	harvested=0
	eggs=0
	fed=0
	paid=0
	issues=0

func manual(f,mask:int)->void:
	# F2 and F4 share the family's one daily action. A hired hand can
	# still have worked earlier in the day, so keep that day's receipt.
	if not f.frontier or mask==0:return
	if last_day!=f.day:_reset(f.day)
	child_mask|=mask

func completed()->int:
	return sown+watered+harvested+int(eggs>0)+fed

func summary()->String:
	if last_day==0:
		return "내일 아침부터 일을 나눠요." if family_on or hired else "아직 나눠 맡은 일이 없어요."
	if completed()==0:
		if child_mask!=0:return "오늘 가족과 함께 일했어요."
		return warning() if issues!=0 else "아침에 맡길 일이 없었어요. 품삯 0원"
	return "달걀 %d개 · 사료 %d개 · 수확 %d칸 · 파종 %d칸 · 물 %d칸 · 월말 품삯 %d원"%[eggs,fed,harvested,sown,watered,paid*WAGE]

func warning()->String:
	var notes:=PackedStringArray()
	if issues & BAG:notes.append("가방 가득")
	if issues & FEED:notes.append("사료 부족")
	if issues & FENCE:notes.append("철망 수리 필요")
	if issues & BUDGET:notes.append("생활비 보호")
	if issues & SHORT:notes.append("일손 부족")
	return " · ".join(notes)

func _workers(f)->Array:
	var slots:=[]
	if family_on and f.family.spouse>=0 and f.family.help_day<f.day:
		for i in f.family.children.size():
			if not f.party.busy(f,i) and f.day-f.family.children[i].born>=f.family.OLDER:
				slots.append(i)
		# Rotate between siblings. Young children only carry eggs or water.
		if f.day%2==0:slots.reverse()
		slots.append_array([SPOUSE,SPOUSE])
		for i in f.family.children.size():
			if i not in slots:continue
			if f.party.adult(f,i):slots.append(i)
			var kid:Dictionary=f.family.children[i]
			if kid.get("dol")=="rice" and f.day-kid.born>=f.family.APPRENTICE:slots.append(i)
	if hired:
		for j in LIMIT:slots.append(HAND)
	return slots

func _next(f,slots:Array,light:bool)->int:
	for id in slots:
		if id>=0 and not light and not f.party.adult(f,id):continue
		if id==HAND and f.coins-f.bills.wages-f.bills.arrears<reserve+WAGE:
			issues|=BUDGET
			return NONE
		return id
	issues|=SHORT
	return NONE

func _credit(f,slots:Array,id:int)->void:
	slots.erase(id)
	if id==HAND:
		f.bills.wages+=WAGE
		paid+=1
	else:
		if id>=0:child_mask|=1<<id
		f.family.help_day=f.day
		f.family.help_kind="chores"

func _hen(f,slots:Array)->void:
	if not f.animal_owned(HEN):return
	var spec:Dictionary=f.LIVESTOCK[HEN]
	if tasks&1 and f.animal_state(HEN)==f.CowState.READY:
		var picker:=_next(f,slots,true)
		if picker==NONE:return
		var count:int=spec["yield"]+int(f.barn_upgraded)+f.progress.yield_bonus("ranch")+f.career.bonus("ranch")+f.pathways.produce("ranch")+f.guardians.ranch_yield()
		if not f._exchange({},{spec.product:count,f.MANURE_ID:spec.manure}):
			issues|=BAG
			return
		f._housing_set_member(HEN,0,f.CowState.HUNGRY,0.0)
		eggs=count
		_credit(f,slots,picker)
	if tasks&2 and f.animal_state(HEN)==f.CowState.HUNGRY:
		if f.buildings.torn:
			issues|=FENCE
			return
		if f.item_count(f.FEED_ID)<spec.feed:
			issues|=FEED
			return
		var feeder:=_next(f,slots,false)
		if feeder==NONE or not f.remove_item(f.FEED_ID,spec.feed):return
		f._housing_set_member(HEN,0,f.CowState.PROCESSING,float(spec.seconds)*f.livestock_time())
		fed=1
		_credit(f,slots,feeder)

func plan_hunt(f,i:int)->String:
	if not busy(f,i) or not f.party.adult(f,i):return "오늘 일한 성인 자녀만 예약할 수 있어요."
	if tomorrow==i:
		tomorrow=-1
		return "내일 동행 약속을 취소했어요."
	tomorrow=i
	return "내일 아침부터 %s와 함께 떠나요. 한 번 더 누르면 취소해요."%f.family.children[i].name

func dawn(f)->void:
	if not f.frontier or last_day>=f.day:return
	# Pick tomorrow’s companion before the first chores are assigned.
	if tomorrow>=0:
		f.party.choose(f,tomorrow)
		tomorrow=-1
	if not (hired or family_on) or (tasks==0 and sow==""):
		_reset(0)
		return
	_reset(f.day)
	var slots:=_workers(f)
	_hen(f,slots)
	if tasks&4:
		for i in f.LEGACY_PLOT_COUNT:
			if f.crop_states[i]!=f.CropState.RIPE:continue
			var picker:=_next(f,slots,false)
			if picker==NONE:break
			f._apply_action(i,0,true)
			if f.crop_states[i]==f.CropState.RIPE:
				issues|=BAG
				continue
			harvested+=1
			_credit(f,slots,picker)
	if sow!="" and f.can_plant(sow):
		for i in f.LEGACY_PLOT_COUNT:
			if f.crop_states[i]!=f.CropState.EMPTY or not f.tilled[i]:continue
			if f.item_count(f.CROPS[sow].seed)==0:break
			var planter:=_next(f,slots,false)
			if planter==NONE:break
			if f._sow_plot(i,sow):
				sown+=1
				_credit(f,slots,planter)
	if tasks&8:
		# As with the F2 watering action the helpers bring their own well
		# buckets. Never refill or deplete the player's watering can.
		for i in f.LEGACY_PLOT_COUNT:
			if f.crop_states[i]!=f.CropState.PLANTED and not f.crop_needs_care(i):continue
			var carrier:=_next(f,slots,true)
			if carrier==NONE:break
			if f.crop_states[i]==f.CropState.PLANTED:f._initial_water(i)
			elif not f.crop_care.water(i,f.day):continue
			watered+=1
			_credit(f,slots,carrier)

func snapshot()->Dictionary:
	if sow=="" and not family_on and not hired and reserve==RESERVES[0] and tasks==ALL and last_day==0:return {}
	var data:={"family":family_on,"hired":hired,"reserve":reserve,"tasks":tasks,"last_day":last_day,
		"child_mask":child_mask,"watered":watered,"harvested":harvested,"eggs":eggs,"fed":fed,"paid":paid,"issues":issues}
	if tomorrow>=0:data["tomorrow"]=tomorrow
	if sow!="" or sown>0:
		data["sow"]=sow
		data["sown"]=sown
	return data

static func _whole(v:Variant,low:int,high:int)->bool:
	return (v is int or v is float) and is_finite(v) and v>=low and v<=high and floorf(v)==v

func restore(raw:Variant,day:int,family,crops:Dictionary)->bool:
	if not raw is Dictionary:return false
	if raw.is_empty():
		sow=""
		tomorrow=-1
		family_on=false
		hired=false
		reserve=RESERVES[0]
		tasks=ALL
		_reset(0)
		return true
	if raw.has("sow"):
		if not raw.sow is String or not _whole(raw.get("sown"),0,4):return false
		if raw.sow!="" and (not raw.sow in crops or crops[raw.sow].source!="shop"):return false
	if raw.size()!=12+int(raw.has("tomorrow"))+2*int(raw.has("sow")) or not raw.get("family") is bool or not raw.get("hired") is bool:return false
	if raw.family and family.spouse<0:return false
	if not _whole(raw.get("reserve"),0,5000) or int(raw.reserve) not in RESERVES:return false
	var caps:={"tasks":ALL,"last_day":day,"child_mask":3,"watered":4,"harvested":4,"eggs":32,"fed":1,"paid":LIMIT,"issues":31}
	for key in caps:
		if not _whole(raw.get(key),0,caps[key]):return false
	var total:int=int(raw.get("sown",0))+int(raw.watered)+int(raw.harvested)+int(raw.eggs>0)+int(raw.fed)
	if raw.last_day==0 and (total>0 or raw.child_mask!=0 or raw.issues!=0):return false
	if raw.paid>total or raw.eggs==1:return false
	var helpers:=0
	var free_limit:=2
	for i in 2:
		if not (int(raw.child_mask)&(1<<i)):continue
		if i>=family.children.size():return false
		var age:int=int(raw.last_day)-int(family.children[i].born)
		if age<family.OLDER:return false
		helpers+=1
		free_limit+=2 if age>=family.ADULT else 1
		var kid:Dictionary=family.children[i]
		if age>=family.APPRENTICE and kid.get("dol")=="rice" and kid.dol_day<=raw.last_day:free_limit+=1
	var free:=total-int(raw.paid)
	if free>0 or helpers>0:
		if family.spouse<0 or family.help_day!=raw.last_day:return false
		if (free>0)!=(family.help_kind=="chores"):return false
		if free>free_limit or (free>0 and free<helpers):return false
	if raw.has("tomorrow"):
		if not _whole(raw.tomorrow,0,1) or raw.last_day!=day:return false
		var i:=int(raw.tomorrow)
		if not (int(raw.child_mask)&(1<<i)) or family.children[i].born+family.ADULT>day:return false
	tomorrow=int(raw.get("tomorrow",-1))
	sow=raw.get("sow","")
	sown=int(raw.get("sown",0))
	family_on=raw.family
	hired=raw.hired
	reserve=int(raw.reserve)
	tasks=int(raw.tasks)
	last_day=int(raw.last_day)
	child_mask=int(raw.child_mask)
	watered=int(raw.watered)
	harvested=int(raw.harvested)
	eggs=int(raw.eggs)
	fed=int(raw.fed)
	paid=int(raw.paid)
	issues=int(raw.issues)
	return true
