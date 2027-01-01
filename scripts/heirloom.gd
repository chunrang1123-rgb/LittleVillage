extends RefCounted
## One household, any number of crops and crocks. The pantry keeps the
## price actually earned at harvest, including different ages and origins.
const Crocks = preload("res://scripts/onggi.gd")
const Fields = preload("res://scripts/sam_land.gd")
var onggi := Crocks.new()
var land := Fields.new()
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
var pantry:=[0,0,0,0,0,0]
var values:=[0,0,0,0,0,0]
var record:=[0,0,0,0,0,0]
var count:=[0,0,0,0,0,0]


# Keep one family's starter in a dedicated house crock, independent of the
# empty work jars. Only one fresh vintage can be blended per calendar year.
var seed_day := 0
var kept_day := 0
var last_blend := 0
var blends := 0

func deposit(k:int,qty:int,amount:int,age:int)->bool:
	if k<0 or k>=6 or qty<=0 or amount<=0 or age<FIRST[k]:return false
	if values[k]>1000000000-amount or count[k]>1000000000-qty:return false
	pantry[k]+=qty
	values[k]+=amount
	record[k]=maxi(record[k],age)
	count[k]+=qty
	return true

func blend_price(f,i:int)->int:
	if not seed_day or i<0 or i>=onggi.slots.size():return 0
	var jar:Dictionary=onggi.slots[i]
	if jar.k!=3 or jar.start<=seed_day or not onggi.ready(f,i):return 0
	if (f.day-1)/YEAR<=(last_blend-1)/YEAR:return 0
	return roundi(onggi.quote(f,i)*(1.0+0.05*mini(blends+1,5)))

func family_hint(f,i:int)->String:
	if i<0 or i>=onggi.slots.size() or onggi.slots[i].k!=3:return "간장독을 골라 주세요."
	if seed_day==0:
		if onggi.age(f,i)<3*YEAR:return "3년을 묵힌 간장 한 독을 씨간장으로 남길 수 있어요."
		return "한 독을 씨간장으로 남겨요. 이 독의 판매 수익을 포기해요."
	if (f.day-1)/YEAR<=(last_blend-1)/YEAR:return "올해 장맛은 지켰어요. 내년 봄부터 덧장을 할 수 있어요."
	if not blend_price(f,i):return "씨간장보다 늦게 담가 1년 이상 익힌 간장을 골라요."
	return "새 간장을 보태고 덧장 한 묶음을 거둬요. 출하가 %d원"%blend_price(f,i)

func blend(f,i:int)->String:
	if i<0 or i>=onggi.slots.size() or onggi.slots[i].k!=3:return family_hint(f,i)
	var jar:Dictionary=onggi.slots[i]
	if not seed_day:
		if onggi.age(f,i)<3*YEAR:return family_hint(f,i)
		seed_day=jar.start
		kept_day=f.day
		last_blend=f.day
		onggi.slots[i]=onggi._blank()
		return "안채에 씨간장을 모셨어요. 내년부터 새 간장을 이어요."
	var price:=blend_price(f,i)
	if not price:return family_hint(f,i)
	if not deposit(3,1,price,onggi.age(f,i)):return "간장 곳간을 비워 주세요."
	onggi.slots[i]=onggi._blank()
	blends+=1
	last_blend=f.day
	f.train_class("farm",4)
	return "덧장 %d회째 · 씨간장을 남기고 한 묶음을 거뒀어요. %d원"%[blends,price]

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
	var jars:=onggi.snapshot()
	var beds:=land.snapshot()
	if jars.is_empty() and beds.is_empty() and not seed_day and count.max()==0:return {}
	return {"v":2,"jars":jars,"land":beds,"family":[seed_day,kept_day,last_blend,blends],
		"stock":[pantry.duplicate(),values.duplicate(),record.duplicate(),count.duplicate()]}

static func integer(n,hi:int)->bool:
	return (n is int or n is float) and is_finite(n) and n>=0 and n<=hi and n==floorf(n)

func restore(d:Variant,day:int)->bool:
	if not d is Dictionary:return false
	var pots:=Crocks.new()
	var plots:=Fields.new()
	if not d.has("v"):
		var old:=_legacy(d,day)
		if old.is_empty() or not pots.migrate(old) or not plots.migrate(old):return false
		onggi=pots
		land=plots
		pantry=old.pantry
		values=old.values
		record=old.record
		count=old.count
		seed_day=0
		kept_day=0
		last_blend=0
		blends=0
		return true
	if d.size()!=5 or d.v!=2 or not d.get("family") is Array or d.family.size()!=4:return false
	if not d.get("stock") is Array or d.stock.size()!=4:return false
	var family:=[]
	for n in d.family:
		if not integer(n,day):return false
		family.append(int(n))
	if family[0]==0:
		if family.max()!=0:return false
	elif family[0]<43 or family[1]-family[0]<3*YEAR or family[2]<family[1]:return false
	if (family[3]==0)!=(family[1]==family[2]):return false
	if family[3]>(family[2]-1)/YEAR-(family[1]-1)/YEAR:return false
	var stock:=[]
	for row in d.stock:
		if not row is Array or row.size()!=6:return false
		var column:=[]
		for n in row:
			if not integer(n,1000000000):return false
			column.append(int(n))
		stock.append(column)
	if family[3]>stock[3][3]:return false
	for i in 6:
		var total:int=stock[3][i]
		var qty:int=stock[0][i]
		var peak:int=stock[2][i]
		if qty>total or peak>=day or (peak==0)!=(total==0) or (total>0 and peak<FIRST[i]):return false
		var highest:=roundi(FINE[i]*(1.45 if i==1 else 1.30))
		if i==3:highest=roundi(highest*1.25)
		if stock[1][i]<qty*PRICE[i] or stock[1][i]>qty*highest:return false
	if not pots.restore(d.get("jars"),day) or not plots.restore(d.get("land"),day):return false
	onggi=pots
	land=plots
	pantry=stock[0]
	values=stock[1]
	record=stock[2]
	count=stock[3]
	seed_day=family[0]
	kept_day=family[1]
	last_blend=family[2]
	blends=family[3]
	return true

# Validate the old paired-soy constraints only on an actual v0.3.8 payload.
func _legacy(d:Dictionary,day:int)->Dictionary:
	if not d is Dictionary or d.size()!=3 or not d.get("batches") is Array or d.batches.size()!=7:return {}
	if not integer(d.get("split"),day) or not integer(d.get("brine"),day):return {}
	var rows:=[]
	for row in d.batches:
		if not row is Array or row.size()!=6:return {}
		var a:=[]
		for n in row:
			if not integer(n,1000000000):return {}
			a.append(int(n))
		rows.append(a)
	for i in 6:
		var st:int=rows[0][i]
		var num:int=rows[6][i]
		var stock:int=rows[3][i]
		var price:int=rows[4][i]
		if st>day or rows[1][i]>day or rows[2][i]>12 or rows[5][i]>=day:return {}
		if (st==0)!=(rows[1][i]==0) or (st==0 and rows[2][i]!=0):return {}
		if st>0 and i<2 and ((st-1)%112)/28!=i*2:return {}
		if num*FIRST[i]>=day or stock>num or (num==0)!=(rows[5][i]==0) or (num>0 and rows[5][i]<FIRST[i]):return {}
		if price<stock*PRICE[i] or price>stock*roundi(FINE[i]*1.3):return {}
	if d.split and (d.brine or d.split!=rows[0][2] or d.split<43):return {}
	if d.brine and (d.brine!=rows[0][2] or d.brine<15):return {}
	if rows[0][3] and (rows[0][3]<43 or (d.split and rows[0][3]!=d.split) or (not d.split and rows[0][2])):return {}
	if rows[6][2]+int(d.split>0)!=rows[6][3]+int(rows[0][3]>0):return {}
	return {"start":rows[0],"last":rows[1],"care":rows[2],"pantry":rows[3],"values":rows[4],
		"record":rows[5],"count":rows[6],"split":int(d.split),"brine":int(d.brine)}
