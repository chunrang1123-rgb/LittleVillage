extends RefCounted
const Actor=preload("res://scripts/rural_actor.gd")
const SKY:=[Color("83c7df"),Color("63b4d4"),Color("e9a465"),Color("93aac5")]
const GLOW:=[Color("ffedc8"),Color("d5f7eb"),Color("ffdc92"),Color("f4edef")]
const LEAF:=[Color("a2c954"),Color("6eaa49"),Color("ce683e"),Color("edf4ed")]
const WOODS:=[Color("46735b"),Color("296454"),Color("884440"),Color("46637b")]
const LIP:=[Color("b6c05f"),Color("8eb343"),Color("d8b953"),Color("eeeadd")]
const SOIL:=Color("714432")
const INK:=Color("392b32")
var c
var s:int
var t:float
var f
var p
var rain:bool
var snow:bool
var breeze:float
var horizon:Color

func box(x:float,y:float,w:float,h:float,col:Color)->void:
	c.draw_rect(Rect2(roundf(x),roundf(y),roundf(w),roundf(h)),col)

func circle(x:int,y:int,n:int,color:Color)->void:
	for i in range(-n,n+1,2):
		var width:=floori(sqrt(n*n-i*i))
		box(x-width,y+i,2*width+2,2,color)

func landscape()->void:
	var top:Color=SKY[s].lerp(Color("8091a4"),.62 if rain or snow else 0)
	horizon=GLOW[s].lerp(Color("bbc5c6"),.75 if rain or snow else 0)
	for i in 12:box(0,32+i*6,640,6,top.lerp(horizon,i/11.0))
	if not rain and not snow:
		for i in [25,20,16]:circle(92,71,i,Color(1,.98,.68,.11))
		circle(92,71,12,Color("fff7cd"))
	for k in 7:
		var x:=fposmod(31+k*137+t*breeze*.8,800)-90
		var y:=50+k*13%34
		for i in 4:box(x+i*9,y-i*3,76-i*18,4,Color(1,.99,.93,.55))
	for layer in 3:
		var hue:Color=WOODS[s].lerp(horizon,.61-.21*layer)
		for x in range(0,641,4):
			var g:=float(x)/80
			var y:=roundi(40+layer*8+10*sin(g*1.8+layer)+5*cos(g*3.3-layer)+2*cos(g*9+layer))
			y=clampi(y,21,68)*2
			y=clampi(y,61+layer*12,124)
			box(x,y,4,140-y,hue)
			box(x,y,4,2+(x*3)%5,hue.lightened(.35 if s==3 else .08))
	box(0,123,640,118,LIP[s].darkened(.17))
	for j in 65:
		var x2:=j*7
		var y2:=117+j*3%7
		box(x2,y2,8,2,Color("f6e4ae"))
	for i in 41:
		var x:=i*16
		var y:=124+i*7%6
		var h:=10+(i*17)%23
		for j in 5:
			box(x-j*2,y-h+j*h*.2,4+j*4,h*.28,WOODS[s].lerp(LEAF[s],.07*((i+j)%6)))
	house(46,129,0)
	house(129,127,1)
	house(340,131,0)
	for x in [4,91,180,299,414]:
		var y:int=125+x%7
		box(x,y-20,5,25,SOIL)
		for j in 10:
			var dx:float=cos(j*7+x)*12
			var dy:float=sin(j*3.5)*9
			circle(x+int(dx),y-23+int(dy),9,WOODS[s].lerp(LEAF[s],.15+j*.08))
	for i in 3:
		var x:=135+i*23+fmod(t*8,126)
		var y:=67+7*sin(t*.8+i)+i*3
		var a:=sin(t*5+i)
		for j in 4:
			for k in [-1,1]:box(x+k*j*1.7,y-a*j,2,2,INK)

func runnel()->void:
	for j in 37:
		var x:=66-2*j
		var y:=132+3*j
		box(x-2,y,28,3,Color("5b5038"))
		box(x,y,22,3,Color("4d8286"))
		box(x,y,6,3,Color("9ecebe"))
		box(x+24,y,4,3,LIP[s])
		if (j-int(t*10))%5==0:box(x+7,y,9,2,Color("dedebb"))
		if j%5==1:
			box(x-7,y,4,5,Color("87573b"))
			box(x-7,y-1,4,2,Color("e2b770"))
	for i in 3:
		var x:=70-22*i
		var y:=139+32*i
		for j in range(3):
			box(x-7-j*2,y+j*3,27,3,SOIL)
			box(x-7-j*2,y+j*3,26,2,Color("ca905c"))
		for k in [-4,14]:
			box(x+k,y-4,3,8,INK)
			box(x+k,y-4,3,2,Color("c09158"))
	for j in 10:
		var x:=29+j%3*9-j*3
		var y:=143+j*7
		box(x,y,4,2,WOODS[s])
		box(x+1,y-4,1,4,WOODS[s])
		box(x,y-5,4,3,GLOW[s])

func house(x:int,y:int,style:int)->void:
	for j in 6:
		box(x+17+sin(j+t)*4,y-25-4*j,4+j,6,Color(1,.96,.89,.4-j*.05))
	box(x-27,y-21,54,22,SOIL)
	box(x-24,y-17,48,14,Color("efceb0"))
	for i in 4:
		box(x-23+i*13,y-16,9,10,Color("674239"))
		box(x-22+i*13,y-15,7,6,Color("ffda8a"))
		box(x-19+i*13,y-16,1,8,SOIL)
	box(x+15,y-31,8,21,Color("764739"))
	var roof:=Color("4a5061") if style==0 else Color("a24839")
	for i in 6:
		var w:=21+2*i
		box(x-w,y-31+2*i,2*w,3,roof.darkened(i*.055))
		for j in range(x-w+2,x+w,6):box(j,y-31+2*i,2,2,roof.lightened(.16))
	box(x-33,y-21,66,3,INK)
	box(x-24,y-33,48,3,Color("ffffff") if s==3 else roof.lightened(.24))

func field(section:int,rows:int)->void:
	var y:=135+section*35
	var x:=92-section*29
	var w:=302+section*30
	var live:bool=section>=3-p.tier
	var planted:bool=live and p.stage==2 and not p.bundled
	var wet:bool=(planted and p.actual(rain)>0) or (live and p.stage==1 and p.leveled)
	var soil:Color=Color("98613e") if live else LIP[s].darkened(.25)
	var top:Color=Color("75aeac") if wet else soil
	if s==3:top=Color("d8e7ed")
	if wet and p.actual(rain)==2:top=Color("46879d")
	for j in 16:
		var base:Color=top.lerp(horizon,.05+.019*j if wet else .07)
		box(x-j,y+2*j,w+j*2,2,base)
	for j in 55:
		var rx:=x+j*23%w
		var ry:=y+j*47%30
		if wet:box(rx+2*cos(t*3+j),ry,3+j%12,1,Color(.95,1,.94,.42))
		else:box(rx,ry,1+j%8,2,top.lightened(.17 if j%3 else .06))
	box(x-20,y+29,w+40,6,SOIL)
	box(x-21,y+29,w+42,3,LIP[s])
	for j in 28:
		box(x-20+int((w+40)*j/28.0),y+32,6,2,Color("b47a4c"))
		box(x-17+j*23%(w+30),y+28-j%3,2,2+j%3,LIP[s])
	if not live:
		# Unclaimed terraces still have tall grass, flowers and stone fences.
		for j in 109:
			var cx:=x+j*73%w
			var cy:=y+(j*47+section*9)%25+3
			var h:=3+(j*j+section*7)%8
			var bark:Color=WOODS[s].lerp(LIP[s],(j%7)*.1)
			box(cx-1,cy-2,6,3,soil.darkened(.17))
			box(cx,cy-h,2,h,bark)
			box(cx-2,cy-4,6,2,bark)
			box(cx+3,cy-6,2,3,bark.lightened(.14))
			if j%3==0:
				var bloom:Color=[Color("f9b1b5"),Color("fff3bc"),Color("f7ac52"),Color("ffffff")][s]
				box(cx+sin(t+j)*breeze-1,cy-h-2,4,4,bloom)
				box(cx+sin(t+j)*breeze,cy-h-3,2,6,bloom)
				box(cx+sin(t+j)*breeze,cy-h-1,2,2,Color("ffdf79"))
		for i in 9:
			var sx:=x+w-76+i*8
			box(sx,y+13,9,9,SOIL)
			box(sx,y+14,8,5,Color("807c6e"))
			box(sx+1,y+13,6,2,Color("b2ad97") if s<3 else Color("f7f4ed"))
			box(sx+2,y+19,7,2,Color("756950"))
		return
	if p.tilled and p.stage==0:
		for i in 22:
			for j in 7:
				var bx:=x+i*16-j*2
				if bx<x+w-j*2:
					box(bx,y+j*4,8,5,SOIL)
					box(bx+6,y+j*4,3,5,Color("c08451"))
	if p.bundled:
		for i in 6:sheaf(x+34+i*46,y+18+(i%2)*6,1)
	if p.stage==2 and not p.bundled and p.problem(f)>0 and (p.care&p.problem(f))==0:
		for i in 5:
			var bx:=x+i*55+42
			var by:=y+19+i*7%12
			if p.problem(f)==1:
				box(bx,by-19,2,18,Color("42622d"))
				box(bx-1,by-23,4,5,Color("ba557b"))
			else:
				box(bx,by-26+sin(t+i),6,5,INK)
				box(bx+1,by-26+sin(t+i),2,2,Color("dac680"))
	for j in 3:
		var n:=int(w/16)
		for i in n:
			var col:=i*4/n
			var blade:bool=planted and col>=rows or p.stage==1 and col<rows
			var bx:=x+6+i*16-j*3
			var by:=y+6+j*10
			if blade:
				var growth:=clampi(int((p.date(f)-p.planted)/7.0),0,6) if planted else 0
				var color:=Color("9cce43").lerp(Color("4f942e"),growth*.18)
				if growth>4:color=Color("b48928").lerp(Color("f6c453"),(growth-4)*.36)
				var d:=roundi(breeze*sin(t*3+i*.42+j*.29)*.6)
				var blade_offset:=int(sin(67*i+j)*2)
				by+=blade_offset
				box(bx-4,by-2,10,2,Color(.08,.2,.13,.44))
				box(bx-2,by-6-growth,5,6+growth,color.darkened(.36))
				for k in [-1,0,1]:
					box(bx-1+k*2,by-5-growth,2,5+growth,color)
					box(bx+k*3+d,by-8-growth,2,5,color.lightened(.13))
					box(bx+k*5+d,by-9-growth,2,3,color)
				if growth>=4:
					box(bx+2+d,by-11-growth,5,3,Color("ffdf67"))
					box(bx+5+d,by-9-growth,3,4,Color("ffed9e"))
					box(bx+6+d,by-6-growth,1,3,Color("e99b28"))
			elif p.stage==3 or p.bundled or planted:
				box(bx,by-2,5,3,Color("dcb976"))
				box(bx+2,by-3,2,3,Color("fff1a0"))
			elif p.stage==1 and j==1:
				box(bx,by-6,14,7,SOIL)
				box(bx+1,by-8,12,5,Color("99d257"))
			elif p.stage==4:
				box(bx,by-1,7,2,Color("c0a45d"))

func draw(canvas,farm,clock:float,rows:int,active:bool)->void:
	c=canvas
	f=farm
	p=f.paddy
	t=clock
	s=f._season_index()
	rain=f.weather_name()=="Rain"
	snow=f.weather_name()=="Snow"
	breeze=3.0 if f.weather_name()=="Wind" else 1.25
	landscape()
	for i in 3:field(i,rows)
	runnel()
	if p.ducks:
		for i in 4:
			duck(roundi(190+90*sin(t*.5)+i*26),210+i%2*11,1,1 if cos(t*.5)>0 else -1,t+i)
	var x:=63.0+rows*74.0 if active else 55.0
	var y:=231+roundf(sin(t*6)) if active else 231.0
	Actor.draw_actor(c,Vector2(x,y),Vector2.RIGHT,active,t*8,false,false,farm.wardrobe.look() if farm!=null and "wardrobe" in farm else {})
	if not active:
		var ix:=380
		box(ix,190,5,44,SOIL)
		box(ix-12,198,29,3,SOIL)
		box(ix-6,195,17,16,Color("9b4141"))
		box(ix-4,185,13,12,Color("ffd58d"))
		box(ix-6,182,16,6,Color("b68948"))
		box(ix-11,186,25,3,Color("f0c95d"))
		box(ix-2,191,2,2,INK)
		box(ix+4,191,2,2,INK)
	if rain or snow:
		for i in 95:
			var dx:=fposmod(i*73+t*15,445)
			var dy:=fposmod(i*37+t*(135 if rain else 25),205)+32
			box(dx,dy,1 if rain else 3,6 if rain else 3,Color(1,1,.99,.65))


func duck(x:int,y:int,k:int,dir:int,clock:float)->void:
	var parts:=[
		[-13,2,24,2,"446966"],[-10,0,21,2,"87b9b1"],
		[-9,-7,3,4,"ffe8af"],[-7,-6,15,6,"edc07b"],[-6,-7,13,5,"fff1bd"],
		[-5,-5,8,4,"ffc764"],[-4,-5,6,2,"ffdf83"],
		[4,-12,7,8,"f6bd5e"],[3,-11,9,5,"ffd875"],[5,-13,5,3,"ffe6a8"],
		[8,-10,2,2,"231f26"],[10,-8,5,2,"df6d33"],[11,-7,3,2,"b44f31"],
		[-16,2,4,1,"d6f4de"],[-15,0,4,1,"d6f4de"]]
	for j in parts.size():
		var a:Array=parts[j]
		var v:int=y+a[1]*k
		if j>1 and j<13:v+=roundi(sin(clock*3))*k
		if j>6 and j<13:v+=maxi(0,roundi(sin(clock*1.8)*6)-3)*k
		box(x+(a[0] if dir>0 else -a[0]-a[2])*k,v,a[2]*k,a[3]*k,Color(a[4]))

func sheaf(x:int,y:int,k:int)->void:
	for i in range(-4,5):
		var a:Color=[Color("bd7632"),Color("f2b443"),Color("e7c965")][(i+4)%3]
		for j in range(-4,3):
			box(x+k*i*absf(j)*.65,y+j*k*3,2*k,4*k,a)
		box(x+k*i*2,y-(11+absi(i)%2*2)*k,2*k,5*k,Color("ffe48a"))
	box(x-5*k,y-k,11*k,3*k,Color("613c34"))
	box(x-4*k,y-k,9*k,k,Color("bc8444"))
