extends RefCounted
## A shy mountain neighbour. No combat or quest state is needed to meet him.
const MAX_DAY:=4_000_000
const FULL_TRUST:=3
const SECRET:="광산 지하 2층 오른쪽 맨 위에 석영이 있어!"
const SEASON_LINES:={
	"Spring":["진달래가 기지개를 켜네.","나랑 꽃잎 배 띄울래?","개구리 합창이 시작됐어.","산벚꽃도 잠들 시간이야."],
	"Summer":["이슬로 세수하고 왔어.","계곡에 발 담그러 갈까?","반딧불이가 길을 밝히네.","풀벌레가 내 자장가야."],
	"Autumn":["다람쥐가 잣을 묻더라.","낙엽 밟는 소리가 참 좋지?","노을이 감처럼 빨개.","한밤엔 알밤도 잠들까?"],
	"Winter":["고드름에 내 코가 비쳐.","나랑 눈토끼 빚을래?","아랫목이 그리운 저녁이야.","별이 서리처럼 반짝여."]
}
const WEATHER_LINES:={
	"Clear":"왔구나!","Rain":"내 우산 같이 쓰자.","Wind":"모자 꼭 잡아!","Snow":"내 뿔에 눈 쌓였지?"
}

var visits:=0
var last_day:=0
var gift_claimed:=false

func empty()->bool:
	return visits==0

func _greeting(farm)->String:
	var minute:int=farm.minute_of_day
	var slot:=3
	if minute>=360 and minute<660: slot=0
	elif minute>=660 and minute<1020: slot=1
	elif minute>=1020 and minute<1260: slot=2
	return "%s %s"%[WEATHER_LINES.get(farm.weather_name(),"왔구나!"),SEASON_LINES[farm.season_name()][slot]]

func talk(farm)->String:
	if farm.day<1 or farm.day>MAX_DAY or farm.day<last_day: return "우리 다음에 또 보자!"
	if visits<FULL_TRUST:
		if farm.day==last_day:
			return "내일도 여기 있을게. 솔방울 주우러 와!" if visits==1 else "내일은 네게만 내 비밀을 들려줄게."
		last_day=farm.day
		visits+=1
		if visits==1: return "어라, 날 볼 수 있어? 난 이 산에 사는 깨비야."
		if visits==2: return "또 왔네! 광산에서 예쁜 돌을 주워 뒀어. 다음에 보여 줄게."
	# Friendship is already complete. A full bag defers only the gift.
	if not gift_claimed:
		if not farm.add_item("quartz",1): return SECRET+" 가방을 비워 오면 하나 줄게."
		gift_claimed=true
		return SECRET+" 이건 네 거야. 석영 +1"
	return _greeting(farm)

func snapshot()->Dictionary:
	return {"visits":visits,"last_day":last_day,"gift_claimed":gift_claimed}

static func _valid(value:Variant,limit:int)->bool:
	return (value is int or value is float) and is_finite(value) and value>=0 and value<=limit and floorf(value)==value

func restore(data:Variant,day:int)->bool:
	if day<1 or day>MAX_DAY or not data is Dictionary or data.size()!=3: return false
	if not _valid(data.get("visits"),FULL_TRUST) or not _valid(data.get("last_day"),day) or not data.get("gift_claimed") is bool: return false
	if (data.visits==0)!=(data.last_day==0) or data.last_day<data.visits: return false
	if data.gift_claimed and data.visits!=FULL_TRUST: return false
	visits=int(data.visits)
	last_day=int(data.last_day)
	gift_claimed=data.gift_claimed
	return true
