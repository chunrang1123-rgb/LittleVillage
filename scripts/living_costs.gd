extends RefCounted
## Fictional household cash flow. One month is a 28-day season.
## Utilities for the house are flat. A holding accrues rent-free title tax
## and a base grid connection charge nightly. Crop heat is paid at sowing.
const MONTH:=28
const BUFFER:=300
const LOAN:=56000
const GRACE:=4
const INSTALLMENT:=1400
const STUDY:=3360
const STUDY_RATE:=280
const POWER:=[130,180,140,220]
const GAS:=[110,60,140,360]
const GRID:=[0,90,660,3100,6400,17400,45800]
const TITLE:=[0,220,540,1800,4350,11600,29800]
const BUILDING_TAX:=[120,130,110,130,160,210]
const HISTORY:=8
const KEYS:=["electric","gas","interest","principal","tuition","tax","hands"]
const LABELS:=["전기료","가스비","귀농대출 이자","귀농대출 원금","학자금 상환","토지세","일손 품삯"]
const LIMIT:=100000000000
var financed:=true
var wages:=0
var meter:=0
var land:=0
var arrears:=0
var total_paid:=0
var wage_billed:=0
var receipts:Array=[]
var closed:=0

func principal(month:int)->int:
	if not financed:return 0
	return maxi(0,LOAN-maxi(0,month-GRACE)*INSTALLMENT)

func tuition(month:int)->int:
	return maxi(0,STUDY-STUDY_RATE*month) if financed else 0

func _property(f)->int:
	var amount:int=TITLE[f.enterprise.tier]
	# The starter paddy and first ginseng plot are part of the house.
	amount+=90*maxi(0,f.paddy.tier-1)+5*maxi(0,f.heirloom.land.capacity-1)
	for i in BUILDING_TAX.size():
		amount+=BUILDING_TAX[i]*f.coop.stage(i)
	return amount

func _electric(f)->int:
	return GRID[f.enterprise.tier]+45*f.improvements.level("larder")+35*f.improvements.level("barn")

func _charges(f,index:int,rest:int)->Dictionary:
	var size:int=f.home_level-1+f.improvements.level("house")
	var balance:=principal(index)
	var expense:={
		"electric":POWER[index%4]+size*40+(meter+_electric(f)*rest+14)/MONTH,
		"gas":GAS[index%4]+size*(55 if index%4==3 else 20),
		"tax":(land+_property(f)*rest+14)/MONTH,
		"principal":mini(INSTALLMENT,balance) if index>=GRACE else 0,
		"interest":(balance+100)/200,
		"tuition":mini(STUDY_RATE,tuition(index)),
		"hands":wages,"month":index+1,"past":arrears,"total":0
	}
	for k in KEYS:expense.total+=expense[k]
	return expense

func quote(f)->Dictionary:
	# Assume today's facilities remain connected until the 28th.
	return _charges(f,(f.day-1)/MONTH,MONTH-(f.day-1)%MONTH)

func _close(f,month:int,full:bool)->void:
	if month<=closed:return
	var bill:=_charges(f,month-1,MONTH if full else 0)
	# Leave money for a new planting. No late fee or interest on arrears.
	var paid:=mini(maxi(0,f.coins-BUFFER),bill.total+arrears)
	f.coins-=paid
	total_paid+=paid
	arrears+=bill.total-paid
	bill.paid=paid
	bill.left=arrears
	receipts.push_front(bill)
	if receipts.size()>HISTORY:receipts.pop_back()
	wage_billed+=wages
	wages=0
	meter=0
	land=0
	closed=month

func night(f,ending_day:int)->void:
	# Meter is in monthly-rate units. A night's metered consumption is
	# already a daily amount, so scale it before the monthly division.
	meter+=_electric(f)+MONTH*f.enterprise.lighting(f,ending_day)
	land+=_property(f)
	if ending_day%MONTH==0:_close(f,ending_day/MONTH,false)

func skipped(f,first:int,count:int)->void:
	# Large clock jumps use the same month edges as normal sleep. The world
	# already skips helper work on these dates, so never invent wages.
	while count>0 and f.enterprise.lighting(f,first)>0:
		night(f,first)
		first+=1
		count-=1
	if count<=0:return
	var last:=first+count-1
	var n:=mini(count,MONTH-(first-1)%MONTH)
	meter+=_electric(f)*n
	land+=_property(f)*n
	if (first+n-1)%MONTH!=0:return
	_close(f,(first+n-1)/MONTH,false)
	for m in range((first+n-1)/MONTH+1,last/MONTH+1):_close(f,m,true)
	meter=_electric(f)*(last%MONTH)
	land=_property(f)*(last%MONTH)

func pay(f)->int:
	var amount:=mini(arrears,maxi(f.coins-BUFFER,0))
	f.coins-=amount
	total_paid+=amount
	arrears-=amount
	return amount

func snapshot()->Dictionary:
	return {"financed":financed,"wages":wages,"meter":meter,"land":land,"arrears":arrears,
		"total_paid":total_paid,"wage_billed":wage_billed,"closed":closed,"receipts":receipts.duplicate(true)}

static func _valid(x,cap:int)->bool:
	return (x is int or x is float) and x>=0 and x<=cap and int(x)==x

func restore(data,day:int)->bool:
	if not data is Dictionary or data.size()!=9 or not data.get("financed") is bool:return false
	if not data.get("receipts") is Array or data.receipts.size()>HISTORY:return false
	var caps:={"wages":7280,"meter":6500000,"land":1100000,"arrears":LIMIT,
		"total_paid":LIMIT,"wage_billed":LIMIT,"closed":(day-1)/MONTH}
	for key in caps:
		if not _valid(data.get(key),caps[key]):return false
		set(key,int(data[key]))
	financed=data.financed
	var prev:=closed+1
	var paid_sum:=0
	var hands_sum:=0
	var unpaid:=arrears
	if data.receipts.is_empty() and (closed>0 or arrears>0 or total_paid>0 or wage_billed>0):return false
	for row in data.receipts:
		if not row is Dictionary or row.size()!=KEYS.size()+5:return false
		var r:={}
		for key in KEYS+["month","total","past","paid","left"]:
			if not _valid(row.get(key),LIMIT):return false
			r[key]=int(row[key])
		var amount:=0
		for k in KEYS:amount+=r[k]
		if r.month>=prev or r.month<1 or r.total!=amount or amount>330000:return false
		if receipts.is_empty() and closed!=r.month:return false
		if r.hands>7280 or r.hands%65!=0 or r.total+r.past!=r.paid+r.left or r.left<unpaid:return false
		if r.interest!=(principal(r.month-1)+100)/200:return false
		if r.principal!=principal(r.month-1)-principal(r.month):return false
		if r.tuition!=tuition(r.month-1)-tuition(r.month):return false
		unpaid=r.past
		paid_sum+=r.paid
		hands_sum+=r.hands
		prev=r.month
		receipts.append(r)
	return total_paid>=paid_sum and wage_billed>=hands_sum and wages%65==0
