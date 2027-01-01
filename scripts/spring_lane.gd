extends RefCounted
## Side alleys connect the rearranged residential courts to pedestrian paths.
const S=preload("res://scripts/spring_square.gd")
const Street=preload("res://scripts/street_people.gd")
const Gardens=preload("res://scripts/terrace_gardens.gd")
const PATHS:=[
	[23,805,-92,806,-67,786,-26,803,13,829,52,835,138],
	[17,791,-19,733,-5,674,20],
	[21,810,30,865,-4,881,-47,931,-82,977,-90,1042,-137,1042,-170],
	[18,921,-160,952,-150,996,-127,1032,-130],
	[15,649,-161,609,-142,565,-166,564,-191],
	[17,1414,-362,1452,-440,1518,-470,1543,-561],
	[17,1520,-468,1630,-429,1720,-450,1821,-402,1899,-413],
	[16,1902,-415,1877,-351],
	[13,2304,-352,2287,-408],
	[18,2452,-374,2527,-429,2618,-483,2635,-545],
	[20,2279,505,2350,484,2430,528,2472,533],
	[17,2677,463,2652,510,2670,544],
	[16,2246,922,2334,947,2422,994,2502,1051,2590,1050]]
const TREES:=[
	[515,-153,64,1],[633,-173,80,4],[699,-196,61,1],[756,-215,68,7],
	[922,-192,79,1],[965,-179,49,3],[962,-55,58,7],[867,-54,61,1],[629,-43,68,7],
	[761,30,52,1],[862,75,61,4],[1419,-586,93,1],[1653,-540,78,4],[1733,-451,60,1],
	[2226,-390,61,1],[2353,-481,65,4],[2539,-513,77,1],[2734,-517,93,4],
	[2216,459,66,1],[2349,505,71,4],[2592,452,61,1],[2762,410,84,7],
	[2344,870,77,1],[2478,981,80,4],[2700,980,76,1]]
const SEASONS:=[
	["아침마다 물에 뜬 꽃잎을 건져. 오늘은 세어 보다가 그만뒀어.","돌틈에 난 싹 좀 봐요. 저 작은 데도 봄이 왔네요."],
	["장 보러 가기 전에 여기서 손목을 식히면 한결 낫지.","돌계단이 달궈져서 고양이는 그늘로 이사했어요."],
	["샘물에 단풍이 비치니까 꼭 감잎차 같아.","오늘은 바람이 계곡 쪽에서 올라오네요. 벌써 가을 냄새가 나요."],
	["눈을 쓸어 놓고 돌아서면 참새가 꼭 다녀가.","샘 가장자리에 작은 고드름이 달렸어요. 맑은 소리가 나요."]]

static func people(farm)->Array:
	var result:=[]
	var minute:=float(farm.minute_of_day)+float(farm._clock_fraction)
	var wet:bool=farm.weather_name() in ["Rain","Snow"]
	for i in 2:
		var start:=425.0+130*i
		var leave:=1050.0+65*i-140*int(wet)-50*int(farm._season_index()==3)
		if minute<start or minute>=leave:continue
		var rate:=16.0-4*int(wet)
		var who:=Street._person("spring_"+str(i),["샘지기 복례","석공 정수"][i],"neighbors",[15,8][i],minute,rate,minf(minute-start,leave-minute))
		var a:Vector2=[Vector2(755,-135),Vector2(860,-144)][i]
		var b:Vector2=[Vector2(704,-155),Vector2(910,-167)][i]
		var phase:=Street._round(who,a,b,minute-start,rate,22-i*4,7+i*2)
		var line:String=SEASONS[farm._season_index()][i]
		if farm.weather_name()=="Rain":line=["빗방울이 떨어질 때마다 동그라미가 번지네.","비 오는 날은 꼭 물가에 발자국이 찍혀요. 저건 고양이네요."][i]
		if phase==0:
			who.facing=Vector2.RIGHT if not i else Vector2.LEFT
			Street._job(who,"wave" if i==0 else "talk","샘가에서 한숨 돌리기",line)
		elif phase==1:
			Street._job(who,"sweep" if not i else "inspect",["낙엽 쓸기","돌계단 살피기"][i],line)
		else:Street._job(who,"walk","마당 한 바퀴",line)
		result.append(who)
	return result

static func at_water(p:Vector2)->bool:
	return ((p-S.CENTER)/Vector2(53,41)).length_squared()<=1

static func water(f)->String:
	if f.frontier and f.fields.water<f.can_capacity():return "마중샘  ·  "+f.fields.fill(f)
	return ["꽃잎이 물살을 타고 돌다가, 하나씩 가장자리로 밀려나요.","손끝이 얼얼할 만큼 시원한 물이에요.","맑은 물에 붉은 단풍과 기와지붕이 나란히 비쳐요.","아주 가는 물줄기 사이로 고드름이 반짝여요."][f._season_index()]

static func soil(c,view:Rect2)->void:
	for path in PATHS:
		if view.grow(364).has_point(Vector2(path[1],path[2])):
			c.scenery._ribbon(c,path,path[0],1,Color("ffecca" if c._farm._season_index()!=3 else "cecac4"))

static func ground(c,view:Rect2)->void:
	Gardens.ground(c,view)
	for tree in TREES:
		var p:=Vector2(tree[0],tree[1])
		if view.grow(100).has_point(p):c.scenery._tree(c,p,tree[2],tree[3])
	if not view.intersects(Rect2(474,-258,625,395)):return
	for i in 21:
		var p:=Vector2(808+sin(i*.71)*3,-84+i*5)
		if i>3:p.x-=(i-3)*1.6 if i<12 else 14-(i-12)*1.21
		for j in 3:
			var q:=p+Vector2(8*j-12,0)
			var extent:=Vector2(7+posmod(i*7+j*3,3),4)
			c.draw_rect(Rect2(q+Vector2(0,1),extent),Color("90795c"))
			c.draw_rect(Rect2(q,extent),Color(["eedaba","e0cda9","dac7a9","c5b29a"][posmod(i*i+3*j,4)] if c._farm._season_index()!=3 else "e5e6dc"))
	for a in [[779,-57],[767,-31],[836,-48],[848,-25],[917,-92],[645,-128],[628,-136],[953,-122],[940,-135],[816,24]]:
		var p:=Vector2(a[0],a[1])
		c._object(12 if c._farm._season_index()!=3 else 13,p,Vector2(29,21))
