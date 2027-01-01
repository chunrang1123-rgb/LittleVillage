extends RefCounted
## Day stamps survive sleep, late visits and year boundaries. An unopened
## batch never ages backwards. Decanting starts two independent clocks.
const YEAR:=112
const NAMES:=["밭 인삼","산양삼","된장","간장","고추장","당근주"]
const INGREDIENTS:=["","","honeybean","","pepper","carrot"]
const LABELS:=["인삼밭","산자락","풋콩","메주","풋고추","당근"]
const NEED:=[0,0,2,0,2,2]
const COST:=[310,580,90,0,120,140]
const FIRST:=[448,784,112,112,112,224]
const PEAK:=[672,1120,336,560,336,560]
const PRICE:=[4800,10700,840,780,1520,1780]
const FINE:=[9700,26400,2410,3270,3650,4750]
const KEEP:=["해가림 손질","낙엽 덮기","장독 닦기","간장독 살피기","고추장독 닦기","숙성고 정리"]
const START:=["해가림 밭에 모종 심기","숲 그늘에 씨앗 심기","콩으로 메주 쑤기","","고추 말려 장 담그기","당근주 담그기"]
const DORMANT:=["봄에 심어 4년 뒤 수확 · 6년근 보너스","가을에 파종 · 7년부터 수확, 10년에 최고가","메주를 띄워 소금물에 담근 뒤 장을 갈라요.","된장과 함께 갈라낸 간장을 묵혀요.","풋고추를 익혀 말리고 메줏가루와 버무려요.","농장에서 기른 당근에 담금 재료를 더해요."]
var start:=[0,0,0,0,0,0]
var split:=0
var brine:=0
var last:=[0,0,0,0,0,0]
var care:=[0,0,0,0,0,0]
var pantry:=[0,0,0,0,0,0]
var values:=[0,0,0,0,0,0]
var record:=[0,0,0,0,0,0]
var count:=[0,0,0,0,0,0]

func age(f,i:int)->int:return f.day-start[i] if start[i]>0 else 0
func active(i:int)->bool:return start[i]>0
func phase(i:int)->String:
	if not active(i):return "빈 밭" if i<2 else "빈 독"
	if i==2 and not split:return "메주 띄우기" if not brine else "장 담그기"
	return "뿌리 키우기" if i<2 else "숙성 중"

func target(i:int)->int:
	if i==2 and not split:return 14 if not brine else 28
	return FIRST[i]

func ready(f,i:int)->bool:return active(i) and age(f,i)>=target(i)
func label(i:int)->String:return "메주" if i==2 and active(i) and not split else NAMES[i]
func quote(f,i:int)->int:
	if not ready(f,i) or (i==2 and not split):return 0
	var t:=clampf(float(age(f,i)-FIRST[i])/(PEAK[i]-FIRST[i]),0,1)
	return roundi(lerpf(PRICE[i],FINE[i],t)*(1.0+mini(12,care[i])*.025))

func action(f,i:int)->String:
	if not active(i):
		if i==3:return "3번 메주에서 장 가르기"
		if i==2 and active(3):return "간장독 먼저 비우기"
		return START[i]
	if not ready(f,i):return KEEP[i]
	if i==2 and not split:return "소금물에 담그기" if not brine else "된장과 간장 가르기"
	return "수확하여 곳간에 넣기" if i<2 else "독 비워 곳간에 넣기"

func _begin(f,i:int)->String:
	if i==3:return "3번에서 메주를 띄우고 장을 가르면 간장이 생겨요."
	if i==2 and active(3):return "지난 간장이 아직 익고 있어요. 4번 독을 비운 뒤 시작하세요."
	if i<2 and f._season_index()!=i*2:return "밭 인삼은 봄에 심어요." if i==0 else "산양삼 씨앗은 가을에 심어요."
	if f.coins<COST[i]:return "재료비가 부족해요."
	if not f.vitals.can_spend(5):return "기력이 5 필요해요."
	if NEED[i] and not f.remove_item(INGREDIENTS[i],NEED[i]):return LABELS[i]+" 두 개를 수확해 가방에 담아 오세요."
	f.coins-=COST[i]
	f.vitals.spend(5)
	start[i]=f.day
	last[i]=f.day
	return ["해가림을 세웠어요. 봄마다 새순을 살펴요.","낙엽 밑에 씨를 묻었어요. 눈이 녹으면 만나요.","짚에 엮은 메주를 매달았어요. 보름쯤 뒤에 봐요.","","고추장독에 담았어요. 한 해를 기다려요.","서늘한 곳에 두었어요. 두 해가 지나면 꺼낼 수 있어요."][i]

func tend(f,i:int)->String:
	if not active(i):return "아직 돌볼 것이 없어요."
	if last[i]>0 and (last[i]-1)/28==(f.day-1)/28:return "이번 계절에는 이미 손봤어요. 다음 계절에 다시 봐요."
	if care[i]>=12:return "열두 철을 돌봤어요. 정성 보너스가 가득 찼어요."
	if not f.vitals.can_spend(3):return "기력이 3 필요해요."
	f.vitals.spend(3)
	last[i]=f.day
	care[i]+=1
	f.train_class("forest" if i==1 else "farm",1)
	return KEEP[i]+" 완료 · 정성 +1   (값이 %.1f%% 올랐어요)"%(care[i]*2.5)

func act(f,i:int)->String:
	if i<0 or i>=6:return ""
	if not active(i):return _begin(f,i)
	if not ready(f,i):return tend(f,i)
	if i==2 and not split:
		if not brine:
			brine=f.day
			start[2]=f.day
			return "메주를 소금물에 담갔어요. 28일 뒤 장을 갈라요."
		split=f.day
		brine=0
		start[2]=f.day
		start[3]=f.day
		care[3]=care[2]
		last[3]=last[2]
		return "메주는 된장으로, 맑은 장물은 간장으로. 두 독을 따로 묵혀요."
	var amount:=quote(f,i)
	if values[i]>f.MAX_COINS-amount:return "곳간을 먼저 비워 주세요."
	values[i]+=amount
	pantry[i]+=1
	record[i]=maxi(record[i],age(f,i))
	count[i]+=1
	start[i]=0
	last[i]=0
	care[i]=0
	if i==2:split=0
	f.train_class("forest" if i==1 else "farm",4)
	return "%s 한 묶음을 곳간에 들였어요. 장터 출하가 %d원"%[NAMES[i],amount]

func ship(f,i:int)->String:
	if i<0 or i>=6 or not pantry[i]:return "이 품목은 곳간에 없어요. 다 자라면 먼저 거둬 주세요."
	if values[i]>f.MAX_COINS-f.coins:return "소지금 한도를 넘어요."
	var msg:="%s %d묶음 장터 위탁 판매  +%d원"%[NAMES[i],pantry[i],values[i]]
	f.coins+=values[i]
	values[i]=0
	pantry[i]=0
	return msg

func meal(f,i:int)->String:
	if i<2 or i>4:return "된장·간장·고추장을 꺼내 한 끼를 차릴 수 있어요."
	if not pantry[i]:return "먼저 이 장을 숙성해 곳간에 들여 주세요."
	if f.vitals.stamina>=f.vitals.max_stamina:return "기력이 가득해요. 일하고 나서 먹어요."
	values[i]-=int(values[i]/pantry[i])
	pantry[i]-=1
	f.vitals.recover(48,16,22)
	return ["된장 시래깃국","간장 달걀밥","고추장 산채비빔밥"][i-2]+" 한 그릇 · 기력과 체력, 마나 회복"

func snapshot()->Dictionary:
	if start.max()==0 and count.max()==0:return {}
	return {"batches":[start.duplicate(),last.duplicate(),care.duplicate(),pantry.duplicate(),values.duplicate(),record.duplicate(),count.duplicate()],"split":split,"brine":brine}

static func integer(n,hi:int)->bool:return (n is int or n is float) and is_finite(n) and n>=0 and n<=hi and n==floorf(n)

func restore(d:Variant,day:int)->bool:
	if not d is Dictionary or d.size()!=3 or not d.get("batches") is Array or d.batches.size()!=7:return false
	if not integer(d.get("split"),day) or not integer(d.get("brine"),day):return false
	var rows:=[]
	for row in d.batches:
		if not row is Array or row.size()!=6:return false
		var a:=[]
		for n in row:
			if not integer(n,1000000000):return false
			a.append(int(n))
		rows.append(a)
	for i in 6:
		var st:int=rows[0][i]
		var num:int=rows[6][i]
		var stock:int=rows[3][i]
		var price:int=rows[4][i]
		if st>day or rows[1][i]>day or rows[2][i]>12 or rows[5][i]>=day:return false
		if (st==0)!=(rows[1][i]==0) or (st==0 and rows[2][i]!=0):return false
		if st>0 and i<2 and ((st-1)%112)/28!=i*2:return false
		if num*FIRST[i]>=day or stock>num or (num==0)!=(rows[5][i]==0) or (num>0 and rows[5][i]<FIRST[i]):return false
		if price<stock*PRICE[i] or price>stock*roundi(FINE[i]*1.3):return false
	if d.split and (d.brine or d.split!=rows[0][2] or d.split<43):return false
	if d.brine and (d.brine!=rows[0][2] or d.brine<15):return false
	if rows[0][3] and (rows[0][3]<43 or (d.split and rows[0][3]!=d.split) or (not d.split and rows[0][2])):return false
	if rows[6][2]+int(d.split>0)!=rows[6][3]+int(rows[0][3]>0):return false
	start=rows[0];last=rows[1];care=rows[2];pantry=rows[3];values=rows[4];record=rows[5];count=rows[6]
	split=int(d.split)
	brine=int(d.brine)
	return true
