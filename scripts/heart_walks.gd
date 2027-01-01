extends RefCounted
## The notebook, the street and the farm all ask the same clock where a person
## is. Nothing in this file changes a relationship or consumes a random number.
const Street=preload("res://scripts/street_people.gd")
const Family=preload("res://scripts/family_life.gd")
const WORK:=["솔내초등학교","햇살유치원","면사무소","솔내병원 앞 왕진차","북쪽 숲길","솔바람 카페"]
const TASK:=["텃밭 수업","바깥 놀이","민원 안내","왕진 준비","숲 해설","빵 나눔"]
const INDOORS:=["도서실 정리","그림책 읽기","민원 안내","약품 정리","풀잎 도감 정리","빵 굽기"]
const WEATHER_LINES:=["교실 창가 화분에서 드디어 새싹이 났어요.","오늘 읽을 동화책을 두 권 골라 뒀어요.","창구 달력에 장날을 표시해 두었어요.","산길로 왕진 갈 때 쓸 가방을 챙기고 있어요.","철마다 소나무 아래에서 다른 냄새가 나요.","옥수수빵이 식기 전에 맛보면 좋겠어요."]
# Junctions follow the dirt lanes. Leave the centre of a doorway or bridge free
# for visitors. The last two paths serve the walkable school forecourts.
const POINTS:=[
	Vector2(2605,1545),Vector2(3406,1577),Vector2(1537,-791),Vector2(1402,1001),Vector2(2560,-758),Vector2(2649,655),
	Vector2(1924,1508),Vector2(3567,-839),Vector2(955,-945),Vector2(971,1577),Vector2(4360,1577),Vector2(4962,1471),
	Vector2(148,176), Vector2(764,124),Vector2(966,184),Vector2(1388,143),Vector2(2009,132),Vector2(2279,184), # 12..17
	Vector2(944,-403), Vector2(1158,-697), Vector2(2002,-645),Vector2(2300,-394),Vector2(2916,-784),Vector2(3369,-712), # 18..23
	Vector2(1001,543),Vector2(810,781),Vector2(808,1096),Vector2(720,1575),Vector2(1214,1114),Vector2(1728,1109), # 24..29
	Vector2(2111,950),Vector2(2468,883),Vector2(2501,415),Vector2(3014,195),Vector2(3078,768),Vector2(3060,1185), # 30..35
	Vector2(2090,1488),Vector2(2261,1547),Vector2(2993,1542),Vector2(3659,1153),Vector2(4088,1153),Vector2(4642,1053), # 36..41
	Vector2(4606,809),Vector2(4360,733),Vector2(4618,470),Vector2(4399,167),Vector2(4035,186),Vector2(3656,186), # 42..47
	Vector2(1454,613),Vector2(1676,532),Vector2(1874,589),Vector2(1913,716),Vector2(1276,533),Vector2(1193,626), # 48..53
	Vector2(3389,796),Vector2(3582,1040),Vector2(3215,1582),Vector2(2350,1568),Vector2(1772,-116),Vector2(1643,-723), # 54..59
	Vector2(2801,809),Vector2(858,19),Vector2(4775,254),Vector2(3419,15),Vector2(4422,1205),Vector2(681,1111), # 60..65
	Vector2(4612,1273),Vector2(4612,1562),Vector2(4656,1518),Vector2(2300,-645),
	Vector2(936,-634) # 70: alley between the petrol station and the tiled-roof house
]
const LANES:=[
	[12,13,14,15,16,17,33,47,46,45,62],[13,18,70,19,2,59,20,4,22,23,7],[19,8],[20,69,21,17],
	[14,24,25,26,28,3,29,30,31,60,34,54,55,39,40,41,42,43],[26,65],[26,27,9],[30,51,50,49,48,52,24],
	[15,48],[52,53],[26,27],[14,61],[16,58],[17,32,31],[31,5,60],[33,34,35,39],[33,63,47],
	[30,36,6,37,0,38,56,1],[37,57,0],[35,38],[40,64,66,67,10],[64,41,68,11],[42,44,45],[44,62]
]
const OUTING:=[57,38,28,65,39,49]
const OUTING_LABEL:=["통학로 꽃밭","유치원 산책길","농협 앞 골목","농협 옆 농가","개울다리","중앙시장 서쪽"]
const EVENING:=[53,60,58,62,55,43]
const EVENING_LABEL:=["물가 정자","카페 앞길","편의점","먹자골목","개울가","건넛마을"]
const TEA:=[60,56,59,28,23,48]
const TEA_LABEL:=["카페 앞길","유치원 처마","면사무소 앞길","솔내병원 남쪽","북쪽 마을길","장터 어묵 수레"]
const HOBBIES:=["꽃씨 모으기","나뭇잎 줍기","산책","강아지 돌보기","새소리 듣기","간식 나눔"]
var _lanes:=AStar2D.new()
var _plans:={}
var _key:=[]
var _spouse:=-1

func _init()->void:
	for i in POINTS.size(): _lanes.add_point(i,POINTS[i])
	for chain in LANES:
		for j in range(1,chain.size()): _lanes.connect_points(chain[j-1],chain[j])

func _way(day:int,season:String,weather:String,i:int,married:bool)->Array:
	var weekend:=day%7 in [6,0]
	var wet:=weather in ["Rain","Snow"]
	var winter:=season=="Winter"
	var inside:=wet or winter
	var home:=6+i
	var shift:=[i,WORK[i],INDOORS[i] if inside else TASK[i]]
	var noon:=[TEA[i],TEA_LABEL[i],"비 피하기" if weather=="Rain" else "눈 쓸기" if weather=="Snow" else "따뜻한 차" if winter else "점심 산책"]
	var outing:=[OUTING[i],OUTING_LABEL[i],HOBBIES[i]]
	var dusk:=[EVENING[i],EVENING_LABEL[i],"저녁 산책"]
	var season_index:int=["Spring","Summer","Autumn","Winter"].find(season)
	var outing_i:=(i+season_index)%6
	var holiday:=[OUTING[outing_i],OUTING_LABEL[outing_i],["꽃구경","그늘 산책","단풍 구경","겨울 산책"][season_index]]
	if day%5==0 and i==5: shift=[49,"중앙시장 서쪽","장날 빵 나눔"]
	if season=="Summer" and i==0 and not wet: noon=[35,"개울가 쉼터","여름 풀꽃 관찰"]
	if season=="Autumn" and i==4 and not wet: noon=[22,"북쪽 가로수길","단풍 관찰"]
	if weather=="Wind" and i in [0,1,4]: noon=[i,WORK[i],"교구 정리"]
	var start:=[home,"집 앞","나들이 준비" if weekend else "출근 준비"]
	var back:=[home,"집 앞","하루 마무리"]
	# Times denote departures, with the remainder of an interval spent at
	# the destination. Travelling takes real village minutes, including rain.
	if weekend:
		return [[420,start],[453+i*5,noon if wet else holiday],[686+i*7,dusk],[856+i*6,noon if inside else outing],[1050+i*5,dusk if not wet else noon],[1174+i*3,back]]
	var plans:=[[420,start],[432+i*5,shift],[687+i*3,noon],[773+i*3,shift],[865+i*3,shift if wet else outing]]
	if married:
		plans[0]=[480,[12,"농장 길목","출근"]]
		plans[1]=[480,shift]
		plans.append([942+i*3,[12,"농장 길목","귀가"]])
	else:
		plans.append([1019+i*5,noon if inside else dusk])
		plans.append([1180+i*3,back])
	return plans

func _plan(farm,i:int,spouse:bool)->Array:
	var weather:String=farm.weather_name()
	var appointments:=_way(farm.day,farm.season_name(),weather,i,spouse)
	var speed:float=(23.0+float(i%3))*1.85*float(Street.PACES.get(weather,1.0))
	# Spread longer trips across the day. Reserve the way home first, then
	# allow at least four minutes at each stop, even on slow snow days.
	var closing:=1020 if spouse else 1260
	var paths:=[PackedVector2Array()]
	var durations:=[0]
	for j in range(1,appointments.size()):
		var path:=_lanes.get_point_path(appointments[j-1][1][0],appointments[j][1][0])
		var trip:=0.0
		for k in range(1,path.size()): trip+=path[k-1].distance_to(path[k])/speed
		paths.append(path)
		durations.append(ceili(trip)+4)
	var latest:=closing
	for j in range(appointments.size()-1,0,-1):
		latest-=durations[j]
		appointments[j][0]=mini(appointments[j][0],latest)
	for j in range(1,appointments.size()):
		appointments[j][0]=maxi(appointments[j][0],appointments[j-1][0]+durations[j-1])
	var segments:=[]
	for j in appointments.size():
		var a:Array=appointments[j]
		var destination:Array=a[1]
		var time:float=a[0]
		var arrive:float=appointments[j+1][0] if j+1<appointments.size() else closing
		if j>0:
			var path:PackedVector2Array=paths[j]
			for k in range(1,path.size()):
				var finish:=time+path[k-1].distance_to(path[k])/speed
				segments.append([time,finish,path[k-1],path[k],destination[1],"이동 중"])
				time=finish
		if time<arrive:
			var p:Vector2=POINTS[destination[0]]
			segments.append([time,arrive,p,p,destination[1],destination[2]])
	return segments

func _time(farm)->float:
	return float(farm.minute_of_day)+float(farm._clock_fraction)

func _refresh(farm)->void:
	var family=farm.get("family")
	var spouse:int=family.spouse if family!=null else -1
	var key:=[farm.day,farm.season_name(),farm.weather_name(),spouse]
	if _key!=key:
		_key=key
		_spouse=spouse
		_plans.clear()

func location(farm,i:int)->Dictionary:
	var result:={"label":"쉬는 중","pos":Vector2.ZERO,"available":false,"home":false,"walking":false,"facing":Vector2.RIGHT,"activity":""}
	if not farm or i<0 or i>=6: return result
	_refresh(farm)
	var t:=_time(farm)
	var spouse:=_spouse==i
	if spouse and (farm.day%7 in [6,0] or t<480 or t>=1020):
		result.home=true
		result.label="우리 농장"
		return result
	if t<420 or t>=1260:
		result.label="집에서 휴식 · 07~21시"
		return result
	if not _plans.has(i): _plans[i]=_plan(farm,i,spouse)
	for part in _plans[i]:
		if t>=part[1]: continue
		result.pos=part[2].lerp(part[3],clampf((t-part[0])/(part[1]-part[0]),0,1))
		result.walking=part[2]!=part[3]
		result.available=true
		result.facing=part[2].direction_to(part[3]) if result.walking else (Vector2.LEFT if i%2 else Vector2.RIGHT)
		result.label=part[4]+(" 가는 길" if result.walking else "")
		result.activity=part[5]
		break
	return result

func people(farm)->Array:
	var rows:=[]
	for i in Family.PEOPLE.size():
		var stop:=location(farm,i)
		if not stop.available: continue
		var t:=_time(farm)
		var p:=Street._person("heart_%d"%i,Family.PEOPLE[i].name,"yeon_folk",i,t,23.0+i%3,1.0)
		p["heart_index"]=i
		p.pos=stop.pos
		p.walking=stop.walking
		p.facing=stop.facing
		p.spot=stop.label
		p.activity="walk" if p.walking else "shelter" if stop.activity=="비 피하기" else "wave" if i in [0,1] else "inspect"
		p.label=Family.PEOPLE[i].job+" · "+stop.activity
		p.line=WEATHER_LINES[i]
		rows.append(p)
	return rows
