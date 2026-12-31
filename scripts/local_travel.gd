extends RefCounted
## Only resources, completed visits and prepaid parcels are saved.
## Shared vehicles are returned at exits and never persist in motion.
const CAP:=14000
const BATTERY:=5200
const MODES:=["bike","kick","scooter","pickup","car","taxi","bus"]
const NAMES:=["자전거","전동 킥보드","오토바이","1톤 트럭","승용차","마실택시","마을버스"]
const SPEED:={"bike":156.0,"kick":181.0,"scooter":209.0,"pickup":192.0,"car":223.0}
const GOODS:=[["rice_ball","주먹밥",2,205],["carrot_seed","당근 씨앗",3,170],["feed","사료",2,305]]
var fuel:=6200
var charge:=BATTERY
var delivery:=-1
var leisure_day:=0
var sport_day:=0
var help_day:=0
var _debt:=0.0

func snapshot()->Dictionary:
	return {"fuel":fuel,"charge":charge,"delivery":delivery,"leisure":leisure_day,"sport":sport_day,"help":help_day}

func empty()->bool:
	return fuel==6200 and charge==BATTERY and delivery==-1 and leisure_day==0 and sport_day==0 and help_day==0

func restore(data:Variant,day:int)->bool:
	if not data is Dictionary: return false
	for k in ["fuel","charge","delivery","leisure","sport","help"]:
		var n:Variant=data.get(k)
		if not (n is int or n is float) or not is_finite(float(n)) or floorf(float(n))!=float(n): return false
		var upper:int={"fuel":CAP,"charge":BATTERY,"delivery":GOODS.size()-1}.get(k,day)
		if n<(-1 if k=="delivery" else 0) or n>upper: return false
	fuel=int(data.fuel)
	charge=int(data.charge)
	delivery=int(data.delivery)
	leisure_day=int(data.leisure)
	sport_day=int(data.sport)
	help_day=int(data.help)
	return true

func ready(kind:String)->bool:
	if kind=="kick": return charge>0
	if kind in ["scooter","pickup","car"]: return fuel>0
	return kind in ["walk","bike"]

func spend(kind:String,distance:float)->void:
	if kind not in ["kick","scooter","pickup","car"] or distance<=0 or not is_finite(distance): return
	_debt+=distance*(0.67 if kind=="scooter" else 1.14 if kind=="pickup" else 1.0)
	var cost:=floori(_debt)
	_debt-=cost
	if kind=="kick": charge=maxi(0,charge-cost)
	else: fuel=maxi(0,fuel-cost)

func rate(kind:String)->int:
	var available:=charge if kind=="kick" else fuel
	var total:=BATTERY if kind=="kick" else CAP
	return 0 if available<=0 else clampi(floori(available*100.0/total),1,100)

func quote(electric:bool)->int:
	return ceili((BATTERY-charge)/250.0) if electric else ceili((CAP-fuel)/100.0)

func refill(farm,electric:bool)->String:
	var price:=quote(electric)
	if price==0: return "이미 가득 찼어요."
	if farm.coins<price: return "소지금이 부족해요. 자전거는 무료예요."
	farm.coins-=price
	if electric: charge=BATTERY
	else: fuel=CAP
	return ("충전" if electric else "주유")+" 완료  ·  %d원 결제"%price

func order(farm,i:int)->String:
	if i<0 or i>=GOODS.size(): return "품목을 다시 선택하세요."
	if delivery>=0: return "이미 배달 중인 꾸러미가 있어요. 먼저 농장으로 돌아가세요."
	var goods:Array=GOODS[i]
	if farm.coins<goods[3]: return "소지금이 부족해요."
	farm.coins-=goods[3]
	delivery=i
	return "%s %d개 주문 완료  ·  농장에 돌아가면 받아요."%[goods[1],goods[2]]

func receive(farm)->String:
	if delivery<0: return ""
	var goods:Array=GOODS[delivery]
	if not farm.add_item(goods[0],goods[2]): return "가방을 비우고 다시 귀가하면 배달품을 받아요."
	delivery=-1
	return "대문 앞에 도착한 %s %d개를 챙겼어요."%[goods[1],goods[2]]
