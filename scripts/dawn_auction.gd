extends RefCounted
## The only price exposure is the physical lot surrendered at the mart.
## The receipt can be reconstructed from its game day, even after a long rest.
const Rates=preload("res://scripts/market_rates.gd")
const LIMIT:=5
var item:=""
var qty:=0
var placed:=0
var paid:=false

func reason(f,id:String,n:int)->String:
	if not f.frontier or Rates.group(f,id)<0:return "농작물, 과일, 수산물을 맡길 수 있어요."
	if f.day>=f.MAX_DAY:return "더 이상 다음 날 경매를 열 수 없어요."
	if placed==f.day:return "오늘은 이미 맡겼어요. 농장에서 F9로 내역을 확인하세요."
	if placed>0 and not paid:return "농장에서 F9를 열어 지난 경매 대금을 먼저 받으세요."
	if n<1 or n>LIMIT:return "하루 한 품목, 1~5개만 맡길 수 있어요."
	if n>f.item_count(id):return "가방에 물건이 부족해요."
	return ""

func submit(f,counter,id:String,n:int,quoted_day:int)->String:
	if quoted_day!=f.day or not f._at_counter(counter,["seeds"]):return "마트 앞에서 오늘의 출하 조건을 확인해 주세요."
	var why:=reason(f,id,n)
	if not why.is_empty():return why
	if not f.remove_item(id,n):return "출하할 물건이 부족해요."
	item=id
	qty=n
	placed=f.day
	paid=false
	return "접수 완료   ·   내일 아침 자동 정산   ·   농장 F9에서 결과 확인"

static func bounds(f,id:String,n:int)->Vector2i:
	var band:Array=Rates.RANGES[Rates.tier(f,id)]
	var base:int=f.base_prices()[id]
	return Vector2i(roundi(roundi(base*band[0]/100.0)*Rates.BID_MIN/100.0)*n,
		roundi(roundi(base*band[1]/100.0)*Rates.BID_MAX/100.0)*n)

func amount(f)->int:
	if placed==0 or placed>=f.day:return 0
	return qty*int(Rates.bids(f,item,placed+1).max())

func settle(f)->bool:
	if paid or placed==0 or placed>=f.day:return false
	var due:=amount(f)
	if f.coins>f.MAX_COINS-due:return false
	f.coins+=due
	paid=true
	return true

func snapshot()->Dictionary:
	if not placed:return {}
	return {"item":item,"qty":qty,"placed":placed,"paid":paid}

func restore(f,d:Variant,day:int)->bool:
	if not d is Dictionary or d.size()!=4 or not d.get("item") is String or not d.get("paid") is bool:return false
	if Rates.group(f,d.item)<0 or not f._whole_in_range(d.get("qty"),1,LIMIT):return false
	if not f._whole_in_range(d.get("placed"),1,mini(day,f.MAX_DAY-1)) or (d.placed==day and d.paid):return false
	item=d.item
	qty=int(d.qty)
	placed=int(d.placed)
	paid=d.paid
	return true
