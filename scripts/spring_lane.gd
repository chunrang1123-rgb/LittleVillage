extends RefCounted
## Side alleys connect the rearranged residential courts to pedestrian paths.
const S=preload("res://scripts/spring_square.gd")
const Street=preload("res://scripts/street_people.gd")
const Gardens=preload("res://scripts/terrace_gardens.gd")
const PATHS:=[
	[23,1489,-323,1491,-277,1454,-201,1486,-129,1534,-57,1545,102],
	[17,1463,-188,1356,-162,1247,-116],
	[21,1498,-98,1600,-160,1630,-240,1722,-305,1807,-320,1928,-406,1928,-468],
	[18,1704,-449,1761,-430,1843,-388,1909,-394],
	[15,1201,-451,1127,-416,1045,-460,1043,-506],
	[17,2616,-823,2686,-967,2808,-1022,2855,-1191],
	[17,2812,-1019,3016,-947,3182,-986,3369,-897,3513,-917],
	[16,3519,-921,3472,-802],
	[13,4262,-804,4231,-908],
	[18,4536,-845,4675,-947,4843,-1047,4875,-1161],
	[20,4216,781,4348,742,4496,824,4573,833],
	[17,4952,704,4906,790,4940,853],
	[16,4155,1553,4318,1599,4481,1686,4629,1791,4792,1790]]
const TREES:=[
	[953,-436,64,1],[1171,-473,80,4],[1293,-516,61,1],[1399,-551,68,7],
	[1706,-508,79,1],[1785,-484,49,3],[1780,-255,58,7],[1604,-253,61,1],[1164,-233,68,7],
	[1408,-98,52,1],[1595,-14,61,4],[2625,-1237,93,1],[3058,-1152,78,4],[3206,-987,60,1],
	[4118,-874,61,1],[4353,-1043,65,4],[4697,-1102,77,1],[5058,-1109,93,4],
	[4100,696,66,1],[4346,781,71,4],[4795,683,61,1],[5110,606,84,7],
	[4336,1456,77,1],[4584,1662,80,4],[4995,1660,76,1]]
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
		var a:Vector2=[Vector2(1442,-424),Vector2(1547,-433)][i]
		var b:Vector2=[Vector2(1391,-444),Vector2(1597,-456)][i]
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
	if not view.intersects(Rect2(1161,-547,625,395)):return
	for i in 21:
		var p:=Vector2(1495+sin(i*.71)*3,-373+i*5)
		if i>3:p.x-=(i-3)*1.6 if i<12 else 14-(i-12)*1.21
		for j in 3:
			var q:=p+Vector2(8*j-12,0)
			var extent:=Vector2(7+posmod(i*7+j*3,3),4)
			c.draw_rect(Rect2(q+Vector2(0,1),extent),Color("90795c"))
			c.draw_rect(Rect2(q,extent),Color(["eedaba","e0cda9","dac7a9","c5b29a"][posmod(i*i+3*j,4)] if c._farm._season_index()!=3 else "e5e6dc"))
	for a in [[1466,-346],[1454,-320],[1523,-337],[1535,-314],[1604,-381],[1332,-417],[1315,-425],[1640,-411],[1627,-424],[1503,-265]]:
		var p:=Vector2(a[0],a[1])
		c._object(12 if c._farm._season_index()!=3 else 13,p,Vector2(29,21))
