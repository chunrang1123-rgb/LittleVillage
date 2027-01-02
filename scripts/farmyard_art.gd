extends RefCounted
## The toolbar, placement ghost and outdoor pieces share the same pixel art.
## Bit mask 1/2/4/8 = left/right/up/down. Mixed grades still join.
const Yard=preload("res://scripts/farmyard.gd")

static func _r(c,p:Vector2,x:int,y:int,w:int,h:int,col:String,a:=1.0)->void:
	c.draw_rect(Rect2(p.x+x,p.y+y,w,h),Color(Color(col),a))

static func _line(c,p:Vector2,x:int,y:int,x2:int,y2:int,col:String)->void:
	c.draw_line(p+Vector2(x,y),p+Vector2(x2,y2),Color(col),1.0)

static func mask_for(yard,p:Vector2,id:String)->int:
	if id not in Yard.PATHS and id not in Yard.FENCES:return 0
	var family:Array=Yard.PATHS if id in Yard.PATHS else Yard.FENCES
	var mask:=0
	for i in 4:
		if yard.at(p+Yard.DIRECTIONS[i]*Yard.TILE) in family:mask|=1<<i
	return mask

static func draw(canvas,yard,visible_rect:Rect2,clock:float,night:bool,layer:int)->void:
	var visible:=visible_rect.grow(50)
	var props:=[]
	for p in yard.cells():
		if not visible.has_point(p):continue
		var id:String=yard.at(p)
		if id in Yard.PATHS:
			if layer==0:piece(canvas,p,id,mask_for(yard,p,id),clock,night)
		elif layer==1:props.append(p)
	props.sort_custom(func(a:Vector2,b:Vector2):return a.y<b.y or (a.y==b.y and a.x<b.x))
	for p in props:
		var id:String=yard.at(p)
		piece(canvas,p,id,mask_for(yard,p,id),clock,night)

static func piece(canvas,center:Vector2,id:String,mask:=0,clock:=0.0,night:=false,scale:=1.0)->void:
	var p:=center.round()
	if scale!=1.0:
		canvas.draw_set_transform(p,0,Vector2.ONE*scale)
		p=Vector2.ZERO
	var k:=absi(int(p.x*37+p.y*17))%13
	if id in Yard.PATHS:
		_paving(canvas,p,id,mask,k)
	elif id in Yard.FENCES:
		_fence(canvas,p,id,mask,clock,night)
	else:
		match id:
			"lamp":_lamp(canvas,p,clock,night)
			"bench":_bench(canvas,p)
			"scarecrow":_scarecrow(canvas,p,clock)
			"flowers":_flowers(canvas,p,clock,k)
	if scale!=1.0:canvas.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

static func _paving(c,p:Vector2,id:String,mask:int,k:int)->void:
	var shade:="604837"
	var light:="eccb8b"
	match id:
		"dirt":
			_r(c,p,-12,-12,24,24,"c69259")
			_r(c,p,-11,-10,22,21,"dba469",0.65)
			_r(c,p,-10,-8,19,14,"e0ae75",0.47)
			_r(c,p,-8+k,-6,5,2,"bd8955")
			_r(c,p,-7+k,-6,3,1,"f9cd83")
			_r(c,p,-8,6-k,2,1,"a67441")
			_r(c,p,9-k,7,3,1,"f3ce8c")
			_r(c,p,6,3,2,1,"b8814a")
		"wood":
			_r(c,p,-12,-12,24,24,"644135")
			var vertical:bool=(mask&3)!=0 and (mask&12)==0
			for i in 4:
				var q:=-12+6*i
				var color:String=["ac6d41","bd7947","c18a55","b17a51","cc9157"][(i+k)%5]
				var knot:=((k*5+i*3)%13)-8
				if vertical:
					_r(c,p,q,-11,5,22,color)
					_r(c,p,q,-11,1,22,"e7b777")
					_r(c,p,q+3,knot,1,5,"874833")
					_r(c,p,q+2,-9,1,1,"553b30")
					_r(c,p,q+2,8,1,1,"553b30")
				else:
					_r(c,p,-11,q,22,5,color)
					_r(c,p,-11,q,22,1,"e7b777")
					_r(c,p,knot,q+3,5,1,"874833")
					_r(c,p,-9,q+2,1,1,"553b30")
					_r(c,p,8,q+2,1,1,"553b30")
		"stone":
			_r(c,p,-12,-12,24,24,"675e54")
			for i in 3:
				var w:=7+(k+i*5)%9
				_rock(c,p,-12,i*8-12,w,k+i)
				_rock(c,p,-12+w,i*8-12,24-w,k+i+2)
			shade="3f433c"
			light="e7d8b8"
		"concrete":
			_r(c,p,-12,-12,24,24,"646764")
			_r(c,p,-12,-12,23,23,"acafa6" if k%3==0 else "b6b6ab")
			_r(c,p,-11,-11,21,21,"bdbdb0",0.6)
			_r(c,p,-11,-12,22,1,"dad7ca")
			_r(c,p,-12,-11,1,21,"d2d4c7")
			_r(c,p,10,-10,1,20,"91958e")
			_r(c,p,-8+k,6,3,1,"929489")
			_r(c,p,-8,-4+k,1,1,"94998c")
			_r(c,p,-7+k,-7,2,1,"e6dfcb")
			_r(c,p,7,-5+k,1,1,"787d72")
			shade="424840"
			light="f7f0df"
	if not mask&1:_r(c,p,-12,-12,1,24,shade,0.56)
	if not mask&2:_r(c,p,11,-12,1,24,shade,0.7)
	if not mask&4:_r(c,p,-12,-12,24,1,light,0.82)
	if not mask&8:
		_r(c,p,-12,11,24,1,shade,0.85)
		_r(c,p,-11,12,23,2,"372d21",0.22)

static func _rock(c,p:Vector2,x:int,y:int,w:int,k:int)->void:
	var mid:String=["a59a7e","998b7c","afa28c","8d8c7d","b29f86"][k%5]
	_r(c,p,x+1,y,w-3,7,mid)
	_r(c,p,x,y+1,w-1,5,mid)
	_r(c,p,x+1,y,w-4,1,"dcd1b5")
	_r(c,p,x,y+1,1,2,"cfc3ab")
	_r(c,p,x+w-2,y+4,1,2,"76695c")
	_r(c,p,x+3,y+3,2,1,"716a5b",0.42)

static func _fence(c,p:Vector2,id:String,mask:int,t:float,night:bool)->void:
	var electric:=id=="electric"
	var rail:=id=="rail"
	var cord:=id=="cord"
	var blink:=sin(t*4.0)>0.44
	# Isolated posts carry a short sample of the chosen material.
	if mask==0:mask=3
	_r(c,p,-4,4,11,4,"392d22",0.3)
	for i in 2:
		if not mask&(1<<i):continue
		var step:=1 if i else -1
		var x:=0 if i else -12
		_r(c,p,x,6,12,2,"50321e",0.25)
		if cord:
			_r(c,p,x,-3,12,2,"794c32")
			_r(c,p,x,-3,12,1,"fff0aa")
			_r(c,p,-5 if not i else 0,-4,5,1,"ffe19a")
		elif rail:
			for y in [-8,-1]:
				_r(c,p,x,y,12,5,"623b2b")
				_r(c,p,x,y+1,12,2,"b46f3d")
				_r(c,p,x,y,12,1,"eeb875")
				_r(c,p,x+3,y+2,5,1,"904b2f")
		elif electric:
			for y in [-8,-3,2]:
				_r(c,p,x,y,12,2,"243b41")
				_r(c,p,x,y,12,1,"c6ffff" if blink else "78c5c9")
			if blink:
				_r(c,p,step*7,-8,1,3,"ffffff")
				_r(c,p,step*8,-9,1,1,"8dfffe")
		else:
			_r(c,p,x,-8,12,11,"404f52",0.38)
			for n in 3:
				var a:=x+n*4
				for y in [-8,-4,0]:
					_line(c,p,a,y,a+4,y+4,"404a46")
					_line(c,p,a,y+4,a+4,y,"bcc9bb")
			_r(c,p,x,-9,12,1,"c0cfcb")
			_r(c,p,x,4,12,1,"414743")
	for i in 2:
		if not mask&(4<<i):continue
		var y:=-3 if i else -15
		var color:="fff0aa" if cord else ("e9ae63" if rail else ("85e4ef" if electric else "bcc9bb"))
		_r(c,p,-2,y,4,12,"67412d" if rail or cord else "313e45")
		_r(c,p,-1,y,2,12,color)
		if not cord:
			_r(c,p,2,y+6,2,12,"78412d" if rail else "435257")
			_r(c,p,2,y+6,1,12,"ab7347" if rail else color)
	var w:=2 if cord else 3
	var y:=-8 if cord else -13
	_r(c,p,-w,y,w*2,6-y,"56321f" if cord or rail else "293639")
	_r(c,p,1-w,y+1,2*w-2,4-y,"aa6b3e" if cord or rail else "68757a")
	_r(c,p,1-w,y+2,1,2-y,"d99b57" if cord or rail else "bdc4bd")
	_r(c,p,-w,y,w*2,2,"f7d497" if cord or rail else "d6dbce")
	if cord:
		_r(c,p,-3,-5,6,3,"f6be53")
		_r(c,p,-1,-4,2,2,"c34d27")
		_r(c,p,1,0,2,3,"ffd771")
	elif rail:
		for dy in [-7,0]:_r(c,p,0,dy,1,2,"40271c")
	elif electric:
		_r(c,p,-4,-11,8,3,"2e474b")
		_r(c,p,-2,-10,4,1,"ecffff" if blink else "49c5d8")
		_r(c,p,-4,-6,8,7,"493426")
		_r(c,p,-3,-5,6,5,"ffd14a")
		_r(c,p,0,-5,2,1,"45312b")
		_r(c,p,-1,-4,2,3,"45312b")
		_r(c,p,-2,-1,2,1,"45312b")
		if night and blink:c.draw_circle(p+Vector2(0,-8),6,Color(0.36,0.89,0.96,0.17))
	else:
		_r(c,p,-4,-8,8,2,"485758")
		_r(c,p,-4,-8,6,1,"92a6a4")
		_r(c,p,-4,0,8,2,"485758")

static func _lamp(c,p:Vector2,t:float,night:bool)->void:
	if night:
		var shimmer:=0.01*sin(4*t)
		for n in 6:c.draw_circle(p+Vector2(0,-7),42-n*6,Color(1.0,0.76,0.25,0.05+0.012*n+shimmer))
	_r(c,p,-5,6,14,4,"402d21",0.25)
	_r(c,p,-4,4,8,4,"3e4141")
	_r(c,p,-3,5,6,2,"839087")
	_r(c,p,-2,-7,4,13,"364448")
	_r(c,p,-1,-6,1,11,"91a69a")
	_r(c,p,-5,-16,10,11,"344449")
	_r(c,p,-4,-15,8,8,"ffe189" if night else "d1ddcc")
	_r(c,p,-3,-14,3,6,"fffbd5" if night else "faffec")
	_r(c,p,-7,-17,14,3,"2e393c")
	_r(c,p,-5,-21,10,4,"203751")
	for i in 3:_r(c,p,-4+i*3,-20,2,2,"698fb0")
	_r(c,p,-5,-21,10,1,"99bace")
	if night:c.draw_circle(p+Vector2(0,-11),9,Color(1,0.91,0.55,0.2))

static func _bench(c,p:Vector2)->void:
	_r(c,p,-10,2,23,8,"482919",0.32)
	for x in [-10,6]:
		_r(c,p,x,1,4,7,"562e20")
		_r(c,p,x+1,3,2,4,"966039")
	_r(c,p,-11,-7,22,11,"583620")
	for i in 3:
		_r(c,p,-10,i*3-7,20,2,"bc7b48" if i==1 else "c38b52")
		_r(c,p,-10,i*3-7,20,1,"f0c07c")
		_r(c,p,6,i*3-6,3,1,"965932")
	_r(c,p,-11,2,22,1,"a3613b")
	_r(c,p,-9,-6,7,6,"924c39")
	_r(c,p,-8,-6,5,5,"cf6244")
	_r(c,p,-8,-5,5,1,"ffbd88")

static func _scarecrow(c,p:Vector2,t:float)->void:
	var flutter:=roundi(1.2*sin(t*4.3))
	_r(c,p,-5,6,12,3,"432a17",0.29)
	_r(c,p,-2,-15,4,23,"63361e")
	_r(c,p,-1,-13,2,20,"c3813d")
	_r(c,p,-11,-8,22,3,"57311e")
	_r(c,p,-10,-8,20,1,"d7a45b")
	for x in [-9,6]:
		_r(c,p,x,-9,4,6,"304b56")
		_r(c,p,x,-8,3,4,"648f92")
	_r(c,p,-6,-10,12,13,"263d45")
	_r(c,p,-5,-9,10,10,"367276")
	_r(c,p,-4,-7,2,7,"62a6a1")
	_r(c,p,2,-3,2,3,"deb36a")
	for x in [-5,-2,1,4]:_r(c,p,x,1,2,3+posmod(x,2),"e3ba69")
	_r(c,p,-6,-18,12,9,"54301c")
	_r(c,p,-5,-17,10,8,"e9bb75")
	_r(c,p,-4,-16,7,6,"ffd698")
	for x in [-3,2]:_r(c,p,x,-15,1,2,"40231b")
	_r(c,p,-2,-12,4,1,"a44332")
	_r(c,p,-7,-10,13,3,"a2362d")
	_r(c,p,-5,-10,8,1,"ff8955")
	_r(c,p,5,-10+flutter,5,2,"c84531")
	_r(c,p,9,-9+flutter*2,3,2,"f36f3e")
	_r(c,p,-9,-19,18,3,"804628")
	_r(c,p,-8,-19,16,2,"f1bd54")
	_r(c,p,-5,-22,10,3,"cb8a3d")
	_r(c,p,-4,-23,8,2,"ffdb7e")
	_r(c,p,-5,-20,10,1,"96422b")

static func _flowers(c,p:Vector2,t:float,k:int)->void:
	_r(c,p,-9,3,21,6,"664624",0.3)
	_r(c,p,-10,-4,20,11,"7c412e")
	_r(c,p,-9,-3,18,8,"583321")
	_r(c,p,-9,4,18,2,"c47143")
	_r(c,p,-10,3,20,1,"f6ab6c")
	for i in 4:
		var x:=i*5-8
		var y:=-6-(k+3*i)%5
		_r(c,p,x,y,1,2-y,"346636")
		_r(c,p,x-2,0,4,2,"518137")
		_r(c,p,x-3,-1,2,2,"a3c246")
		x+=roundi(sin(t*1.8+i+k))
		var color:String=["ec6176","faad3a","ffeabb","e785b5","ae95f4"][(i+k)%5]
		_r(c,p,x-2,y-1,5,3,color)
		_r(c,p,x-1,y-2,3,5,color)
		_r(c,p,x-1,y-1,2,2,"ffed66")
		_r(c,p,x-1,y-2,1,1,"fffbc8")
