extends RefCounted
## The plaza and contribution board share the same silhouettes. Base layers
## are made once per season and stage, while the aquarium fish move separately.
const Spring=preload("res://scripts/spring_square.gd")
const Sun=preload("res://scripts/seasonal_light.gd")
const SITES:=[Vector2(-52,-58),Vector2(72,-56),Vector2(-115,82),Vector2(123,82)]
const SIZE:=Vector2(92,68)
const ROOT:=Vector2(46,68)
const INK:="493638"
const OAK:="a96236"
const LIGHT:="ffc077"
const PAPER:="fff7cf"
const SHADOW:="3b2c3650"
const SNOW:="ecf9ff"
const RED:="bf4433"
const STONE:="3e4c53"
const LEAF:=["68a438","3e984f","cf692d","60948a"]
const PETALS:=["ff8ba7","ffce4f","efa757","de5045"]
static var _cache:={}
var im:=Image.create_empty(92,68,false,Image.FORMAT_RGBA8)
var s:=0
var nightfall:=false

func _r(x:int,y:int,w:int,h:int,color:String)->void:
	im.fill_rect(Rect2i(x+46,y+68,w,h),Color(color))

func _box(x:int,y:int,w:int,h:int,ink:String,fill:String)->void:
	_r(x,y,w,h,ink)
	_r(x+1,y+1,w-2,h-2,fill)

func _shadow(w:int)->void:
	_r(-w,-5,w*2,3,SHADOW)
	_r(3-w,-6,w*2-6,5,SHADOW)
	_r(6-w,-7,w*2-12,7,SHADOW)

func _beam(x:int,y:int,w:int,h:int)->void:
	_box(x,y,w,h,INK,OAK)
	_r(x+1,y+1,w-2,1,LIGHT)
	if h>w:_r(x+1,y+1,1,h-3,"ed9851")
	for i in range(3,w-2,8):_r(x+i,y+2,1,1,INK)

func _sprig(x:int,y:int,height:int)->void:
	_r(x,y-height,1,height,"275d42")
	for i in 3:
		var m:=2*i+3
		_r(x-4,y-m,4,2,"285845")
		_r(x-4,y-m-1,3,2,LEAF[s])
		_r(x+1,y-m-1,3,2,"285845")
		_r(x+2,y-m-2,3,2,LEAF[s])
	_r(x-2,y-height-1,5,3,PETALS[s])
	_r(x-1,y-height-2,3,5,PETALS[s])
	_r(x,y-height,1,1,PAPER)

func _pots(x:int,y:int)->void:
	for i in 3:
		_sprig(x+3+5*i,y-5,10+(i*7)%5)
	_box(x,y-6,17,6,INK,"bb593c")
	_r(x+1,y-5,15,1,"ffac65")
	_r(x+3,y-4,2,2,"de8047")
	_r(x+11,y-3,5,2,"8a422f")
	if s==3:_r(x+5,y-6,12,2,SNOW)

func _roof(x:int,y:int,half:int,blue:bool)->void:
	var shade:="35485a" if blue else "803833"
	var tile:="387b7d" if blue else "bf5635"
	var gleam:="80b4a7" if blue else "ef9960"
	_beam(x-half+5,y-1,half*2-10,5)
	_r(x-half+3,y-3,half*2-6,4,INK)
	for dx in range(-half,half+1):
		var a:=absf(float(dx)/half)
		var lip:=roundi(a*a*4)
		var ridge:=roundi(12.0-minf(9.0,maxf(a-0.6,0.0)*20))
		_r(x+dx,y-lip-ridge,1,ridge+2,shade)
		_r(x+dx,y-lip-ridge+1,1,ridge-2,tile if dx%5 else gleam)
		_r(x+dx,y-lip-2,1,2,gleam if dx%5 else shade)
		if s==3:_r(x+dx,y-lip-ridge,1,2,SNOW)
	var span:=roundi(half*0.62)
	_box(x-span,y-15,span*2,4,shade,SNOW if s==3 else gleam)
	for d in [-1,1]:
		_r(x+d*span-1,y-16,3,3,shade)
		_r(x+d*span,y-16,1,1,PAPER)

func _packets(x:int,y:int,n:int)->void:
	for i in n:
		var u:=x+i*9
		var v:=y-9-(i*3%2)*2
		_box(u,v,8,y-v,INK,"ffdc90")
		_r(u+1,v+1,6,2,PAPER)
		_r(u+1,v+4,6,4,["d04a33","72a64d","ed9632","448e8a"][i%4])
		_r(u+3,v+5,2,2,PAPER)
	_beam(x-2,y-2,9*n+3,5)

func _seeds(level:int)->void:
	_shadow(18 if level==1 else 38)
	if level>=2:
		_box(-26,-36,49,32,INK,"703932")
		for x in [-26,18]:_beam(x,-39,5,36)
		_packets(-19,-24,4)
		_packets(-19,-13,4)
		_beam(-25,-8,47,5)
		_beam(-29,-40,55,5)
		if level==3:
			_roof(-2,-41,33,true)
			_pots(21,-2)
			for i in 3:
				_box(-15+10*i,-41,9,7,INK,[RED,"e1ab3b","27777c"][i])
				_r(-12+10*i,-40,3,4,PAPER)
		else:_r(-26,-40,46,1,SNOW if s==3 else LIGHT)
	_pots(-37 if level>1 else -17,-2)
	if level==1:
		_packets(1,-8,2)
		_beam(-1,-6,21,4)

func _log(x:int,y:int)->void:
	_r(x-3,y-2,7,5,INK)
	_r(x-2,y-3,5,7,INK)
	_r(x-2,y-2,5,5,"d6914f")
	_r(x-2,y-2,4,3,"fbc274")
	_r(x-1,y-1,3,2,OAK)
	_r(x,y,1,1,LIGHT)

func _wood(level:int)->void:
	_shadow(21 if level==1 else 39)
	var left:=-17 if level==1 else -31
	if level>=2:
		_box(-30,-26,58,19,INK,"663634")
		for x in [-30,24]:_beam(x,-32 if level==2 else -39,5,30 if level==2 else 37)
		_beam(-34,-29,64,5)
		_beam(-34,-9,65,5)
		if level==3:
			_r(12,-52,7,18,INK)
			_r(13,-51,4,14,"737b75")
			_r(10,-53,11,4,STONE)
			_roof(-1,-39,36,false)
			_pots(-40,-2)
		else:
			_beam(-32,-33,62,4)
			if s==3:_r(-30,-34,61,2,SNOW)
	for i in (2 if level==1 else 3):
		for j in (4-i):
			_log(left+4+4*i+7*j,-7-6*i)
	_beam(left,-6,31,4)
	if level>=2:
		# Small cast iron stove, split logs and a kettle on the hob.
		_box(15,-36 if level==3 else -23,5,22 if level==3 else 9,INK,"868b88")
		_box(3,-18,21,15,INK,STONE)
		_box(6,-15,13,8,"252731","bf422e")
		_r(7,-11,11,3,"fda32e")
		for i in [8,12,16]:_r(i,-12-i%3,2,3,"ffe684")
		_r(1,-19,25,3,"2d353f")
		_r(4,-19,21,1,"a2b0a1")
		if level==3:
			_box(4,-30,9,8,STONE,"6c3c39")
			_box(3,-25,12,7,INK,"d79739")
			_r(6,-24,6,2,"ffdc74")
			_r(1,-25,3,4,LIGHT)
			_r(0,-26,2,2,INK)

func _tank(level:int)->void:
	_shadow(19 if level==1 else 39)
	if level==1:
		_box(-16,-19,32,17,INK,OAK)
		for x in range(-14,14,4):_r(x,-18,2,15,LIGHT)
		_r(-17,-15,34,3,STONE)
		_r(-16,-6,33,2,STONE)
		_box(-18,-23,36,9,INK,"298ea0")
		_r(-15,-21,30,3,"81dfd0")
		_r(-7,-19,6,2,RED)
		return
	for x in [-25,20]:_beam(x,-14,6,12)
	_beam(-28,-12,56,5)
	_box(-28,-37,56,26,STONE,"214b60")
	for i in 5:_r(-26,-35+i*4,52,4,["69dfd7","3dc0c4","249dad","227c98","226586"][i])
	for i in 17:
		var x:=-25+i*3
		_r(x,-16+i%3,3,3,["d59b68","ffd783","ccb393"][i%3])
	for x in [-24,-19,22,18]:
		for i in range(7+absi(x)%8):
			_r(x+roundi(sin(i*0.7)),-16-i,2,2,"619940")
			_r(x+roundi(sin(i*0.7)),-16-i,1,1,"a5da5e")
	_r(-25,-35,50,2,"adf9ed")
	_r(-24,-31,1,11,"b0e5dc")
	_r(-21,-32,1,3,"b0e5dc")
	_beam(-30,-40,60,5)
	if level==3:
		_pots(-39,-3)
		for x in [-21,17]:_beam(x,-49,4,10)
		_box(-26,-51,53,10,STONE,"287575")
		for i in 7:
			_r(-24+7*i,-47,5,3,"61cdcd")
			_r(-23+7*i,-48,3,2,"b7fff3")
		if s==3:_r(-23,-51,48,2,SNOW)
		_sprig(31,-6,22)
		_sprig(35,-4,18)
		_r(30,-27,3,5,"8c492f")
		_r(34,-22,3,6,"8c492f")

func _lamp(x:int)->void:
	_box(x-6,-32,13,29,STONE,"a1acac")
	_r(x-4,-31,4,27,"dae1d6")
	_box(x-9,-27,19,4,STONE,"a6b6ad")
	_box(x-8,-42,17,15,INK,RED)
	_r(x-6,-40,13,11,"ffe792" if nightfall else "ff9b63")
	_r(x-4,-39,9,9,"ffffcd" if nightfall else "fcd694")
	for dx in [-4,0,4]:_r(x+dx,-41,1,13,"aa4d34")
	_r(x-7,-35,15,1,"aa4d34")
	_roof(x,-44,13,true)
	_r(x-1,-63,3,4,OAK)
	_r(x,-64,1,3,LIGHT)

func _wall(level:int)->void:
	_shadow(25 if level==1 else 39)
	var width:=4 if level==1 else 7
	for j in (2 if level==1 else 4):
		for i in width:
			var x:=-width*5+i*10+(j%2)*3
			var y:=-8-5*j
			_box(x,y,11,6,STONE,["8e9296","bebfb7","9ca9a5","a3aeaf"][(i+j*2)%4])
			_r(x+2,y+1,6,1,"d6d7ca")
	for i in width+1:
		var y:=-16 if level==1 else -26
		_box(-width*5+9*i,y,10,5,STONE,"50666e")
		_r(-width*5+9*i,y+1,9,1,SNOW if s==3 else "8bafb9")
	if level>=2:_lamp(-20)
	if level==3:_lamp(20)
	_pots(-8,-2)

func _sign(i:int)->void:
	_shadow(18)
	_beam(-3,-21,6,19)
	_box(-17,-33,34,23,INK,"eca654")
	_box(-14,-31,28,19,OAK,PAPER)
	_r(-12,-29,24,1,"e9cf9e")
	match i:
		0:_sprig(0,-14,10)
		1:
			for x in [-3,4]:_log(x,-19)
			_log(0,-25)
		2:
			_r(-8,-24,12,6,"2e8197")
			_r(-6,-23,2,2,INK)
			_r(4,-25,4,8,"389c9b")
			_r(4,-23,2,4,PAPER)
		3:
			_box(-5,-26,10,10,INK,RED)
			_r(-3,-25,6,8,"ffa93a")
			_r(-1,-24,2,5,PAPER)
			_r(-7,-27,14,2,STONE)

func _bake(index:int,level:int)->Texture2D:
	match index:
		0:_seeds(level)
		1:_wood(level)
		2:_tank(level)
		3:_wall(level)
	return ImageTexture.create_from_image(im)

static func _image(index:int,stage:int,season:int,night:bool)->Texture2D:
	var key:=Vector4i(index,stage,season,int(night and index==3))
	if not _cache.has(key):
		var painter=new()
		painter.s=season
		painter.nightfall=night
		if stage==0:
			painter._sign(index)
			_cache[key]=ImageTexture.create_from_image(painter.im)
		else:_cache[key]=painter._bake(index,stage)
	return _cache[key]

static func _fish(c,p:Vector2,z:float,t:float,i:int)->void:
	var a:=t*(0.84+i*0.12)+i*2.5
	var body:=p+Vector2(roundi(sin(a)*10),-29+i*7+roundi(sin(2*a)))*z
	var m:=signi(roundi(cos(a)*30))
	if m==0:m=1
	var shade:=Color("ea5235") if i else Color("ffb927")
	c.draw_rect(Rect2(body+Vector2(-5,-1)*z,Vector2(10,3)*z),Color(INK))
	c.draw_rect(Rect2(body+Vector2(-4,-2)*z,Vector2(8,5)*z),shade)
	c.draw_rect(Rect2(body+Vector2(-1,-2)*z,Vector2(2,4)*z),Color(PAPER))
	c.draw_rect(Rect2(body+Vector2(2 if m==1 else -4,-1)*z,Vector2(2,2)*z),Color(INK))
	c.draw_rect(Rect2(body+Vector2(-8 if m==1 else 5,-2)*z,Vector2(3,5)*z),shade)

static func icon(c,pos:Vector2,index:int,level:int,season:int,clock:float,night:bool,scale_factor:float=1.0)->void:
	if index<0 or index>=4 or level<0 or level>3 or season<0 or season>=4 or scale_factor<=0:return
	var z:=scale_factor
	var bounds:=Rect2(pos-ROOT*z,SIZE*z)
	if level==0:
		c.draw_texture_rect(_image(index,3,season,night),bounds,false,Color(1,1,1,0.36))
	c.draw_texture_rect(_image(index,level,season,night),bounds,false)
	if level<2:return
	match index:
		0:
			if level==3 and season<3 and not night:
				var g:=pos+Vector2(30+sin(clock*1.7)*7,-29+cos(clock*1.45)*7).round()*z
				c.draw_rect(Rect2(g,Vector2(3,2)*z),Color("643d38"))
				c.draw_rect(Rect2(g+Vector2(1,-1)*z,Vector2(2,2)*z),Color("ffcf3c"))
				c.draw_rect(Rect2(g+Vector2(1,-2)*z,Vector2(2,1)*z),Color.WHITE)
		1:
			c.draw_circle(pos+Vector2(12,-10)*z,8*z,Color(1,0.63,0.17,0.15+sin(clock*3.0)*0.05))
			if level==3:
				for i in 4:
					var f:=fposmod(clock*0.43+i*0.25,1.0)
					var steam:=Vector2(15+roundi(f*9),-54-roundi(f*13))
					c.draw_rect(Rect2(pos+steam*z,Vector2(3+f*6,2+f)*z),Color(1,1,1,0.6*(1.0-f)))
		2:
			for i in level-1:_fish(c,pos,z,clock,i)
			for i in 3:
				var b:=Vector2(14+i%2,-17-roundi(fposmod(clock*0.42+i/3.0,1.0)*16))
				c.draw_rect(Rect2(pos+b*z,Vector2(2,2)*z),Color("bcfff8"))
		3:
			if not night:return
			for i in level-1:
				var center:=pos+Vector2(40*i-20,-35)*z
				for j in 4:c.draw_circle(center,z*(9+j*4),Color(1.0,0.72,0.18,0.14-j*0.03))

static func square(c,view:Rect2)->void:
	if not Spring.BOUNDS.grow(50).intersects(view) or not "dure" in c._farm:return
	var f=c._farm
	var season:int=f._season_index()
	var night:=Sun.darkness(f.day,f.minute_of_day)>0.22
	var t:float=c._clock
	if "reduced" in c and c.reduced:t=0.0
	elif c is Node and c.is_inside_tree():
		var world=c.get_tree().current_scene
		if world!=null and "gentle" in world and world.gentle:t=0.0
	var empty:=true
	for i in SITES.size():
		var stage:int=f.dure.level(i)
		if stage==0:continue
		empty=false
		var pos:Vector2=Spring.CENTER+SITES[i]
		if view.grow(68).has_point(pos):icon(c,pos,i,stage,season,t,night)
	if empty:
		c.draw_texture_rect(_image(0,0,season,night),Rect2(Spring.CENTER+Vector2(-103,73)-ROOT,SIZE),false)
