extends RefCounted
## Interactive objects share a footprint with the art that the player sees.
## Board zero and the stew pot already exist in the street landmark atlas.
const D=preload("res://scripts/district.gd")
const Air=preload("res://scripts/town_atmosphere.gd")
const FENCE:=[Vector2.ZERO,Vector2(-84,62),Vector2(-87,53),Vector2(87,60),Vector2(-82,69),Vector2(-94,60)]
const STOVES:=[[1,52,23],[6,60,21],[],[14,-64,19]]
const TONES:=[Color("38505b"),Color("ae4037"),Color("34745b"),Color("a5452b"),Color("3a5585"),Color("25777b")]
const DARK:=Color("4e352f")
const EDGE:=Color("694333")
const CEDAR:=Color("ae6a3c")
const HONEY:=Color("e89e53")
const PAPER:=Color("fff2ca")
const SNOW:=Color("f4faf5")
const IRON:=Color("282933")
const SMOKE:=Color("494653")

static func board(i:int)->Vector2:
	var sign_spec:Array=D.Landmarks.OFFICE[0]
	return D.public_foot(i)+(Vector2(sign_spec[1],sign_spec[2]) if i==0 else FENCE[i])

static func hearth(i:int)->Vector2:
	if i==2:
		var sign_spec:Array=D.Landmarks.DINER[3]
		return D.DINERS[3]+Vector2(sign_spec[1],sign_spec[2]+6)
	var at:Array=STOVES[i]
	var site:Array=D.VILLAS[at[0]]
	return Vector2(site[1]+at[1],site[2]+at[2])

static func near_board(p:Vector2)->int:
	for i in FENCE.size():
		if p.distance_squared_to(board(i))<=42*42:return i
	return -1

static func near_hearth(p:Vector2)->int:
	for i in STOVES.size():
		if p.distance_squared_to(hearth(i))<=42*42:return i
	return -1

static func lit(minute:int)->bool:
	return (minute>=360 and minute<540) or (minute>=660 and minute<840) or (minute>=1020 and minute<1200)

static func _r(c,p:Vector2,x:int,y:int,w:int,h:int,tint:Color)->void:
	c.draw_rect(Rect2(p.x+x,p.y+y,w,h),tint)

static func _board(c,p:Vector2,i:int,winter:bool)->void:
	var ink:Color=TONES[i]
	c._ellipse_shadow(p,44,7)
	for x in [-17,13]:
		_r(c,p,x,-30,5,30,DARK)
		_r(c,p,x+1,-28,2,27,CEDAR)
		_r(c,p,x-1,-4,7,4,Color("7c6c5b"))
		_r(c,p,x,-4,5,1,Color("cbbda9"))
	_r(c,p,-20,-32,41,25,DARK)
	_r(c,p,-19,-30,39,22,HONEY)
	_r(c,p,-18,-30,37,21,EDGE)
	_r(c,p,-17,-29,35,19,Color("b9804b"))
	var caps:=[Color("ef9580"),Color("97bf8e"),Color("79afcc"),Color("dfb4df")]
	for j in 3:
		var x:=-16+11*j
		var y:=-26+(i+j)%3
		var tile:=p+Vector2(x,y)
		_r(c,tile,1,1,10,13,EDGE)
		_r(c,tile,0,0,10,13,PAPER)
		_r(c,tile,0,1,10,3,caps[(i+j)%4] if j!=1 else ink)
		_r(c,tile,4,-1,2,2,DARK)
		_r(c,tile,1,5,7,1,EDGE)
		_r(c,tile,1,7,5,1,CEDAR)
		_r(c,tile,1,9,6,1,CEDAR)
		if j==2:
			_r(c,tile,7,10,3,3,Color("be4836"))
			_r(c,tile,8,11,1,1,PAPER)
	# A projecting weather hood with painted metal and exposed joists.
	_r(c,p,-23,-32,47,4,DARK)
	_r(c,p,-22,-32,45,2,HONEY)
	_r(c,p,-20,-36,41,5,DARK)
	_r(c,p,-22,-34,45,3,ink)
	_r(c,p,-19,-35,39,2,ink.lightened(.34))
	for x in range(-18,20,5):_r(c,p,x,-35,1,4,ink.darkened(.3))
	if winter:
		_r(c,p,-20,-37,41,3,SNOW)
		_r(c,p,11,-36,7,4,SNOW)
	if c._farm.minute_of_day>=1080:
		c.draw_circle(p-Vector2(0,25),21,Color("fadc7c24"))
		_r(c,p,-6,-30,12,2,Color("fff2ac"))

static func _pot(c,p:Vector2,i:int,hot:bool,winter:bool)->void:
	var bricks:Color=[Color("ab5d41"),Color("c38651"),Color("906b5a"),Color("93624b")][i]
	c._ellipse_shadow(p,43,8)
	_r(c,p,-18,-3,37,5,Color("85664c"))
	_r(c,p,-16,-15,33,15,DARK)
	_r(c,p,-17,-17,35,5,DARK)
	for j in 3:
		for k in 4:
			var x:=-15+8*k
			var y:=-13+j*4
			_r(c,p,x,y,7,3,bricks.lightened(.09*((k+j)%3)))
			_r(c,p,x,y,6,1,bricks.lightened(.37))
	_r(c,p,-16,-16,33,2,Color("e7bd82"))
	_r(c,p,-7,-10,15,10,EDGE)
	_r(c,p,-5,-12,11,12,DARK)
	_r(c,p,-6,-9,13,9,IRON)
	if hot:
		var t:float=c._clock*8.0+i*19.0
		c.draw_circle(p-Vector2(0,5),13,Color("ff922738"))
		for j in 5:
			var h:=roundi(5.0+2.0*sin(j*4.7+t))+int(j==2)*2
			_r(c,p,-5+j*2,-h-2,3,h,Color("d9431c"))
			_r(c,p,-5+j*2,-h,2,h-1,Color("ff9b26"))
			_r(c,p,-5+j*2,-4,2,3,Color("ffe86b"))
	for x in [-4,1]:
		_r(c,p,x,-3,5,6,DARK)
		_r(c,p,x+1,-3,3,4,CEDAR)
		_r(c,p,x+1,0,3,2,HONEY)
	# Cast iron belly, small ears at the rim and a shallow domed lid.
	_r(c,p,-10,-21,21,7,IRON)
	_r(c,p,-12,-23,25,7,IRON)
	_r(c,p,-16,-23,33,3,IRON)
	_r(c,p,-10,-22,18,5,SMOKE)
	_r(c,p,-8,-22,4,4,Color("757078"))
	_r(c,p,-13,-25,27,2,Color("89838a"))
	_r(c,p,-11,-27,23,2,IRON)
	_r(c,p,-7,-28,15,2,SMOKE)
	_r(c,p,-10,-26,13,1,Color("aaa1a0"))
	_r(c,p,-2,-31,5,4,IRON)
	_r(c,p,-1,-31,3,1,Color("9f9798"))
	if hot:
		Air._smoke(c,p+Vector2(9,-24),c._clock+i,.93,c._farm.weather_name()=="Wind",true)
	elif winter:
		_r(c,p,-11,-27,9,2,SNOW)
		_r(c,p,2,-28,5,2,SNOW)

static func draw(c,view:Rect2)->void:
	var bounds:=view.grow(65)
	var winter:bool=c._farm._season_index()==3
	var hot:=lit(c._farm.minute_of_day)
	for i in range(1,FENCE.size()):
		var p:=board(i)
		if bounds.has_point(p):_board(c,p,i,winter)
	for i in STOVES.size():
		if i==2:continue
		var p:=hearth(i)
		if bounds.has_point(p):_pot(c,p,i,hot,winter)
