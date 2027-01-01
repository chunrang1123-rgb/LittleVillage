extends "res://scripts/room_plan.gd"
## The entry hall and its shift keep their original floor plan. Stairways are
## walkable floor tiles, with the same pathfinding as the desk on mouse input.
const WEST:=Vector2(248,276)
const EAST:=Vector2(392,276)
const NAMES:=["마을 기록실","건강 돌봄실","산마루 찻방"]
const TONES:=[Color("#86502e"),Color("#15675d"),Color("#605073")]
const LOCALS:=[[5,"이장님"],[12,"병동 안내원"],[15,"차를 내리는 할머니"]]
const ACTIVITIES:=[["장날 달력","씨앗 일지"],["건강 기록","오늘의 산책"],["창밖 풍경","차 한 잔"]]
const SEASON:={"Spring":"봄","Summer":"여름","Autumn":"가을","Winter":"겨울"}
const WEATHER:={"Clear":"맑음","Rain":"비","Wind":"바람","Snow":"눈"}
const TEAS:=["매화차","오미자 냉차","대추차","생강차"]
const SKY:=Rect2(168,43,304,56)
var storey:=1
var places:={}
var seen:={}
var _greeted:=false
var _cup:=false

func configure(i:int)->void:
	super(i)
	storey=1
	seen.clear()
	_greeted=false
	_cup=false
	places.clear()
	if i in [0,5]: places["up"]=WEST

func index()->int:
	return 0 if site==0 else storey-1

func move_to(level:int)->void:
	if site not in [0,5] or level<1 or level>(2 if site==0 else 3): return
	if storey==1: _greeted=talked
	storey=level
	ready=false
	if storey==1:
		super.configure(site)
		talked=_greeted
		places={"up":WEST}
		return
	shapes.clear()
	furniture.clear()
	places={"down":WEST}
	if site==5 and storey==2: places["up"]=EAST
	guest=[Vector2(316,168),Vector2(418,194),Vector2(173,188)][index()]
	if late_shift:
		guest=[Vector2(350,183),Vector2(230,181),Vector2(406,205)][index()]
	places["talk"]=(guest+Vector2(0,24)).snapped(Vector2(4,4))
	shapes.append(Rect2(guest-Vector2(16,12),Vector2(32,17)))
	# Each room has a different skyline, flooring, use and walking pattern.
	match index():
		0:
			places["left"]=Vector2(116,172)
			places["right"]=Vector2(516,172)
			_add(0,116,147,97)
			_add(14,516,147,98)
			for x in [41,195,439,597]: _add(29,x,140,64)
			for x in [64,566]: _add(10,x,290,70)
			_add(31,462,276,66)
			_add(1,146,272,55)
		1:
			places["left"]=Vector2(120,180)
			places["right"]=Vector2(504,172)
			_add(5,120,151,86)
			_add(1,45,144,52)
			_add(1,582,142,47)
			_add(29,504,147,81)
			for x in [56,145]: _add(4,x,276,83)
			_add(2,531,282,113)
			# The short privacy screen doesn't close the central hall.
			shapes.append(Rect2(174,256,24,18))
			shapes.append(Rect2(202,232,14,69))
		2:
			places["left"]=Vector2(220,124)
			places["right"]=Vector2(496,192)
			_add(23,501,163,90)
			_add(1,409,155,55)
			_add(1,593,154,61)
			_add(29,69,151,96)
			_add(17,112,270,85)
			_add(17,510,278,91)
			_add(1,587,273,50)
	furniture.sort_custom(func(a,b):return a[2]<b[2])

func free_at(p:Vector2)->bool:
	if storey==1: return super(p)
	if p.x<22 or p.x>618 or p.y<106 or p.y>305: return false
	for rect in shapes:
		if rect.has_point(p): return false
	return true

func nearest(p:Vector2,limit:=44.0)->String:
	var best:=""
	for key in places:
		var d:=p.distance_to(places[key])
		if d<limit:
			best=key
			limit=d
	return best

func clicked(p:Vector2)->String:
	for key in places:
		var target:Vector2=places[key]
		if key in ["up","down"]:
			if Rect2(target-Vector2(28,36),Vector2(56,67)).has_point(p): return key
		elif key=="left" and index()==2 and SKY.has_point(p): return key
		elif Rect2(target-Vector2(41,93),Vector2(82,106)).has_point(p): return key
	return ""

func action(where:String)->String:
	match where:
		"up": return "%d층으로 올라가기"%(storey+1)
		"down": return "%d층으로 내려가기"%(storey-1)
		"talk": return LOCALS[index()][1]+("와 이야기" if index()==2 else "과 이야기")
		"left": return ACTIVITIES[index()][0]
		"right": return ACTIVITIES[index()][1]
	return "창구에서 이야기하기" if storey==1 else "가까운 곳으로 이동"

func hint(p:Vector2)->String:
	var spot:=nearest(p)
	if spot=="up": return NAMES[0 if site==0 else storey]+"에 올라가 볼까요?"
	if spot=="down": return "왼쪽 계단은 아래층으로 이어져요."
	if storey==1:
		if places.size()>0 and p.distance_to(Vector2(320,282))<37: return "왼쪽 계단에서 E   ·   계단을 클릭해도 올라가요."
		return super(p)
	if spot=="talk": return "T  대화   ·   아래쪽 계단에서 층을 옮겨요."
	if spot!="": return "E로 둘러보기   ·   아래쪽 계단에서 층을 옮겨요."
	return "방향키로 걷기   ·   활동 자리나 계단을 클릭해 보세요."

# No free items, extra clock ticks, or additional paid shifts on upper floors.
func visit(farm,where:String)->Array:
	var row:=index()
	seen[str(row)+where]=true
	var s:int=SEASON.keys().find(farm.season_name())
	var v=farm.vitals
	var day:String="%s %d일  ·  %s"%[SEASON[farm.season_name()],farm.season_day(),WEATHER.get(farm.weather_name(),"맑음")]
	if where=="talk":
		var lines:Array=[
			["처음 여기 왔을 때도 저 나무가 있었지요.","기록실 사진 속 꼬마가 바로 나예요."],
			["창가 자리에 앉으면 버스 들어오는 게 잘 보여요.","한 층 더 올라가면 산 너머 해 지는 것도 보이고요."],
			["우리 집 뒤뜰에서 손수 말린 걸로 오늘은 "+TEAS[s]+"를 준비했어요.","오른쪽 찻상에 한 잔 따라 두었으니 천천히 들고 가요."]][row]
		return [LOCALS[row][1],lines[0],lines[1]]
	if row==0:
		if where=="left":
			var wait:=posmod(-farm.day,5)
			var note:="오늘은 오일장이 열려요." if wait==0 else "다음 오일장까지 %d일 남았어요."%wait
			return ["붉은 동그라미가 그려진 달력",day+"    ·    "+note,"중앙시장 장날에는 직접 차린 좌판에서 수확물을 팔 수 있어요."]
		var plant:String=["비 내리는 날","햇볕 좋은 날","바람 부는 날","눈 내리는 날"][s]
		return ["이장님의 씨앗 일지",SEASON[farm.season_name()]+"에는 "+plant+" 당근을 뽑아 보렴.","같은 밭에서도 그런 날엔 조금 특별한 당근이 나오곤 하더라."]
	if row==1:
		if where=="left":
			return ["오늘의 건강 기록", "체력 %d / %d      기력 %d / %d      마나 %d / %d"%[v.health,v.max_health,v.stamina,v.max_stamina,v.mana,v.max_mana],"1층은 외래 진료실과 접수 창구예요. 이곳에서는 기록을 확인해요."]
		var walked:bool=farm.travel.sport_day==farm.day
		return ["솔내공원 산책 모임","오늘 운동을 마쳤어요. 수고하셨어요!" if walked else "동쪽 솔내공원 입구에서 노란 깃발을 따라 한 바퀴 걸어 보세요.","둘레길과 운동 기구, 자유투 중 첫 성공에 하루 한 번 기력을 회복해요."]
	if where=="left":
		var hour:int=farm.minute_of_day
		var light:="저녁 창가에 주홍빛 노을이 비친다." if hour>=1020 and hour<1170 else "달빛에 능선이 겹겹이 내려앉았다." if hour>=1170 else "산허리를 따라 작은 마을들이 이어진다."
		return ["창가에서 본 산골  ·  "+day,light,["매화 핀 언덕 아래 밭고랑에 물이 고였다.","멀리 초록을 겹쳐 입은 산등성이가 깊다.","노란 은행나무가 버스 가는 길을 알려 준다.","눈 덮인 처마 위로 아궁이 연기가 피어오른다."][s]]
	var sip:="찻잔에 남은 향을 가만히 맡아 본다." if _cup else "따라 둔 차를 한 모금 마셨다."
	_cup=true
	return [TEAS[s],sip,["찻잔 위에 하얀 꽃잎 한 장이 떴다.","얼음이 잘그락 소리를 냈다. 새콤한 여름 맛이다.","주름진 대추 하나가 동동 떠 있다.","코끝이 알싸하다. 손을 감싸는 잔이 따뜻하다."][s]]

func _stairs(c,tone:Color)->void:
	for key in ["up","down"]:
		if not places.has(key): continue
		var p:Vector2=places[key]
		var dest:=storey+(1 if key=="up" else -1)
		c.draw_rect(Rect2(p-Vector2(29,25),Vector2(58,55)),DARK)
		for i in 7:
			var v:float=float(i if key=="up" else 6-i)/7.0
			var y:float=p.y-23+7*i
			c.draw_rect(Rect2(p.x-24,y,48,6),Color("b58050").lightened(v*0.43))
			c.draw_rect(Rect2(p.x-24,y,48,2),PALE)
		for x in [p.x-28,p.x+25]:
			c.draw_rect(Rect2(x,p.y-25,3,54),Color("dc9c64"))
			for y in [p.y-26,p.y+25]: c.draw_circle(Vector2(x+1,y),3.5,Color("ffd170"))
		c._panel(Rect2(p-Vector2(30,41),Vector2(60,16)),tone.darkened(0.15),3)
		c.line(("▲ " if key=="up" else "▼ ")+str(dest)+"층",int(p.x)-28,int(p.y)-29,56,11,PALE,HORIZONTAL_ALIGNMENT_CENTER)

func _panorama(c)->void:
	var minute:int=c._farm.minute_of_day
	var dusk:=minute>=1020 and minute<1170
	var night:=minute>=1170
	var sky:=Color("284575") if night else Color("f8ab77") if dusk else Color("8ec9dc")
	var s:=SEASON.keys().find(c._farm.season_name())
	var peak:Color=[Color("599268"),Color("327f62"),Color("b96535"),Color("dddfe5")][s]
	c.draw_rect(SKY.grow(4),DARK)
	c.draw_rect(SKY,sky)
	c.draw_circle(Vector2(383,59),10,Color("fff6c9"))
	for depth in 3:
		var shade:=sky.lerp(peak,0.36+depth*0.28)
		if night: shade=shade.darkened(0.38)
		for x in range(168,472,2):
			var height:=int(lerpf(34,15,depth/2.0)+sin(0.069*x+depth*2.4)*4+cos(0.034*x-depth*2.3)*7)
			c.draw_rect(Rect2(x,99-height,2,height),shade)
	for x in [178,215,231,371,423,450]:
		c.draw_rect(Rect2(x,89,11,8),Color("d9c7a0"))
		c.draw_rect(Rect2(x-2,86,15,4),Color("394550"))
		c.draw_rect(Rect2(x+4,91,4,5),Color("ffdd83") if night else DARK)
	for x in [168,243,319,395,469]:
		c.draw_rect(Rect2(x,43,3,56),DARK)
		c.draw_rect(Rect2(x+1,44,1,55),Color("b68c63"))
	c.draw_rect(Rect2(160,99,320,4),Color("e4aa6d"))

func _floor(c,tone:Color)->void:
	if storey==1:
		super(c,tone)
		_stairs(c,tone)
		return
	var room:=index()
	var board:Color=[Color("d6a56e"),Color("bdddd6"),Color("e4b789")][room]
	c.draw_rect(Rect2(7,35,626,279),DARK)
	c.draw_rect(Rect2(12,39,616,269),board.darkened(0.14))
	var tall:=24 if room==1 else 15
	var wide:=28 if room==1 else 56
	for y in range(95,308,tall):
		for x in range(12,628,wide):
			var r:=Rect2(x,y,wide-1,mini(tall-1,308-y))
			c.draw_rect(r,board.lightened(0.014*posmod(x*3+y*5,8)))
			if room!=1: c.draw_rect(Rect2(x+4,y+3,22,1),Color("fff6cf55"))
	c.draw_rect(Rect2(12,39,616,56),PALE.lerp(tone,0.22))
	for x in range(12,628,16): c.draw_rect(Rect2(x,40,2,49),tone.lightened(0.56))
	c.draw_rect(Rect2(12,89,616,7),tone.darkened(0.2))
	_panorama(c)
	for x in [30,550]:
		c._panel(Rect2(x,49,60,22),tone,3)
		c.line(ACTIVITIES[room][int(x>100)],x+2,64,56,11,PALE,HORIZONTAL_ALIGNMENT_CENTER)
	var rug:=Rect2(230,149,177,66)
	c.draw_rect(rug,tone)
	c.draw_rect(rug.grow(-4),PALE,false,1)
	c.draw_rect(rug.grow(-8),Color("ffffff17"))
	if room==1:
		c.draw_rect(Rect2(202,206,14,94),DARK)
		for y in range(207,298,7): c.draw_rect(Rect2(203,y,12,5),Color("73b4a8"))
		c.draw_rect(Rect2(315,177,6,22),PALE)
		c.draw_rect(Rect2(307,185,22,6),PALE)
	if room==2 and _cup:
		c.draw_rect(Rect2(485,182,18,5),Color("734c32"))
		c.draw_rect(Rect2(488,173,12,9),PALE)
		c.draw_rect(Rect2(490,173,8,2),Color("95462e"))
	_stairs(c,tone)

func draw(c,p:Vector2,d:Vector2,m:bool,f:float,labels:bool,tone:Color)->void:
	if storey==1:
		super(c,p,d,m,f,labels,tone)
		return
	_floor(c,tone)
	var placed:=false
	var rows:=furniture.duplicate()
	rows.append([-1,int(guest.x),int(guest.y),42])
	rows.sort_custom(func(a,b):return a[2]<b[2])
	for obj in rows:
		var w:int=obj[3]
		var x:int=obj[1]
		var y:int=obj[2]
		if not placed and p.y<y-4:
			_person(c,p,d,m,f)
			placed=true
		if obj[0]==-1:
			VisitorArt.draw(c,17+index(),LOCALS[index()][0],guest,p)
			Cue.draw(c,guest-Vector2(0,62),"..." if seen.has(str(index())+"talk") else "?")
		else:
			c.draw_rect(Rect2(x-w*0.4,y-5,w*0.8,6),Color("49242036"))
			Art.sprite(c,"desks" if obj[0]<16 else "interiors",obj[0]%16,Rect2(x-w/2,y-w,w,w))
	if site==5 and storey==2:ClinicLife.draw(c,true,p)
	if not placed: _person(c,p,d,m,f)
	for key in ["left","right","talk"]:
		var a:Vector2=places[key]
		if labels or a.distance_to(p)<46:
			var w:=112
			var x:=int(a.x)-w/2
			var y:=maxi(38,int(a.y)-103)
			c._panel(Rect2(x,y,w,18),tone.darkened(0.18),3)
			c.line(action(key),x+3,y+13,w-6,11,PALE,HORIZONTAL_ALIGNMENT_CENTER)
		elif key!="talk":
			c.draw_circle(a,7,tone)
			c.draw_circle(a,6,PALE,false,1)
			c.line("E",int(a.x)-6,int(a.y)+4,12,10,PALE,HORIZONTAL_ALIGNMENT_CENTER)
