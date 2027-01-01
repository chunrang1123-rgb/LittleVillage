extends RefCounted
## Four streetside facades. All paint and collision use the same thresholds.
## Keep the approach below the steps open. No world state or random rolls.
const FEET:=[Vector2(888,-2470),Vector2(2720,-2770),Vector2(4773,-2440),Vector2(6790,-2780)]
const NAMES:=["솔바람 간이역","메밀 방앗간","들꽃 미술관","자작나무 찻집"]
const WIDTH:=[98,80,106,90]
const LAMPS:=[Vector2(31,-42),Vector2(38,-39),Vector2(33,-45),Vector2(42,-48)]
const NIGHT:=[Color("ffd788"),Color("ffae52"),Color("ffe8a6"),Color("ffc475")]
const BARK:="482e32"
const POST:="825035"
const OAK:="bd7841"
const SUN:="f7bd67"
const BUTTER:="ffebad"
const PINE:="1e4244"
const SNOW:="f7f5df"

static func blocked(p:Vector2)->bool:
	for i in 4:
		var d:Vector2=p-FEET[i]
		if d.y>4 or d.y< -88:continue
		if absf(d.x)<WIDTH[i]:return true
		if i==1 and d.x>=80 and d.x<137 and d.y>= -51:return true
	return false

static func draw(c)->void:
	var bounds:Rect2=c.scenery_bounds()
	for i in 4:
		var foot:Vector2=FEET[i]
		if not bounds.intersects(Rect2(foot-Vector2(155,180),Vector2(310,205))):continue
		var paint:=new()
		paint.canvas=c
		paint.p=foot
		paint.season=c._farm._season_index()
		paint.snow=paint.season==3
		paint.time=c._clock
		paint._paint(i)

static func lights(c,darkness:float)->void:
	if darkness<=0.02:return
	var bounds:Rect2=c.scenery_bounds().grow(160)
	for i in 4:
		if not bounds.has_point(FEET[i]):continue
		for side in [-1,1]:
			var q:Vector2=FEET[i]+Vector2(LAMPS[i].x*side,LAMPS[i].y)
			var pulse:float=sin(c._clock*2.4+i+side)
			for j in [4,3,2,1]:
				c.draw_circle(q,float(j*6)+pulse,Color(NIGHT[i],(0.24/j)*darkness))
			c.draw_rect(Rect2(q-Vector2(3,5),Vector2(6,10)),Color("ffefb7",darkness))
		c.draw_rect(Rect2(FEET[i]-Vector2(12,34),Vector2(24,18)),Color("ffd388",darkness*0.35))

var canvas
var p:Vector2
var season:int
var snow:bool
var time:float

func r(x:float,y:float,w:float,h:float,col:String)->void:
	canvas.draw_rect(Rect2(p+Vector2(roundf(x),roundf(y)),Vector2(w,h)),Color(col))

func b(x:float,y:float,w:int,h:int,col:String,edge:=BARK)->void:
	r(x,y,w,h,edge)
	r(x+2,y+2,w-4,h-4,col)

func bar(x:int,y:int,u:int,v:int,col:String,w:=2)->void:
	canvas.draw_line(p+Vector2(x,y),p+Vector2(u,v),Color(col),w)

func signboard(x:int,y:int,w:int,label:String,fill:String)->void:
	b(x-w/2,y,w,23,fill)
	r(x-w/2+2,y+2,w-4,1,BUTTER)
	for d in [-1,1]:r(x+d*(w/2-6)-1,y+11,2,2,SUN)
	canvas._t(label,p+Vector2(x-w/2,y+16),w,13,Color("fff4cf"),HORIZONTAL_ALIGNMENT_CENTER)

func pane(x:int,y:int,w:int,h:int,frame:=POST)->void:
	b(x-2,y-2,w+4,h+5,frame)
	b(x+1,y+1,w-2,h-2,"44767c",PINE)
	r(x+3,y+3,w-6,h/2,"8db6ae")
	r(x+3,y+3,w-6,3,"c4dace")
	for j in range(2,h-9,4):
		r(x+w-8-j,y+j+4,5,3,"d2e6ce99")
	r(x+3,y+3,w-6,4,"32465166")
	r(x+3,y+3,3,h-6,"32465155")
	r(x+4,y+h-6,w-8,3,"325764")
	for d in range(7,w-3,9):
		r(x+d,y+2,2,h-4,PINE)
	r(x+2,y+h/2, w-4,2,frame)
	r(x-3,y+h+1,w+6,3,"f6d8a4")
	r(x-4,y+h+4,w+8,2,BARK)

func door(i:int,frame:String)->void:
	b(-18,-43,36,46,frame)
	for x in [-14,1]:
		b(x,-39,14,39,"ad6639")
		r(x+2,-36,10,19,"87afa7")
		r(x+2,-36,10,4,"e5dfb7")
		r(x+6,-36,2,19,frame)
		r(x+2,-27,10,2,frame)
		r(x+3,-11,8,8,POST)
		r(x+3,-11,8,1,SUN)
	r(-5,-15,3,3,BUTTER)
	for k in 3:
		r(-20-3*k,2+4*k,40+6*k,5,"635145")
		r(-19-3*k,2+4*k,38+6*k,3,"e7c998" if not snow else SNOW)
	for d in [-1,1]:
		var x:int=int(LAMPS[i].x)*d
		var y:int=int(LAMPS[i].y)
		r(x-1,y-11,2,9,BARK)
		b(x-6,y-7,12,15,"e27332")
		r(x-3,y-5,6,10,BUTTER)
		r(x-3,y+8,6,2,POST)
		r(x-1,y+10,2,4,SUN)

func roof(x:int,y:int,w:int,h:int,inks:Array,lean:=16)->void:
	# Successive courses of curved tile with a stepped silhouette.
	for k in range(0,h,5):
		var spread:int=roundi(lean*pow(float(k)/h,1.4))
		var xx:=x-w/2-spread
		var span:=w+spread*2
		r(xx-2,y+k-2,span+4,8,BARK)
		r(xx,y+k,span,5,inks[1])
		for n in range(x-w/2-lean,x+w/2+lean,8):
			if n<xx+1 or n>xx+span-4:continue
			r(n,y+k,2,5,inks[0])
			r(n+2,y+k,2,4,inks[2])
		if snow and k<h*0.7:
			r(xx,y+k,span,5,"cfdee2")
			r(xx+2,y+k,span-5,3,SNOW)
	var width:=w/2+lean
	b(x-width,y+h,2*width,7,inks[0])
	r(x-width+2,y+h+1,2*width-4,2,inks[2] if not snow else SNOW)
	for n in range(x-width+4,x+width-3,9):r(n,y+h+4,4,2,inks[1])
	b(x-w/2-4,y-4,w+8,7,inks[0])
	r(x-w/2-3,y-4,w+6,2,inks[2] if not snow else SNOW)

func gable(x:int,y:int,hw:int,h:int,wall:String,trim:String)->void:
	for k in range(0,h,2):
		var reach:=roundi(float(hw)*k/h)
		r(x-reach-5,y+k,2*reach+10,3,BARK)
		r(x-reach-3,y+k,2*reach+6,3,trim)
		if reach>4:r(x-reach+4,y+k,2*reach-8,3,wall)
		for side in [-1,1]:
			r(x+side*(reach+1)-2,y+k-2,4,2,SNOW if snow else SUN)
	r(x-hw-5,y+h,hw*2+10,5,BARK)
	r(x-hw-4,y+h,hw*2+8,2,trim)

func flowers(x:int,y:int,n:int)->void:
	b(x,y,n*6+5,8,POST)
	for j in range(3,n*6,7):r(x+j,y+2,3,4,OAK)
	r(x+1,y,n*6+3,2,SUN)
	for i in n:
		var sx:=x+3+i*6
		var sy:=y-3-i*7%5
		r(sx-1,sy+2,6,y-sy,"466737")
		r(sx-2,sy+2,4,2,"94ad43")
		r(sx,sy,4,4,["ff91b0","fff5c3","f57633",SNOW][season])
		if not snow:r(sx+2,sy+1,2,2,"ffd553")

func _paint(i:int)->void:
	canvas._ellipse_shadow(p+Vector2(5,-2),WIDTH[i]*2.5,35)
	# Pebbles and edging leave the landing clear.
	for j in 22:
		var x:=int((j*37+11)%110+30)*(1 if j%2 else -1)
		var y:=(j*31)%17
		r(x,y,6,3,"907250")
		r(x,y-1,5,2,SNOW if snow else "d1bb89")
	match i:
		0:_station()
		1:_mill()
		2:_school()
		3:_tea()

func _station()->void:
	for i in 23:
		b(-146+i*13,-152,8,32,"976541")
	for y in [-146,-127]:
		r(-150,y,300,5,"544443")
		r(-150,y,300,2,"bec5b9" if not snow else SNOW)
		for j in 23:r(-144+13*j,y+2,3,2,"755242")
	# Telegraph post and a decommissioned signal.
	r(-131,-132,6,112,BARK)
	r(-130,-132,2,111,OAK)
	for y in [-125,-112]:
		r(-143,y,30,4,POST)
		for x in [-140,-121]:b(x,y-6,6,8,"d3e3da")
	b(127,-110,6,106,"b8b491")
	b(119,-119,21,40,PINE)
	for j in 2:
		canvas.draw_circle(p+Vector2(129,-108+16*j),6,Color("f66d3c" if j==0 else "336357"))
	b(-100,-87,200,90,"f7d79d")
	for y in range(-78,-10,6):r(-98,y,196,2,"d9ae76")
	b(-101,-16,202,18,"246162")
	for x in [-98,-45,38,91]:b(x,-68,7,67,"286665")
	for x in [-87,48]:pane(x,-49,39,28,"3b7b72")
	roof(0,-109,184,42,["762e2a","b74730","ed8150"],22)
	r(-97,-60,194,6,"4a2e2d4d")
	for side in [-1,1]:
		bar(94*side,-50,84*side,-63,"663b30",4)
		bar(94*side,-50,84*side,-63,OAK)
	b(-40,-85,80,86,"f8e4b8")
	r(-36,-49,72,6,"3d35352a")
	gable(0,-143,48,58,"f8e4b8","216368")
	# Minute and hour hands follow the farm's clock.
	canvas.draw_circle(p+Vector2(0,-103),14,Color(PINE))
	canvas.draw_circle(p+Vector2(0,-103),11,Color(BUTTER))
	for j in 12:
		var dot:=Vector2.from_angle(j*TAU/12.0)*9
		r(dot.x-1,dot.y-104,2,2,POST)
	for duration in [60,720]:
		var hand:=Vector2.from_angle(float(canvas._farm.minute_of_day)*TAU/duration-PI/2)*(8 if duration==60 else 5)
		bar(0,-103,roundi(hand.x),-103+roundi(hand.y),PINE)
	signboard(0,-81,91,NAMES[0],"1b565b")
	b(-48,-57,96,7,"417b75")
	door(0,"24555c")
	flowers(-90,-6,7)
	flowers(45,-6,7)
	# Blue luggage on an old platform trolley.
	b(-140,-9,42,7,POST)
	for x in [-133,-106]:canvas.draw_circle(p+Vector2(x,-1),4,Color(BARK))
	b(-133,-24,31,16,"557c92")
	for x in [-128,-112]:r(x,-22,3,12,SUN)
	b(-128,-35,19,12,"a65434")
	b(-122,-38,8,5,OAK)
	for x in [119,129]:
		r(x,-6,10,8,"4f6b39")
		r(x+2,-11,3,9,"91ae54")
		r(x+6,-8,2,5,"e3b44b" if not snow else SNOW)

func _mill()->void:
	var ice:bool=snow
	b(85,-111,57,116,"79aeb5","5c5653")
	for i in 11:
		var y:=-110+i*11
		b(134,y,10,12,"827b6a","594f45")
		r(136,y+1,6,2,SNOW if snow else "dfca9b")
		r(128-(i%3)*4,y,6+i%3*4,11,"528e99")
	for y in [-114,-104]:
		b(84,y,58,8,POST)
		r(84,y+1,58,2,SNOW if snow else SUN)
	for x in [122,138]:
		b(x,-122,6,25,OAK)
		r(x,-123,6,3,BUTTER)
	for j in 11:
		r(88+j*4,-95+(j*7)%4,4,5,"d8faf3")
	for i in 7:
		r(136+i%3*4,-74+i*4,4,14,"4e673a")
		r(136+i%3*4,-73+i*4,3,5,SNOW if snow else "93b451")
	for j in 15:
		var f:=fposmod(j*0.175+(0.0 if ice else time*0.35),1.0)
		r(89+j*29%39,-93+f*87,4,9,"e8ffff")
	b(-82,-88,164,90,"ebc585")
	for y in range(-76,-12,9):
		for k in 4:r(-77+39*k+(y%4),y,36,1,"cfa06b")
	b(-82,-13,164,14,"998575")
	for x in [-80,-35,30,73]:b(x,-69,7,68,OAK)
	for x in [-69,40]:pane(x,-47,29,25)
	roof(0,-120,145,55,["314353","476574","7c999a"],26)
	r(-78,-58,156,8,"40252b47")
	for x in range(-74,70,12):
		b(x,-60,8,8,POST)
		r(x,-59,7,2,SUN)
	signboard(0,-81,88,NAMES[1],"85442b")
	door(1,POST)
	# Offset hubs, iron rims, protruding paddles and a stream.
	var center:=p+Vector2(103,-32)
	var angle:=0.3 if ice else time*0.69
	for offset in [8,0]:
		var q:=center+Vector2(offset,-offset/2)
		for j in 12:
			var d:=Vector2.from_angle(angle+TAU*j/12)
			canvas.draw_line(q,q+d*30,Color(BARK),5)
			canvas.draw_line(q,q+d*30,Color(OAK),2)
			var pin:=q+30*d
			canvas.draw_line(pin-d.orthogonal()*5,pin+d.orthogonal()*5,Color(BARK),6)
			canvas.draw_line(pin-d.orthogonal()*4,pin+d.orthogonal()*4,Color(SUN if not ice else SNOW),3)
		canvas.draw_arc(q,24,0,TAU,36,Color(BARK),7)
		canvas.draw_arc(q,24,0,TAU,36,Color(OAK),3)
	bar(103,-32,84,3,BARK,6)
	bar(103,-32,120,3,BARK,6)
	canvas.draw_circle(center,7,Color(BARK))
	canvas.draw_circle(center,4,Color(SUN))
	if not ice:
		for n in 9:
			var t:=fposmod(time*2.1+n*0.38,1)
			r(105+n*3+13*t,-3-12*sin(t*PI),3,3,"eeffff")
	for n in 3:
		var x:=-114+n*17
		var y:=-30+(n%2)*6
		b(x,y,17,30,"d6a56b")
		r(x+2,y+5,13,3,"8f563c")
		r(x+3,y+10,4,15,BUTTER)
		for j in 4:
			r(x+8+j%2*3,y+12+3*j,2,2,POST)
		r(x+3,y-2,11,4,SUN)
	# Two millstones with a wooden handle.
	for n in 2:
		b(-60+n*2,-9-n*8,32,11,"827871")
		r(-57+n*2,-9-n*8,25,2,"dfc497")
	r(-34,-30,4,15,BARK)
	flowers(36,-3,5)

func _school()->void:
	b(-108,-111,216,114,"a24834")
	for k in 17:
		var y:=-106+k*6
		r(-106,y,212,1,"743735")
		for j in 14:
			var x:=-106+j*15+(7 if k%2 else 0)
			r(x,y,2,6,"76302b")
			if (k+j)%4==0:r(x+2,y+1,12,4,"bb5d39")
	b(-109,-13,218,15,"d39c6b")
	b(-109,-58,218,9,"f6dab5")
	for x in [-99,-65,37,71]:
		for y in [-92,-43]:pane(x,y,26,25,"f6cd86")
	roof(0,-127,200,24,["253e4b","325867","5c8183"],18)
	r(-106,-98,212,6,"36232e66")
	b(-34,-120,68,123,"efd2a0")
	b(-6,-136,12,10,"973a31")
	r(-3,-133,6,4,SUN)
	gable(0,-150,34,28,"e5c08a","4d736f")
	for x in [-30,22]:b(x,-119,8,120,"efddbd")
	pane(-17,-112,34,28)
	signboard(0,-76,87,NAMES[2],"4c4869")
	b(-41,-53,82,7,"823f42")
	door(2,"723732")
	flowers(-98,-6,8)
	flowers(50,-6,8)
	# Easel with a miniature seasonal landscape.
	bar(122,-51,107,9,BARK,5)
	bar(122,-51,137,9,BARK,5)
	b(100,-44,45,34,"fae3ad")
	r(104,-40,37,25,"9ccade")
	r(131,-37,5,5,"fff0a2")
	for j in 12:
		r(104+j*3,-24-6*sin(j*0.5),3,9,"638593")
	r(104,-21,37,7,["f38c98","76983e","d18c32",SNOW][season])
	r(98,-12,49,3,OAK)
	# Pennants ripple across the front.
	for side in [-1,1]:
		for j in 11:
			var x:int=side*(43+j*6)
			var y:=-61+7*sin(PI*j/10.0)+sin(time*1.9+j)*0.7
			r(x-3,y,7,1,BARK)
			if j%2==0:
				var fill:String=["fcb949","ee5d4b","49b5a9","d4e1e3"][j/2%4]
				r(x-4,y+1,8,5,fill)
				r(x-2,y+5,4,3,fill)

func _tea()->void:
	b(-93,-85,186,84,"865238")
	for y in range(-80,-10,7):
		r(-91,y,182,5,"aa683b")
		r(-91,y,182,2,"d8914f")
	b(57,-146,18,51,"916249")
	b(53,-151,26,10,"77665c")
	for n in 5:
		var t:=fposmod(time*0.35+n*0.2,1)
		var pos:=p+Vector2(66+18*t+sin(time*2+n)*4,-152-23*t)
		canvas.draw_circle(pos,4+5*t,Color(1,0.96,0.85,0.67*(1.0-t)))
	roof(0,-126,144,60,["24443d","37665a","639076"],38)
	r(-91,-59,182,6,"4a2e2d66")
	b(-37,-96,74,88,"d69f61")
	for x in [-35,29]:b(x,-96,7,90,POST)
	gable(0,-154,53,60,"bd804a","5b372d")
	b(-28,-99,56,28,"804438")
	pane(-16,-117,32,32)
	for x in [-83,47]:
		pane(x,-54,36,33)
		flowers(x,-21,5)
	signboard(0,-76,101,NAMES[3],"34504a")
	b(-102,-12,204,17,OAK)
	for x in range(-98,97,9):r(x,-11,2,13,POST)
	for side in [-1,1]:
		for j in 8:
			r(side*(35+9*j),-16,4,19,BARK)
		r(-100 if side==-1 else 32,-18,69,5,BARK)
		r(-100 if side==-1 else 32,-18,69,2,SNOW if snow else SUN)
	door(3,POST)
	# Birch bark and seasonal foliage.
	for x in [-129,119]:
		b(x,-93,10,100,"f1e7ca")
		for j in 8:r(x+2+2*(j%2),-88+j*11,4,3,"86755c")
		r(x-3,-3,16,6,"544535")
		for side in [-1,1]:
			bar(x+5,-56,x+5+side*15,-90,"f7edd3",4)
		for j in 12:
			var xx:int=x-16+(j*17)%30
			var yy:=-117+(j*13)%42
			var fill:String=["9cb757","517e48","d89238","c2d2cd"][season]
			r(xx,yy,14,16,fill)
			r(xx+2,yy-3,11,7,["c6da74","90ad48","f8bd54",SNOW][season])
