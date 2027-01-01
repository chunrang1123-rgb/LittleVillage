extends RefCounted
## One itinerary per resident per day. All positions come from the same farm
## minute, including its fractional part. Neither render time nor the player's
## presence in this scene advances the itinerary.
const Sun = preload("res://scripts/seasonal_light.gd")
const PEOPLE := {
	"village":["마을 이장님",1,"chief",42.55],
	"seeds":["마트 주인 미경",10,"home_w",46.25],
	"smith":["사료 담당 태경",11,"iron",51.80],
	"food":["편의점 지은",12,"home_e",49.95],
	"grandma":["약초꾼 순덕",15,"hall",37.00],
	"mail":["집배원 현우",12,"east",74.00],
	"farmer":["농부 만식",13,"west",46.25],
	"cook":["분식집 소라",14,"side",44.40],
	"child":["초등학생 준",15,"home_e",68.45],
	"market":["장터 옥분",13,"east",42.55]
}
const TEACHERS := {"farmer":"farm","smith":"ranch","grandma":"forest","mail":"explore"}
const SKILLS := {"farm":"농업","ranch":"축산","forest":"임업","explore":"탐험"}
const NEW_FRAMES := ["mail","farmer","cook","child"]
# The path to every destination joins the public lane. The marked front
# apron below the market has its own approach around the awning.
const P := {
	"home_w":Vector2(178,-418),"home_e":Vector2(1928,-432),"hall":Vector2(557,441),
	"side":Vector2(697,439),"chief":Vector2(855,245),"west":Vector2(107,117),
	"east":Vector2(2128,117),"post":Vector2(803,41),"seed":Vector2(464,-51),
	"rack":Vector2(588,15),"iron":Vector2(1147,2),"anvil":Vector2(1090,52),
	"store":Vector2(1754,-66),"parcel":Vector2(1837,10),"sacks":Vector2(1232,17),
	"garden":Vector2(287,376),"sprouts":Vector2(174,332),"eastbed":Vector2(1998,402),
	"tea_l":Vector2(1126,470),"tea_r":Vector2(1172,470),"tree":Vector2(932,398),
	"gate":Vector2(355,115),"corner":Vector2(1942,115),"soup":Vector2(1352,554),
	"cart":Vector2(1454,437),"stall":Vector2(1698,400),"awning":Vector2(1802,426),
	"square":Vector2(1247,243),"road":Vector2(825,115),"brook":Vector2(1861,561),
	"patio":Vector2(413,49),"meet":Vector2(853,78),"mailbox":Vector2(1676,17),
	"porch":Vector2(623,417),"path":Vector2(1332,123),"shade":Vector2(1054,356)
}
const LABEL := {
	"walk":"이동 중","carry":"물건 나르기","cart":"짐수레 끌기","talk":"이웃과 담소","sit":"잠깐 쉬는 중",
	"lunch":"점심시간","warm":"손 녹이기","shelter":"비 피하기","sweep":"마당 쓸기","stock":"진열대 정리",
	"repair":"농기구 수리","cook":"국물 끓이기","water":"물주기","hoe":"밭갈이","harvest":"수확","shovel":"눈 치우기",
	"inspect":"살펴보기","gather":"나물 다듬기","patrol":"동네 한 바퀴","play":"뛰어놀기","wave":"인사"
}
const ROUTE_NAMES := {
	"home_w":"돌담집","home_e":"빨간 지붕집","chief":"큰길","hall":"마을회관","side":"회관 마당","post":"우편함",
	"east":"바닷길","west":"농장길","seed":"마트","rack":"채소 좌판","iron":"철물점","anvil":"모루","store":"편의점",
	"parcel":"택배 놓는 곳","garden":"텃밭","sprouts":"텃밭","eastbed":"공동 밭","tea_l":"정자","tea_r":"정자",
	"tree":"느티나무","soup":"어묵 수레","cart":"어묵 수레","stall":"오일장","awning":"장터","sacks":"사료 포대",
	"patio":"마트","mailbox":"편의점","porch":"회관","shade":"정자","corner":"바닷길"
}
const START := 360.0
const END := 1560.0
var _day: int = 0
var _season := ""
var _weather := ""
var _market := false
var _plans := {}
var _lane := 0.0
var _speed := 0.0
var _person := ""
var _events: Array = []
var _paths := {}
var _close := 0

# Meet at opposite sides of a bench, counter or garden. These are shared
# destinations, not shared footprints. Use the same seat on arrival/departure.
const SEATS:={
	"village":{"porch":Vector2(570,408),"awning":Vector2(1898,432),"sacks":Vector2(1288,8),"tree":Vector2(960,306),"post":Vector2(797,-7)},
	"seeds":{"soup":Vector2(1223,498),"shade":Vector2(990,341)},
	"food":{"soup":Vector2(1395,491)},
	"smith":{"cart":Vector2(1458,502)},
	"grandma":{"side":Vector2(614,439),"garden":Vector2(303,445),"hall":Vector2(520,437),"porch":Vector2(562,348)},
	"farmer":{"rack":Vector2(664,56),"patio":Vector2(361,60),"tea_l":Vector2(1040,507),"anvil":Vector2(1003,50),"awning":Vector2(1783,491)},
	"mail":{"mailbox":Vector2(1648,-1),"iron":Vector2(1208,49),"patio":Vector2(416,200),"side":Vector2(723,395),"tree":Vector2(958,461),"parcel":Vector2(2011,14),"hall":Vector2(512,341),"home_e":Vector2(1902,-390),"home_w":Vector2(246,-371)},
	"cook":{"side":Vector2(679,367),"tea_r":Vector2(1151,530)},
	"child":{"corner":Vector2(2009,228),"home_e":Vector2(1994,-405),"tree":Vector2(823,339),"cart":Vector2(1408,548),"shade":Vector2(1166,369),"tea_r":Vector2(1247,378),"parcel":Vector2(1794,106),"east":Vector2(2054,302)},
	"market":{"east":Vector2(2102,269),"awning":Vector2(1685,425)}
}

func _point(spot:String)->Vector2:
	return SEATS.get(_person,{}).get(spot,P[spot])

func _leg(from: String, to: String) -> Array:
	var key:=from+"|"+to
	if _paths.has(key): return _paths[key]
	var a: Vector2=_point(from)
	var b: Vector2=_point(to)
	var path: Array[Vector2]=[a]
	if from!=to:
		if (from=="home_e" and to=="store") or (from=="store" and to=="home_e"):
			path.append(Vector2(1930,-86))
			path.append(b)
		elif (from in ["stall","awning","brook"] and to in ["stall","awning","brook"]) or (absf(a.x-b.x)<204 and (a.y<=224 and b.y<=224 or a.y>=284 and b.y>=284 and minf(a.x,b.x)>969 and maxf(a.x,b.x)<1502)):
			path.append(b)
		else:
			var edge_a:=a
			var edge_b:=b
			if from in ["stall","awning"] and a.x<1828:
				edge_a=Vector2(1828,a.y)
				path.append(edge_a)
			if to in ["stall","awning"] and b.x<1828: edge_b=Vector2(1828,b.y)
			path.append(Vector2(edge_a.x,_lane))
			path.append(Vector2(edge_b.x,_lane))
			if b!=edge_b: path.append(edge_b)
			path.append(b)
	var total:=0.0
	for j in range(1,path.size()): total+=path[j].distance_to(path[j-1])
	_paths[key]=[path,total/_speed]
	return _paths[key]

func _event(minute:int, stops:Array) -> void:
	_events.append([minute,stops])

func _pause(begin:float,end:float,point:String,task:String) -> void:
	if end<=begin: return
	var p:Vector2=_point(point)
	var face:=Vector2.LEFT if point in ["anvil","garden","tea_r","parcel","iron","cart","stall","awning","meet","rack","tree","eastbed","side"] else Vector2.RIGHT
	_plans[_person].append([begin,end,p,p,face,task,point])

func _move(start:float,from:String,to:String) -> float:
	var path:Array=_leg(from,to)[0]
	var stamp:=start
	for j in range(1,path.size()):
		var a:Vector2=path[j-1]
		var b:Vector2=path[j]
		if a.distance_squared_to(b)<0.001: continue
		var finish:=stamp+a.distance_to(b)/_speed
		var task:="walk"
		if _person=="farmer" and _weather not in ["Rain","Snow"] and (to in ["rack","awning","eastbed"] or from=="west"): task="cart"
		if _person in ["market","cook","seeds","smith"] and to in ["rack","awning","sacks","soup","stall"]: task="carry"
		_plans[_person].append([stamp,finish,a,b,(b-a).normalized(),task,to])
		stamp=finish
	return stamp

func _compile() -> void:
	# Fixed appointments (e.g. a neighbour bringing lunch) anchor circuits
	# of shorter tasks. Reserve the trip to the next appointment in advance.
	var home:String="hall" if _person=="village" else _events[0][1][0][0]
	_events.append([_close,[[home,"sit",5]]])
	for i in range(_events.size()-1):
		var cursor:=float(_events[i][0])
		var stops:Array=_events[i][1]
		var finish:=float(_events[i+1][0])
		var end_point:String=_events[i+1][1][0][0]
		var index:=0
		while cursor<finish:
			var item:Array=stops[index%stops.size()]
			var here:String=item[0]
			var next:String=stops[(index+1)%stops.size()][0]
			var wait:=float(item[2])+float(posmod(index*7+_day*3+_person.length(),6))
			var until:=cursor+wait
			var latest:=finish-float(_leg(here,end_point)[1])
			if stops.size()==1 or until+float(_leg(here,next)[1])+4.0+float(_leg(next,end_point)[1])>finish:
				_pause(cursor,latest,here,item[1])
				_move(latest,here,end_point)
				break
			_pause(cursor,until,here,item[1])
			cursor=_move(until,here,next)
			index+=1

func _schedule(who:String) -> void:
	var snow:=_weather=="Snow"
	var wet:=_weather=="Rain"
	var wind:=_weather=="Wind"
	var winter:=_season=="Winter"
	var lunch:="warm" if winter else "lunch"
	var yard:="shovel" if snow else ("shelter" if wet else "sweep")
	var evening:=Sun.sun_times(_day).y
	match who:
		"village":
			_event(360,[["chief","inspect",5],["hall",yard,12],["post","inspect",14]])
			_event(468,[["meet","talk",13],["side","inspect",15],["path","wave",9]])
			if _market: _event(527,[["awning","talk",15],["corner","inspect",15],["tree","talk",10]])
			elif wet: _event(527,[["tea_l","shelter",35],["porch","talk",20]])
			else: _event(527,[["road","patrol",7],["side",yard,15],["corner","inspect",9]])
			_event(710,[["tea_l",lunch,45]])
			_event(762,[["hall","sit",15],["chief","wave",12],["sacks","talk",13]])
			_event(960,[["porch","talk",22],["tree","inspect",12],["post",yard,14]])
			# The chief retires through the community hall.
			_event(evening+5,[["hall","warm" if winter else "sit",20]])
			_close=evening+21
		"seeds":
			_event(360,[["home_w",yard,3],["patio","stock",12]])
			_event(393,[["seed","stock",17],["rack","inspect" if wind else "stock",12],["patio","wave",8]])
			_event(592,[["rack","stock",15],["seed","shelter" if wet else "stock",15]])
			_event(718,[["soup",lunch,22],["shade","talk",9]])
			_event(765,[["seed","stock",22],["patio","shelter" if wet else "wave",10],["rack","stock",14]])
			_event(1020,[["rack",yard,15],["seed","inspect",15]])
			_event(1080,[["seed","inspect",35]])
			_close=1120
		"smith":
			_event(365,[["iron","inspect",6],["sacks","stock",13],["anvil","repair",10]])
			_event(525,[["anvil","repair",17],["iron","inspect",15],["sacks","stock",9]])
			_event(687,[["sacks","talk",10],["cart",lunch,17]])
			_event(741,[["anvil","repair",16],["sacks","stock",20],["iron",yard,8]])
			_event(990,[["sacks","stock",21],["anvil","repair",9]])
			_close=1070 if winter else 1130
		"food":
			_event(370,[["home_e",yard,4],["store","stock",22]])
			_event(435,[["store","stock",16],["parcel","inspect",11],["mailbox","talk",11]])
			_event(672,[["soup",lunch,10],["parcel","stock",12]])
			_event(726,[["store","stock",17],["mailbox","inspect",13],["parcel","wave",7]])
			_event(1105,[["store",yard,14],["parcel","stock",19]])
			_event(1260,[["store","inspect",18]])
			_close=1300
		"grandma":
			_event(364,[["hall","wave",4],["porch","gather",14]])
			if wet: _event(445,[["tea_r","shelter",35],["side","gather",22]])
			elif snow: _event(445,[["side","warm",18],["garden","inspect",9],["hall","warm",15]])
			else: _event(445,[["sprouts","gather",13],["porch","stock",12],["tree","sit",10]])
			_event(666,[["side","stock",15],["porch","gather",12]])
			_event(710,[["tea_r",lunch,40]])
			_event(764,[["porch","gather",19],["tree","sit",16],["garden","harvest" if not winter else "inspect",9]])
			_event(963,[["side","talk",17],["hall","shelter" if wet else "sit",17]])
			_close=evening-8
		"farmer":
			var main:String={"Spring":"hoe","Summer":"water","Autumn":"harvest","Winter":"repair"}[_season]
			if snow: main="shovel"
			if wet: main="inspect"
			_event(361,[["west","wave",2],["garden",main,14],["sprouts",main,15]])
			_event(427,[["rack","stock",12],["eastbed",main,14],["garden",main,17]])
			if wet: _event(516,[["tea_l","shelter",22],["anvil","talk",12],["sprouts","inspect",8]])
			elif _market: _event(516,[["awning","stock",14],["eastbed",main,15],["rack","stock",14]])
			else: _event(516,[["eastbed",main,15],["sprouts",main,13],["garden",main,14]])
			_event(688,[["garden",main,12],["sprouts",main,8]])
			_event(732,[["porch",lunch,24]])
			_event(785,[["eastbed",main,12],["garden",main,14],["rack","stock",7]])
			_event(983,[["garden",main,10],["patio","talk",7]])
			_close=evening-12
		"mail":
			_event(430,[["east","inspect",3],["mailbox","wave",7]])
			_event(468,[["post","wave",9],["iron","inspect",5],["patio","inspect",7],["side","wave",6]])
			_event(620,[["mailbox","wave",7],["home_e","inspect",8],["hall","inspect",9]])
			_event(721,[["tree",lunch,22]])
			_event(769,[["parcel","inspect",6],["post","inspect",7],["home_w","wave",7],["side","inspect",6]])
			_event(949,[["home_e","wave",6],["mailbox","inspect",6]])
			_close=1010
		"cook":
			_event(397,[["side","stock",6],["soup","cook",12]])
			_event(481,[["soup","cook",18],["cart","stock",11],["shade","wave",6]])
			_event(674,[["soup","cook",17],["cart","cook",16]])
			_event(791,[["tea_r",lunch,16],["soup","cook",22]])
			_event(941,[["cart","stock",9],["soup","cook",20]])
			_event(1175,[["cart","sweep",15],["soup","inspect",10]])
			_close=1230
		"child":
			var school:=_day%7 not in [0,6] and not winter
			_event(425,[["home_e","wave",5],["parcel","talk",9]])
			if school:
				_event(472,[["east","away",1]])
			else:
				_event(472,[["shade","shelter" if wet else "play",13],["corner","wave",5],["tea_r","sit",9]])
			_event(928,[["east","wave",5],["gate","play",8]])
			_event(960,[["tree","play",9],["cart","talk",8],["shade","shelter" if wet else "play",13]])
			_close=evening-18
		"market":
			_event(382,[["east","wave",3],["stall","stock",13]])
			_event(481,[["stall","stock",16],["awning","talk",10],["brook","inspect",6]])
			_event(656,[["stall","stock",20],["awning","talk",9]])
			_event(708,[["stall",lunch,25]])
			_event(745,[["stall","stock",12],["awning","wave",10]])
			_event(1045,[["stall","sweep",14],["awning","stock",7]])
			_close=1095

func _build(farm) -> void:
	_plans={}
	_day=farm.day
	_weather=farm.weather_name()
	_season=farm.season_name()
	_market=_day%5==0
	var n:=0
	for who in PEOPLE:
		if who=="market" and not _market: continue
		_person=who
		_speed=float(PEOPLE[who][3])*(0.85 if _weather=="Snow" else 1.0)
		_lane=160+posmod(n*11,32)
		_events=[]
		_paths.clear()
		_plans[who]=[]
		_schedule(who)
		_compile()
		n+=1

func _line(who:String,act:String,m:float) -> String:
	if act=="lunch": return "반찬이 별거 있나. 방금 뜯은 상추면 되지."
	if act=="shovel": return "눈이 굳기 전에 길부터 내 두려고."
	if act=="warm": return "이리 와서 손 좀 녹여. 군밤이 다 익어 가."
	if act=="shelter": return "잠깐만 처마 밑에 있자. 빗줄기가 가늘어진다."
	if act=="repair": return "날이 무딘 호미가 여럿이야. 해지기 전에 갈아 줘야지."
	if act=="cook": return "오늘 국물엔 무를 좀 더 넣었어. 한 모금 마셔 볼래?"
	if act=="cart": return "바퀴가 끼익거리지? 이래도 나보다 오래 일한 수레야."
	if act=="play": return "느티나무까지 누가 먼저 가는지 볼래요?"
	if _weather=="Wind" and who in ["food","market","seeds"]: return "바람이 세서 천막 끈을 한 번 더 묶었어."
	if _weather=="Rain" and who=="farmer": return "오늘은 물꼬만 보고 가려고. 저쪽 밭에 물이 고였어."
	match who:
		"village": return "회관에서 메밀차 한 잔 마시고 가게." if m>900 else "아침에 걷다 보면 밤새 달라진 게 보여."
		"farmer": return {"Spring":"얼었던 흙이 잘 풀리네. 오늘은 씨 놓기 좋겠다.","Summer":"해가 머리 위로 오기 전에 물부터 주려고.","Autumn":"한 수레 싣고도 고추가 아직 한 이랑이나 남았어.","Winter":"봄에 쓸 농기구를 미리 손질해 두는 중이야."}[_season]
		"grandma": return {"Spring":"냉이 무칠 땐 뿌리도 남겨 봐. 향이 거기 있거든.","Summer":"장마 오기 전에 말려 둔 나물이 요긴하네.","Autumn":"잣나무 그늘이 서늘해졌지? 표고가 날 때야.","Winter":"올겨울엔 잘 말려 둔 시래기로 국을 많이 끓였지."}[_season]
		"seeds": return "오늘 장날이라 바구니가 동이 났네." if _market else "저 앞줄은 오늘 새벽에 들여온 거야."
		"mail": return "고갯길은 햇볕 드는 쪽부터 돌아요." if m<780 else "오늘 마지막 편지는 저 빨간 지붕집으로 가요."
		"food": return "아침에 찾는 분이 많아서 주먹밥을 넉넉히 빚었어요." if m<720 else "늦게 밭에서 오면 들르세요. 불 켜 둘게요."
		"smith": return "사료 포대는 바닥에 닿지 않게 받쳐 놔야 해." if m<900 else "내일 쓸 여물통 하나만 더 고치고 들어가야지."
		"child": return "오늘 받아쓰기 다 맞았어요!" if m>920 and _day%7 not in [0,6] and _season!="Winter" else "가방 안에 딱지 있어요. 비밀이에요."
		"market": return "오늘은 어디서 왔어? 아침에 딴 게 제일 먼저 팔리네."
	return "이제 슬슬 저녁 준비를 해야겠네." if m>960 else "바람이 솔솔 불어오니 일할 맛이 나네."

func _sample(who:String,minute:float) -> Dictionary:
	var track:Array=_plans[who]
	if track.is_empty() or minute<track[0][0] or minute>=track[-1][1]: return {}
	var lo:=0
	var hi:=track.size()
	while lo<hi:
		var mid:=(lo+hi)>>1
		if track[mid][1]<=minute: lo=mid+1
		else: hi=mid
	if lo>=track.size(): return {}
	var s:Array=track[lo]
	var act:String=s[5]
	if act=="away": return {}
	var span:float=s[1]-s[0]
	var ratio:=clampf((minute-s[0])/span,0.0,1.0)
	var p:Vector2=s[2].lerp(s[3],ratio)
	var walking:bool=s[2]!=s[3]
	var nameplate:String=PEOPLE[who][0]
	var spot:String=s[6]
	var covered:=not walking and spot in ["tea_l","tea_r","home_e","home_w","iron","seed","store","porch","hall","stall"]
	var label:String=LABEL[act]
	if walking and act=="walk": label=ROUTE_NAMES.get(spot,"마을길")+" 쪽으로"
	elif act=="inspect" and who=="mail": label="우편물 배달"
	elif act=="stock" and who=="smith": label="사료 정리"
	elif act=="inspect" and who=="farmer" and _weather=="Rain": label="물꼬 보기"
	elif act=="stock" and who=="market": label="좌판 정리"
	var alpha:=clampf(minf(minute-track[0][0] if track[0][0]>START else 1.0,track[-1][1]-minute),0.0,1.0)
	if who=="child" and _day%7 not in [0,6] and _season!="Winter":
		if minute<472: alpha=minf(alpha,472-minute)
		elif minute>=928: alpha=minf(alpha,minute-928)
		else: return {} # Last walking segment can end a fraction after 07:52.
	var phase:=minute*float(PEOPLE[who][3])*0.35+float(PEOPLE[who][1])
	return {"id":who,"frame":PEOPLE[who][1],"sheet":"village_life" if who in NEW_FRAMES else "neighbors",
		"pos":p,"walking":walking,"facing":s[4],"activity":act,"phase":fposmod(phase,TAU),
		"spot":spot,"name":nameplate,"label":label,"line":_line(who,act,minute),"covered":covered,
		"lesson":TEACHERS.get(who,""),"opacity":alpha}

func residents(farm) -> Array:
	if _day!=farm.day or _weather!=farm.weather_name() or _season!=farm.season_name(): _build(farm)
	var now:=float(farm.minute_of_day)+float(farm._clock_fraction)
	if now<START: return []
	var result: Array=[]
	for who in _plans:
		var pose:=_sample(who,now)
		if not pose.is_empty(): result.append(pose)
	return result

# A few conversations have a shared rendezvous. Each remark appears once
# during that meeting, with silence in between. No task or inventory effect.
static func remark(person:Dictionary,minute:float,season:String,weather:String) -> String:
	if person.walking or person.opacity<0.8: return ""
	var who:String=person.id
	if minute>=468 and minute<472 and who=="mail": return "이장님, 편지 왔어요!"
	if minute>=473 and minute<477 and who=="village": return "아랫집 것도 줘 봐."
	if minute>=711 and minute<716 and who=="grandma":
		return {"Spring":"냉이 좀 더 무쳤어.","Summer":"보리차 한 잔 할까?","Autumn":"올해 무가 달아.","Winter":"뜨거울 때 먹어."}[season]
	if minute>=718 and minute<723 and who=="village": return "이 맛에 일하지."
	if minute>=960 and minute<964 and who=="child": return "다녀왔습니다!"
	if minute>=965 and minute<969 and who=="grandma": return "손부터 씻어라."
	if minute>=377 and minute<381 and who=="village": return "눈길 조심해요." if weather=="Snow" else "일찍 나왔네!"
	return ""

# Opportunities arise during ordinary rounds. A missed moment comes round again.
const MOMENTS := {
	"farm":["첫 이랑","만식과 물이 빠질 쪽으로 첫 이랑을 냈다.","농사 손길"],
	"ranch":["사료 포대","태경과 마른 짚을 깔고 사료 포대를 옮겼다.","교감"],
	"forest":["정자 새참","순덕 어르신이 새참 보자기에 그린 버섯 자리를 기억했다.","산림 감각"],
	"explore":["첫 편지","현우를 따라 손가락으로 배달 지도의 지름길을 짚어 봤다.","집중력"]
}
static func moment(who:Dictionary,farm) -> String:
	if who.is_empty() or who.walking or who.opacity<0.8: return ""
	var m:int=farm.minute_of_day
	var field:String=who.lesson
	if field=="" or farm.life.remembered(field): return ""
	match who.id:
		"farmer":
			if farm.season_name()=="Spring" and m<720 and who.spot in ["garden","sprouts","eastbed"]: return field
		"smith":
			if farm.day%5==0 and m<720 and who.spot=="sacks" and who.activity=="stock": return field
		"grandma":
			if 710<=m and m<750 and who.spot=="tea_r": return field
		"mail":
			if 468<=m and m<483 and who.spot=="post": return field
	return ""
