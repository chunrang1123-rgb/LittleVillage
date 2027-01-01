extends RefCounted
## Values in millimetres: small fry, fictional ordinary catch, record scale,
## automatic release AT OR BELOW this game's conservation threshold.
const SCALE:={
	"fish_minnow":[44,95,174,0],"fish_pale_chub":[60,124,218,0],"fish_dark_chub":[68,136,244,0],
	"fish_shiner":[51,100,170,0],"fish_gudgeon":[84,156,259,0],"fish_mountain_trout":[91,213,449,0],
	"fish_crucian":[74,235,544,0],"fish_carp":[119,510,1290,0],"fish_catfish":[124,412,1160,0],
	"fish_mandarin":[110,324,684,180],"fish_mackerel":[130,312,588,210],
	"fish_rockfish":[140,347,698,230],"fish_flounder":[213,519,1120,350],
	"fish_black_porgy":[174,370,655,250],"fish_red_bream":[158,485,1110,240],
	"fish_yellowtail":[312,728,1420,0],"fish_knifejaw":[166,392,738,240],
	"fish_blue_spot":[241,560,894,0],"fish_moonfin":[290,701,1492,0],"fish_star":[454,1050,1870,0]
}
const FEES:={"fishery":280,"rocks":620,"boat":720}
const SECONDS:=36.0
var records:={}
var freed:=0
var paid_casts:=0
var tickets:=0
var best:={}
# A ticket lasts only inside the live scene. The farm cannot save during a cast.
var spot:=""
var seconds:=0.0
var kept:=0
var top:=0
var cast_count:=0

func slot(day_slot:int,site:String)->int:
	return 41+paid_casts if site in FEES else day_slot

func buy(f,site:String)->bool:
	if not spot.is_empty() or not FEES.has(site) or f.coins<FEES[site] or not f.vitals.can_spend(3):return false
	f.coins-=FEES[site]
	spot=site
	tickets+=1
	seconds=SECONDS
	kept=0
	top=0
	cast_count=0
	return true

func settle(site:String,success:bool,mm:int)->void:
	if spot!=site or spot.is_empty():return
	paid_casts+=1
	cast_count+=1
	if success:
		kept+=1
		top=maxi(top,mm)
		best[site]=maxi(best.get(site,0),kept)

func end()->String:
	if spot.is_empty():return ""
	var msg:="마감 · 보관 %d마리 / 시도 %d회  ·  최장 %.1fcm  ·  최고 %d마리"%[kept,cast_count,top*.1,best.get(spot,0)]
	spot=""
	seconds=0
	return msg

static func measure(id:String,day:int,n:int,grade:int=1,bait:=false,paid:=false)->int:
	if not SCALE.has(id):return 0
	var spec:Array=SCALE[id]
	# Independent from global RNG. A gear upgrade shifts the same percentile up.
	var pct:=float(posmod(hash("%s/%d/%d/coldwater"%[id,day,n]),10000))*.0001
	pct+=((grade-1)*.046+float(bait)*.049+float(paid)*.076)*(1-pct)
	var value:=lerpf(spec[0],spec[1],pct/.47) if pct<.47 else lerpf(spec[1],spec[2],pow((pct-.47)/.53,2.25))
	return roundi(value)

static func release(id:String,mm:int)->bool:
	return mm>0 and mm<=int(SCALE[id][3])

static func rank_name(id:String,mm:int)->String:
	if release(id,mm):return "자동 방류"
	if mm>=SCALE[id][2]*.94:return "기록급"
	if mm>=SCALE[id][2]*.75:return "대물"
	return "월척" if id=="fish_crucian" and mm>=303 else "보통"

func note(id:String,mm:int)->String:
	var pb:bool=mm>int(records.get(id,0))
	records[id]=maxi(mm,records.get(id,0))
	if release(id,mm):
		freed+=1
		return "%.1fcm   ·   %dcm 이하 자동 방류"%[mm*.1,SCALE[id][3]/10]
	return "%.1fcm   ·   "%(mm*.1)+rank_name(id,mm)+("   ·   개인 최고" if pb else "")

func snapshot()->Dictionary:
	if records.is_empty() and tickets==0:return {}
	return {"records":records.duplicate(),"freed":freed,"paid":paid_casts,"tickets":tickets,"best":best.duplicate()}

static func _valid(n:Variant,lo:int,hi:int)->bool:
	return (n is float or n is int) and n>=lo and n<=hi and n==floorf(n)

func restore(d:Variant,day:int)->bool:
	if not d is Dictionary or d.size()!=5 or not d.get("records") is Dictionary or not d.get("best") is Dictionary:return false
	if not _valid(d.get("tickets"),0,day*5000) or not _valid(d.get("paid"),0,d.tickets*40) or not _valid(d.get("freed"),0,day*8+d.paid):return false
	for id in d.records:
		if not SCALE.has(id) or not _valid(d.records[id],SCALE[id][0],SCALE[id][2]):return false
		records[id]=int(d.records[id])
	var totals:=0
	for id in d.best:
		if not FEES.has(id) or not _valid(d.best[id],1,40):return false
		best[id]=int(d.best[id])
		totals+=best[id]
	if totals>d.paid or d.tickets<d.best.size() or (d.records.is_empty() and (d.freed>0 or totals>0)):return false
	freed=int(d.freed)
	tickets=int(d.tickets)
	paid_casts=int(d.paid)
	return true
