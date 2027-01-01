extends RefCounted
## Durable practice across seasons, independently capped per class and day.
const IDS:=["farm","ranch","forest","mine","hunt","water"]
const TITLES:=["농업","축산업","임업","채광","사냥","물생활"]
const MASTERS:=["농사 달인","목장 달인","산림 달인","광부 달인","사냥 달인","물생활 달인"]
const ART:=[["market_life",8],["supplies",4],["implements",3],["mine_props",1],["spirits",0],["fishes",4]]
const SKILLS:=["튼실한 수확","정성 어린 돌봄","목재 선별","광맥 읽기","약점 포착","물살 읽기"]
const JOBS:=["밭일 · 만식과 미경의 일손","먹이 주기 · 태경의 목장","표고와 산나물 · 순덕의 산","광맥 채굴 · 산지기의 광산","산과 광산의 전투에서 승리","물고기 잡기 · 잠수 후 귀환"]
const THRESHOLDS:=[0,20,60,120,200]
const DAILY:=2
const DAY_TOTAL:=3
const MASTERY:=200
const STEP:=20
const Practice=preload("res://scripts/practice_ledger.gd")
var practice:=Practice.new()
var challenge_days:int:
	get:return practice.days

func note_challenge(day:int)->void:
	practice.note(day)

func valid_practice(jobs,coop,sports,winter)->bool:
	return practice.spent()==0 or practice.tally(jobs,coop,sports,winter).left>=0

var records:Dictionary={}
func _init()->void:
	for id in IDS: records[id]=[0,0,0]

func xp(id:String)->int:
	return records[id][0] if records.has(id) else 0

func today(id:String,day:int)->int:
	return records[id][2] if records.has(id) and records[id][1]==day else 0

func total()->int:
	var n:=0
	for id in IDS: n+=xp(id)
	return n

func level()->int:
	return 1+floori(total()/float(STEP))

func rank(id:String)->int:
	var n:=0
	for threshold in THRESHOLDS:
		if xp(id)>=threshold: n+=1
	return n

func bonus(id:String)->int:
	return maxi(0,rank(id)-2)+int(id in IDS and id in practice.tracks)

func daily_left(day:int)->int:
	var left:=DAY_TOTAL
	for job in IDS:left-=today(job,day)
	return maxi(0,left)

func train(id:String,amount:int,day:int)->int:
	if amount<=0 or day<1 or not records.has(id) or records[id][1]>day: return 0
	var old:=today(id,day)
	var earned:=mini(DAILY-old,mini(MASTERY-xp(id),mini(amount,daily_left(day))))
	if earned<=0: return 0
	records[id]=[xp(id)+earned,day,old+earned]
	return earned

func snapshot()->Dictionary:
	var result:=records.duplicate(true)
	if not practice.empty():result["practice"]=practice.snapshot()
	return result

func restore(data:Variant,day:int)->bool:
	if not data is Dictionary or data.size()!=IDS.size()+int(data.has("practice")): return false
	var checked:={}
	for id in IDS:
		var row:Variant=data.get(id)
		if not row is Array or row.size()!=3: return false
		for v in row:
			if not (v is int or v is float) or not is_finite(v) or v<0 or floorf(v)!=v: return false
		if row[0]>MASTERY or row[1]>day or row[2]>DAILY or row[2]>row[0]: return false
		if row[0]==0:
			if row[1]!=0 or row[2]!=0: return false
		elif row[1]<1 or row[2]<1 or row[0]>(row[1]-1)*DAILY+row[2]: return false
		checked[id]=[int(row[0]),int(row[1]),int(row[2])]
	var ledger:=Practice.new()
	if data.has("practice") and not ledger.restore(data.practice,day,checked):return false
	practice=ledger
	records=checked
	return true
