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
	Vector2(889,640),Vector2(1159,649),Vector2(517,-124),Vector2(498,461),Vector2(874,-127),Vector2(874,342),
	Vector2(680,629),Vector2(1228,-146),Vector2(339,-170),Vector2(339,656),Vector2(1482,652),Vector2(1699,614),
	Vector2(94,178), Vector2(267,162),Vector2(335,181),Vector2(478,168),Vector2(688,164),Vector2(779,181), # 12..17
	Vector2(267,-31), Vector2(400,-107), Vector2(685,-90),Vector2(768,-8),Vector2(994,-136),Vector2(1147,-112), # 18..23
	Vector2(347,299),Vector2(283,377),Vector2(282,480),Vector2(252,650),Vector2(419,486),Vector2(593,484), # 24..29
	Vector2(722,432),Vector2(843,410),Vector2(854,257),Vector2(1027,185),Vector2(1049,373),Vector2(1043,509), # 30..35
	Vector2(700,576),Vector2(773,628),Vector2(1020,637),Vector2(1245,499),Vector2(1390,499),Vector2(1577,466), # 36..41
	Vector2(1565,386),Vector2(1482,361),Vector2(1569,275),Vector2(1495,176),Vector2(1372,182),Vector2(1244,182), # 42..47
	Vector2(500,322),Vector2(575,291),Vector2(642,314),Vector2(655,356),Vector2(440,296),Vector2(412,326), # 48..53
	Vector2(1154,382),Vector2(1219,462),Vector2(1095,642),Vector2(803,652),Vector2(608,102),Vector2(564,-116), # 54..59
	Vector2(955,386),Vector2(299,127),Vector2(1622,204),Vector2(1164,126),Vector2(1503,516),Vector2(239,485), # 60..65
	Vector2(1567,538),Vector2(1567,648),Vector2(1582,618),Vector2(768,-90)
]
const LANES:=[
	[12,13,14,15,16,17,33,47,46,45,62],[13,18,19,2,59,20,4,22,23,7],[19,8],[20,69,21,17],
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
	var speed:float=(23.0+float(i%3))*float(Street.PACES.get(weather,1.0))
	# Keep door times even if the return route crosses the bridges in snow.
	# Leave a little earlier when necessary instead of cutting the final walk.
	var closing:=1020 if spouse else 1260
	var last_path:=_lanes.get_point_path(appointments[-2][1][0],appointments[-1][1][0])
	var trip:=0.0
	for k in range(1,last_path.size()): trip+=last_path[k-1].distance_to(last_path[k])/speed
	appointments[-1][0]=mini(appointments[-1][0],closing-ceili(trip)-1)
	var segments:=[]
	for j in appointments.size():
		var a:Array=appointments[j]
		var destination:Array=a[1]
		var time:float=a[0]
		var arrive:float=appointments[j+1][0] if j+1<appointments.size() else closing
		if j>0:
			var path:=last_path if j==appointments.size()-1 else _lanes.get_point_path(appointments[j-1][1][0],destination[0])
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
