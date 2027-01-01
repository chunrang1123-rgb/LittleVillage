extends RefCounted
## The shopkeepers, diners, walkers and labourers on the new roads follow the
## same clock as the older part of the village. Sampling never advances a timer.
const Food = preload("res://scripts/eateries.gd")
const Sun = preload("res://scripts/seasonal_light.gd")
const Map = preload("res://scripts/district.gd")
const OWNERS := [
	["characters",3,"양념 졸이기","오늘은 옥수수가 달아서 조청을 덜 넣었어."],
	["neighbors",9,"감자 갈기","감자 갈아 놓은 게 금세 동나네요. 한 장 더 부칠까요?"],
	["neighbors",7,"어묵 끓이기","다시마 우린 물에 무를 듬뿍 넣고 끓였지."],
	["characters",7,"찌개 끓이기","묵은지 볶는 소리 들으니까 배고파지지 않아요?"],
	["characters",11,"면 뽑기","아랫집 꼬마도 오늘부턴 짜장 한 그릇을 다 먹더라고."],
	["neighbors",13,"차 우리기","옥수수나 단호박을 가져오시면 제가 따뜻하게 우려 드릴게요."],
]
# Arrival minute, restaurant, neighbour, eating time, entrance from the market.
# Some neighbours stop again on their way home. The named visitor at each
# appointment has enough time to leave the street before the next one.
const DINERS := [
	["바닷일 하는 윤슬","neighbors",2,"물때가 바뀌기 전에 얼른 한술 뜨고 가려고요."],
	["현장 기사 선우","neighbors",4,"다리 건너 공사 끝나면 저녁에 또 올게요."],
	["등산객 유진","neighbors",6,"오늘은 능선 끝 마을까지 걸어가 볼까 해요."],
	["강아지와 온 단우","neighbors",14,"우리 밤이는 먹을 때 무릎에서 내려올 생각을 안 해요."],
	["장 보러 온 연화","neighbors",5,"집에서 가져온 냉이 한 소쿠리랑 두부 한 모를 바꿨어."],
	["낚시꾼 재민","neighbors",3,"낚싯대 드리운 채로 점심때가 다 된 줄도 몰랐네요."],
]
const VISITS := [
	[515,5,4,18,true],[884,5,2,24,true],[1053,5,3,20,true],
	[387,3,0,22,false],[448,3,1,19,true],[532,3,2,21,false],
	[615,4,5,25,false],[673,0,4,14,true],[693,3,0,28,false],
	[709,4,1,32,true],[723,0,3,21,true],[770,4,2,18,false],
	[835,3,4,18,true],[902,2,3,23,false],[987,1,5,21,false],
	[1026,0,1,20,false],[1066,3,0,28,true],[1084,2,4,18,true],
	[1102,1,2,36,false],[1113,4,5,21,false],[1153,0,3,32,true],
	[1188,2,1,19,true],[1217,4,0,15,false],[1254,1,5,34,false],
	[1290,0,2,21,true],[1329,2,0,24,false],[1358,1,1,26,true],
]
# The helpers are employees and neighbours, not owners of the player's sites.
# Each path stays on the apron and approach, leaving the doorway clear.
const WORKERS := [
	["밭일 돕는 경자",9,360,Vector2(240,5),Vector2(301,5),"hoe","이랑 살피기","처음엔 저쪽 밭부터 한 줄씩 천천히 해 봐요."],
	["여물 나르는 진수",8,398,Vector2(433,415),Vector2(334,415),"stock","여물 나누기","여물을 잘게 써는 동안 송아지가 옆에서 기다리고 있어요."],
	["산림 일꾼 창호",6,366,Vector2(-447,131),Vector2(-413,177),"inspect","나이테 세기","이 옹이 둘 사이로 봄이 몇 번을 지났을까?"],
	["광부 온유",4,462,Vector2(-598,-18),Vector2(-634,86),"repair","곡괭이 손질","한 번만 더 갈고 나면 바위가 좀 만만해지겠지."],
	["짐 나르는 은실",7,412,Vector2(-200,81),Vector2(-165,177),"stock","바구니 정리","손님이 오시면 제일 먼저 빈 바구니부터 내드려요."],
	["측량 기사 영호",11,522,Vector2(-250,426),Vector2(-184,426),"inspect","경계 살피기","아주 옛날에는 이 구부러진 길이 다 논두렁이었대요."],
]
# The same neighbours have new work and stories once a site changes hands.
const AFTER := [
	["가공소 경자","stock","병 정리","여기서 난 당근을 이제 우리 동네에서 바로 짜는구나."],
	["유가공소 진수","inspect","숙성 기록","치즈 숙성 날짜는 이 수첩에 하루도 안 빼놓고 적어요."],
	["제재소 창호","inspect","나뭇결 살피기","저 판재 끝이 조금 휘었어. 따로 모아 두자."],
	["구리 작업장 온유","repair","공구 손질","여기서 만든 동판으로 대문에 작은 문패 하나 달까 해요."],
	["지원자 은실","wave","일자리 문의","채소라면 자신 있어요. 가게에서 일손을 구하시나요?"],
	["밭지기 영호","hoe","고랑 고르기","돌을 고르던 땅에 벌써 이렇게 이랑이 났네요."],
]
# The market changes hands, but the counter is staffed only after hiring.
# Routes sit on separate strips of the apron so even three staff leave the door clear.
const CLERKS := [
	["채소 담당",Vector2(-53,26),Vector2(-72,65),"채소 고르기","지금 갓 들어온 채소예요. 싱싱할 때 드세요!","채소는 시든 잎부터 떼어 놓으면 한결 보기 좋아요."],
	["산나물 담당",Vector2(55,23),Vector2(82,59),"산나물 다듬기","산에서 나는 것들은 향만 맡아 봐도 알아요.","나물은 데치는 법도 같이 알려 드리면 더 잘 팔려요."],
	["축산물 담당",Vector2(-112,15),Vector2(-129,56),"축산물 포장","달걀은 깨지지 않게 짚을 깔고 담아 드려요.","우유는 볕을 피해서 여기 그늘에 둘게요."],
]
const WALKERS := [
	["풀잎 할머니","neighbors",15,Vector2(3304,-754),Vector2(4434,-754),"산책","아침 물안개 걷히는 걸 보고 나면 하루가 시작된 것 같아."],
	["사진가 인호","characters",15,Vector2(3236,1151),Vector2(4523,1151),"물빛 감상","해가 저 다리에 걸리는 순간을 기다리고 있어요."],
	["꽃집 다솔","outings",8,Vector2(1598,-773),Vector2(2288,-758),"우편물 찾기","네모난 봉투 보셨어요? 올해 심을 꽃씨를 주문했거든요."],
	["방앗간 형배","neighbors",8,Vector2(470,1099),Vector2(1332,1057),"쌀자루 살피기","햅쌀 찧는 날에는 이 골목에 고소한 냄새가 가득해."],
]
const PACES := {"Snow":0.82,"Rain":0.90}
const SEASONS := {"Spring":"바람에 꽃잎이 날려서 가게 문을 활짝 열었어요.","Summer":"이 시간만 되면 다들 시원한 걸 찾아요.","Autumn":"뒷산 물든 게 주방 창으로도 보여요.","Winter":"냄비가 끓기 시작해야 가게 안도 훈훈해져요."}

static func _person(key:String,who:String,sheet:String,frame:int,minute:float,speed:float,alpha:float) -> Dictionary:
	return {"id":key,"name":who,"sheet":sheet,"frame":frame,"pos":Vector2.ZERO,"facing":Vector2.RIGHT,
		"phase":fposmod(minute*speed*0.35+frame,TAU),"walking":false,"opacity":clampf(alpha,0,1),
		"activity":"talk","spot":key,"covered":false,"label":"","line":"","lesson":""}

static func _job(p:Dictionary,act:String,label:String,line:String) -> void:
	p.activity=act
	p.label=label
	p.line=line

# Walk back and forth with a longer stop at the workbench than at the road.
# Schedule the same speed on both legs. No teleport at a cycle boundary.
static func _round(p:Dictionary,a:Vector2,b:Vector2,t:float,speed:float,stay:float,stop:float) -> int:
	var walk:=a.distance_to(b)/speed
	var m:=fposmod(t,stay+stop+2.0*walk)
	if m<stay:
		p.pos=a
		p.facing=b.direction_to(a)
		return 0
	if m>=stay+walk and m<stay+walk+stop:
		p.pos=b
		p.facing=b.direction_to(a)
		return 1
	p.walking=true
	var outgoing:=m<stay+walk
	p.pos=a.lerp(b,(m-stay)/walk) if outgoing else b.lerp(a,(m-stay-walk-stop)/walk)
	p.facing=a.direction_to(b) if outgoing else b.direction_to(a)
	return 2

static func _host(idx:int,farm,minute:float,weather:String,season:String) -> Dictionary:
	var place:Dictionary=Food.PLACES[idx]
	var artist:Array=OWNERS[idx]
	var elapsed:float=minute-place.start
	var left:float=place.end-minute
	var speed:float=(16+idx)*PACES.get(weather,1.0)
	var p:=_person("cook_%d"%idx,place.title+" "+place.host,artist[0],artist[1],minute,speed,minf(elapsed+0.5,left))
	var front:Vector2=Map.DINERS[idx]
	var shift:=_round(p,front+Vector2(-35,13),front+Vector2(-54,34),elapsed,speed,8+posmod(farm.day+idx*7,8),6+idx)
	p.covered=shift==0
	if shift==2:
		_job(p,"carry","상 내기","뜨거워요. 잠깐만 길 좀 내주실래요?")
	elif left<=15:
		_job(p,"sweep","마감 준비","마지막 손님 나가시면 문 닫고 들어가려고요.")
	elif shift==0:
		p.facing=Vector2.RIGHT
		_job(p,"cook",artist[2],artist[3])
	elif weather=="Snow":
		_job(p,"shovel","눈 치우기","문간에 쌓인 눈을 벌써 세 번이나 쓸었네요.")
	elif weather=="Rain":
		_job(p,"wave","손님 맞이","거기 말고 안쪽으로 와요. 처마에서 물이 뚝뚝 떨어져요.")
	elif elapsed<55:
		_job(p,"sweep","가게 앞 쓸기","안으로 들어와요. 방금 문 열었어요.")
	else:
		_job(p,"wave","단골 맞이",SEASONS[season])
	return p

# Seats and workspaces are on opposite sides of each shop. Guests at the
# riverside tent have to turn the corner before reaching their stools.
static func _diner(entry:Array,farm,minute:float,weather:String) -> Dictionary:
	var idx:int=entry[1]
	var guest:int=entry[2]
	var arrival:float=entry[0]+posmod(farm.day+guest,5)-2
	var departure:float=arrival+entry[3]
	if minute<arrival-110 or minute>=departure+110: return {}
	var speed:float=(26+guest)*PACES.get(weather,1.0)
	var seat:Vector2=Map.DINERS[idx]+(Vector2(30,37) if idx==2 else Vector2(37,19))
	var west:bool=entry[4]
	# Join the main street near each venue. The riverside detour and the
	# slower walking speed in snow must still leave time between visits.
	var start_x:=maxf(1671,seat.x-150) if west else minf(5217,seat.x+150)
	var approach:=Vector2(start_x,176+guest%3*5)
	var turn:=Vector2(3125 if idx==2 else seat.x,approach.y)
	var path:=[approach,turn,seat]
	if idx==2: path=[approach,turn,Vector2(turn.x,seat.y),seat]
	if idx==Food.CAFE:
		# Walk around the veranda, not through the wall behind the counter.
		path=[approach,Vector2(3078,approach.y),Vector2(3078,seat.y),seat]
	var length:=0.0
	for i in range(1,path.size()): length+=path[i-1].distance_to(path[i])
	# Mirror the distance from the table, so the return journey precisely
	# retraces the route. A day or weather change adjusts the walk, not lunch.
	var travel:=maxf(arrival-minute,minute-departure)
	if speed*travel>=length: return {}
	var place:Dictionary=Food.PLACES[idx]
	var human:Array=DINERS[guest]
	var p:=_person("visitor_%d"%guest,human[0],human[1],human[2],minute,speed,length/speed-travel)
	p.spot=place.title
	p.covered=travel<=0.0
	if not p.covered:
		var distance:=length-speed*travel
		for i in range(1,path.size()):
			var a:Vector2=path[i-1]
			var b:Vector2=path[i]
			var d:=a.distance_to(b)
			if distance<=d or i==path.size()-1:
				p.pos=a.move_toward(b,distance)
				p.walking=true
				p.facing=a.direction_to(b) if minute<arrival else b.direction_to(a)
				break
			distance-=d
		if minute<arrival: _job(p,"walk",place.title+" 가는 길",human[3])
		else: _job(p,"walk","식사 후 산책","이만큼 걸으면 배도 슬슬 꺼지겠지요?")
		return p
	p.pos=seat
	p.facing=Vector2.LEFT
	var order:=posmod(farm.day+guest,Food.CAFE_PAID if idx==Food.CAFE else place.menu.size())
	var dish:String=place.menu[order].name
	var cup:bool=idx==Food.CAFE and order<4
	if minute<arrival+3:
		p["remark"]="%s 주세요!"%dish
		_job(p,"talk","주문하기","여기 %s %s 주세요!"%[dish,"한 잔" if cup else "하나"])
	else: _job(p,"lunch",dish+(" 마시는 중" if cup else " 먹는 중"),human[3])
	return p

static func _worker(idx:int,minute:float,day:int,weather:String,season:String,owned:bool) -> Dictionary:
	var w:Array=WORKERS[idx]
	var elapsed:float=minute-w[2]
	var left:=float(Sun.sun_times(day).y-idx*9)-minute
	if elapsed<0 or left<=0: return {}
	var speed:float=(19+idx)*PACES.get(weather,1.0)
	var next:Array=AFTER[idx]
	var p:=_person("helper_%d"%idx,next[0] if owned else w[0],"neighbors",w[1],minute,speed,minf(elapsed+0.5,left))
	var step:=_round(p,w[3],w[4],elapsed,speed,11+posmod(day+idx*3,8),7+idx)
	p.covered=step==0
	if owned and idx==4:
		_job(p,"walk" if step==2 else next[1],next[2],next[3])
	elif step==2:
		_job(p,"carry","작업 중","이것만 마저 옮겨 놓고 얘기해요.")
	elif minute>=700+idx*6 and minute<750+idx*6:
		_job(p,"warm" if season=="Winter" else "lunch","새참","오늘은 보리주먹밥에 무장아찌를 싸 왔어요.")
	elif weather=="Snow":
		_job(p,"shovel","눈 치우기","일 마치고 돌아갈 때는 길이 얼어붙을 것 같아요.")
	elif step==0 and weather=="Rain":
		_job(p,"shelter","비 피하기","장화를 신고 와서 다행이네요. 흙이 잔뜩 젖었어요.")
	elif left<20:
		_job(p,"sweep","뒷정리","오늘은 여기까지 하고 일찍 들어가요.")
	elif owned:
		_job(p,next[1],next[2],next[3])
	elif step==1:
		_job(p,"stock" if idx in [1,4] else "inspect","일감 확인",w[7])
	elif idx in [0,5] and season=="Winter":
		_job(p,"repair","농기구 손질","얼었던 흙이 풀리기 전에 자루부터 새로 달아야지.")
	else:
		_job(p,w[5],w[6],w[7])
	return p

static func _clerks(farm,minute:float,weather:String,season:String) -> Array:
	var start:int=WORKERS[4][2]
	var left:=float(Sun.sun_times(farm.day).y-36)-minute
	if minute<start or left<=0: return []
	var site:Dictionary=farm.coop.rows(farm)[4]
	var staff:=[]
	for idx in farm.coop.shop.staff:
		var c:Array=CLERKS[idx]
		var person:Dictionary=farm.coop.shop.PEOPLE[idx]
		var speed:float=(21+idx)*PACES.get(weather,1.0)
		var elapsed:=minute-start
		var p:=_person("helper_4" if idx==0 else "clerk_%d"%idx,c[0]+" "+person.name,person.sheet,person.frame,minute,speed,minf(elapsed+0.5,left))
		var counter:Vector2=Map.SITES[4]+c[1]
		var step:=_round(p,counter,Map.SITES[4]+c[2],elapsed,speed,13+posmod(farm.day+idx,5),5+idx)
		p.covered=step==0
		var lunch:int=702+idx*24
		if step==2:
			_job(p,"carry" if site.processing else "walk","가게 앞 한 바퀴","저쪽 진열대까지 한번 보고 올게요.")
		elif minute>=lunch and minute<lunch+20:
			_job(p,"warm" if season=="Winter" else "lunch","새참","한 사람씩 번갈아 가며 새참을 먹어요.")
		elif site.ready:
			_job(p,"inspect","정산 기다리기","이번에 내놓은 건 다 팔렸어요. 안에서 정산해 주세요.")
		elif site.processing:
			if step==0: _job(p,"stock",c[3],c[4])
			else: _job(p,"wave","손님 맞이",c[4])
		elif left<20:
			_job(p,"sweep","가게 앞 쓸기","오늘은 이만 정리하고 들어갈게요.")
		elif weather=="Snow" and step==1:
			_job(p,"shovel","눈 치우기","손님들 발이 미끄럽지 않게 눈을 치워 두려고요.")
		elif weather=="Rain" and step==0:
			_job(p,"shelter","비 피하기","비에 젖지 않게 바구니를 안으로 들여놨어요.")
		else:
			_job(p,"inspect" if step==0 else "sweep","진열 준비",c[5])
		staff.append(p)
	return staff

static func _stroll(idx:int,minute:float,day:int,weather:String,season:String) -> Dictionary:
	var row:Array=WALKERS[idx]
	var start:float=[386,477,487,381][idx]
	var left:=float(Sun.sun_times(day).y)+float([-15,9,-42,-94][idx])-minute
	var elapsed:=minute-start
	if elapsed<0 or left<=0: return {}
	var speed:float=(14+idx*3)*PACES.get(weather,1.0)
	var cold:=idx==2 and season=="Winter"
	var p:=_person("stroll_%d"%idx,row[0],"snow_friends" if cold else row[1],4 if cold else row[2],minute,speed,minf(elapsed,left))
	var step:=_round(p,row[3],row[4],elapsed,speed,14+posmod(day,7),21-idx*6)
	if idx==2:
		if step==2: _job(p,"walk","꽃집 오가는 길","꽃씨가 봉투 속에서 달그락거려요.")
		elif step==0: _job(p,"inspect",row[5],row[6])
		elif season=="Winter": _job(p,"warm","화분 보온","화분을 해 질 무렵엔 꼭 안에 들여놔요.")
		elif weather=="Rain": _job(p,"wave","꽃 구경","가만 보세요. 꽃잎마다 물방울이 맺혔어요.")
		else: _job(p,"water","화분 물 주기","아침마다 여기서 나비를 만나거든요.")
	elif idx==3:
		if step==2: _job(p,"carry","떡 배달","방금 나온 가래떡이야. 식기 전에 전해 드리려고.")
		elif step==1: _job(p,"stock",row[5],row[6])
		else: _job(p,"talk","주문 받기","인절미는 콩가루를 넉넉하게 묻혀 달라고 하시네.")
	elif step==2:
		_job(p,"walk","다리 건너는 중","난간 너머로 물고기들이 보이지요?")
	elif weather=="Rain":
		_job(p,"wave","개울 살피기","어제보다 물이 불었네요. 돌다리가 안 보여요.")
	elif season=="Winter":
		_job(p,"warm","손 녹이기","아침에 챙긴 생강차 덕에 아직은 견딜 만해.")
	else:
		_job(p,"sit" if idx==0 else "inspect",row[5],row[6])
	return p

static func people(id:String,farm) -> Array:
	var people_here:=[]
	if id not in ["village","westfield"] or farm==null: return people_here
	var now:=float(farm.minute_of_day)+float(farm._clock_fraction)
	if now<360 or now>=1440: return people_here
	var weather:String=farm.weather_name()
	var season:String=farm.season_name()
	if id=="village":
		for i in Food.PLACES.size():
			if Food.is_open(i,farm): people_here.append(_host(i,farm,now,weather,season))
		for entry in VISITS:
			var diner:=_diner(entry,farm,now,weather)
			if not diner.is_empty(): people_here.append(diner)
		for i in WALKERS.size():
			var walker:=_stroll(i,now,farm.day,weather,season)
			if not walker.is_empty(): people_here.append(walker)
	else:
		for i in WORKERS.size():
			if i==4 and farm.coop.stage(i)>0 and not farm.coop.shop.staff.is_empty():
				people_here.append_array(_clerks(farm,now,weather,season))
				continue
			var worker:=_worker(i,now,farm.day,weather,season,farm.coop.stage(i)>0)
			if not worker.is_empty(): people_here.append(worker)
	return people_here
