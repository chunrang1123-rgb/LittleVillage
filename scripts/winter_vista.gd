extends RefCounted
## A small winter panorama. Only the highlighted activity is in the nearest
## lane. All motion uses the UI clock and never changes the game simulation.
const Art=preload("res://scripts/minhwa_art.gd")
const INK:=Color("303044")
const DARK:=Color("243448")
const SNOW:=Color("fffdf1")
const BLUE:=Color("466b9c")
const MINT:=Color("169699")
const HONEY:=Color("ffcb54")
const PINK:=Color("da4771")
const RED:=Color("db4238")
const ORANGE:=Color("e97034")
const PALE:=Color("c5dff2")
const ICE:=Color("9fd0e2")
const FACE:=Color("ffcc90")
const FIR:=Color("295c66")
const OAK:=Color("945132")
const LIGHT:=Color("ffc374")
var c
var t:float
var snow:bool

static func _tile(canvas,p:Vector2,x:int,y:int,w:int,h:int,col:Color)->void:
	canvas.draw_rect(Rect2(p+Vector2(x,y),Vector2(w,h)),col)

static func sign(canvas,p:Vector2,is_snow:bool)->void:
	# Both scenes share the village's snow-capped wooden ticket hut.
	p=p.round()
	_tile(canvas,p,-26,-4,52,6,Color("1c283654"))
	_tile(canvas,p,-24,-7,48,7,PALE)
	_tile(canvas,p,-23,-8,46,5,SNOW)
	_tile(canvas,p,-20,-24,40,23,INK)
	_tile(canvas,p,-18,-22,36,19,OAK if is_snow else FIR)
	for j in 4:
		_tile(canvas,p,-18,-21+j*5,36,1,Color("f4c08055"))
	for x in [-16,7]:
		_tile(canvas,p,x,-20,10,11,INK)
		_tile(canvas,p,x+1,-19,8,8,LIGHT if is_snow else ICE)
		_tile(canvas,p,x+4,-19,2,8,OAK if is_snow else BLUE)
		_tile(canvas,p,x,-15,10,1,OAK if is_snow else BLUE)
		_tile(canvas,p,x-1,-10,12,2,SNOW)
	_tile(canvas,p,-5,-17,10,16,INK)
	_tile(canvas,p,-3,-15,6,13,Color("bf7441"))
	_tile(canvas,p,0,-9,2,2,HONEY)
	_tile(canvas,p,10,-38,6,11,OAK)
	_tile(canvas,p,9,-38,8,3,SNOW)
	for i in 7:
		var r:=6+3*i
		var y:=-37+i*2
		_tile(canvas,p,-r,y,2*r,4,INK)
		_tile(canvas,p,-r,y,2*r,2,RED if is_snow else MINT)
		_tile(canvas,p,-r-1,y-1,2*r+2,2,SNOW)
	_tile(canvas,p,-7,-32,14,12,INK)
	_tile(canvas,p,-6,-31,12,10,RED if is_snow else BLUE)
	_tile(canvas,p,-4,-27,8,2,SNOW)
	_tile(canvas,p,-1,-30,2,8,SNOW)
	for side in [-1,1]:
		_tile(canvas,p,-3,-27+side*2,2,2,SNOW)
		_tile(canvas,p,1,-27+side*2,2,2,SNOW)
	if is_snow:
		for j in 2:
			for k in 5:
				_tile(canvas,p,14+4*j+k,-4-k*4,3,4,INK)
				_tile(canvas,p,14+4*j+k,-4-k*4,2,3,HONEY if j else RED)
	else:
		_tile(canvas,p,-25,-8,13,4,RED)
		for j in [-24,-16]:_tile(canvas,p,j,-5,2,4,OAK)
		_tile(canvas,p,-26,-2,16,2,INK)
		_tile(canvas,p,-12,-4,3,3,INK)
	var phase:=fposmod(float(canvas._clock)*.62,1.0)
	_tile(canvas,p,12+roundi(4*phase),-39-roundi(6*phase),3,3,Color(SNOW,.82*(1-phase)))

func paint(canvas,is_snow:bool,choice:int)->void:
	c=canvas
	t=c.clock
	snow=is_snow
	_sky()
	if snow:_slopes()
	else:_lake()
	_lanes(choice)
	_snowfall()
	c=null

func _sky()->void:
	var high:=Color("6cb4da") if snow else Color("9bafd2")
	var low:=Color("ffefcc") if snow else Color("ffd69f")
	for j in 12:c.b(0,32+j*8,640,8,high.lerp(low,minf(1,j*.12)))
	var sx:=407 if snow else 243
	for k in 4:c.b(sx-20+3*k,53-3*k,40-6*k,19+6*k,Color("ffce881e"))
	c.b(sx-12,57,24,11,SNOW)
	c.b(sx-9,54,18,17,SNOW)
	c.b(sx-5,51,10,23,SNOW)
	for j in 9:
		var x:=fposmod(j*79+t*1.4,753)-88
		var y:=39+j*7%27
		for k in 3:c.b(x+11*k,y-3*k,69-20*k,3,Color("fff9e298"))
	for layer in 2:
		var side:=Color("9ba7c1") if layer==0 else Color("617da4")
		for x in range(0,640,4):
			var a:=x*.031+layer*2
			var y:=79+layer*11+roundi((16 if snow else 10)*sin(a*.8)+6*sin(a*1.61)+4*cos(a*2.7)+2*cos(a*6.6))
			c.b(x,y,4,125-y,side)
			var shade:=Color("6a8fb959") if sin(a)<.25 else Color("b8dbed38")
			c.b(x,y,4,21,shade)
			c.b(x,y,4,clampi(84-y,2,14)+x*7%5,PALE if sin(a)<0 else SNOW)
	for j in 45:
		var x:=j*15
		var y:=106+j*7%8
		for k in 4:
			c.b(x-k*3,y-22+j%10+k*4,3+k*6,8,Color("557885") if j%2 else Color("6b93a7"))
		c.b(x,y-22+j%10,3,3,PALE)

func _pine(x:int,y:int,u:int)->void:
	c.b(x-u*8,y-1,19*u,2*u,Color("52658b52"))
	c.b(x-u,y-10*u,3*u,11*u,Color("63393b"))
	for j in 4:
		var a:=y-(28-j*6)*u
		var w:=(4+j*2)*u
		for k in 3:
			var b:=w-u*2*(2-k)-j*(2-k)*u
			c.b(x-b-u,a+2*k*u,2*b+2*u,4*u,FIR if k<2 else Color("244966"))
			c.b(x-b,a+2*k*u,2*b+u,(2 if k<2 else 1)*u,PALE)
			c.b(x-b,a+2*k*u,b+u,(2 if k<2 else 1)*u,SNOW)
		c.b(x+w-3*u,a+4*u,2*u,2*u,PALE)
		c.b(x-w+3*u,a+4*u,3*u,2*u,SNOW)

func _cabin(x:int,y:int,w:int)->void:
	for j in 6:
		var q:=fposmod(t*.28+j*.165,1)
		c.b(x+w-19+q*11+sin(q*6)*2,y-34-21*q,4+5*q,5+4*q,Color(SNOW,.67*(1-q)))
	c.b(x+w-18,y-35,6,19,OAK)
	c.b(x+w-19,y-36,8,3,SNOW)
	c.b(x-w,y-22,2*w,23,INK)
	for j in 4:
		c.b(x-w+2,y-21+j*5,2*w-4,4,OAK)
		c.b(x-w+2,y-21+j*5,2*w-4,1,Color("d98a53"))
	for j in range(x-w+5,x+w-7,13):
		c.b(j,y-17,10,14,INK)
		c.b(j+1,y-16,8,11,LIGHT)
		c.b(j+4,y-16,2,11,OAK)
		c.b(j+1,y-10,8,1,OAK)
		c.b(j-1,y-4,12,2,SNOW)
	for j in 6:
		var a:=w-9+3*j
		var b:=y-34+2*j
		c.b(x-a,b,2*a,6,INK)
		c.b(x-a,b,2*a,4,Color("a74234"))
		c.b(x-a,b,2*a,2,SNOW)
	c.b(x-w-4,y-20,2*w+8,3,PALE)
	c.b(x-w-1,y-2,2*w+4,3,SNOW)

func _lake()->void:
	c.b(0,104,640,94,ICE)
	for j in 16:c.b(0,107+j*6,640,6,Color("c5edf2").lerp(Color("77b5da"),j*.058))
	for j in 115:
		var x:=j*123%641
		var y:=114+(j*73+j*j)%81
		c.b(x,y,7+j%31,1+j%2,Color("f9fff54b"))
		if j%4==0:c.b(x+5,y+3,5,1,Color("5287be4d"))
	# Curved etched lines left by skaters on the frozen village pond.
	for lane in 3:
		for j in 57:
			var angle:=j*.105+lane
			var x:=111+211*lane+68*cos(angle)
			var y:=155+lane*8+12*sin(angle)
			c.b(x,y,7,1,Color("fffcda83"))
			c.b(x,y+3,6,1,Color("4378a550"))
	for j in 20:
		c.b(0+j*32,103-j%3,33,12,Color("86acbc"))
		c.b(0+j*32,101-j%3,33,10,SNOW)
	for x in [55,164,422,531]:
		Art.sprite(c,"hillside",0 if x==55 or x==422 else 2,Rect2(x-34,53+x%6,68,53-x%6))
	for j in [19,105,391,493,573,622]:_pine(j,111,1 if j%2 else 2)
	_cabin(298,106,39)
	Art.sprite(c,"snow_friends",10,Rect2(564,71,38,47))
	# A low bank and strings of pennants mark the open ice.
	for x in [28,210,417,604]:
		c.b(x,67,4,45,INK)
		c.b(x+1,66,2,45,OAK)
		c.b(x-1,64,6,4,SNOW)
		c.b(x-4,68,12,11,RED)
		c.b(x-2,69,5,8,HONEY)
		c.b(x,79,3,5,RED)
	for n in 3:
		var left:int=[30,212,419][n]
		var w:int=[182,207,187][n]
		for j in 24:
			var x:=left+j*w/24
			var y:=66+roundi(10*sin(PI*float(j)/24))
			c.b(x,y,10,1,INK)
			if j%2:
				for a in 4:c.b(x+a+sin(t*3+j)*a*.4,y+1+2*a,8-2*a,2,[RED,HONEY,MINT,PINK][(n+j/2)%4])
	for j in range(0,645,18):
		c.b(j,110+j%5,14,3,Color("9ac2d6"))
		c.b(j,109+j%5,12,2,SNOW)
	Art.sprite(c,"courtyard",12,Rect2(-62,14,127,129))
	Art.sprite(c,"courtyard",12,Rect2(580,22,131,124),Color.WHITE,true,true)

func _slopes()->void:
	for x in range(0,640,5):
		var y:=81+roundi(36*sin(float(x)/222))
		c.b(x,y,5,196-y,PALE)
		c.b(x,y,5,5,SNOW)
	for j in [5,25,45,74,130,151,184,212,231,252,298,313,338,369,418,445,535,576,602,618]:
		var foot:=85+roundi(36*sin(float(j)/222))
		_pine(j,foot-(j%9),1)
	for j in 44:
		var x:=j*15
		var y:=97+roundi(35*sin(float(x)/252))
		c.b(x,y,16,201-y,Color("edf7fb"))
		c.b(x,y,16,3,SNOW)
		for k in 3:
			c.b(x+j%3*3,y+4+(17*k+j*3)%48,13+j%11,2,Color("bdd9eb96"))
	for j in 8:
		var x:=j*85
		for k in 15:
			c.b(x+3*k+sin(j+k*.32)*12,134+4*k,6,2,Color("a4c4e989"))
			c.b(x+3*k+sin(j+k*.32)*12+6,134+4*k,7,2,SNOW)
	_cabin(549,108,41)
	_pine(489,112,2)
	for j in [57,225,455]:
		var y:int=88-j/10
		c.b(j,y,4,123-y,Color("43617c"))
		c.b(j+1,y,1,120-y,PALE)
		c.b(j-5,y-2,15,4,DARK)
	# Returning gondolas move uphill at a constant speed along the cable.
	for x in range(0,640,10):c.b(x,87-x/10,11,2,DARK)
	for j in 6:
		var x:=floori(fposmod(47+j*116+t*17,696))-20
		var y:=87-x/10
		c.b(x-2,y,5,4,INK)
		c.b(x,y+4,2,5,DARK)
		c.b(x-10,y+8,21,13,INK)
		c.b(x-8,y+7,17,16,INK)
		c.b(x-8,y+9,17,12,RED if j%2 else ORANGE)
		c.b(x-7,y+10,6,6,ICE)
		c.b(x+1,y+10,7,6,ICE)
		c.b(x+1,y+10,3,2,SNOW)
	for x in [26,217,403,589]:
		_flag(x,141+x%14,x<250)
	_pine(32,150,2)
	_pine(621,143,2)

func _flag(x:int,y:int,red:bool)->void:
	c.b(x-3,y,22,2,Color("537ba54b"))
	c.b(x,y-25,2,26,DARK)
	c.b(x+17,y-25,2,26,DARK)
	c.b(x,y-22,19,11,RED if red else BLUE)
	c.b(x,y-19,19,2,SNOW)

var pos:Vector2
var step:float
var facing:int
var coat:Color
var scarf:Color

func _r(x:float,y:float,w:float,h:float,col:Color)->void:
	# Transform the edges together, including the width, so the same pixels
	# meet on both sides when an athlete turns around.
	var a:=pos.x+step*(x if facing>0 else -x-w)
	var b:=pos.y+step*y
	c.b(roundf(a),roundf(b),roundf(a+w*step)-roundf(a),roundf(b+h*step)-roundf(b),col)

func _stroke(x:float,y:float,u:float,v:float,size:int,col:Color)->void:
	var n:=ceili(maxf(absf(x-u),absf(y-v))/float(size)) + 1
	for j in n+1:
		var q:=float(j)/n
		_r(roundi(lerpf(x,u,q))-size/2,roundi(lerpf(y,v,q))-size/2,size,size,col)

func _head(x:int,y:int,visor:bool)->void:
	_r(x-8,y-12,16,11,INK)
	_r(x-6,y-8,13,9,INK)
	_r(x-4,y-9,11,8,FACE)
	_r(x-6,y-7,3,4,Color("d79460"))
	_r(x-1,y-4,3,2,Color("f98b68"))
	if visor:
		_r(x-6,y-10,15,6,DARK)
		_r(x,y-9,8,4,Color("248ea6"))
		_r(x+2,y-9,3,2,Color("95fbea"))
		_r(x+7,y-9,1,3,SNOW)
	else:
		_r(x+3,y-7,2,3,INK)
		_r(x+4,y-2,2,1,Color("984634"))
	_r(x-7,y-16,13,6,INK)
	_r(x-6,y-18,9,4,INK)
	_r(x-6,y-16,11,5,coat)
	_r(x-4,y-17,6,2,coat.lightened(.15))
	_r(x-9,y-13,17,4,INK)
	_r(x-8,y-12,15,2,scarf)
	if not visor:
		_r(x-5,y-20,5,4,SNOW)
		_r(x-6,y-19,7,2,SNOW)
	else:
		_r(x-3,y-16,6,2,SNOW)
	_r(x-7,y-2,12,4,INK)
	_r(x-6,y-2,11,3,scarf)
	_r(x-6,y-2,4,1,scarf.lightened(.35))
	for i in 4:
		_r(x-8-3*i,y-2-i+sin(t*6+i*.7)*1.4,4,3,scarf)
	_r(x-13,y-4+sin(t*6+.7)*1.4,1,3,SNOW)
	_r(x-5,y-2,1,3,SNOW)

func _body(x:int,y:int,lean:int,visor:bool)->void:
	for j in 5:
		var a:=x+roundi(lean*.25*j)
		_r(a-6,y-j*2-4,13,5,INK)
		_r(a-5,y-j*2-3,11,3,coat)
		_r(a+3,y-j*2-3,2,3,coat.lightened(.22))
	_r(x-5,y-3,10,2,scarf)
	_head(x+lean,y-12,visor)

func _arm(x:int,y:int,u:int,v:int)->void:
	_stroke(x,y,u,v,5,INK)
	_stroke(x,y,u,v,3,coat.lightened(.15))
	_r(u-2,v-2,5,5,INK)
	_r(u-1,v-1,3,3,scarf)

func _sled(phase:float)->void:
	var lean:=roundi(sin(phase)*2)
	var hand:=roundi(11*cos(phase))
	var up:=roundi(3*sin(phase))
	for j in 2:
		var y:=-6+j*5
		_r(-14,y,33,2,DARK)
		_r(-12,y,29,1,Color("8fadc6"))
		_r(18,y-2,2,3,DARK)
		for x in [-11,12]:_r(x,y-5,3,5,OAK)
	_r(-15,-9,34,4,INK)
	_r(-14,-8,32,2,RED)
	_r(-13,-8,26,1,LIGHT)
	_stroke(-3,-11,6,-16,6,DARK)
	_stroke(6,-16,12,-11,5,DARK)
	_r(11,-13,8,4,INK)
	_r(12,-14,5,2,HONEY)
	_body(-5,-10,lean,false)
	if not snow:
		_stroke(12,-5+up,-12,-24+up,2,INK)
		_stroke(12,-5+up,-12,-24+up,1,LIGHT)
		_arm(-6,-18,-8,-21+up)
		_stroke(hand*1.4,-1+minf(0,up),hand,-21+up,2,INK)
		_stroke(hand*1.4,-1+minf(0,up),hand,-21+up,1,LIGHT)
		_arm(-6+lean,-18,hand,-17+up)
	else:
		_stroke(3,-17,18,-8,1,INK)
		_arm(-6,-18,4,-16)

func _top(phase:float)->void:
	var tilt:=sin(phase)
	_r(-7,-11,5,10,DARK)
	_r(2,-12,5,10,DARK)
	for x in [-8,2]:
		_r(x,-4,8,4,INK)
		_r(x,-4,7,2,OAK)
	_body(0,-10,roundi(2+tilt),false)
	var hx:=13+roundi(3*tilt)
	var hy:=-17+roundi(5*tilt)
	_arm(0,-18,hx,hy)
	_arm(-3,-18,-10,-15)
	_stroke(hx-3,hy+3,hx+7,hy-6,2,OAK)
	var at:=33+roundi(2*cos(t*4))
	for j in 18:
		var u:=j/17.0
		_r(lerpf(hx+7,at-2,u),lerpf(hy-6,-6+minf(0,tilt*8),u)+4*(1-tilt)*sin(u*PI),2,2,DARK)
	_r(at-9,-1,19,2,Color("568dbb91"))
	for j in 5:
		_r(at-8+j*2,-9+j*2,17-j*4,2,[DARK,RED,HONEY,BLUE,INK][j])
	_r(at-5,-10,11,2,SNOW)
	_r(at-1,-12,3,3,RED)
	_r(at+5*sin(t*18),-8,2,4,SNOW)
	for j in 4:
		_r(at+11*cos(t*10+j*1.57),-6+3*sin(t*10+j*1.57),4,1,SNOW)

func _skater(phase:float)->void:
	var sway:=sin(phase)
	var lift:=roundi(7+6*sway)
	_stroke(-2,-12,-11,-8-lift/2,4,DARK)
	_stroke(-11,-8-lift/2,-17,-4-lift,4,DARK)
	_r(-21,-6-lift,7,4,INK)
	_r(-22,-2-lift,8,1,BLUE)
	_stroke(1,-12,3,-4,5,DARK)
	_r(1,-5,9,4,INK)
	_r(0,-1,13,1,BLUE)
	_body(0,-12,3,false)
	_r(-7,-14,14,3,coat)
	_r(-10,-12,17,2,scarf)
	_r(-9,-10,15,1,SNOW)
	_arm(4,-20,15,-25+roundi(2*sway))
	_arm(-1,-20,-13,-20-roundi(4*sway))

func _snow_sport(event:int,phase:float)->void:
	var lean:=roundi(2+2*sin(phase))
	var crouch:=roundi(2*cos(phase))
	if event==1:
		_r(-19,-4,38,4,INK)
		_r(-18,-3,36,2,scarf)
		for side in [-1,1]:
			_r(side*19-2,-6,4,4,DARK)
			_stroke(1,-13+crouch,side*8,-6,5,DARK)
			_r(side*8-3,-7,8,4,INK)
		_body(0,-11+crouch,lean,true)
		_arm(lean,-20+crouch,14,-19-roundi(5*cos(phase)))
		_arm(-2,-18+crouch,-12,-21+roundi(3*cos(phase)))
	else:
		for j in 2:
			_r(-21-j*2,-4+3*j,42+4*j,2,DARK)
			_r(19+2*j,-6+3*j,5,2,scarf)
			_r(-20-j*2,-4+3*j,38,1,scarf)
			_stroke(-4,-13+crouch,1+j*3,-9,5,DARK)
			_stroke(1+j*3,-9,-1+j*6,-4,4,DARK)
		_stroke(14,-23,-6,-1,1,DARK)
		_body(-4,-11+crouch,lean+3,true)
		_arm(lean,-19+crouch,12,-21)
		var hand:=roundi(5*cos(phase))
		_stroke(hand+2,-20,hand-18,-2,1,DARK)
		_r(hand-20,-5,6,2,BLUE)
		_arm(-2,-18+crouch,hand,-18)

func _player(kind:int,x:int,y:int,size:float,dir:int,phase:float,colour:Color)->void:
	facing=dir
	step=size
	pos=Vector2(x,y)
	coat=colour
	scarf=HONEY if colour!=ORANGE else MINT
	var top:=not snow and kind==1
	var jump:=maxf(0,sin(phase))*12 if snow and kind==1 else 0.0
	_r(-18,0,36,2,Color("3e61975a"))
	_r(-12,-1,24,4,Color("3e619739"))
	if not top:
		for j in 6:
			var a:=fposmod(t*2.2+j*.17,1)
			_r(-13-23*a,-1-a*(3+j%4),5-j%3,1+j%2,Color(SNOW,1-a))
	pos.y-=roundi(jump*size)
	if kind==(2 if snow else 0):_sled(phase)
	elif snow:_snow_sport(kind,phase)
	elif top:_top(phase)
	else:_skater(phase)

func _lanes(choice:int)->void:
	# In back, a second family glides past the village or the ski school.
	if not snow:
		var px:=120+roundi(47*sin(t*.65))
		var heading:=1 if cos(t*.65)>=0 else -1
		_player(0,px,123,.73,heading,3.4*t,BLUE)
		_player(0,px+43,119,.59,heading,3.4*t+.8,RED)
		_player(2,480+roundi(57*cos(t*.73)),119,.67,-1 if sin(t*.73)>=0 else 1,t*2.3,PINK)
	else:
		_player(0,161+roundi(34*sin(t*.6)),121,.64,1 if cos(t*.6)>=0 else -1,2.1*t,BLUE)
		_player(1,474+roundi(31*cos(t*.6)),121,.68,-1 if sin(t*.6)>=0 else 1,1.9*t,RED)
	for n in [1,2,0]:
		var k:int=(choice+n)%3
		var middle:bool=n==0
		var phase:float=t*(1.1 if middle else .88)+n*3.35
		var arc:=sin(phase)
		var dir:=1 if cos(phase)>=0 else -1
		var top:=not snow and k==1
		var x:int=[320,117,519][n]
		var y:=179 if middle else 171
		if top:
			dir=-1 if n==2 else 1
			x-=23*dir
		else:
			x+=roundi(arc*(55 if middle else 28))
			y+=roundi(sin(phase*2)*(5 if middle else 2))
		var sz:=1.66 if middle else 1.06
		var colour:Color=([RED,ORANGE,MINT] if snow else [RED,BLUE,PINK])[k]
		_player(k,x,y,sz,dir,t*(4.4 if top else 3.2)+n*2.4,colour)
	if snow:
		_flag(44,184,false)
		_flag(567,183,true)
		if choice==0:
			_flag(193,176,true)
			_flag(418,181,false)
		elif choice==1:
			for j in 10:
				c.b(390+j*4,179-j,5,3+j,ORANGE)
				c.b(390+j*4,179-j,5,2,HONEY)
		else:
			for j in 4:
				var x:=184+j*86
				c.b(x-5,187,10,3,HONEY)
				c.b(x-2,184,4,9,HONEY)
	else:
		Art.sprite(c,"snow_friends",15,Rect2(4,147,49,48))
		Art.sprite(c,"snow_friends",12,Rect2(577,147,65,51))
	for j in 14:
		var y:=190+roundi(3*cos(j*.7))
		c.b(j*49,y,52,12,PALE)
		c.b(j*49,y,52,3,SNOW)

func _snowfall()->void:
	for j in 74:
		var q:=fposmod(j*31.153+t*(.118+(j%3)*.047),1.0)
		var x:=fposmod(j*113+13*q+6*sin(j+t*1.35),641)
		var y:=32+q*164
		var r:=1+(j%3)
		c.b(x,y,r,r,Color(SNOW,.60+.10*r))
		if j%13==0:
			c.b(x-2,y,6,1,SNOW)
			c.b(x,y-2,1,6,SNOW)
