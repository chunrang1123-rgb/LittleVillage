extends RefCounted
## Table coordinates are also the collision footprints. Negative IDs are
## purpose-built fittings. Each room has a separate floor, sight line and counter.
const Art=preload("res://scripts/minhwa_art.gd")
const TONES:=["a1392a","254969","956223","78372b","7e3226","255f50","294069","45634a","643959"]
const HOST:=["버거집 주인","운동화 가게 점원","제빵사","주방장","치킨집 사장님","사진반 선생님","방송반 선생님","셈 선생님","피아노 선생님"]
const AIR:=[
	"치익, 감자전 굽는 소리가 주문 번호를 부르는 목소리와 섞인다.",
	"비탈길을 걸어 보라며 작은 나무 경사판을 만들어 두었다.",
	"갓 구운 빵이 식는 동안 종이봉투가 바스락거린다.",
	"한쪽 벽에 가족사진과 손님들이 남긴 짧은 편지가 걸려 있다.",
	"치킨 상자를 접는 손은 바쁜데 라디오에선 느린 노래가 흐른다.",
	"동네에 열린 현관 전시실. 사진 한쪽에 찍힌 우리 집이 반갑다.",
	"복도 끝 스피커가 지직거리더니 익숙한 목소리가 울린다.",
	"벽에는 문제집 대신 시장에서 받은 영수증이 붙어 있다.",
	"계단을 오를 때부터 들린 피아노 소리가 잠깐 멎었다."
]
const FIT:=[
	[[26,63,144,78],[18,366,129,92],[27,535,132,85],[2,562,202,82],[-2,463,266,116],[-2,112,267,119],[1,588,292,47]],
	[[-3,104,144,144],[-3,263,140,118],[1,580,157,51],[2,517,277,119],[-6,140,252,153],[-3,67,206,72]],
	[[-4,81,144,143],[38,195,136,81],[-4,543,139,143],[-4,142,233,145],[-4,519,234,138],[1,48,265,49],[11,551,288,71]],
	[[19,321,133,77],[18,431,136,93],[1,554,139,50],[-2,548,203,105],[-2,516,280,128],[-2,116,286,121],[1,250,149,43]],
	[[26,64,142,82],[22,181,140,97],[11,292,130,77],[11,568,146,72],[-2,153,251,140],[2,552,290,83],[1,43,285,48]],
	[[28,97,140,90],[1,235,126,54],[29,564,139,90],[2,108,281,105],[-7,206,198,86],[-7,523,250,116],[1,434,278,53]],
	[[29,70,141,85],[34,375,133,71],[-8,521,132,98],[1,582,215,46],[2,103,269,113],[-8,466,254,129]],
	[[29,61,134,81],[28,164,133,86],[29,521,137,97],[1,597,158,39],[31,94,232,88],[31,215,274,85],[31,426,222,85],[31,552,270,83]],
	[[1,48,159,52],[29,337,142,84],[-5,482,149,125],[1,592,166,58],[2,95,289,92],[-5,500,274,148],[43,372,240,54]]
]
const WARM:=Color("ffe5a3")
const DARK:=Color("473332")

static func place(c)->void:
	for a in FIT[c.site]:c.plan._add(a[0],a[1],a[2],a[3])
	var p:Vector2=c.station
	c.plan.shapes.append(Rect2(p.x-71,92,142,p.y-108))
	c.plan.furniture.append([-1,p.x,p.y-23,132])
	c.plan.furniture.sort_custom(func(a,b):return a[2]<b[2])

static func _room(c)->void:
	var i:int=c.site
	var tile:bool=i in [0,1,4,5]
	var hue:Color=c._tone
	var night:bool=c._farm.minute_of_day>=1080
	var rainy:bool=c._farm.weather_name()=="Rain"
	var board:=Color(["e9c398","adbcbc","efc892","cb9062","c79a75","d6c8ae","c49b71","eac69b","b97951"][i])
	var wall:=hue.lerp(Color("fff4ce"),.76)
	c.draw_rect(Rect2(0,0,640,360),c.INK)
	c.draw_rect(Rect2(9,35,622,273),board.darkened(.14))
	var gap:int=23+i%4*2 if tile else 16+i%3*2
	var pitch:int=gap if tile else 76+i*3
	for y in range(92,308,gap):
		var row:=int((y-92)/gap)
		for x in range(9-(0 if tile else row%2*32),631,pitch):
			var left:=maxi(9,x)
			var shade:float=.1*((x-9)/pitch+row & 1) if tile else .012*posmod(x+row*7,10)
			var w:=mini(x+pitch,631)-left
			c.draw_rect(Rect2(left,y,w-1,mini(gap-1,308-y)),board.lightened(shade))
			if not tile and y<300 and w>27:c.draw_rect(Rect2(left+6,y+4,19,1),Color("f8e6ae55"))
	c.draw_rect(Rect2(9,35,622,57),wall.darkened(.12 if night else 0))
	for y in [35,82,89]:c.draw_rect(Rect2(9,y,622,4),hue)
	for x in range(20,625,18 if i in [2,3,8] else 46):
		c.draw_rect(Rect2(x,40,1,42),Color("914c3730"))
	for x in [[70,491,572],[125,284,582],[139,235,505],[95,274,474],[114,235,562],[95,197,575],[71,364,496],[95,534],[89,276,462]][i]:
		var k:=1 if i%2 else -1
		Art.sprite(c,"desks",3,Rect2(x-24,40,48,43),Color("7a80a2") if night else Color("becad9") if rainy else Color.WHITE)
		if not night and not rainy:
			c.draw_colored_polygon(PackedVector2Array([Vector2(x-18,94),Vector2(x+18,94),Vector2(x+25+38*k,191),Vector2(x-25+38*k,191)]),Color("fff7b93b"))
		if night:
			c.draw_circle(Vector2(x,70),32,Color("ffd7701d"))
			c.draw_circle(Vector2(x,73),13,Color("ffd7702a"))
	c.draw_rect(Rect2(9,92,622,7),Color("563e392e"))
	var sx:int=c.station.x
	c.button(Rect2(sx-72,43,144,25),["감자버거  ·  주문","산길과 물가","오늘 구운 빵","돈가스 정식","포장  ·  식사","솔빛 사진전","방송 중","오늘의 문제","작은 연주회"][i],hue,c.WHITE)
	if i==6:c.draw_circle(Vector2(sx+54,56),3,Color("ff6751") if sin(c._clock*4)>0 else DARK)
	if i in [3,5]:
		for x in ([360,412,553] if i==3 else [43,141,286,342]):
			_picture(c,x,75,41,int(x)%4)
	for x in [sx-89,sx+89]:
		c.draw_line(Vector2(x,35),Vector2(x,61),DARK,1)
		c.draw_circle(Vector2(x,63),19,Color("fff4a93c"))
		c.draw_circle(Vector2(x,64),7,WARM)
		c.draw_rect(Rect2(x-9,57,18,6),hue)
	c.draw_rect(Rect2(277,281,86,27),hue)
	c.draw_rect(Rect2(280,283,80,23),WARM,false,1)
	c.text("나가는 길",280,299,80,11,c.WHITE)
	c.draw_circle(c.station,11+sin(c._clock*3),c.GOLD,false,2)

static func _picture(c,x:float,y:float,w:float,n:int)->void:
	c.draw_rect(Rect2(x-w/2,y-w*.7,w,w*.7),DARK)
	c.draw_rect(Rect2(x-w*.44,y-w*.64,w*.88,w*.58),Color("b7dedd"))
	c.draw_circle(Vector2(x+w*.21,y-w*.51),w*.09,WARM)
	for k in 3:
		var xx:=x-w*.44+w*.21*k
		c.draw_colored_polygon(PackedVector2Array([Vector2(xx,y-w*.06),Vector2(xx+w*.19,y-w*(.47 if k%2 else .36)),Vector2(xx+w*.45,y-w*.06)]),Color(["8eb064","447c66","c17a44","e6eff2"][n]).darkened(k*.06))

	if n in [0,2]:
		for k in 4:
			c.draw_rect(Rect2(x-w*.43,y-w*.16+w*k*.026,w*.84,w*.026),Color("c28846") if k%2 else Color("ffdb7a"))
			c.draw_rect(Rect2(x-w*.39+w*k*.19,y-w*.24+k%2*2,w*.035,w*.1),DARK)
			c.draw_circle(Vector2(x-w*.373+w*k*.19,y-w*.27+k%2*2),w*.084,Color("ea8e45") if n==2 else Color("ffc1c4"))
	else:
		c.draw_rect(Rect2(x-w*.44,y-w*.22,w*.88,w*.16),Color("5395ac"))
		for k in 6:c.draw_rect(Rect2(x-w*.43+k*.13*w,y-(.1+.04*(k%3))*w,w*.117,1),Color("9ed6e6"))
		c.draw_rect(Rect2(x-w*.2,y-w*.25,w*.27,w*.13),Color("ab6836"))
		c.draw_rect(Rect2(x-w*.24,y-w*.26,w*.35,w*.04),Color("334756"))
		c.draw_rect(Rect2(x-w*.13,y-w*.19,w*.11,w*.07),WARM)

static func _fixture(c,id:int,x:int,y:int,w:int)->void:
	var wood:=Color("805039")
	var top:=Color("ce8956")
	var l:=x-w/2
	c.draw_rect(Rect2(l+2,y-6,w,9),Color("472c2a47"))
	match id:
		-1:
			var i:int=c.site
			var lift:=sin(c._clock*2+i)*1.2
			var face:int=[1,9,12,6,8,2,0,1,5][i]
			Art.sprite(c,"yeon_folk" if i in [0,5,6,8] else "neighbors",face,Rect2(x-26,y-87+lift,52,67),Color.WHITE,true,i%2==0)
			if i in [0,2,3,4]:
				var palm:=Vector2(x+11+sin(c._clock*2.7)*5,y-34+lift)
				c.draw_line(Vector2(x+5,y-39),palm,c._tone,5)
				c.draw_circle(palm,3,Color("ffd192"))
			c.draw_rect(Rect2(l,y-28,w,29),wood)
			for j in range(4,w-5,13):c.draw_rect(Rect2(l+j,y-20,10,17),top.darkened(.19))
			c.draw_rect(Rect2(l-3,y-30,w+6,10),top)
			c.draw_rect(Rect2(l-3,y-30,w+6,2),WARM)
			if i<5:Art.sprite(c,"desks",13,Rect2(x-57,y-53,31,31))
			else:
				for j in 3:c.draw_rect(Rect2(x-49+j*2,y-33-j*2,23,8),Color("fff0cc") if j%2==0 else Color("884a3c"))
				c.draw_line(Vector2(x-38,y-34),Vector2(x-30,y-37),DARK,1)
			if i in [0,3,4]:_plate(c,x+29,y-25,i)
			if i==2:_bread(c,x+31,y-29)
			if i==8:_piano(c,x+7,y-23,49)
			if i==6:
				c.draw_line(Vector2(x+26,y-27),Vector2(x+26,y-50),DARK,3)
				c.draw_circle(Vector2(x+26,y-51),5,DARK)
			if i in [5,7]:_picture(c,x+31,y-27,37,i%4)
			if i==1:_shoe(c,x+24,y-28,c._shoe)
			if c._talk>0:
				c.draw_circle(Vector2(x+28,y-68),10,c.WHITE)
				c.text("♪" if i==8 else "…",x+19,y-64,18,13,c._tone)
		-2:
			for v in [l+2,l+w-20]:
				c.draw_rect(Rect2(v,y-43,20,43),c._tone)
				c.draw_rect(Rect2(v,y-19,20,4),top)
			var i:int=c.site
			var cloth:=Color("fcddd0") if i==3 else Color("be7949")
			c.draw_rect(Rect2(l+17,y-34,w-34,34),wood)
			c.draw_rect(Rect2(l+15,y-43,w-30,27),DARK)
			c.draw_rect(Rect2(l+17,y-41,w-34,23),cloth)
			c.draw_rect(Rect2(l+18,y-39,w-36,2),WARM)
			for j in 2:
				_plate(c,x+(j*2-1)*17,y-22-j*5,i)
			if i==3:
				c.draw_rect(Rect2(x-3,y-44,6,9),Color("40797a"))
				c.draw_circle(Vector2(x-1,y-45),4,Color("b1342b"))
		-3:
			c.draw_rect(Rect2(l,y-65,w,66),Color("284451"))
			for row in 3:
				c.draw_rect(Rect2(l,y-3-21*row,w,4),top)
				for col in int(w/34):_shoe(c,l+19+33*col,y-5-21*row,(row+col)%3)
		-4:
			c.draw_rect(Rect2(l,y-40,w,42),wood)
			for n in 2:
				c.draw_rect(Rect2(l+3,y-21-19*n,w-6,18),Color("edbd76"))
				for j in 4:_bread(c,l+19+j*32,y-6-n*19)
			c.draw_rect(Rect2(l,y-41,w,39),Color("f2f8c632"))
		-5:_piano(c,l,y,w)
		-6:
			c.draw_colored_polygon(PackedVector2Array([Vector2(l,y),Vector2(l+w,y-43),Vector2(l+w,y)]),wood)
			for k in 7:c.draw_rect(Rect2(l+8+k*21,y-5-k*6,20,4),top)
		-7:
			c.draw_rect(Rect2(x-6,y-27,12,27),wood)
			_picture(c,x,y-16,w,(c._farm._season_index()+int(x<400))%4)
		-8:
			c.draw_rect(Rect2(l,y-47,w,47),DARK)
			for k in 12:
				c.draw_rect(Rect2(l+6+10*k,y-41,6,33),Color("908370"))
				c.draw_rect(Rect2(l+6+10*k,y-25+int(sin(k*3+c._clock)*11),6,5),WARM)

static func _piano(c,x:int,y:int,w:int)->void:
	c.draw_rect(Rect2(x,y-w*.5,w,w*.5),Color("332930"))
	for k in 14:
		c.draw_rect(Rect2(x+3+k*(w-6)/14.0,y-w*.25,(w-6)/14.0-.7,w*.16),c.WHITE)
		if k%7 in [1,2,4,5,6]:c.draw_rect(Rect2(x+2+k*(w-6)/14.0,y-w*.25,w*.028,w*.09),DARK)
	c.draw_rect(Rect2(x+w*.3,y-w*.44,w*.4,w*.15),WARM)
static func _plate(c,x:int,y:int,i:int)->void:
	c.draw_rect(Rect2(x-13,y-4,26,5),DARK)
	c.draw_rect(Rect2(x-14,y-6,28,5),Color("f9f5d7"))
	if i==0:
		c.draw_circle(Vector2(x,y-11),9,Color("e79c39"))
		for j in 3:c.draw_rect(Rect2(x-11,y-9-3*j,22,3),Color(["dc983f","78432a","81ab44"][j]))
		for k in [-4,0,3]:c.draw_rect(Rect2(x+k,y-17+k%2,2,1),WARM)
	elif i==3:
		c.draw_circle(Vector2(x+6,y-8),5,Color("fff4df"))
		for k in 4:c.draw_rect(Rect2(x-11+4*k,y-10-k%2,3,6),Color("ac5529"))
		c.draw_rect(Rect2(x-12,y-7,14,1),Color("642e24"))
	else:
		for j in 3:
			var v:=Vector2(x-7+j*6,y-8-j%2*4)
			c.draw_line(v,v+Vector2(5,-6),WARM,3)
			c.draw_circle(v,5,Color("984320"))
			c.draw_circle(v-Vector2(1,1),3,Color("e68c40"))
static func _bread(c,x:int,y:int)->void:
	if (x+y)%3==1:
		c.draw_circle(Vector2(x,y-7),8,Color("ae592f"))
		c.draw_circle(Vector2(x-1,y-8),6,Color("e19d50"))
		c.draw_circle(Vector2(x-1,y-8),3,Color("833817"))
		return
	for i in 3:
		c.draw_circle(Vector2(x-6+i*6,y-6),6,Color("b86228"))
		c.draw_rect(Rect2(x-9+i*6,y-10,4,5),WARM)
static func _shoe(c,x:int,y:int,i:int)->void:
	c.draw_rect(Rect2(x-12,y-6,24,6),c.WHITE)
	c.draw_rect(Rect2(x-11,y-13,12,11),Color(["b96d2e","329ba8","ae3f50"][i]))
	c.draw_rect(Rect2(x-3,y-8,13,6),Color(["b96d2e","329ba8","ae3f50"][i]))
	c.draw_rect(Rect2(x-5,y-10,6,2),c.WHITE)

static func draw(c)->void:
	_room(c)
	var placed:=false
	for a in c.plan.furniture:
		if not placed and c.player.y<a[2]-4:
			c.actor()
			placed=true
		if a[0]<0:_fixture(c,a[0],a[1],a[2],a[3])
		else:
			var w:int=a[3]
			Art.sprite(c,["desks","interiors","homely"][a[0]/16],a[0]%16,Rect2(a[1]-w/2,a[2]-w,w,w))
	if not placed:c.actor()
	# Ambient spill varies with opening hours, local lamps stay warm.
	var night:bool=c._farm.minute_of_day>=1080
	var wet:bool=c._farm.weather_name() in ["Rain","Snow"]
	if night or wet:
		c.draw_rect(Rect2(9,35,622,273),Color(.07,.1,.22,.22 if night else .11))
		for x in [c.station.x-75,c.station.x+75]:
			for j in 7:
				c.draw_circle(Vector2(x,125),float(84-j*10),Color(1,.67,.24,.033))
