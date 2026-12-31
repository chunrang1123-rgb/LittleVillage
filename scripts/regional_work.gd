extends RefCounted
## The position is sampled from the farm clock. No wall-time timers or mutable
## schedules are needed, including after coming back from a different district.
const Light = preload("res://scripts/seasonal_light.gd")
const SPEED := 26.0
# Walkable paths. First three stops are the outdoor rounds, fourth is the
# lunch/weather break, last is the evening trail. Each loop starts and ends
# at the district's familiar introduction point.
const STOPS := {
	"coast":[Vector2(410,157), Vector2(355,228), Vector2(237,157), Vector2(188,151), Vector2(373,292)],
	"creek":[Vector2(128,177), Vector2(265,173), Vector2(210,128), Vector2(144,126), Vector2(31,92)],
	"reservoir":[Vector2(516,263), Vector2(254,261), Vector2(188,272), Vector2(281,277), Vector2(609,269)],
	"backmountain":[Vector2(388,211), Vector2(257,170), Vector2(414,187), Vector2(286,133), Vector2(382,292)],
	"range":[Vector2(269,242), Vector2(185,190), Vector2(456,184), Vector2(333,188), Vector2(388,292)],
	"westfield":[Vector2(161,155), Vector2(505,157), Vector2(352,211), Vector2(278,212), Vector2(365,292)],
	"plain":[Vector2(155,158), Vector2(514,166), Vector2(405,214), Vector2(242,210), Vector2(31,193)],
	"meadow":[Vector2(261,177), Vector2(489,197), Vector2(418,175), Vector2(178,122), Vector2(31,131)],
}

# Each resident's own rounds, indexed by season followed by morning duties,
# rain, wind, snow, sunset and the lunch break.
const JOBS := {
	"coast":[
		["repair","그물 손질","겨우내 창고에 뒀던 그물을 오늘 처음 펼쳤어."],
		["guide","물놀이 안내","저기 모래성마다 깃발 꽂힌 거 봐. 아침엔 하나였는데."],
		["stock","건조대 정리","오징어가 다 마르면 맨 먼저 어머니 댁에 갖다 드려."],
		["carry","통발 나르기","통발 끈이 얼어서, 장갑을 낀 채론 매듭이 안 풀려."],
		["inspect","물때 살피기","오늘은 모래 위로 조개껍데기가 한참 올라와 있네."],
		["shelter","빗물 털기","젖은 그물은 둘이 들어도 묵직해. 잠깐 비부터 피하자."],
		["repair","밧줄 고정","깃발이 펄럭이는 날엔 매듭부터 다시 보게 돼."],
		["shovel","선착장 눈 치우기","뱃전에 쌓인 눈은 다 치웠고, 이젠 길 차례야."],
		["stock","어구 거두기","이 통발만 들여놓고 나도 밥 먹으러 가야지."],
		["lunch","점심 도시락","김 한 장에 보리밥 싸서, 파도 보며 먹는 게 제일이야."]],
	"creek":[
		["sweep","물가 정돈","봄물이 나뭇가지를 한 아름 데려왔네."],
		["guide","물길 안내","여름엔 저 바위 그늘부터 자리가 차더라."],
		["fish","견짓대 드리우기","떠내려오는 단풍잎만 보면 찌가 움직인 줄 알아."],
		["inspect","얼음 살피기","얼음장 밑으로도 피라미 떼가 다니더라."],
		["patrol","개울 순찰","아침엔 사람보다 물까마귀가 먼저 나와."],
		["inspect","물살 살피기","비가 오니 어제 보이던 바윗돌이 다 잠겼어."],
		["gather","잔가지 모으기","바람에 떨어진 솔가지가 다리 쪽으로 몰리네."],
		["sweep","산책길 눈 쓸기","빗자루 놓은 자리에 벌써 눈이 쌓였어."],
		["guide","마지막 산책 안내","물소리가 커지는 걸 보니 산새가 다 잠들었나 봐."],
		["lunch","바위 곁 새참","주먹밥에 깻잎 한 장 얹어 왔지. 향이 좋네."]],
	"reservoir":[
		["inspect","수문 점검","못자리 물 댈 때가 오면 수위부터 자주 묻더라고."],
		["patrol","장마철 순찰","상류에 소나기 온 날은 물빛이 금세 달라져."],
		["gather","제방 낙엽 줍기","여기 떨어진 잎하고 물에 비친 잎하고 빛깔이 꼭 같아."],
		["repair","난간 손보기","밤새 서리가 박혀서 볼트가 안 돌아가더라고."],
		["inspect","첫 수위 기록","이 시간엔 물안개가 걷힐 때까지 조금 기다려야 해."],
		["inspect","빗물 유입 기록","빗방울이 눈금 위로 튀어서 두 번씩 읽고 있어."],
		["patrol","제방 순찰","잔물결만 봐도 어느 쪽에서 바람이 오는지 알아."],
		["shovel","제방 제설","징검징검 내 발자국 따라 눈길을 내는 중이야."],
		["inspect","당직 인계 준비","마지막 눈금만 옮겨 적으면 오늘 근무도 끝이야."],
		["lunch","교대 시간","밥을 먹을 때도 자꾸 수위계 쪽으로 눈이 가네."]],
	"backmountain":[
		["gather","봄나물 살피기","어린 냉이는 두고 큰 것만 조금 담았어."],
		["patrol","잣나무숲 순찰","솔방울 뜯는 소리가 들려. 다람쥐가 왔나 봐."],
		["harvest","표고 따기","오늘은 바구니를 작은 걸 가져왔더니 금세 차네."],
		["carry","땔감 나르기","마른 참나무가 불씨를 오래 품어 줘."],
		["inspect","발자국 살피기","새벽에 누가 흙을 뒤집어 놨어. 멧돼진가 봐."],
		["gather","솔잎길 정리","젖은 솔잎이 미끄러워서 길 옆으로 모아 두고 있어."],
		["inspect","가지 살피기","이렇게 바람 불 땐 삐걱거리는 가지가 금방 들려."],
		["shovel","숲길 눈 치우기","눈 위에 콕콕 찍힌 발자국들, 새가 먼저 다녀갔네."],
		["carry","산짐 꾸리기","마을 굴뚝 연기가 이만큼 올라오면 나도 내려가."],
		["lunch","그늘에서 한술","오늘 도시락엔 어제 무친 산나물이 들었어."]],
	"range":[
		["repair","등산로 손보기","눈 녹은 자리에 이정표가 비뚤어졌더라고."],
		["guide","능선 길 안내","능선에 올라서면 골짜기 바람이 시원해."],
		["patrol","단풍길 순찰","고갯마루 단풍이 먼저 물들어서 손님이 부쩍 늘었어."],
		["inspect","빙판 점검","해가 비친 곳하고 그늘진 곳하고 길이 천지 차이야."],
		["guide","첫 산행 안내","첫 손님은 늘 해 뜰 무렵에 올라오더라고."],
		["patrol","빗길 순찰","비구름이 산허리에 딱 걸려서 윗길이 안 보여."],
		["repair","표지 말뚝 고정","바람결에 이정표가 돌아가서 단단히 묶어 두려고."],
		["shovel","고갯길 제설","고갯길에 난 토끼 발자국 따라 길을 내는 중이야."],
		["guide","하산길 안내","저기 마지막 일행이 내려오네. 나도 짐을 챙겨야지."],
		["lunch","산행 도시락","바람을 등지고 먹는 김밥이 제일 좋더라."]],
	"westfield":[
		["hoe","밭고랑 내기","호미 끝에 흙이 잘게 부서지는 게 봄이네요."],
		["water","고추밭 물주기","어제랑 오늘이 다르게 고추가 굵어져요."],
		["harvest","고추 따기","이렇게 빨간 건 따로 뒀다 김장할 때 써요."],
		["repair","농기구 손질","호미 자루가 헐거워서 봄 오기 전에 고쳐 두려고요."],
		["inspect","새순 살피기","밤에 고라니가 다녀갔는지 밭부터 한 바퀴 돌아요."],
		["hoe","물꼬 내기","비가 오면 저쪽 고랑에 물이 잘 고이더라고요."],
		["repair","지주 끈 매기","바람이 제법 불어서 끈을 한 줄 더 맸어요."],
		["sweep","밭둑 눈 쓸기","눈을 쓸었더니 밭 넓이가 다시 보이네요."],
		["carry","바구니 챙기기","오늘 거둔 건 옆집에도 한 줌 가져다주려고요."],
		["lunch","밭머리 새참","막 딴 상추에 밥 조금 얹어서 먹고 있어요."]],
	"plain":[
		["hoe","씨감자 심기","씨감자마다 싹눈을 살펴가며 심고 있어."],
		["harvest","햇감자 캐기","햇감자는 손으로만 문질러도 껍질이 벗겨져."],
		["carry","수확물 나르기","큰 상자는 장에 보내고, 작은 건 우리가 먹어."],
		["stock","씨앗 갈무리","꼬투리에서 씨앗 빠지는 소리가 제법 경쾌하지?"],
		["inspect","이랑 돌아보기","해가 제일 먼저 드는 이랑부터 둘러봐."],
		["shovel","배수로 정돈","어제 길을 내 둔 쪽으로 빗물이 쭉 빠지네."],
		["repair","덮개 고정","바람이 세서 돌을 하나씩 더 얹어 두는 중이야."],
		["shovel","농로 제설","눈이 멎기 전에 수레 다닐 길은 터 둬야지."],
		["cart","빈 상자 나르기","빈 상자 실은 수레는 바퀴 소리부터 달라."],
		["lunch","들밥 먹기","껍질째 찐 감자에 소금만 찍어도 달아."]],
	"meadow":[
		["gather","풀꽃 살피기","먼저 핀 꽃 옆에 벌이 한 마리씩 앉았네."],
		["inspect","여름새 관찰","아까 여기서 물총새가 물고기를 낚아 가더라."],
		["harvest","풀씨 받기","마른 억새를 털면 작은 씨가 옷에 잔뜩 붙어."],
		["stock","새 모이 놓기","작은 새들이 마른 줄기 사이에 숨어 기다리더라."],
		["patrol","연못 둘러보기","이슬이 마르기 전에 물가를 한 바퀴 돌아."],
		["inspect","연못 물길 확인","물방울 때문에 연못에 동그라미가 끝도 없이 생겨."],
		["gather","마른 풀 묶기","바람에 날리기 전에 갈대를 한 다발씩 묶고 있어."],
		["sweep","모이 자리 눈 쓸기","어제 모이 놓은 데가 하얗게 덮였네."],
		["wave","저녁 새 배웅","저기 두 마리씩 줄지어 숲으로 돌아가네."],
		["lunch","풀밭 새참","밥 먹는 사이에 잠자리가 내 바구니에 앉았어."]],
}

# Between the seasonal jobs, each person has smaller morning and afternoon
# chores. These alternate with weather duties without interrupting a stride.
const ROUTINE := {
	"coast":[["carry","빈 소쿠리 배달","영수 아저씨가 빈 소쿠리 좀 갖다 달래."],["sweep","모래 털기","부두에 자꾸 모래가 쌓여. 쓸어도 끝이 없어."]],
	"creek":[["inspect","징검돌 확인","밤새 물이 불었나 돌부터 세어 보고 있어."],["gather","두고 간 짐 찾기","누가 그늘에 모자를 놓고 갔네. 잘 보이는 데 걸어 둬야지."]],
	"reservoir":[["repair","난간 조이기","난간 끝이 조금 흔들려서 연장을 들고 나왔어."],["inspect","수면 관측","이 자리에서 보면 산 그림자가 물 위로 길게 누워."]],
	"backmountain":[["gather","잔가지 걷기","수북하던 잔가지를 모았더니 오솔길이 훤하네."],["inspect","나무 밑동 살피기","이 줄기에 작은 틈이 생겨서 들여다보고 있어."]],
	"range":[["inspect","길 표시 확인","여기부터 다음 이정표까지 잘 보이나 살펴보는 중이야."],["guide","산행객 맞이","손님들이 고개를 넘으면 제일 먼저 보는 자리가 여기야."]],
	"westfield":[["gather","밭머리 정리","바구니에 돌멩이를 모았다가 돌담 보수할 때 써요."],["repair","울타리 손보기","해가 지기 전에 고라니 다니는 길목을 손보려고요."]],
	"plain":[["cart","수레 옮기기","빈 수레는 내리막에서 통통 튀어."],["inspect","두둑 살피기","흙이 조금 무너진 곳에 발자국이 나 있네."]],
	"meadow":[["gather","산책길 정돈","오솔길에 쓰러진 풀을 조금씩 걷고 있어."],["inspect","물새 세기","머리만 쏙 내밀고 있는 물새까지 다섯 마리야."]]
}

const SEASON_WORK := {"Spring":0,"Summer":1,"Autumn":2,"Winter":3}
const WEATHER_WORK := {"Rain":5,"Wind":6,"Snow":7}
const LAST_RUN := ["walk","귀갓길","그럼 내일 또 봐. 나도 이제 집으로 가는 길이야."]
const TEA := ["warm","몸 녹이기","장갑을 벗고 따뜻한 찻잔을 꼭 쥐면 손이 풀려."]

static func _pose(id:String,frame:int,p:Vector2,dir:Vector2,walking:bool,t:float,job:Array,covered:=false,opacity:=1.0)->Dictionary:
	return {"id":id,"frame":frame,"pos":p,"facing":dir,"walking":walking,
		"activity":job[0],"phase":fposmod(t*(10.5 if walking else 2.3)+frame,TAU),
		"label":job[1],"line":job[2],"covered":covered,"opacity":opacity}

static func person(id:String,farm,anchor:Vector2,frame:int)->Dictionary:
	if not STOPS.has(id) or farm==null: return {}
	var minute:=float(farm.minute_of_day)+float(farm._clock_fraction)
	if minute<360.0: return {}
	var season:String=farm.season_name()
	var weather:String=farm.weather_name()
	var stops:Array=STOPS[id]
	var jobs:Array=JOBS[id]
	var day:int=farm.day
	# Mountain workers pack up earlier than those working by the shore.
	var close_time:=float(Light.sun_times(day).y + (4-frame)*4 - (28 if id in ["range","backmountain"] else 0) - (20 if weather in ["Snow","Rain"] else 0))
	if minute>=close_time:
		var delta:Vector2=stops[4]-anchor
		var remaining:=delta.length()/SPEED-(minute-close_time)
		if remaining<=0.0: return {}
		var dir:=delta.normalized()
		return _pose(id,frame,anchor+dir*SPEED*(minute-close_time),dir,true,minute,LAST_RUN,false,clampf(remaining/1.25,0,1))

	# Each circuit ends at its starting point, so a change in activity, route
	# or shift never bends a walk mid-step. Time spent on a path is proportional
	# to its length, leaving the rest of the circuit for work at each stop.
	var loops:=roundi((close_time-360.0)/60.0)
	var period:=(close_time-360.0)/float(loops)
	var round_no:=floori((minute-360.0)/period)
	var time:=minute-360.0-period*round_no
	var clock:=360.0+period*(round_no+0.5)
	var lunchtime:=round_no==floori((360.0+posmod(frame*11,36))/period)
	var evening:=round_no==loops-1
	var seasonal:int=SEASON_WORK[season]
	var weather_job:int=WEATHER_WORK.get(weather,seasonal)
	var wet:=weather in ["Rain","Snow"]
	var offset:=posmod(day+frame+round_no*2,3)
	var path:=[anchor,stops[offset],stops[(offset+1)%3],stops[(offset+2)%3],anchor]
	var chore:Array=ROUTINE[id][0 if clock<750 else 1]
	var tasks:=[jobs[4] if round_no==0 else chore,jobs[seasonal],jobs[weather_job],chore]
	if round_no==0: tasks[1]=jobs[4]
	if weather!="Clear":
		path[1]=stops[3]
		tasks[1]=jobs[weather_job]
	if wet:
		tasks[3]=jobs[weather_job]
		if id=="coast": tasks[3]=jobs[seasonal]
	if lunchtime:
		path[1]=stops[offset]
		path[2]=stops[3]
		tasks[2]=jobs[9]
		tasks[3]=TEA if season=="Winter" else jobs[seasonal]
	if evening:
		tasks[2]=jobs[8]
		tasks[3]=jobs[8]
	# The cover of the pier-side house shelters the sailor.
	if id=="coast" and weather=="Rain":
		if not lunchtime: path[3]=stops[offset]
		for k in range(1,4):
			if path[k]!=stops[3]: tasks[k]=["patrol","부두 둘러보기","빗물에 밧줄이 젖어서 부두부터 둘러보려고."] if not evening else jobs[8]
	var walking_time:=0.0
	for i in range(4):
		walking_time+=path[i].distance_to(path[i+1])/SPEED
	var first_pause:=float(3+posmod(frame+day,5))
	var pause:=(period-walking_time-first_pause)/3.0
	for i in range(4):
		var at:Vector2=path[i]
		var heading:Vector2=at.direction_to(path[i+1])
		var dwell:=first_pause if i==0 else pause
		if time<dwell:
			var covered:bool=id=="coast" and at==stops[3]
			return _pose(id,frame,at,heading,false,minute,tasks[i],covered)
		time-=dwell
		var duration:=at.distance_to(path[i+1])/SPEED
		if time<duration:
			var next_job:Array=tasks[(i+1)%4]
			var carried:bool=next_job[0] in ["carry","cart"]
			var journey:=[next_job[0] if carried else "walk",next_job[1]+" · 이동 중",next_job[2]]
			return _pose(id,frame,at+heading*SPEED*time,heading,true,minute,journey)
		time-=duration
	return _pose(id,frame,anchor,Vector2.DOWN,false,minute,jobs[4])
