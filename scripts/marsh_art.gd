extends RefCounted
## Tiny hand-drawn silhouettes; the living scene, catch card and journal
## share the same sprite poses, changing only the integer pixel step.
const SKIN:=[
	[
	"............####.....",
	"...........#ooow#....",
	"........####y##y#....",
	"......##blooowyy##...",
	"....##lbbggggggggg#..",
	"...#lgogggggg######..",
	"..#lgogggggghhhww#...",
	".##gaaggglgghhhh#....",
	"#lggaaaggagglhh#.....",
	"#gggaaagggalggh#.....",
	".##aagggaaaggg#......",
	"...##aa######g#......",
	"..#ogggo#..#gggo##...",
	".#######...######...."],
	[
	"............####.......",
	"...........#yyww#......",
	"..........#y###wy##....",
	".........#yl#wygggg##..",
	".......##olllgggggggg#.",
	".....##ogggggg###bbb##.",
	"...##oogggaagbbwww##...",
	".##oogggaaaabbww##.....",
	"#oogggaaaabbbb##.......",
	"#######ggggg##.........",
	"....#gaa#gg#gg#........",
	"...#ag#.#gg#.#go#......",
	"..#go#..#gg#..####.....",
	".###...#llo##..........",
	".......#######........."],
	[
	"...................#......#...",
	"....................#...##....",
	"...........####......#.#......",
	"..........#oooy##..####.......",
	".........#olagggo##goyy#......",
	"........#olga#agoogoy#yy#.....",
	".......#olga###aggooyyyy#.....",
	"....###lga##oollggoogg#gg#....",
	"..##llga##oooggggggoag###.....",
	".#gaa###gggggggaaagggg#.......",
	"..##agagaaaaaa###g#aa#g#......",
	"....##########..#g#...#g#.....",
	".............#a#.#g#..#g#.....",
	".............#a#..#g#..#g#....",
	"..........###ga#..#gg#.#gg#...",
	"..........######..####.####..."]]
const PAL:={"#":Color("192f2c"),"o":Color("d9e848"),"l":Color("b3d64c"),"a":Color("33653e"),"g":Color("69aa36"),"y":Color("f8c245"),"b":Color("ffe68b"),"h":Color("f3cf81"),"w":Color("fffbd7")}
const SOIL:=Color("875534")
const AQUA:=Color("8dd9c2")
const LEAF:=Color("356941")
const DEEP:=Color("193f36")
const MOON:=Color("fffaaf")
const GOLD:=Color("f3b944")
const STRAW:=Color("ffdf84")
const MILK:=Color("f7edcb")
const DUST:=Color("b28655")
var c
var t:float

func sticker(v,id:int,x:float,y:float,r:int,time:float,sign_:int=1,flying:=false)->void:
	c=v
	if id==1:
		_loach(x,y,r,time,sign_)
		return
	var data:Array=SKIN[2 if id==2 else int(flying)]
	var breath:=int(fmod(time,2.6)<.61)
	var p:=r*sign_
	var sx:=roundi(x)-p*int(data[0].length()/2)
	var sy:=roundi(y)-r*int(data.size()/2)
	for j in data.size():
		var row:String=data[j]
		for i in row.length():
			var q:String=row[i]
			if q==".":continue
			var dx:=0
			var dy:=0
			if id==0 and not flying:
				if j<9 and i>10:dy=-breath
				if j==2 and i>12 and fmod(time,3.7)<.16:q="#"
			elif id==2:
				if j<3:dx=int(sin(time*4)*(3-j)*.9)
				if flying and j>11 and i<17:dx=11-j
			c.box(sx+(i+dx)*p,sy+(j+dy)*r,r,r,PAL[q])

func _loach(x:float,y:float,r:int,time:float,s:int)->void:
	# The oscillation travels from the shoulders to the tip of the tail.
	var p:=r*s
	for i in range(30,-1,-1):
		var off:=float(i)/30
		var h:=roundi(2.2+1.5*sin(i*.19)-off)
		if i>26:h=2 if i<30 else 1
		var u:=x+(14-i)*p
		var v:=y+r*roundi(sin(time*6-i*.36)*4.5*off)
		c.box(u,v-r*h,r,(h*2+1)*r,Color("362d25"))
		c.box(u,v-r*(h-1),r,(h*2-1)*r,Color("a37138") if i<26 else Color("c68c45"))
		if h>1:c.box(u,v+(h-1)*r,r,r,Color("ffdf92"))
		if i%4==2 and i>6:c.box(u,v-r,r,r,Color("643c25"))
		if h>2:c.box(u,v-r*(h-1),r,r,Color("e3b459"))
		if i>15 and i<21 and h>=2:
			c.box(u,v-r*h-r,r,r,Color("7e4c29"))
			if i>17:c.box(u,v-r*h-r*2,r,r,Color("ba7430"))
	c.box(x+11*p-r,y-r*2,2*r,2*r,Color("181f20"))
	c.box(x+11*p-r,y-r*2,r,r,MILK)
	c.box(x+7*p-r,y+r,2*r,2*r,Color("814726"))
	c.box(x+6*p-r,y+2*r,2*r,2*r,Color("b17333"))
	for i in 5:
		c.box(x+(14+i)*p,y+r+r*int(i/2),r,r,Color("633e2a"))
		c.box(x+(14+i)*p,y+r*2+i*r,r,r,Color("633e2a"))

func oval(x:float,y:float,rx:float,ry:int,col:Color,step:=2)->void:
	for i in range(-ry,ry+1,step):
		var a:=maxf(1,rx*sqrt(maxf(0,1-pow(float(i)/(ry+.2),2))))
		c.box(x-a,y+i,a*2,step,col)

func thread(x:float,y:float,a:float,b:float,col:Color,w:=2.0)->void:
	c.draw_line(Vector2(x,y).round(),Vector2(a,b).round(),col,w,false)

func _sky(fall:bool)->void:
	var hi:=Color("ec8d65") if fall else Color("77c7df")
	var low:=Color("ffe8a5") if fall else Color("faefbc")
	for j in 24:c.box(0,34+4*j,640,4,hi.lerp(low,j/23.0))
	oval(483,81,23,23,MOON)
	for k in 6:
		var x:=fposmod(91*k+4*t,780)-76
		var y:=47+17*(k%4)
		for i in 4:c.box(x+13*i,y-i%3*3,27-3*i,5+i%3*3,Color(1,.96,.86,.7))
	for j in 3:
		var col:Color=[Color("c37d65"),Color("a45847"),Color("844e40")][j] if fall else [Color("93c1ad"),Color("679d8e"),Color("497968")][j]
		for i in range(0,640,4):
			var y:=roundi(96+j*13-12*cos(.016*i+j*2)-8*cos(.036*i-j*1.2)-4*sin(.09*i))
			c.box(i,y,4,164-y,col)
			if j==2:
				var tree:=posmod(i*71,19)
				c.box(i,y-tree*.5,4,10,col)
				c.box(i,y-1-tree*.5,3,2,Color("ac6742") if fall else Color("5e9157"))
	c.box(0,137,640,30,Color("eeac46") if fall else Color("a7cc53"))
	for i in 53:
		c.box(i*13-29,137+(i*17)%29,30+i%21,1+i%2,Color("de8038") if fall else Color("79a64c"))
	for k in 3:
		var x:float=[63,127,556][k]
		var y:int=[131,125,134][k]
		c.box(x-17,y-13,34,16,Color("5c3928"))
		c.box(x-15,y-11,30,12,MILK)
		c.box(x-6,y-11,10,13,Color("71462b"))
		for j in [9,-13]:
			c.box(x+j,y-9,5,6,Color("924527"))
			c.box(x+j+1,y-8,3,4,GOLD)
		for j in 5:
			var d:=23-j*3
			c.box(x-d,y-14-j*2,d*2,3,Color("343849") if k%2==0 else Color("a43f2a"))
			c.box(x-d,y-14-j*2,4,1,Color("716778"))
		c.box(x-22,y-16,44,2,Color("252c32"))
		c.box(x-10,y-24,20,3,Color("54474b"))
	if c.f.paddy.get("ducks"):
		for i in 3:
			var x:=280+sin(t*.7)*28+i*27
			var y:=145+i*2
			c.box(x-9,y,17,6,MILK)
			c.box(x+4,y-6,8,8,LEAF)
			c.box(x+11,y-3,5,2,GOLD)
			c.box(x-10,y+6,23,2,LEAF)
	for i in 41:
		var x:=i*16.0
		var y:=162.0
		var a:=sin(t*2+i*.13)*4
		var tip:=Color("fad46a") if fall else Color("89c64d")
		thread(x,y,x+4+a,y-13-i%7,SOIL if fall else LEAF)
		thread(x,y-1,x-9+a,y-10,tip)
		thread(x,y-1,x+14+a,y-12,tip)
	c.box(0,162,640,7,Color("b47a43") if fall else LEAF)

func _grass(x:float,y:float,h:float,fall:bool)->void:
	var a:=sin(t*1.8+x*.48)
	var g:=Color("bd7926") if fall else LEAF
	var b:=GOLD if fall else Color("97bf46")
	for i in 6:
		var w:=(-28+i*9+a*8)
		var up:=h*(.41+.24*sin(i*2.57+x))
		thread(x,y,x+w*.4,y-up*.72,g,5)
		thread(x+w*.4,y-up*.72,x+w,y-up,g,3)
		thread(x,y,x+w*.4,y-up*.72,b,2)
	if h>60:
		thread(x,y,x+a*9,y-h+9,g,3)
		if not fall:
			c.box(x+a*9-3,y-h-12,6,22,Color("743e26"))
			c.box(x+a*9-3,y-h-12,2,15,Color("c5843c"))
		else:
			for i in 7:
				var u:=x+a*9+i*3
				var v:=y-h+9-4*i+i*i*.8
				c.box(u-1,v,6,8,Color("9b572a"))
				c.box(u,v-1,4,6,STRAW)

func _frog()->void:
	_sky(false)
	for i in 25:c.box(0,169+i*4,640,4,Color("6abaae").lerp(Color("1e7375"),i/24.0))
	for i in 84:
		var x:=fposmod(i*41+t*9+8*sin(i+.4*t),690)-36
		var y:=170+posmod(i*53,94)
		c.box(x,y,8+i%19,1+i%2,Color(.85,.99,.77,.18+.14*sin(t*2+i)))
	for i in 3:
		var x:int=c.PADS[i]
		var y:=214+2*sin(i+t*2)
		var glow:bool=i==c.target_pad() and c.mode==c.PLAY and c.leap==0
		if glow:
			for k in 3:
				var a:=fposmod(t*2+k,3)
				oval(x,y,54+a*9,14+roundi(a*2),Color(1,.83,.4,.27-a*.06))
		oval(x,y+4,56,13,DEEP)
		oval(x,y,56,13,GOLD if glow else LEAF)
		oval(x-2,y-2,52,11,MOON if glow else Color("89c752"))
		for k in [-1,1]:
			thread(x,y,x+k*29,y-8,Color("b19735") if glow else LEAF)
			thread(x,y,x+k*39,y+4,Color("b19735") if glow else LEAF)
		if c.mode==c.PLAY:
			c.box(x-19,236,38,25,Color("24483d"))
			c.center(["←","↑","→"][i],x-19,255,38,18,GOLD if glow else MILK)
	var a:float=1-c.leap/.53
	var u:=lerpf(c.PADS[c.last_pad],c.PADS[c.pad],a)
	var v:=190-65*4*a*(1-a)+sin(t*3)*2
	var dir:=1 if c.pad>c.last_pad else -1
	if c.mode==c.FREE:
		a=clampf(c.elapsed*.78,0,1)
		u=lerpf(c.PADS[c.pad],690 if c.pad!=0 else -55,a)
		v=190-82*absf(sin(a*TAU))
		dir=-1 if c.pad==0 else 1
	if c.mode==c.PLAY and c.hops==2 and c.leap<=0:
		net(c.PADS[c.target_pad()],204,1,1)
	sticker(c,0,u,v,3,t,dir,a>0 and a<1)
	for i in 12:
		_grass((i%6)*10+int(i/6)*588,268,47+(i*23)%91,false)

func net(x:float,y:float,r:float,factor:float)->void:
	var w:=57*r
	thread(x+w-4,y,x+w+107,y+75,Color("5a3a26"),8)
	thread(x+w-4,y-2,x+w+107,y+73,Color("dba15b"),4)
	for k in range(-6,7):
		var u:=w*k/6
		thread(x+u,y+4,x+u*.62,y+40*factor,Color(.9,1,.99,.6),1)
	for i in 5:
		var a:=w*(1-i*.083)
		thread(x-a,y+8*i*factor,x+a,y+8*i*factor,Color(.9,1,.99,.55),1)
	oval(x,y+2,w+2,8,Color("1e4544"))
	oval(x,y,w+2,8,Color("f4c085"))
	oval(x,y,w-4,5,Color("418f84"))

func _loach_scene()->void:
	for j in 30:c.box(0,34+8*j,640,8,Color("9bd9bd").lerp(Color("205b62"),j/29.0))
	for i in 7:
		var x:=i*114-20+sin(t+.52*i)*12
		c.draw_colored_polygon(PackedVector2Array([Vector2(x,48),Vector2(x+25,48),Vector2(x-18,259),Vector2(x-110,259)]),Color(.93,1,.76,.107))
	for i in 60:
		var x:=i*11
		c.box(x,34,11,12+i%5,SOIL)
		for j in 3:
			thread(x,40,x+sin(i+j)*9,58+(i*j*19)%39,Color("b28143"),2)
	for i in 59:
		var x:=i*11
		var y:int=244+roundi(7*sin(i*.28))
		c.box(x,y,11,36,SOIL)
		c.box(x,y,11,4,DUST)
		oval(x,y+6,i%6+3,i%3+2,Color("563d31"))
		if i%6==0:
			var a:=sin(t*2+i*.13)
			for k in range(-2,3):
				thread(x,y+3,x+k*6+a*5,y+8-28-10*sin(k*5+i),Color("497c4f"),4)
	for i in 39:
		var x:=fposmod(i*23+t*8,632)+sin(t+i)*4
		var y:=242-fposmod(i*17+t*11,183)
		c.box(x,y,2+i%3,2+i%3,Color(.82,1,.86,.54))
	c.box(0,267,640,10,SOIL)
	if c.mode==c.PLAY:
		var y:=int(c.fish().y)+18
		net(c.net,y,1,.9)
		if absf(c.net-c.fish().x)<56:c.box(c.net-45,y+2,90,2,MOON)
	var p:Vector2=c.fish()
	if c.mode==c.FREE:p=Vector2(320+c.elapsed*207,154+22*sin(5*t))
	sticker(c,1,p.x,p.y,3,t,1 if c.mode==c.FREE or sin(c.elapsed*1.04+.45)>0 else -1)

func _hopper()->void:
	_sky(true)
	for j in 26:c.box(0,169+j*4,640,4,Color("d8a437").lerp(Color("87522d"),j/26.0))
	for j in 4:
		for i in 31:
			var x:=i*22+j%2*11
			var h:=16+int(sin(i*5.1+j*3)*12)
			c.box(x,188+j*20-h,2,h,DUST)
			c.box(x+1,188+j*20-h,4,8,STRAW)
			thread(x-8,179+j*20,x,188+j*20,Color("a55427"))
	for k in [-1,1]:
		var x:int=320+62*k
		c.box(x-3,99,7,156,SOIL)
		c.box(x-1,99,3,156,DUST)
		c.box(x-3,113,7,6,MILK)
		c.box(x-3,128,7,6,MILK)
		var a:=sin(t*4)*3
		c.draw_colored_polygon(PackedVector2Array([Vector2(x,100),Vector2(x+k*22,108+a),Vector2(x,118)]),Color("d74332"))
	if c.mode==c.PLAY:net(320,209-71*c.focus,.33+.64*c.focus,.25+.75*c.focus)
	var p:Vector2=c.jumper()
	if c.mode==c.FREE:p=Vector2(320-241*c.elapsed,190-95*absf(sin(c.elapsed*3.5)))
	sticker(c,2,p.x,p.y,3,t,-1 if c.mode==c.FREE or fmod(c.elapsed,5.4)>2.7 else 1,p.y<199)
	for i in 18:
		_grass((i%9)*16+int(i/9)*517,268,74+(i*17)%53,true)

func scene(v)->void:
	c=v
	t=v.clock
	match v.idx:
		0:_frog()
		1:_loach_scene()
		2:_hopper()
	if v.f.weather_name()=="Rain":
		for i in 42:
			var x:=fposmod(i*127-t*26,640)
			var y:=fposmod(i*39+t*150,211)+43
			thread(x,y,x-2,y+8,Color(.87,.93,1,.59),1)
	c.box(0,269,640,48,Color("e6d6ac"))
