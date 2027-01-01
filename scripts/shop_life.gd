extends RefCounted
## Small goods sit on top of RoomPlan's existing fixtures, never in walking lanes.
const Art=preload("res://scripts/minhwa_art.gd")
const D=preload("res://scripts/interior_decor.gd")
const I:=Color("3e2c32")
const W:=Color("fff5d8")
const R:=Color("c8433b")
const G:=Color("268278")
const B:=Color("39799d")
const Y:=Color("f9c753")
const T:=Color("db9853")
const PAINT:=[R,B,Y,G,Color("885690")]

static func box(c,x:int,y:int,w:int,h:int,col:Color)->void:
	c.draw_rect(Rect2(x,y,w,h),col)

static func rim(c,x:int,y:int,w:int,h:int,col:Color)->void:
	box(c,x,y,w,h,I)
	box(c,x+1,y+1,w-2,h-2,col)
	box(c,x+1,y+1,w-2,1,col.lightened(.45))
	box(c,x+1,y+h-3,w-2,2,col.darkened(.2))
	if w>8 and h>8:
		box(c,x+1,y+1,2,h-3,col.lightened(.28))
		box(c,x+w-4,y+2,3,h-3,col.darkened(.25))
		box(c,x+2,y+2,3,1,W)

static func icon(c,sheet:String,id:int,x:int,y:int,w:int,h:int)->void:
	Art.sprite(c,sheet,id,Rect2(x-w/2,y-h,w,h))

static func clear_view(p:Vector2,x:int,y:int,w:int)->bool:
	return p.y<y-80 or p.y>y-4 or absf(p.x-x)>w/2+9

static func rack(c,x:int,y:int,w:int,caption:String,color:Color)->void:
	# Two tiers, a lip trimmed with brass, and an enamel category strip.
	rim(c,x-w/2,y-66,w,63,Color("804631"))
	for j in range(x-w/2+4,x+w/2-2,7):
		box(c,j,y-63,1,58,Color("6d3826"))
	for end in [x-w/2,x+w/2-5]:
		rim(c,end,y-68,6,64,T)
	for top in [y-66,y-43,y-21]:
		rim(c,x-w/2-1,top,w+2,6,T)
		for j in range(x-w/2+4,x+w/2-15,22):
			box(c,j,top+2,8+(j%7),1,Color("ffc784"))
		for end in [x-w/2,x+w/2-5]:
			rim(c,end,top-1,6,7,Color("a95926"))
			box(c,end+2,top+2,2,1,Y)
		if top==y-43:
			for j in [x-w/3,x,x+w/3]:
				box(c,j-7,top+1,15,4,W)
				box(c,j-6,top+2,3,2,R)
				for k in 3:box(c,j-1+k*2,top+2,1,2,I)
	D._plaque(c,x,y-18,w-6,caption,color)

static func household(c)->void:
	rack(c,435,269,130,"식기 · 생활용품",G)
	# Enamel bowls, stoneware, a kettle and rice scoops.
	for j in 3:
		var x:=385+19*j
		for k in range(2+j%2):
			var y:=222-4*k
			rim(c,x-6,y,12,5,[B,G,R][j])
			rim(c,x-9,y-3,18,6,W)
			box(c,x-8,y+2,1,1,I)
			box(c,x+7,y+2,1,1,I)
			box(c,x-4,y+1,7,1,[B,G,R][j])
			box(c,x-6,y-1,12,1,[B,G,R][j])
	icon(c,"cafe",12,449,226,23,21)
	icon(c,"implements",11,474,225,27,19)
	icon(c,"bapsang",10,389,248,28,22)
	# Pump tops, translucent handles, labels and folded scouring pads.
	for j in 4:
		var x:=406+14*j
		var col:Color=[G,R,B,Y][j]
		rim(c,x,234,12,14,col)
		box(c,x+2,237,7,6,W)
		box(c,x+3,238,4,2,col)
		box(c,x+3,241,2,1,T)
		box(c,x+7,241,2,1,I)
		box(c,x+4,229,4,6,I)
		box(c,x+2,228,9,3,I)
		box(c,x+3,229,7,1,W)
	for j in 4:
		rim(c,464,244-4*j,22,5,PAINT[j])
		box(c,466,245-4*j,18,1,W)

static func stationery(c)->void:
	rack(c,553,295,113,"문구 · 학용품",B)
	for j in 6:
		var x:=503+j*9
		var h:=12+posmod(j*3,6)
		rim(c,x,252-h,9,h,PAINT[j%5])
		box(c,x+2,254-h,5,3,W)
		box(c,x+2,248,5,1,I)
	# Sharpened pencil cups.
	for x in [571,592]:
		for j in 4:
			var y:int=233+posmod(x+j*5,4)
			box(c,x-8+j*4,y,4,15,I)
			box(c,x-7+j*4,y,2,10,PAINT[j])
			box(c,x-7+j*4,y-2,2,2,T)
		rim(c,x-9,242,18,10,G if x==571 else Y)
	for j in 4:
		rim(c,502+j%2,270-4*j,36,5,PAINT[j])
		box(c,505,271-4*j,30,2,W)
	rim(c,544,256,37,18,W)
	for j in 8:
		c.draw_circle(Vector2(550+8*(j%4),261+7*(j/4)),3,PAINT[j%5])
	for j in 3:
		rim(c,585,260+j*5,18,5,[G,Y,R][j])

static func x_crop(c,x:int,y:int,n:int)->void:
	c.draw_circle(Vector2(x,y),4,I)
	c.draw_circle(Vector2(x,y),3,T if n%2 else Color("a05039"))
	box(c,x-2,y-2,2,2,Y)

static func shopper(c,p:Vector2,t:float)->void:
	# A neighbour stops at each cooler. Unlike the stationary customer on
	# the left, she is ambient and yields the aisle to the player.
	var tick:=fposmod(t,18.0)
	var leg:=int(tick/4.5)
	var a:=fposmod(tick,4.5)
	var stops:=[438,519,570,519,438]
	var x:=lerpf(stops[leg],stops[leg+1],smoothstep(2.0,4.5,a))
	var walk:=smoothstep(2.0,2.25,a)*(1.0-smoothstep(4.2,4.5,a))
	var gap:=1.0-smoothstep(0.0,48.0,absf(x-p.x))
	var dir:=clampf((515.0-p.x)/35.0,-1.0,1.0)
	# Keep the central path free. Fade only while the player crosses us.
	var at:=Vector2(x+dir*gap*12.0,194.0).round()
	var fade:=smoothstep(12.0,43.0,at.distance_to(p))
	var tint:=Color(1,1,1,.23+.77*fade)
	c.draw_set_transform(at,0,Vector2(1,.25))
	c.draw_circle(Vector2.ZERO,16,Color("49303155")*tint)
	c.draw_set_transform(Vector2.ZERO)
	var hop:=roundi(walk*absf(sin(9.0*a))*3)
	Art.sprite(c,"yeon_folk",5,Rect2(at.x-19,at.y-53-hop,38,53),tint)
	var rise:=roundi(7.0*sin(clampf(a/2.0,0.0,1.0)*PI))
	Art.sprite(c,"supplies",4,Rect2(at.x+6,at.y-32-rise-hop,11,17),tint)

static func market(c,p:Vector2,t:float)->void:
	shopper(c,p,t)
	if clear_view(p,432,269,123):household(c)
	if clear_view(p,553,295,113):stationery(c)
	if clear_view(p,223,291,110):
		for j in 3:
			rim(c,175+j*31,239,31,29,Color("9b562c"))
			for k in 6:
				x_crop(c,175+j*31+3+4*k,249+4*(k%2),j+k)
			if j==1:icon(c,"supplies",3,190+j*31,265,30,29)
			else:
				for k in 5:x_crop(c,179+j*31+5*k,242+2*(k%2),j+k)
				for k in 3:
					box(c,176+j*31,253+5*k,29,4,T)
					for a in [177,202]:box(c,a+j*31,254+5*k,2,2,I)
				box(c,184+j*31,255,14,9,W)
				box(c,187+j*31,257,7,2,R)
				box(c,186+j*31,260,10,1,I)
	# An order set out in a handled basket at the end of the till.
	if clear_view(p,270,116,52):
		icon(c,"market_life",1,270,113,50,43)
		icon(c,"supplies",10,266,99,27,18)
		icon(c,"supplies",4,281,98,12,22)
		var offset:=roundi(fposmod(t*11,15))
		box(c,306,90+offset,13,1,Color("fc7176"))

static func hardware(c,p:Vector2)->void:
	if clear_view(p,212,267,70):
		rim(c,210,213,28,32,T)
		for j in 3:
			var x:=213+j*8
			rim(c,x,205,6,23,T)
			box(c,x,205,6,9,W)
			box(c,x,204,6,3,PAINT[j])
		for j in 3:
			var x:=179+j*19
			rim(c,x,239,20,25,PAINT[j])
			rim(c,x-1,236,22,6,Color("aebdbb"))
			box(c,x+3,246,14,10,W)
			box(c,x+6,249,8,4,PAINT[j])
			box(c,x+6,254,3,1,I)
			box(c,x+10,254,5,1,I)
			c.draw_arc(Vector2(x+10,242),8,0,PI,10,I,1)
	if clear_view(p,544,285,84):
		rim(c,514,253,50,27,R)
		rim(c,527,247,23,10,Color("737881"))
		box(c,515,263,48,3,I)
		for x in [517,551]:
			box(c,x,267,10,2,Color("932f36"))
			box(c,x,276,10,2,Color("932f36"))
		box(c,529,268,19,8,W)
		box(c,532,270,13,3,R)
		box(c,531,274,5,1,I)
		box(c,538,274,7,1,I)
		for x in [519,551]:rim(c,x,261,8,8,Y)
		for j in range(17,5,-2):
			c.draw_arc(Vector2(566,240),j,0,TAU,24,Y if j%4==1 else I,2)
	if clear_view(p,158,151,130):
		for j in 3:icon(c,"implements",[3,4,6][j],118+33*j,142,37,34)
	if clear_view(p,399,274,70):
		icon(c,"implements",4,393,265,41,36)
	if clear_view(p,95,284,120):
		icon(c,"implements",9,93,278,58,39)

static func convenience(c,p:Vector2,t:float)->void:
	if clear_view(p,410,292,108):
		rack(c,410,292,106,"삼각김밥 · 도시락",G)
		for j in 5:icon(c,"supplies",8,372+j*19,249,19,17)
		for j in 3:
			var x:=364+31*j
			rim(c,x,254,29,17,Color("5b4852"))
			box(c,x+2,256,11,11,W)
			for k in 4:
				var u:=x+15+(k%2)*6
				var v:=256+(k/2)*6
				box(c,u,v,5,5,PAINT[k])
				box(c,u+1,v+1,3,1,W)
				box(c,x+4+2*k,258+posmod(k*5,7),1,2,T)
			box(c,x+4,261,2,2,I)
			box(c,x+7,264,2,1,I)
			box(c,x+9,261,2,1,I)
	if clear_view(p,544,262,133):
		rack(c,544,262,132,"과자 · 사탕",Color("b04432"))
		for j in 7:
			var x:=484+j*17
			rim(c,x,202,16,17,PAINT[j%5])
			c.draw_circle(Vector2(x+8,210),5,W)
			box(c,x+5,208,6,4,T)
			for k in 4:box(c,x+1+k*4,202,2,2,Y)
			box(c,x+3,216,10,1,W)
			box(c,x+5,209,5,1,Y)
			box(c,x+7,211,3,1,R)
			rim(c,x,228,16,13,Color("afdbe1"))
			box(c,x+2,226,12,3,R)
			for k in 5:
				c.draw_circle(Vector2(x+4+(k%3)*4,233+(k/3)*4),2,PAINT[(j+k)%5])
				box(c,x+3+(k%3)*4,232+(k/3)*4,1,1,W)
	if clear_view(p,96,279,135):
		rim(c,126,209,32,44,Color("c9d5db"))
		rim(c,130,216,24,8,B)
		box(c,131,227,21,21,I)
		box(c,139,227,5,5,W)
		box(c,140,232,2,4+roundi(sin(t*5)*2),Color("74d7ed"))
		rim(c,135,237,14,10,R)
		for j in 3:box(c,132+j*6,218,3,3,[G,Y,R][j])
		for x in [44,74]:
			rim(c,x,240,20,14,R)
			rim(c,x-2,236,24,6,W)
			box(c,x+4,243,12,4,Y)
			box(c,x+5,245,5,1,R)
			box(c,x+4,249,12,1,W)
			for i in 3:box(c,x+4+5*i,237,2,3,R)
			D._steam(c,x+9,237)
		D._plaque(c,96,259,66,"라면 · 온수",G)
	if clear_view(p,393,121,64):
		for j in 4:icon(c,"cafe",j+1,343+j*21,111,21,24)

static func dining(c,site:int,p:Vector2,t:float)->void:
	match site:
		6:
			if clear_view(p,95,274,126):
				for j in 3:
					rim(c,89,234-7*j,48,9,R)
					box(c,91,235-7*j,44,3,W)
				for j in 2:
					rim(c,61+j*13,233,13,10,W)
					box(c,64+j*13,236,7,3,G)
				D._plaque(c,95,256,83,"치킨무 · 포장",R)
		7:
			if clear_view(p,556,288,75):
				icon(c,"bapsang",11,552,263,47,36)
				for x in [524,578]:icon(c,"cafe",4,x,256,23,25)
		8:
			if clear_view(p,80,283,80):
				icon(c,"bapsang",13,79,255,41,33)
				D._steam(c,77,225)
				for j in 3:
					c.draw_line(Vector2(71+j*5,229),Vector2(65+j*9,207),T,2)
					for k in 3:rim(c,62+j*9,209+k*5,9,6,Y)
		9:
			if clear_view(p,112,284,157):
				for j in 4:icon(c,"bapsang",[9,11,12,10][j],55+j*37,264,37,32)
				D._steam(c,167,235)
		10:
			if clear_view(p,166,274,103):
				rim(c,164,202,39,46,Color("b6cdd4"))
				rim(c,173,197,21,8,B)
				for j in 3:
					rim(c,167,206+j*13,33,12,Color("6b8494"))
					box(c,170,209+j*13,26,4,W)
				D._plaque(c,166,255,76,"배달 준비",R)
			if clear_view(p,415,277,80):
				icon(c,"bapsang",13,419,250,44,35)
				D._steam(c,415,220)
		11:
			if clear_view(p,121,272,173):
				for j in 4:icon(c,"cafe",[6,4,10,1][j],57+j*37,250,35,39)
				D._steam(c,129,217)
				rim(c,166,198,5,48,Color("874235"))
				rim(c,145,200,26,5,T)
				rim(c,149,196,15,8,Color("c5783f"))
				rim(c,147,193,19,5,W)
				box(c,153,203,7,3,I)
				var offset:=roundi(fposmod(t*13,12))
				box(c,156,205+offset,2,4,Color("a56535"))
				D._plaque(c,120,255,87,"음료 받는 곳",G)

static func draw(c,site:int,foot:Vector2)->void:
	var t:=D._time(c)
	match site:
		6,7,8,9,10,11:dining(c,site,foot,t)
		12:market(c,foot,t)
		13:hardware(c,foot)
		14:convenience(c,foot,t)
