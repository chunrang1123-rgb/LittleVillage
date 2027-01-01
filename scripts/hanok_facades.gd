extends RefCounted
## Village homes are painted at native pixel scale. Each plot keeps a stable
## material, repair history and silhouette, independent of the map position.
const Air=preload("res://scripts/town_atmosphere.gd")
const W:=112
const H:=88
const INK:=0x422f35
const BEAM:=0x713f32
const WOOD:=0xbc7446
const GILT:=0xe9ae65
const SNOW:=0xf7f5eb
const SNOW_SHADE:=0xb7cdda
const ROOFS:={
	"slate":[0x222432,0x333448,0x41485a,0x5a6475,0x8f9fad,0xc8d0ce],
	"green":[0x26403f,0x2a5148,0x377363,0x539582,0x93bda3,0xd5dbb3],
	"red":[0x562c37,0x833436,0xab463b,0xd06046,0xef8050,0xffb576],
	"blue":[0x27394c,0x2c5474,0x3a739f,0x4f97bf,0x7cc2d5,0xc9e9de],
	"copper":[0x4a3538,0x634338,0x8e5942,0xac7555,0xc88c64,0xeeb881]
}
const LOTS:=[1,4,5,6,7,10,11,14,15,18,19,20,21]
const STACK:={1:23,4:79,6:18,10:21,14:87,15:84,18:25,19:82,20:18}

# Starting ages vary across the valley. Wear only changes when the player
# crosses a winter. The simulation clock and house id are sufficient to rebuild it.
const BUILT:={1:47,4:62,5:36,6:53,7:0,10:41,11:26,14:19,15:2,18:39,19:1,20:13,21:31}
const MATERIAL:={1:"기와집",4:"너와집",5:"시멘트집",6:"초가집",7:"콘크리트집",10:"흙집",11:"양옥집",14:"붉은 벽돌집",15:"목조 주택",18:"함석집",19:"벽돌집",20:"붉은 지붕집",21:"돌담집"}

static func age_caption(lot:int,years:int)->String:
	var age:int=BUILT[lot]+years
	return ("올해 지은 " if age==0 else "%d년 된 "%age)+MATERIAL[lot]

static func wear(years:int)->int:
	return clampi(years/3,0,4)

static func draw(c,lot:int,p:Vector2,w:float,h:float,season:int,minute:int)->void:
	if not c.has_meta(&"valley_houses"):
		c.set_meta(&"valley_houses",{})
	var cache:Dictionary=c.get_meta(&"valley_houses")
	var hour:=posmod(minute,1440)
	var dusk:bool=(hour>=[1110,1170,1070,1020][season] and hour<1300+lot%5*14) or (lot==11 and hour<90)
	var weathering:=wear((c._farm.day-1)/c._farm.DAYS_PER_YEAR)
	var key:=weathering*256+lot*8+season*2+int(dusk)
	if not cache.has(key):
		var art:=new()
		cache[key]=ImageTexture.create_from_image(art.paint(lot,season,dusk,weathering))
	var tint:=Color.WHITE
	if c.avatar.y<p.y-28 and absf(c.avatar.x-p.x)<w*0.5 and c.avatar.y>p.y-h-16:
		tint.a=0.47
	# Project around the door sill. A house keeps its orientation when the
	# camera pans. Mirror the chimney anchor and eave together, never labels.
	var slope:float=[.033,-.057,.014,-.025,.064,-.04,.049][lot%7]
	var reverse:=lot in [4,7,11,15,19,21]
	var offset:=float((lot*11)%9-4)
	var direction:=-1.0 if reverse else 1.0
	var pivot:=p+Vector2(offset,0)
	var daylight:=clampf((770-minute)/385.0,-1,1)
	var deep:bool=c._farm.weather_name()=="Clear" and minute>=395 and minute<1080
	if deep:
		var v:=Vector2(daylight*h*.36,6+absf(daylight)*7)
		var side:=Vector2(.4*w,0)
		c.draw_colored_polygon(PackedVector2Array([pivot-side,pivot+side,pivot+side+v,pivot-side+v]),Color(.15,.19,.24,.19*tint.a))
	c._ellipse_shadow(pivot,w+5,16)
	if c.has_method("scene_transform"):
		var z:float=c._zoom
		c.draw_set_transform_matrix(Transform2D(Vector2(z*direction,z*direction*slope),Vector2(0,z),c.PLAY.position+(pivot-c.view.position)*z))
		c.draw_texture_rect(cache[key],Rect2(-w/2,-h,w,h),false,tint)
		c.scene_transform(c.PLAY.position-c.view.position)
	else:c.draw_texture_rect(cache[key],Rect2(p-Vector2(w/2,h),Vector2(w,h)),false,tint)
	if STACK.has(lot) and (season==3 or (minute>=360 and minute<550) or (minute>=990 and minute<1210)):
		var dx:float=(float(STACK[lot])/W-0.5)*w*direction
		var mouth:=pivot+Vector2(dx,-h*.96+slope*dx)
		Air._smoke(c,mouth,c._clock+lot,0.65*tint.a,c._farm.weather_name()=="Wind")

var image:=Image.create(W,H,false,Image.FORMAT_RGBA8)
var paints:={}
var rng:=RandomNumberGenerator.new()
var season:=0
var evening:=false
var home:=0

func _r(x:int,y:int,w:int,h:int,hex:int)->void:
	if x>=W or y>=H or w<=0 or h<=0 or x+w<=0 or y+h<=0:return
	if not paints.has(hex):paints[hex]=Color.hex((hex<<8)|255)
	image.fill_rect(Rect2i(x,y,w,h).intersection(Rect2i(0,0,W,H)),paints[hex])

func _line(x:int,y:int,x2:int,y2:int,ink:int,width:=1)->void:
	var n:=maxi(absi(x2-x),absi(y2-y))
	for i in range(n+1):
		var t:=float(i)/maxi(n,1)
		_r(roundi(lerpf(x,x2,t)),roundi(lerpf(y,y2,t)),width,width,ink)

func _pick(values:Array)->int:
	return int(values[rng.randi_range(0,values.size()-1)])

func _stone(x:int,y:int,w:int,h:int)->void:
	_r(x,y,w,h,0x594c48)
	for j in range(0,h-1,4):
		var column:=x+1
		while column<x+w-2:
			var b:=mini(x+w-column-1,rng.randi_range(5,11))
			_r(column,y+j,b,3,_pick([0x9e8874,0xb29d84,0x8b8073,0x766b63]))
			_r(column,y+j,b-1,1,0xd3c3a5)
			column+=b+1

func _brick(x:int,y:int,w:int,h:int,pale:=false)->void:
	_r(x,y,w,h,0xc49576 if not pale else 0xd7bda2)
	for j in range(0,h,4):
		var column:=x+1
		if j%8==0:column-=4
		while column<x+w:
			var start:=maxi(x,column)
			var b:=mini(x+w,column+8)-start
			var ink:=_pick([0xa95240,0xca6a4b,0xb95743,0x944738,0xb9614e]) if not pale else _pick([0xdcba96,0xb88e75,0xd5a17b,0xc59272])
			_r(start,y+j,b,3,ink)
			_r(start,y+j+2,b-2,1,0x914638 if not pale else 0x9e6b52)
			column+=9

func _base(x:int,y:int,w:int,finish:String,aged:=0)->void:
	_stone(x-1,73,w+2,9)
	_r(x-1,y,w+2,76-y,INK)
	match finish:
		"red","sand":_brick(x,y,w,74-y,finish=="sand")
		"timber","cedar":
			for j in range(y,73,4):
				_r(x,j,w,3,_pick([0x934d35,0xa65f3b,0xb57446]) if finish=="timber" else _pick([0xd89255,0xdf9e60,0xc67949]))
				_r(x+1,j,w-2,1,0xe9ae65 if finish=="timber" else 0xf1c37c)
				_r(x+rng.randi_range(1,w-14),j+1,11,1,0x904d34)
		_:
			var stucco:int={"clay":0xefc17b,"lime":0xffe6b5,"chalk":0xf2e7d4,"cement":0xc7beb0,"sea":0xbad6ca}[finish]
			_r(x,y,w,74-y,stucco)
			_r(x+w-5,y,5,74-y,0x9f8773 if finish!="sea" else 0x7e9c94)
			_r(x+1,y,2,73-y,0xfff1c7)
			for j in 15*aged:
				var s:=rng.randi_range(1,w-5)
				var t:=rng.randi_range(0,10)
				_r(x+s,73-t,rng.randi_range(1,4),1,_pick([0xb59a80,0xceaa82,0x9a775e,0xe4bf95]))
			if aged>=2:
				_line(x+3,52,x+7,58,0x7a6558)
				_line(x+7,58,x+5,63,0x7a6558)
				_line(x+7,58,x+10,58,0x7a6558)
				_r(x+w-12,63,8,8,0xa98e79)
				_r(x+w-15,67,10,3,0xa98e79)
	_r(x,y,w,4,0x775140)
	_r(x,y+4,w,2,0x966849)
	if aged>0:
		for j in aged*5:
			_r(x+rng.randi_range(0,w-4),y+6,2,rng.randi_range(1,5),0xba9872)
	_r(x,74,w,2,0x57413b)

func _frames(x:int,y:int,w:int)->void:
	for left in [x,x+w-4]:
		_r(left,y,4,76-y,INK)
		_r(left+1,y,2,73-y,0x9f5334)
		_r(left,y+6,1,66-y,0xcf7b49)
	_r(x,y+5,w,3,BEAM)
	_r(x,y+6,w,1,WOOD)

func _window(x:int,y:int,w:int,h:int,paper:=false,metal:=false)->void:
	var frame:=0x4a5963 if metal else BEAM
	var edge:=0xf3e7cd if metal else 0xd59659
	var pane:=0xffd982 if evening else (0xffe9b4 if paper else 0x83adb5)
	_r(x-1,y-1,w+2,h+3,INK)
	_r(x,y,w,h+1,frame)
	_r(x+1,y+1,w-2,h-1,pane)
	_r(x+1,y+1,w-2,3,0xe49848 if evening else (0xd9b382 if paper else 0x4a7182))
	if not paper:
		for j in range(0,h-5):
			_r(x+mini(w-5,2+j),y+h-2-j,2,1,0xfff1a8 if evening else 0xbde2d8)
			if w>=16:_r(x+mini(w-3,7+j),y+h-2-j,1,1,0xfff0b1 if evening else 0xcde9e0)
		_r(x,y+4,w,1,frame)
	else:
		for j in range(y+4,y+h-1,4):_r(x,j,w,1,0xb07c4c)
	for j in range(x+4 if paper else x+8,x+w-2,4 if paper else 9):
		_r(j,y,1,h,0x99633f if paper else frame)
	_r(x+int(w*.5),y,2,h+1,frame)
	_r(x-2,y+h+1,w+4,2,edge)
	_r(x-1,y+h+3,w+3,1,0x754539)

func _door(x:int,y:int,paper:=false,steel:=false)->void:
	var w:=21 if paper else 16
	_r(x-2,y-2,w+4,78-y,INK)
	_r(x-1,y-1,w+2,75-y,0x4e6566 if steel else WOOD)
	_r(x,y,w,74-y,0x4c5860 if steel else BEAM)
	if paper:
		_window(x,y,w,69-y,true)
		_r(x+10,68,2,6,INK)
		for s in [x+8,x+13]:_r(s,66,1,3,INK)
	else:
		_window(x+2,y+2,w-4,13,false,steel)
		for j in range(1,w-1,4):
			_r(x+j,y+19,3,55-y,0x879896 if steel else WOOD)
		_r(x+2,65,3,2,0xffdf83)
	_r(x-2,74,w+4,2,0xe3a968)
	_r(x-4,76,w+8,5,INK)
	_r(x-3,76,w+6,3,0xa48165)
	_r(x-3,76,w+6,1,0xf8d89d)
	_r(x-6,80,w+12,4,0x6f584b)
	_r(x-5,80,w+10,2,0xd4b697)
	if season==3:_r(x-5,80,w+10,1,SNOW)

func _lamp(x:int,y:int)->void:
	_r(x-1,y,4,9,INK)
	_r(x-2,y+2,6,5,0xb24332)
	_r(x-1,y+2,4,5,0xffe970 if evening else 0xf67942)
	_r(x-1,y+3,1,3,0xfff4c3)
	_r(x,y+9,1,3,0xd04636)

func _stack(x:int)->void:
	_r(x-4,4,9,29,INK)
	_brick(x-3,4,7,28)
	_r(x+2,6,2,26,BEAM)
	_r(x-6,3,13,4,INK)
	_r(x-5,3,11,2,SNOW if season==3 else 0xa8856c)
	_r(x-3,2,7,1,0x6e5146)

func _roof(x:int,y:int,w:int,h:int,kind:String,curve:=0,hip:=0)->void:
	var colors:Array=ROOFS[kind]
	for i in w:
		var a:=absf((i+0.5)*2.0/w-1.0)
		var delta:=roundi(curve*a*a*a)
		var low:=y+h-delta
		var high:=y-roundi(delta*.5)+roundi(maxf(0,hip-mini(i,w-1-i))*1.0)
		_r(x+i,high-1,1,low-high+5,colors[0])
		for j in range(high,low):
			var fade:=float(j-y)/h
			var rib:=posmod(i+roundi(((i+0.5)*2.0/w-1.0)*(low-j)*0.14),6)
			var tint:=2 if rib in [1,2,3] else (1 if rib==0 else (3 if rib==4 else 4))
			if kind=="copper":
				var plank:=posmod(i+int((low-j)/7)*4,9)
				tint=1 if plank==0 else (4 if plank==1 else (2 if (i/9+j/7)%3==1 else 3))
				if posmod(low-j,7)==0:tint=0
			elif (low-j)%8==0 and rib<5:tint-=1
			if fade<.23:tint+=1
			if i>w*.81 and hip>0:tint-=1
			if rng.randi()%23==0:tint+=1
			_r(x+i,j,1,1,colors[clampi(tint,0,5)])
		if i%6<4:_r(x+i,low,1,2,colors[2])
		if i%6 in [0,1,2]:
			_r(x+i,low-1,1,2,colors[4] if i%6==1 else colors[2])
			_r(x+i,low+3,1,1,colors[3])
		if season==3:
			var thick:=mini(low-high,2+roundi((sin(i*.15)+1)*2)+rng.randi_range(0,1))
			_r(x+i,high-1,1,thick+2,SNOW_SHADE)
			_r(x+i,high-1,1,thick,SNOW)
			if i%19<=10:_r(x+i,low-1,1,2,SNOW)
			if i%19==6:_r(x+i,low+1,1,rng.randi_range(1,5),SNOW_SHADE)
	for j in [0,w-1]:
		_line(x+j,y+h-curve+1,x+(hip if j==0 else w-1-hip),y,colors[0],3)
		_line(x+j,y+h-curve,x+(hip if j==0 else w-1-hip),y,colors[4],2)
	_r(x+hip-1,y-3,w-2*hip+2,6,colors[0])
	_r(x+hip,y-2,w-2*hip,2,SNOW if season==3 else colors[4])
	_r(x+hip,y,w-2*hip,1,colors[2])
	if curve>0:
		for sign_x in [-1,1]:
			var start:=x+hip if sign_x<0 else x+w-hip-2
			var lift:=mini(curve,5)
			for a in range(8):
				var delta:=roundi(lift*pow(1.0-a/8.0,2))
				_r(start-a*sign_x,y-3-delta,2,delta+4,colors[0])
				_r(start-a*sign_x,y-2-delta,2,2,SNOW if season==3 else colors[4])
			_r(start-1,y-4-lift,4,6,colors[0])
			_r(start,y-4-lift,2,3,SNOW if season==3 else colors[4])

func _thatch()->void:
	for i in range(1,111):
		var u:=absf((float(i)-56.0)/55)
		var low:=45-roundi(3.3*u*u)-maxi(0,8-mini(i,111-i))+rng.randi_range(-1,1)
		var high:=12+roundi(25*pow(u,5)+4*u*u)
		high=mini(high,low-1)
		_r(i,high-2,1,low-high+4,INK)
		var y:=high
		while y<low:
			var h:=mini(low-y,rng.randi_range(2,6))
			var shade:=_pick([0xc58739,0xd89942,0xe8ac4d,0xffc65c,0xf5b854])
			if y>low-7:shade=_pick([0x8d512b,0xb9742f,0xd5913a,0xb56828])
			if y<high+5:shade=_pick([0xffdc7a,0xf0b551,0xffcf62])
			_r(i,y,1,h,shade)
			y+=h
		_r(i,low-2,1,2,_pick([0x96512d,0xf6b553,0xc78a41]))
		for j in [low-9,high+int((low-high)*.41)]:
			_r(i,maxi(high,j),1,1,0x925129)
			_r(i,maxi(high,j)+1,1,1,0xedb14f)
		if season==3:
			_r(i,high-2,1,6,SNOW_SHADE)
			_r(i,high-2,1,4,SNOW)
	for j in range(12,105,12):
		var x:=56+roundi((j-56)*.7)
		_line(x,13+int(absf(x-56)*.15),j,44,0x9e5e2a)
		_line(x+1,13+int(absf(x-56)*.15),j+1,43,0xfbd876)
	for j in range(27,88,3):
		_r(j,10,4,5,0x98592c)
		_r(j,10,3,3,SNOW if season==3 else 0xffdb74)
		_r(j,12,2,2,0xe59631)

func _flat(y:int,color:int)->void:
	_r(4,y,104,14,INK)
	_r(5,y+1,102,11,color)
	_r(6,y+3,100,5,0x668580)
	_r(8,y+5,96,5,0x7ab097)
	_r(4,y+10,104,4,INK)
	_r(4,y+10,104,2,SNOW if season==3 else 0xffe5ba)
	_r(5,y+12,101,1,0xb2957c)
	_r(6,y+14,100,2,0x473839)

func _gable(x:int,y:int,w:int,h:int,side:int)->void:
	for j in w:
		var high:=y+roundi(float(h)*absf(2.0*j/w-1))
		_r(x+j,high,1,y+h-high+2,0xedbb72 if j%4 else 0xb26c3c)
		_r(x+j,high,1,3,INK)
		_r(x+j,high+3,1,2,side)
		_r(x+j,high+5,1,1,0xffda91)
		if season==3:_r(x+j,high-1,1,2,SNOW)
	_r(x,y+h+2,w,3,BEAM)
	_r(x,y+h+2,w,1,0xffcc75)

func _bowl(x:int,y:int,w:int,dark:int,light:int)->void:
	var r:=w>>1
	for j in range(-r,r+1):
		var b:=roundi(sqrt(maxf(0.0,1-pow(float(j)/r,2)))*r*.55)+1
		_r(x+j,y-b,1,b*2,INK)
		_r(x+j,y-b+1,1,b*2-2,dark)
		_r(x+j,y-b+1,1,1,light)

func _jar(x:int,y:int,w:int)->void:
	var r:=w>>1
	_r(x-r+1,y-w+3,w-2,w-2,INK)
	_r(x-r,y-w+5,w,w-6,INK)
	_r(x-r+1,y-w+5,w-2,w-6,0x714638)
	_r(x-r+2,y-w+5,2,w-7,0x9c644b)
	_r(x-r+2,y-w+5,1,2,0xf6bd76)
	_r(x-r+1,y-int(w/2),w-3,1,0xc78956)
	_bowl(x,y-w+2,w-3,0x693d30,0xb47a56)
	if season==3:_r(x-r+2,y-w+1,w-4,2,SNOW)

func _basket(x:int,y:int,goods:=0)->void:
	_r(x-7,y-7,15,8,INK)
	_r(x-6,y-7,13,7,0xb36e39)
	for j in range(x-5,x+7,3):
		_r(j,y-6,1,5,0xf0ae5f)
	_r(x-6,y-3,13,1,0x8e5132)
	_bowl(x,y-7,16,0x855037,0xf1b861)
	if goods==0:
		_line(x-5,y-8,x-2,y-16,BEAM,2)
		_line(x-2,y-16,x+2,y-16,BEAM,2)
		_line(x+2,y-16,x+5,y-8,BEAM,2)
	else:
		for p in [Vector2i(-5,-8),Vector2i(3,-9),Vector2i(-2,-11),Vector2i(-1,-7)]:
			_r(x+p.x,y+p.y,4,3,0xac642e if goods==1 else 0x3d6538)
			_r(x+p.x+1,y+p.y,2,2,0xffc667 if goods==1 else 0x87ac55)
			_r(x+p.x+2,y+p.y,1,1,0xffda89 if goods==1 else 0xd2d95c)

func _vine(x:int,y:int,dx:int,dy:int,n:int,fruit:=false)->void:
	for j in n:
		var a:=x+roundi(float(j)*dx/n)+roundi(2*sin(j*.85))
		var b:=y+roundi(float(j)*dy/n)+rng.randi_range(0,2)
		_r(a,b,3,3,0x73512d)
		if season==3:
			if j%4==0:_r(a,b-1,3,1,SNOW)
			continue
		var shade:int=[0x659343,0x357144,0xab4d23][season]
		var hi:int=[0xc0d861,0x9dbf4b,0xf69437][season]
		var side:=2 if j%2 else -2
		_r(a+side-2,b,6,3,0x36512f)
		_r(a+side-1,b-1,5,3,shade)
		_r(a+side,b-1,3,1,hi)
		if j%7==3:
			_r(a+side,b-3,2,3,0xffbe43 if fruit else 0xf88390)
			_r(a+side-1,b-2,4,1,0xffefe0)
		if fruit and season>0 and j%12==3:
			_bowl(a+side,b+1,6,0xf6c65b if season==1 else 0xffe89e,0xffffcf)
			_r(a+side,b-2,1,3,0x688e3c)

func _pot(x:int,y:int)->void:
	_r(x-4,y-6,9,7,INK)
	_r(x-5,y-7,11,3,0x914032)
	_r(x-4,y-7,9,1,0xe58c52)
	_r(x-3,y-4,6,4,0xc46538)
	_r(x-2,y-4,1,3,0xffa95b)
	_vine(x,y-8,0,-6,6)

func _rack(x:int,y:int,w:int,kind:String)->void:
	for s in [x,x+w]:
		_r(s,y,3,82-y,INK)
		_r(s,y,1,80-y,0xda9857)
	_r(x-1,y+2,w+5,3,INK)
	_r(x-1,y+2,w+5,1,GILT)
	if season==3:_r(x,y+1,w+4,1,SNOW)
	if kind=="quilt":
		for i in range(x+3,x+w-3,4):
			for j in range(y+4,y+17,4):
				_r(i,j,4,4,[0xd85844,0x4c8193,0xffd177,0xf6dbb6,0x83436b][int(i/4+j/4)%5])
				_r(i+1,j,1,4,0xffe8bc)
		_r(x+3,y+20,w-3,2,0xb73d38)
	if kind=="plants":
		for i in range(x+3,x+w-2,6):
			var b:=rng.randi_range(6,10)
			_line(i,y+4,i+1,y+7,0x86713a)
			_r(i,y+7,3,b,0x49502f)
			_r(i-1,y+9,5,b-3,0x738644)
			_r(i,y+8,1,b-1,0xbac45e)
			_r(i+2,y+8,1,b-2,0x95923f)
			_r(i-1,y+14,3,2,0xc7bd67)
	if kind=="net":
		for i in range(0,w-3,4):
			_r(x+i+2,y+4,3,3,0xf3ba5f)
			for j in range(1,16):
				var a:=x+i+2+roundi(1.8*sin(j*1.5))
				_r(a,y+5+j,1,1,0x3c494d)
				_r(a+1,y+5+j,1,1,0xbcd7cf)
			_r(x+i+2,y+21,3,2,0x29536b)

func _timber_pile(x:int,y:int)->void:
	for j in range(4):
		for i in range(4-j):
			var a:=x+i*5+j*2
			var b:=y-4*j
			_r(a,b,6,6,INK)
			_r(a+1,b+1,4,4,0xb57537)
			_r(a+1,b+1,4,1,0xeeb76f)
			_r(a+2,b+2,1,2,0xffcf87)

func _block(x:int,y:int,w:int,h:int)->void:
	_r(x,y,w,h,INK)
	_r(x+1,y+1,w-2,h-2,0x7b7266)
	_r(x+1,y+1,w-2,2,0xbeb4a0)
	_r(x+2,y,3,1,0xe6d8b0)

func _chalet()->void:
	_base(10,37,92,"timber")
	_window(16,51,19,15,true)
	_window(74,51,19,14)
	_door(45,49,true)
	_frames(10,40,92)
	_lamp(38,48)
	_roof(2,14,106,29,"copper",1,15)
	for pos in [[14,33],[41,20],[76,31],[86,21],[57,35],[25,23]]:
		_block(pos[0],pos[1],8,4)
	_r(6,67,23,2,GILT)
	_timber_pile(6,78)
	_basket(94,82,1)
	_basket(82,84,1)
	_vine(98,37,-3,22,10)

func _tile_home()->void:
	_base(9,39,94,"lime",1)
	_frames(9,40,94)
	for x in [17,73]:_window(x,51,21,16,true)
	_door(45,49,true)
	for x in [40,68]:
		_r(x,42,3,32,BEAM)
		_r(x,44,1,29,GILT)
		_lamp(x,46)
	_roof(1,12,109,30,"slate",8,19)
	for k in [13,90]:
		_r(k,41,8,2,0x568170)
		_r(k+2,43,4,2,0xb54735)
	_r(17,70,17,3,BEAM)
	_r(17,70,15,1,0xefad63)
	_bowl(26,68,12,0xd8b476,0xf8dc9a)
	for x in [22,26,30]:_r(x,66,3,2,0xfff7cd)
	if season==1:
		for j in range(10):
			_r(17,47+j*2,21,2,0xb48b49)
			_r(17,47+j*2,21,1,0xe1bc69)
		for x in [21,35]:_r(x,47,1,21,0x8a633b)
	_jar(96,80,14)
	_jar(86,83,9)
	_pot(12,81)

func _mill()->void:
	_base(10,38,91,"clay",2)
	_window(16,51,18,16,true)
	_frames(10,41,91)
	_door(44,49,true)
	_r(70,49,22,25,INK)
	_r(72,51,18,23,0x533829)
	for j in range(72,90,4):_r(j,51,1,18,0x804a31)
	_bowl(80,66,15,0x373036,0x857875)
	_r(73,62,15,3,0x27252c)
	_r(75,62,10,1,0xb29f80)
	_r(78,60,4,2,0x27252c)
	_r(71,69,20,3,WOOD)
	_lamp(39,48)
	_thatch()
	_vine(97,70,0,-33,22,true)
	_vine(96,37,-41,-15,24,true)
	_vine(70,28,-12,7,6,true)
	_r(8,75,21,6,BEAM)
	for y in [75,71]:
		_bowl(18,y,18,0x87857b,0xc2b9a2)
	_r(11,63,2,8,INK)
	_r(11,63,5,2,WOOD)
	_basket(88,84,2)
	_basket(73,81)

func _fisher()->void:
	_base(7,30,98,"cement",2)
	_door(48,48,false,true)
	_window(17,44,21,17,false,true)
	_window(72,44,23,18,false,true)
	_flat(19,0xd0c7b5)
	_r(16,14,25,14,0x6a604e)
	_r(17,13,23,14,0xf4dcb0)
	_r(14,11,29,4,INK)
	_r(15,11,27,2,0xc2a28a)
	_window(22,17,12,7,false,true)
	_r(84,3,2,23,0x443e46)
	_line(75,6,93,9,0x544852)
	for j in range(77,95,5):_line(j,4,j-3,10,INK)
	_roof(39,39,33,6,"blue")
	_r(91,31,9,3,0xb28969)
	_r(94,34,4,4,0xa9886f)
	_r(86,32,4,1,0x866751)
	_line(98,55,98,71,0x96745e,2)
	_r(41,48,4,7,0xd3b391)
	_r(42,48,2,5,0x8f7464)
	_vine(10,31,26,3,16)
	_vine(10,31,1,15,8)
	for x in [10,91]:_block(x,76,10,6)
	_block(92,71,8,5)
	_block(94,67,5,4)
	_line(24,78,34,41,INK,2)
	_line(32,42,33,70,0xe0d8c2)
	_r(32,65,3,6,0xec562e)
	_r(32,68,3,2,0xffefb9)
	_r(20,70,10,10,0x253f54)
	_r(21,71,8,8,0x6896a7)
	_r(20,70,10,2,0xbacbc3)
	_pot(72,80)

func _studio()->void:
	_base(9,28,93,"chalk")
	_r(61,28,41,47,0x814f3b)
	for i in range(62,101,4):
		_r(i,28,2,45,0xd08a54)
		_r(i,28,1,45,0xe2b976)
	_window(14,38,26,27,false,true)
	_window(70,39,23,25,false,true)
	_door(48,45,false,true)
	_flat(16,0x9f8b80)
	_r(4,8,54,22,INK)
	_r(5,9,51,20,0xffedcc)
	_window(9,13,44,10,false,true)
	_r(2,6,59,4,INK)
	_r(2,6,58,2,SNOW if season==3 else 0xfcedcf)
	for j in 2:
		var x:=66+j*16
		_r(x,9,15,15,0x364659)
		for i in 3:
			for k in 3:_r(x+1+5*i,10+5*k,4,4,0x5781a0 if k else 0x779fba)
		_r(x,24,15,1,0xb8c3b7)
	_r(39,38,35,5,0x413639)
	_r(39,38,35,2,0xfdedcd)
	for x in [14,94]:_pot(x,81)
	_r(20,72,17,2,INK)
	for j in [22,33]:_r(j,74,2,6,BEAM)
	_r(24,65,10,7,0x483e43)
	_r(27,66,5,5,0xa8c1ba)
	_r(28,67,3,3,0x314355)

func _willow()->void:
	_base(9,33,94,"lime",2)
	_window(15,46,22,16,true)
	_door(44,45,true)
	_frames(9,34,94)
	_r(73,47,23,27,INK)
	for i in [74,81,88]:
		_r(i,48,6,24,WOOD)
		_r(i,49,1,22,GILT)
	_roof(2,12,108,25,"green",4,16)
	_roof(67,35,39,8,"copper",1,5)
	for x in [12,20,35]:
		_line(23,78,x,50,0x7f8e3c,2)
	_basket(24,83)
	_basket(90,80)
	_basket(78,84)
	_vine(96,47,2,20,10)

func _harbour()->void:
	_base(10,22,92,"sea",2)
	_flat(12,0xb4c6bf)
	_window(14,27,22,12,false,true)
	_window(42,27,21,13,false,true)
	_window(73,27,20,12,false,true)
	_window(17,53,20,13,false,true)
	_window(73,53,23,14,false,true)
	_door(48,53,false,true)
	_r(6,43,101,5,INK)
	_r(6,43,101,3,0xe1d7bf)
	_r(6,36,101,1,0x54484a)
	for x in range(7,108,5):_r(x,36,1,7,0x554849)
	_r(62,6,38,21,0x674637)
	_brick(63,6,36,19,true)
	_r(58,4,44,3,INK)
	_r(58,4,44,1,0xffe9c5)
	_r(82,10,11,15,0x506a67)
	_line(12,7,57,5,INK)
	for x in [12,57]:_r(x,2,2,21,INK)
	for i in 3:
		var shade:int=[0xebebd3,0xe98a61,0x458da0][i]
		var x:=17+i*12
		_r(x,7,11,4,shade)
		_r(x+2,7,7,9,shade)
		_r(x+2,12,7,1,0xffebac)
		_r(x+4,5,2,3,0x834d30)
	_rack(71,59,29,"net")
	_vine(11,48,0,18,10)
	_jar(22,82,12)

func _pantry()->void:
	_base(9,32,95,"red")
	_window(16,47,22,17,false,true)
	_window(74,47,22,17,false,true)
	_door(49,47,false,true)
	_roof(2,13,107,23,"copper",0,12)
	_r(10,37,91,2,0xecb376)
	_roof(38,40,36,4,"green")
	_vine(12,35,21,0,12)
	_vine(13,37,0,30,14)
	_r(67,76,40,5,BEAM)
	for pos in [[79,76,12],[93,77,16],[100,83,12],[73,84,12],[85,83,14],[20,83,14],[31,85,10]]:
		_jar(pos[0],pos[1],pos[2])

func _carpenter()->void:
	_base(10,34,92,"cedar")
	_window(16,48,21,13,false)
	_window(75,48,21,13,false)
	_door(47,45)
	_roof(3,16,106,22,"slate")
	_gable(33,7,47,31,0x794635)
	_window(50,22,12,11,true)
	_frames(40,39,32)
	for j in 3:
		_block(41-j*3,74+4*j,29+j*6,4)
	_timber_pile(5,78)
	_r(77,66,21,3,INK)
	_r(77,67,21,1,GILT)
	for x in [79,93]:
		_r(x,69,3,13,INK)
		_r(x,69,1,12,WOOD)
	_r(79,62,11,4,INK)
	_r(80,62,8,2,0xde9955)
	_line(84,63,85,59,0x455260,2)

func _potato()->void:
	_base(8,40,96,"clay",2)
	_frames(9,41,94)
	_window(17,53,18,12,true)
	_window(73,52,20,14,false,true)
	_door(46,49,true)
	_roof(1,13,109,27,"blue",1,22)
	# One old patch, one new piece of sheet metal.
	_r(30,22,11,10,0x724c3e)
	_r(30,22,11,8,0x7d9a9f)
	for i in [31,36,40]:_r(i,22,1,8,0xbcd6c8)
	_r(31,23,1,1,0x573f38)
	_r(39,29,1,1,0x573f38)
	_r(57,32,6,3,0x913f2e)
	_r(59,31,3,2,0xcd763c)
	_r(57,35,3,3,0xb57142)
	_r(23,37,5,2,0xc47b42)
	_r(4,43,102,3,0x503430)
	_r(6,43,99,1,0xffbf62)
	_vine(102,68,-2,-26,14,true)
	_vine(100,42,-26,-21,14,true)
	_r(69,70,35,13,0x603d31)
	for x in range(70,103,6):_r(x,70,5,12,WOOD)
	_r(69,74,35,1,GILT)
	_basket(77,73,1)
	_basket(95,75,1)
	_basket(88,85,1)
	_basket(18,83,1)
	_lamp(39,49)

func _herbs()->void:
	_base(8,36,96,"sand")
	_r(9,35,37,38,0xf9e7c7)
	_window(14,46,25,17,false,true)
	_window(72,47,24,16,false,true)
	_door(48,46,false)
	_roof(2,12,108,24,"slate")
	_gable(4,6,45,30,0x51434b)
	_window(19,21,14,11)
	_r(44,40,26,3,INK)
	_r(44,40,26,1,0xf9e7c7)
	_rack(7,59,28,"plants")
	_rack(70,60,31,"plants")
	_basket(91,84,2)
	_basket(23,85,2)

func _quilt()->void:
	_base(9,38,94,"sand")
	_frames(9,39,94)
	_window(16,49,22,15,false,true)
	_door(45,46,true)
	_window(74,50,20,14,true)
	_roof(1,12,109,27,"red",2,16)
	_gable(36,23,41,17,0x993c33)
	_r(54,30,6,8,BEAM)
	_r(55,31,4,6,0xffcb7f)
	_lamp(40,47)
	_rack(69,57,31,"quilt")
	_vine(10,42,3,24,16)
	_pot(16,82)
	_pot(28,83)

func _seed()->void:
	_base(10,36,92,"lime",2)
	_stone(11,62,90,12)
	_window(17,47,21,16,true)
	_window(75,47,19,14,true)
	_door(46,45)
	_frames(10,37,92)
	_roof(1,11,109,26,"copper",1,16)
	_stone(3,74,31,9)
	_stone(77,74,31,9)
	for x in [10,23,83,99]:_pot(x,74)
	_vine(99,37,-10,-17,10)
	_vine(98,39,4,22,12)
	_r(28,59,2,13,BEAM)
	_r(25,57,9,7,INK)
	_r(26,58,7,5,0xffdea3)
	_r(29,58,2,2,INK)
	_r(29,61,1,1,INK)

func _weathering(stage:int)->void:
	# Sun bleach on upper surfaces, splashes from the ground at the foot.
	# Never paint into the sky, over snow or across illuminated windows.
	var washed:=Color("e1caa1")
	var damp:=Color("675241")
	var rng2:=RandomNumberGenerator.new()
	rng2.seed=98021+home
	for i in 31*stage:
		var x:=rng2.randi_range(12,99)
		var y:=rng2.randi_range(16,35) if i%3 else rng2.randi_range(66,74)
		var length:=rng2.randi_range(2,9)
		for j in length:
			var at:=Vector2i(x+j,y) if y<36 else Vector2i(x,y-j)
			var col:=image.get_pixelv(at)
			if col.a<1 or col.b>0.77 or col.r>0.94 or col.v<0.27:continue
			image.set_pixelv(at,col.lerp(washed if y<36 else damp,0.21))
	# Thatch and shingles are periodically patched with newer material.
	if home in [4,6] and stage>=2 and season!=3:
		for i in 4:
			_line(33+2*i,21,30+2*i,27,0xb78b5a if home==4 else 0xf5c564)

func paint(lot:int,quarter:int,night:bool,stage:=0)->Image:
	home=lot
	season=quarter
	evening=night
	rng.seed=4430+lot
	image.fill(Color.TRANSPARENT)
	if STACK.has(lot):_stack(STACK[lot])
	match home:
		1:_tile_home()
		4:_chalet()
		5:_fisher()
		6:_mill()
		7:_studio()
		10:_willow()
		11:_harbour()
		14:_pantry()
		15:_carpenter()
		18:_potato()
		19:_herbs()
		20:_quilt()
		21:_seed()
	if stage>0:_weathering(stage)
	return image
