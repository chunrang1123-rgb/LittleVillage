extends RefCounted
## Ground elements stay below planted beds. Bench and gate lanterns are
## submitted at their feet like the pre-existing courtyard props.
const Garden=preload("res://scripts/garden.gd")
const Light=preload("res://scripts/seasonal_light.gd")
const PAINT:=[
	["315754","438377","91c3a2","af4040","f16840"],
	["743d39","ad5447","e39666","23586c","4e9da0"],
	["374d68","526d97","90a6b8","a96128","f6ad42"]]
const PETALS:=[
	["bb5175","f794aa","ffecbc"],["b45c2a","f5ad3d","ffee7d"],
	["975270","d17c96","ffe4bf"],["8f3e39","ca4733","f79552"]]
const STONE:=[
	["817964","b4b090","dcd9b9"],["936d57","c38f6c","efc49c"],["68717b","99a2a9","d0d6ce"]]
const FOOT:=Vector2(372,371)

static func _r(c,p:Vector2,x:int,y:int,w:int,h:int,col:String,a:=1.0)->void:
	c.draw_rect(Rect2(p.x+x,p.y+y,w,h),Color(Color(col),a))

static func _stone(c,p:Vector2,w:int,h:int,style:int,snow:bool,k:int)->void:
	var tone:Array=STONE[style]
	var x:=-floori(w*0.5)
	var y:=-floori(h*0.5)
	var notch:=2+k%3
	_r(c,p,x+2,y+2,w-3,h+1,"553a28",0.25)
	_r(c,p,x+1,y+1,w-2,h,tone[0])
	_r(c,p,x,y+2,w,h-3,tone[0])
	_r(c,p,x+notch,y,w-notch-2,h-1,"d7dcd8" if snow else tone[1])
	_r(c,p,x+1,y+2,w-2,h-4,"d7dcd8" if snow else tone[1])
	_r(c,p,x+notch,y,w-notch-3,1,"f9ffff" if snow else tone[2])
	_r(c,p,x+2,y+2,3,1,tone[2])
	_r(c,p,x+w-5,y+3+k%2,2,1,tone[0],0.4)

static func _flowers(c,p:Vector2,s:int,style:int,k:int,t:float)->void:
	var petals:Array=PETALS[s]
	var b:=roundi(sin(t*1.6+k*2.8))
	var green:="427145" if s<2 else "696833"
	var leaf:="92ab4d" if s<2 else "c59a4b"
	for j in 3:
		var x:=j*6-6
		var y:=-5-((3*k+4*j)%6)-(3 if j==1 else 0)
		_r(c,p,x,y,1,-y,green)
		_r(c,p,x-3,-4,3,2,green)
		_r(c,p,x-4,-5,3,2,leaf)
		_r(c,p,x+1,-3,3,2,green)
		_r(c,p,x+3,-4,2,2,leaf)
		x+=b
		var hi:String=petals[2] if j==0 and s!=3 else petals[1]
		if style==2 and j==0 and s!=3:hi="b2b9fb"
		if style==1 and j==2 and s!=3:hi="ffd17b"
		if s==3:
			_r(c,p,x-1,y-1,4,3,petals[0])
			_r(c,p,x-1,y-2,3,3,petals[1])
			_r(c,p,x-1,y-2,1,1,petals[2])
		else:
			_r(c,p,x-2,y-1,5,4,petals[0])
			_r(c,p,x-3,y-1,7,2,hi)
			_r(c,p,x-1,y-3,3,5,hi)
			_r(c,p,x-1,y-3,2,1,"fff3cb")
			_r(c,p,x-1,y-1,2,2,"8b5429" if s==1 else "f6ad47")

static func _pot(c,p:Vector2,s:int,style:int,k:int,t:float)->void:
	var glaze:Array=PAINT[style]
	_r(c,p,-11,-3,23,5,"4e3721",0.24)
	_r(c,p,-7,-10,14,10,"493731")
	_r(c,p,-9,-9,18,6,"493731")
	_r(c,p,-8,-8,15,4,glaze[0])
	_r(c,p,-6,-9,10,8,glaze[1])
	_r(c,p,-6,-8,2,6,glaze[2])
	_r(c,p,-9,-12,18,4,"554036")
	_r(c,p,-8,-11,16,1,"d99568")
	_r(c,p,-3,-7,8,1,"f1c57c")
	_flowers(c,p+Vector2(0,-11),s,style,k,t)
	if s==3:_r(c,p,-9,-13,13,2,"f5f8ff")

static func _butterfly(c,p:Vector2,t:float,style:int)->void:
	var navy:bool=style==2
	var wing:=3+roundi(1.5*sin(t*9.0))
	_r(c,p,-1,-1,2,4,"644535")
	for i in [-1,1]:
		var x:int=-wing-1 if i==-1 else 1
		_r(c,p,x,-4,wing,5,"40567a" if navy else "9e5031")
		_r(c,p,x,-3,wing-1,3,"d2eeff" if navy else "fff5a6")
		_r(c,p,x,1,wing,2,"88bcf1" if navy else "ffb846")

static func _lamp(c,p:Vector2,s:int,style:int,dark:float,t:float,post:bool,a:=1.0)->void:
	var paint:Array=PAINT[style]
	var x:=roundi(sin(t*1.7))
	if post:
		_r(c,p,-5,35,14,5,"564534",a*0.3)
		_r(c,p,-5,30,10,8,"5d5143",a)
		_r(c,p,-4,31,7,5,"a79f81",a)
		_r(c,p,-2,0,5,31,"5c3c2e",a)
		_r(c,p,-1,1,2,28,"b47842",a)
		_r(c,p,-7,-5,14,3,"42322c",a)
		_r(c,p,-9,-3,18,3,paint[0],a)
		_r(c,p,-7,-4,14,1,"effaff" if s==3 else paint[2],a)
	if dark>0:
		for i in 3:
			c.draw_circle(p+Vector2(x,7),22.0-5*i,Color(1.0,0.66,0.29,dark*0.12*a))
	_r(c,p,x-4,0,8,15,"5d3523",a)
	_r(c,p,x-5,2,10,11,paint[3],a)
	_r(c,p,x-4,2,8,10,paint[4],a)
	_r(c,p,x-3,3,2,8,"ffd88e",a)
	_r(c,p,x+2,3,1,8,"ffedc9",a*0.55)
	_r(c,p,x-4,3,8,9,"ffe899",a*dark*0.88)
	_r(c,p,x-3,13,6,1,"dba031",a)
	_r(c,p,x,15,1,3,"694129",a)
	_r(c,p,x-1,17,3,4,paint[4],a)

static func _arbor(c,p:Vector2,n:int,style:int,s:int,t:float,dark:float,a:=1.0)->void:
	var paint:Array=PAINT[style]
	_r(c,p,-33,-3,69,7,"55311c",a*0.27)
	for x in [-29,24]:
		_r(c,p,x,-12,6,12,"533024",a)
		_r(c,p,x+1,-8,3,7,"ad693c",a)
	_r(c,p,-32,-22,64,16,"513222",a)
	for k in 6:
		_r(c,p,-31,-21+k*2,62,2,"c17d48" if k%2==0 else "d29051",a)
		_r(c,p,-30+k*6,-21+k*2,14,1,"ecc282",a)
	_r(c,p,-31,-9,62,2,"96532c",a)
	_r(c,p,-28,-8,56,1,"e6a65a",a)
	for x in [-24,8]:
		_r(c,p,x,-20,16,9,paint[0],a)
		_r(c,p,x,-21,16,8,paint[1],a)
		_r(c,p,x+1,-20,14,6,paint[2],a)
		_r(c,p,x+2,-19,12,4,paint[1],a)
		_r(c,p,x+7,-18,2,2,"ffdf90",a)
	if n==1 and s==3:_r(c,p,-31,-22,60,2,"f4fbff",a)
	if n>=2:
		_r(c,p,-10,-21,21,9,"5e3922",a)
		_r(c,p,-9,-20,19,5,"b45328",a)
		_r(c,p,-8,-17,17,1,"f8bd65",a)
		for x in [-7,4]:
			_r(c,p,x,-21,4,4,"944821",a)
			_r(c,p,x,-21,4,3,"f7efd0",a)
			_r(c,p,x+1,-21,2,1,"814b23",a)
		_r(c,p,-4,-27,8,6,"683726",a)
		_r(c,p,-6,-26,11,3,"93422d",a)
		_r(c,p,-4,-29,8,2,"663629",a)
		_r(c,p,-2,-30,4,2,"cfa265",a)
		_r(c,p,-4,-27,3,3,"e19754",a)
		for j in 3:
			var f:=fposmod(t*0.42+j/3.0,1.0)
			_r(c,p,roundi(sin(t*3+j*2))-3,-31-roundi(f*7),2,2,"fff7d4",(1.0-f)*a*0.8)
	if n==3:
		for x in [-32,26]:
			_r(c,p,x,-43,6,39,"492d24",a)
			_r(c,p,x+1,-39,3,33,"b15335",a)
			_r(c,p,x+1,-33,1,25,"f09056",a)
			_r(c,p,x-1,-41,8,6,paint[1],a)
			_r(c,p,x-1,-35,8,1,"e8b36c",a)
		_r(c,p,-35,-46,70,5,"492d24",a)
		_r(c,p,-33,-44,66,2,paint[1],a)
		for j in 6:
			var w:=17+j*4
			var y:=-58+2*j
			_r(c,p,-w,y,w*2,3,"2e3340",a)
			_r(c,p,-w+1,y,w*2-2,1,paint[1],a)
			for x in range(-w+2,w-1,5):_r(c,p,x,y,2,2,"d7edf1" if s==3 else paint[2],a)
		_r(c,p,-20,-60,40,3,"3b3d47",a)
		_r(c,p,-20,-60,38,1,"f7ffff" if s==3 else paint[2],a)
		for signum in [-1,1]:
			_r(c,p,signum*37-3,-50,6,4,"363743",a)
			_r(c,p,signum*39-1,-52,3,3,paint[0],a)
			_lamp(c,p+Vector2(signum*21,-41),s,style,dark,t,false,a)

static func ground(c)->void:
	var g=c.state.garden
	var n:int=g.visible_level(0)
	var s:int=c.state._season_index()
	var t:float=0 if c.gentle else c.ambience_phase
	if n>0:
		var style:int=g.styles[0]
		var home:Vector2=c._site("home")+Vector2(0,1)
		var steps:=maxi(1,roundi(home.distance_to(FOOT-Vector2(0,36))/13.0)+1)
		for j in steps:
			var p:=home.lerp(FOOT-Vector2(0,36),float(j)/maxi(1,steps-1)).round()+Vector2(roundi(1.8*sin(j*2.1)),0)
			_stone(c,p,24+(j*3)%9,11,style,s==3,j)
			_stone(c,p+Vector2(17 if j%2 else -17,j%3),5,4,style,s==3,j)
		if n>=2:
			for j in 28:
				var p:=Vector2(344-15*j,307+roundi(31*sin((j+1)*0.094)))
				_stone(c,p,13,9+j%3,style,s==3,j)
				if j in [0,2,4,9,10,14,19,20,24]:_flowers(c,p+Vector2(0,17),s,style,j,t)
		if n>=3:
			for side in [-1,1]:
				_pot(c,Vector2(372+side*43,338),s,style,side,t)
	n=g.visible_level(1)
	if n>0:
		var style:int=g.styles[1]
		for p in [c._site("tree0")+Vector2(-36,8),c._site("tree1")+Vector2(17,14)]:
			_pot(c,p,s,style,1,t)
		if n>=2:
			crocks(c,c._site("jars"),s,t,style)
			# The beds follow the trees, leaving two ways through to the fruit.
			for j in 8:
				var p:Vector2=c._site("tree0" if j<4 else "tree1")+Vector2((j%4)*14-31,27+roundi(5*sin(j*0.8)))
				_stone(c,p,14,7,style,s==3,j)
				_flowers(c,p+Vector2(0,-2),s,style,j,t)
		if n>=3:
			for i in 2:
				_pot(c,c._site("tree"+str(i))-Vector2(13,45),s,style,i,t)
			if s!=3 and c.state.weather_name()=="Clear":
				for j in 3:
					var pos:Vector2=c._site("tree"+str(j%2))+Vector2(-8+11*j+roundi(10*sin(t*1.7+j)),4+roundi(13*cos(t*2+j*1.2)))
					_butterfly(c,pos,t+j,style)

static func bench(c)->void:
	var g=c.state.garden
	var n:int=g.visible_level(2)
	if n==0:return
	var t:float=0.0 if c.gentle else c.ambience_phase
	var p:Vector2=c._site("bench")
	var a:=0.37 if Rect2(p-Vector2(41,61),Vector2(82,62)).has_point(c.player) else 1.0
	_arbor(c,p,n,g.styles[2],c.state._season_index(),t,Light.darkness(c.state.day,c.state.minute_of_day),a)

static func gate(c)->void:
	var g=c.state.garden
	if g.visible_level(0)<3:return
	var t:float=0.0 if c.gentle else c.ambience_phase
	for side in [-1,1]:
		var p:=FOOT+Vector2(58*side,-37)
		var a:=0.42 if absf(c.player.x-p.x)<12 and absf(c.player.y-FOOT.y)<34 else 1.0
		_lamp(c,p,c.state._season_index(),g.styles[0],Light.darkness(c.state.day,c.state.minute_of_day),t,true,a)

static func preview(c,p:Vector2,index:int,n:int,style:int,s:int,t:float)->void:
	if index==0:
		for j in 4:_stone(c,p+Vector2(0,-9*j),25,8,style,s==3,j)
		if n>=2:
			for x in [-1,1]:_flowers(c,p+Vector2(22*x,-3),s,style,x,t)
		if n>=3:
			for x in [-1,1]:_lamp(c,p+Vector2(34*x,-40),s,style,0.7,t,true)
	elif index==1:
		for x in [-1,1]:_pot(c,p+Vector2(30*x,0),s,style,x,t)
		if n>=2:
			for j in 3:_flowers(c,p+Vector2(j*14-14,0),s,style,j,t)
		if n>=3:
			for j in 2:_butterfly(c,p+Vector2(j*28-16,-30+roundi(3*sin(t+j))),t+j,style)
	else:
		_arbor(c,p,n,style,s,t,0.4)

# Show up to two rows of the real crock collection. Empty pots have a grey
# rim. An amber glint marks a batch ready for its next step.
static func crocks(c,p:Vector2,s:int,t:float,style:int)->void:
	var pots=c.state.heirloom.onggi
	var n:=mini(10,pots.slots.size())
	var edge:="e6e9db" if s==3 else "cfc39c"
	for j in 13:
		var at:=p+Vector2(j*15-73,11+roundi(sin(j*0.6)*2))
		_stone(c,at,16,10,style,s==3,j)
		if j in [1,7,10,12]:_flowers(c,at+Vector2(0,-2),s,style,j,t)
	for i in 10:
		var at:=p+Vector2(i*16-74,-39)
		_r(c,at,-9,0,18,22,"51463c",0.5)
		for j in 3:_stone(c,at+Vector2(5*(j%2),6*j-4),17,10,style,s==3,i)
		if i%3:_flowers(c,at+Vector2(-1,-7),s,style,i,t)
	for j in 8:
		var at:=p+Vector2(j*17-65,-7)
		_r(c,at,-8,-20,17,30,"ad9270")
		_r(c,at,-8,2,17,6,"65584b")
		_r(c,at,-8,2,15,4,edge)
	for i in n:
		var row:=int(i/5)
		var x:=i%5
		var at:=p+Vector2(x*26-52+row*6,-15+16*row)
		var h:=16+(i*2+3)%7
		var filled:bool=pots.slots[i].stage!=0
		_r(c,at,-10,-3,23,5,"47281c",0.35)
		_r(c,at,-7,-h,14,h,"392623")
		_r(c,at,-9,3-h,18,h-6,"382020")
		_r(c,at,-8,3-h,15,h-7,"6d3e29")
		_r(c,at,-6,4-h,8,h-7,"905734")
		_r(c,at,-6,6-h,2,5,"d39259")
		_r(c,at,-8,1-h,16,2,"d19a60" if filled else "91a196")
		_r(c,at,-8,-h-1,16,3,"472629")
		_r(c,at,-6,-h-2,12,2,edge if s==3 else "956142")
		if pots.ready(c.state,i):
			var y:=-h-8+roundi(sin(t*2+i))
			_r(c,at,-3,y,7,1,"fff4b6")
			_r(c,at,0,y-3,1,7,"ffea83")
	for i in 6:
		_stone(c,p+Vector2(8*i+roundi(5*sin(i)),24+11*i),13,8,style,s==3,i)
	for i in [0,1,4,5]:_flowers(c,p+Vector2(14*i+18,20+roundi(4*sin(i))),s,style,i,t)
