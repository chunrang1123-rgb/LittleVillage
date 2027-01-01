extends RefCounted
## Two spring-fed pools. All coordinates in inside() are relative to the centre.
## Keep the bank texture on its canvas and the surface in continuous motion.
const CACHE:=&"_highland_water"
const POND:=Vector2(139,79)
const BASIN:=Vector2(105,55)
const CENTRE:=Vector2i(172,120)
const AQUA:=[Color("104863"),Color("105c76"),Color("127887"),Color("23999a"),Color("42b8ad"),Color("87d9ba"),Color("bfe8cf")]
const FALLS:=[Color("143650"),Color("104e68"),Color("12647a"),Color("138597"),Color("29aaaa"),Color("63cec0"),Color("a5e4dc")]
const ROCK:=[Color("203643"),Color("35525b"),Color("54706e"),Color("85948a"),Color("b2b69b"),Color("e0d7ad")]
const SUMMER:=[Color("0e4b44"),Color("1f6d47"),Color("45933e"),Color("70b343"),Color("b1d852"),Color("e5e990")]
const AUTUMN:=[Color("573538"),Color("9c4537"),Color("c96431"),Color("ef953d"),Color("ffc955"),Color("ffe488")]
const WINTER:=[Color("29495a"),Color("457175"),Color("729a97"),Color("9dbfbd"),Color("cae7e1"),Color("f1fcfc")]
const SPRING:=[Color("155140"),Color("247647"),Color("56a446"),Color("90c54c"),Color("c7e762"),Color("eeef96")]
var _rng:=RandomNumberGenerator.new()
var _img:=Image.create(CENTRE.x*2,CENTRE.y*2,false,Image.FORMAT_RGBA8)
var _leaf:Array
var _rocks:Array
var _wet:Array
var _cold:bool
var _autumn:bool
var _forest:bool
var _radius:Vector2
var _center:Vector2

static func _distance(q:Vector2,r:Vector2)->float:
	var n:=q/r
	var d:=n.length()
	if d<.001:return -r.y
	var a:=atan2(n.y,n.x)
	# Small scallops along the same boundary used for walking and casting.
	var offset:=1.7*sin(5*a+.3)+1.05*sin(11*a+.1)+.86*sin(17*a+.7)+.49*sin(27*a)
	return (d-1.0)*r.y-offset

static func inside(q:Vector2,forest:bool,margin:float=0.0)->bool:
	var r:=POND if forest else BASIN
	if absf(q.x)>r.x+maxf(margin,0)*2.0+10 or absf(q.y)>r.y+maxf(margin,0)+6:return false
	# Add the interaction margin in world pixels, independent of aspect ratio.
	var grow:=Vector2.ONE*maxf(margin,-r.y+1.0)
	return _distance(q,r+grow)<=0.0

func _n(a:int,b:int)->int:
	return _rng.randi_range(a,b)

func _dot(x:int,y:int,value:Color)->void:
	_img.set_pixel(x+CENTRE.x,y+CENTRE.y,value)

func _row(x:int,y:int,len_:int,value:Color)->void:
	_img.fill_rect(Rect2i(x+CENTRE.x,y+CENTRE.y,len_,1),value)

func _oval(x:int,y:int,w:int,h:int,value:Color)->void:
	for line in range(-h,h+1):
		var span:=roundi(w*sqrt(maxf(0.0,1.0-pow(float(line)/(h+.3),2))))
		_row(x-span,y+line,2*span+1,value)

func _stream_x(y:int)->float:
	var world_y:=_center.y+y
	return (828.0 if _forest else 1518.0)-_center.x+11.0*sin(world_y*.021)+3.0*sin(world_y*.061)

func _bed()->void:
	var w:=int(_radius.x)+22
	var h:=int(_radius.y)+15
	for y in range(-h,h+1):
		var sx:=_stream_x(y)
		for x in range(-w,w+1):
			var q:=Vector2(x,y)
			var d:=_distance(q,_radius)
			if d>9:continue
			var mouth:=1.0-smoothstep(14.0,33.0,absf(x-sx))
			if d>0 and mouth>.97:continue
			var rough:=_rng.randf()
			var swash:=sin(x*.19+y*.21)+.58*sin(y*.5-x*.14)+.27*sin(x*.77+y*.58)
			var clump:=sin(x*.065+y*.14)+sin(y*.053+x*.095)+.5*sin(x*.29-y*.23)
			var color:Color
			if d>0:
				var m:=d+.6*swash+.8*rough
				if m>7.5+clump:continue
				if m>4.8:color=_leaf[1 if rough<.48 else 2] if _forest else _rocks[2]
				elif m>2.6:color=_leaf[2 if rough<.5 else 3] if _forest else _rocks[3]
				elif m>1.25:color=Color("ceac70") if _forest and not _cold else _rocks[4]
				else:color=Color("725639") if _forest and not _cold else _rocks[1]
				color.a=1.0-mouth
			else:
				var under:=clampf((-d)/(_radius.y*.82),0.0,1.0)
				var value:=clampf(5.40-5.15*sqrt(under)+.22*swash+.31*clump+.27*rough,0,5.99)
				var k:=floori(value)
				color=_wet[k].lerp(_wet[k+1],floorf(4*(value-k))*.25)
				# Light ripples projected onto the gravel shelf.
				var light:=sin(x*.2+sin(y*.23)*1.6)+.8*sin(y*.34+sin(x*.2)*1.9)
				if absf(light)<.13:color=color.lerp(Color("bef6cf"),.09 if d< -12 else .21)
				if d> -10 and rough<.14:color=color.lerp(_rocks[2],.32)
				if d> -2.35+swash*.37:color=color.lerp(Color("063f4a"),.52)
				if absf(d+3.6+swash*.52)<.54 and clump>-.5:color=color.lerp(Color("d6ffea"),.6)
				var blend:=mouth*smoothstep(-16.0,1.0,d)
				color=color.lerp(Color("77c6e5"),blend)
				color.a=1.0-blend
			_dot(x,y,color)

func _rock(x:int,y:int,r:int)->void:
	var h:=maxi(2,roundi(r*.68))
	_oval(x,y+1,r+2,h-1,Color("205050"))
	_oval(x,y,r+1,h,_rocks[0])
	_oval(x,y-1,r,h,_rocks[1])
	_oval(x-1,y-2,r-1,h-1,_rocks[2])
	_oval(x-1,y-h/2-1,r-2,maxi(1,h-2),_rocks[3])
	_row(x-r+2,y-h,r-1,_rocks[4])
	_row(x-r+3,y-h-1,maxi(1,r-2),_rocks[5])
	if r>=5:
		_row(x+1,y-1,r-3,_rocks[2])
		_row(x+2,y-2,2,_rocks[4])
		for j in _n(1,3):
			var a:=_n(-r+2,r-2)
			_dot(x+a,y,_rocks[3])
		if _cold or _n(0,3)==0:
			_oval(x-1,y-h+1,r-2,2,_leaf[3])
			_row(x-r+2,y-h,r-1,_leaf[5])
	_row(x-r+1,y+h+1,r,Color("a1dcce"))

func _grass(x:int,y:int,tall:bool)->void:
	_oval(x,y,6,1,_leaf[0])
	for i in 9:
		var s:=_n(-4,4)
		var h:=_n(6,14) if tall else _n(2,7)
		var slant:=_n(-4,4)+s
		var u:=x+s
		for j in h:
			u=x+s+roundi(slant*pow(float(j)/h,1.7))
			_row(u-1,y-j,2,_leaf[0 if j<3 else 1])
			_dot(u-1,y-j,_leaf[clampi(1+i%2+floori(3.0*j/h),0,5)])
		if tall and i%4==1:
			for j in 5:
				_row(u-1,y-h-j,2,Color("754027") if not _cold else _leaf[2])
				_dot(u-1,y-h-j,Color("bd7839") if not _cold else _leaf[4])
			_dot(u-1,y-h-5,_leaf[5])

func _pad(x:int,y:int,r:int,flower:bool)->void:
	var h:=roundi(r*.63)
	var colors:=SUMMER if _autumn else _leaf
	_oval(x+1,y+2,r+1,h,Color("145452"))
	_oval(x,y+1,r+1,h,colors[0])
	_oval(x,y,r,h,colors[1])
	_oval(x-1,y-1,r-1,h-1,colors[2])
	_row(x-r+1,y-1,r-1,colors[3])
	_row(x-r+2,y-h,maxi(r-1,1),colors[4])
	for i in r:
		_row(x+i,y+i/3,1,colors[0])
		if i>r/2:_dot(x+i,y+i/3-1,Color("23837a"))
	if flower:
		_oval(x,y-2,4,1,Color("8b4258"))
		_oval(x,y-3,4,1,Color("fe97a9"))
		for i in [-2,0,2]:
			_oval(x+i,y-4-int(i==0),1,2,Color("ffd6ce"))
			_dot(x+i,y-5-int(i==0),Color("fffbde"))
		_row(x-1,y-3,3,Color("ffb337"))
		_dot(x-1,y-4,Color("ffea87"))

func _build(p:Vector2,forest:bool,season:String)->ImageTexture:
	_center=p
	_forest=forest
	_radius=POND if forest else BASIN
	_rng.seed=29037 if forest else 65077
	_cold=season=="Winter"
	_autumn=season=="Autumn"
	_leaf={"Winter":WINTER,"Autumn":AUTUMN,"Spring":SPRING}.get(season,SUMMER)
	_rocks=ROCK.duplicate()
	_wet=(AQUA if forest else FALLS).duplicate()
	if _cold:
		for i in _rocks.size():_rocks[i]=_rocks[i].lerp(WINTER[i],.66)
		for i in _wet.size():_wet[i]=_wet[i].lerp(Color("9cdbe9"),.18)
	_bed()
	# Pebbles just under the surface, then stones and plants in overlapping runs.
	for i in 168:
		var angle:=_rng.randf_range(0,TAU)
		var q:=Vector2.from_angle(angle)*_radius*_rng.randf_range(.72,.96)
		if absf(q.x)<29:continue
		var w:=_n(1,3)
		_oval(roundi(q.x),roundi(q.y),w,1,_wet[_n(1,3)])
		_row(roundi(q.x)-w+1,roundi(q.y)-1,w,_wet[_n(3,5)])
	for i in 96:
		if not forest and i%8 in [1,2,5]:continue
		var q:=Vector2.from_angle(TAU*i/96.0)*_radius
		q+=Vector2.from_angle(TAU*i/96.0)*_n(-3,7)
		if not forest:q+=Vector2(_n(-6,6),_n(-4,4))
		var x:=roundi(q.x)
		var y:=roundi(q.y)
		if absf(x-_stream_x(y))<31:continue
		if not forest or i%9<3:
			_rock(x,y,_n(3,8) if forest else _n(4,11))
			_rock(x+_n(4,9),y+_n(1,5),_n(2,4))
		if i%5<2 or (not forest and i%8==0) or (forest and i%9>=3):_grass(x,y,forest and i%5==2)
	if forest and not _cold:
		for v in [Vector2(-89,-31),Vector2(-94,10),Vector2(81,38),Vector2(88,-34),Vector2(39,-56)]:
			for n in 5:
				_pad(int(v.x)+_n(-14,14),int(v.y)+_n(-7,7),_n(3,6),false)
			_pad(int(v.x),int(v.y),7,not _autumn)
	return ImageTexture.create_from_image(_img)

static func _fish(c:CanvasItem,p:Vector2,t:float,forest:bool)->void:
	# A shoal with independently quivering tails, kept clear of the banks.
	var r:=POND if forest else BASIN
	for i in 7:
		var theta:=t*(.29+.019*i)+1.4*i
		var school:=Vector2(sin(theta)*.57,cos(theta*1.3)*.47)
		var q:=p+school*r
		var dir:=Vector2(cos(theta)*.57,-sin(theta*1.3)*.61)*r
		dir=dir.normalized()
		var normal:=dir.orthogonal()
		var tint:=Color("093747c8") if i!=3 else Color("ef945bbf")
		var wag:=sin(t*12+i)*1.4
		for j in range(-4,5):
			var at:=q+dir*j+normal*wag*clampf(-j/4.0,0.0,1.0)
			var w:=2 if j> -2 and j<3 else 1
			c.draw_rect(Rect2(at.round(),Vector2(w,w)),tint)
			if j==-4:
				c.draw_rect(Rect2((at+normal).round(),Vector2.ONE),tint)
				c.draw_rect(Rect2((at-normal).round(),Vector2.ONE),tint)
		c.draw_rect(Rect2(q.round(),Vector2(2,1)),Color("bcfff16b"))

static func _moon(c:CanvasItem,p:Vector2,t:float)->void:
	# Layered reflection. The disk and its broken trail ripple at different rates.
	var at:=p+Vector2(-64,28)
	for n in 7:
		c.draw_circle(at,13+2*n,Color("fff5ad0a"))
	for row in range(-11,12):
		var w:=roundi(sqrt(maxf(0,126-row*row)))
		var x:=sin(t*2+row*.8)*1.5+sin(row*2.3-t*3)*.88
		var color:=Color("ffe882f3") if row>4 else Color("fff6bd")
		if sin(row*1.7-t*3)>.79:
			color=Color("eac6619e")
			x*=2
		c.draw_rect(Rect2((at+Vector2(roundf(x)-w,row)).round(),Vector2(2*w+1,1)),color)
	for i in 12:
		var x:=roundf(13*sin(t*1.7+i*7.7))
		var y:=roundf(i*1.62)+8
		var w:=roundf(5+4*cos(t*2.6+i*2.7))
		c.draw_rect(Rect2(at.x+x-w/2,at.y+y,w,1),Color(1,.91,.55,.74-.046*i))

static func _sparkle(c:CanvasItem,p:Vector2,r:Vector2,t:float)->void:
	for n in 56:
		var x:=sin(n*13.67)*.86
		var y:=cos(n*8.32)*sqrt(1-x*x)*.83
		var glint:=sin(t*2.7+n*.82)
		var at:=(p+r*Vector2(x,y)+Vector2(2*glint,sin(n*2.4+t))).round()
		var tint:=Color(.72,1,.97,.24+glint*.21)
		c.draw_rect(Rect2(at,Vector2(4+n%7,1)),tint)
		if glint>.89 and n%3==0:
			c.draw_rect(Rect2(at+Vector2(3,-2),Vector2(1,5)),Color(.88,1,.98,.77))
	for n in 4:
		var phase:=t*.31+n*.64
		var u:=fposmod(phase,1.0)
		if u>.59:continue
		var a:=n*2.37+floorf(phase)*3.17
		var at:=p+r*Vector2.from_angle(a)*.57
		var tint:=Color(.85,1,.98,.65-u)
		for j in 32:
			if j%8==0:continue
			var v:=Vector2.from_angle(TAU*j/32.0)*Vector2(1,.42)*(2+u*27)
			c.draw_rect(Rect2((at+v).round(),Vector2(2,1)),tint)
		if u<.13:c.draw_rect(Rect2(at-Vector2(1,4*sin(u*22)),Vector2(2,2)),tint)

static func paint(c:CanvasItem,p:Vector2,t:float,forest:bool,season:String,night:bool)->void:
	var r:=POND if forest else BASIN
	if not c.has_meta(CACHE):c.set_meta(CACHE,{})
	var textures:Dictionary=c.get_meta(CACHE)
	var key:=[p,season,forest]
	if not textures.has(key):textures[key]=new()._build(p,forest,season)
	c.draw_texture(textures[key],p-Vector2(CENTRE))
	_fish(c,p,t,forest)
	_sparkle(c,p,r,t)
	if night and forest:_moon(c,p,t)
