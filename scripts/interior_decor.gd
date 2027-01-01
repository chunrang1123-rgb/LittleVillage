extends RefCounted
## Cutaway ground floors. The day, light and animation clock only affect
## rendering. Furniture and room walls share their anchors with RoomPlan.
const Art=preload("res://scripts/minhwa_art.gd")
const INK:=Color("3e2b30")
const GOLD:=Color("ffdb91")
const SHEETS:=["desks","interiors","homely","bapsang","cafe","porch_objects"]
const FLOORS:=["c79768","ddb78f","d3a265","bdada0","adc4c8","c3dfd9","d68a58","ac6f4a","c8834d","d59b64","cb8060","d7a06f","dfbf8f","b77f54","c8d6cb","dfa968","e7b46f"]
const SIGNS:=["민원","우편","수매","안전","민원","접수","포장","주문","주문","밥상","배달","찻집","계산","대여","계산","교실","놀이"]
const STEAM:=[18,20,22,23,37,39,49,50,53,58,66,68,72,74,81]

static func _rect(c,x:float,y:float,w:float,h:float,color:Color)->void:
	c.draw_rect(Rect2(x,y,w,h),color)

static func _poly(c,points:Array,color:Color)->void:
	c.draw_colored_polygon(PackedVector2Array(points),color)

static func _glow(c,point:Vector2,r:float)->void:
	for n in range(1,6):
		c.draw_circle(point,n*r/5,Color("ffe99e0b"))

static func _time(c)->float:
	return float(c.get_meta("room_time",Time.get_ticks_msec()*0.001))

static func _steam(c,x:int,y:int)->void:
	for k in 3:
		var a:=fposmod(_time(c)*0.54+k*0.333+x,1.0)
		var p:=Vector2(x+sin(a*7+k)*3,y-a*18)
		c.draw_circle(p,1.5+a*2.7,Color(1,0.98,0.84,0.48*(1-a)))

static func prop(c,id:int,x:int,y:int,w:int,foot:Vector2)->void:
	var shadow_y:=y-16 if id==2 else y-9 if id==4 else y-4
	var alpha:=0.40 if foot.y<y-4 and absf(foot.x-x)<w*0.45+7 and foot.y>y-w-12 else 1.0
	# Offset shadows ground the transparent painted sprites.
	for i in 2:
		c.draw_set_transform(Vector2(x-2+i*2,shadow_y),0,Vector2(1,0.21))
		c.draw_circle(Vector2.ZERO,w*(0.49-i*0.11),Color("39203535"))
	c.draw_set_transform(Vector2.ZERO)
	Art.sprite(c,SHEETS[id/16],id%16,Rect2(x-w/2,y-w,w,w),Color(1,1,1,alpha))
	if id in STEAM and alpha>0.9: _steam(c,x,y-roundi(w*0.66))

static func _rug(c,r:Rect2,tone:Color)->void:
	var edge:=tone.darkened(0.33)
	c.draw_rect(Rect2(r.position+Vector2(2,3),r.size),Color("40262847"))
	c.draw_rect(r,edge)
	c.draw_rect(r.grow(-1),tone)
	c.draw_rect(r.grow(-3),Color("f0c996"),false,1)
	c.draw_rect(r.grow(-6),edge,false,1)
	for y in [r.position.y+4,r.end.y-5]:
		for x in range(int(r.position.x)+8,int(r.end.x)-5,8):
			_rect(c,x,y,3,1,GOLD)
	for y in range(int(r.position.y)+9,int(r.end.y)-6,7):
		for x in [r.position.x+3,r.end.x-4]:
			_rect(c,x-1,y-1,3,3,edge)
			_rect(c,x,y,1,1,GOLD)
		_rect(c,r.position.x+8,y,r.size.x-16,1,Color("ffe4a512"))

static func _stitch(c,x:int,y:int,size:int,dye:Color)->void:
	var pts:=PackedVector2Array()
	for k in range(9):
		var point:Vector2=Vector2.RIGHT.rotated(k*PI/4)*(size if k%2==0 else size*0.55)
		pts.append((Vector2(x,y)+point*Vector2(1.25,0.80)).round())
	c.draw_polyline(pts,dye,1.0)
	_rect(c,x-1,y-1,3,3,dye)

static func _floor(c,site:int,board:Color,tiles:bool)->void:
	_rect(c,11,87,618,222,board.darkened(0.20))
	if tiles:
		for y in range(87,309,20):
			for x in range(11,629,28):
				var b:=board.lightened(0.022*posmod((x+2)*y,5))
				_rect(c,x,y,minf(27,629-x),minf(19,309-y),b)
				_rect(c,x,y,minf(27,629-x),1,b.lightened(0.2))
	else:
		# Staggered broad planks. The two halves of a joint share a sloped seam.
		for y in range(87,309,15):
			var end:=mini(y+14,309)
			var offset:=posmod(y*19+site*5,74)
			for x in range(11-offset,636,74):
				var a:=clampi(x,11,629)
				var b:=clampi(x+73,11,629)
				var l:=clampi(x-7,11,629)
				var r:=clampi(x+66,11,629)
				if r<=l or a>=b:
					_rect(c,l,y,maxi(b-l,1),end-y,board)
					continue
				var bias:=posmod(y*23+x*31+site,11)
				var color:=board.lightened(bias*0.012)
				_poly(c,[Vector2(a,y),Vector2(b,y),Vector2(r,end),Vector2(l,end)],color)
				_rect(c,a,y,b-a,1,Color("ffe8b34f"))
				if r-l>31:
					_rect(c,l+bias+6,y+3,13+bias,1,Color("fce1ae48"))
					if end-y>=12: _rect(c,r-27,y+10,12+bias,1,Color("81412425"))
	for i in 4:
		_rect(c,11,87,618,25-i*6,Color("371b3011"))
		_rect(c,11,87,16-i*4,221,Color("371b3014"))
		_rect(c,613+i*4,87,16-i*4,221,Color("371b3014"))

static func _window(c,x:int,night:bool,season:String,rain:bool)->void:
	_rect(c,x-27,44,54,37,INK)
	_rect(c,x-25,46,50,32,Color("344a72") if night else Color("9ab6bf") if rain else Color("a5dbd8"))
	var hillside:=Color("32445a") if night else Color("72999a")
	_poly(c,[Vector2(x-25,66),Vector2(x-13,57),Vector2(x+2,65),Vector2(x+12,54),Vector2(x+25,66),Vector2(x+25,78),Vector2(x-25,78)],hillside)
	var leaves:Color={"Winter":Color("eaf5f7"),"Spring":Color("ffbbbd"),"Autumn":Color("e68a4b")}.get(season,Color("81b34c"))
	for j in 9:
		var p:=Vector2(x-20+j*5,71+4*cos(j*0.55+x))
		c.draw_circle(p,5,(leaves.darkened(0.45) if night else leaves).lightened(0.08*(j%3)))
	if rain:
		for j in 9:
			var p:=Vector2(x-22+j*5,48+posmod(int(_time(c)*45)+j*11,23))
			c.draw_line(p,p+Vector2(-2,5),Color("ffffff88"),1)
	for u in [-17,-1,15]: _rect(c,x+u,45,2,34,INK)
	for v in [52,75]: _rect(c,x-25,v,50,2,INK)
	_rect(c,x-29,79,58,3,Color("84472f"))
	_rect(c,x-29,79,58,1,GOLD)
	if not night and not rain:
		for u in [-22,-6,10]:
			_poly(c,[Vector2(x+u,89),Vector2(x+u+13,89),Vector2(x+u-16,155),Vector2(x+u-29,155)],Color("fff5b82c"))

static func _awning(c,start:int,end:int,tone:Color,striped:bool)->void:
	# Sewn and scalloped market fabric or a dyed kitchen valance.
	_rect(c,start,36,end-start,8,INK)
	var count:=roundi((end-start)/15.0)
	for i in count:
		var a:=start+roundi(float(i)*(end-start)/count)
		var b:=start+roundi(float(i+1)*(end-start)/count)
		var dye:=Color("fff2cf") if striped and i%2 else tone.lightened(0.14)
		_rect(c,a,38,b-a,10,dye.darkened(0.22))
		_rect(c,a+1,39,b-a-2,10,dye)
		_rect(c,a+2,49,b-a-4,2,dye.darkened(0.16))
		_rect(c,a+2,46,b-a-4,1,Color("ffecab"))
		_rect(c,a+1,39,2,6,dye.lightened(0.27))

static func _lamp(c,x:int,y:int,tone:Color,night:bool)->void:
	_rect(c,x-1,36,2,y-36,INK)
	_glow(c,Vector2(x,y+9),24 if night else 16)
	_rect(c,x-6,y,12,17,INK)
	_rect(c,x-8,y+3,16,11,INK)
	_rect(c,x-7,y+4,14,9,tone.lightened(0.14))
	_rect(c,x-5,y+2,10,13,Color("ffb24f"))
	_rect(c,x-3,y+2,5,13,Color("fff2ad"))
	for z in [4,11]: _rect(c,x-7,y+z,14,1,Color("a3442477"))
	_rect(c,x-1,y+17,2,4,Color("a63828"))
	_rect(c,x-2,y+21,4,2,Color("c84126"))
	_glow(c,Vector2(x,y+8),11+sin(_time(c)*2.7+x))

static func _partition(c,x:int,rail:Color,tone:Color,tiles:bool,open:bool)->void:
	for pair in [[39,182],[243,308]]:
		var a:int=pair[0]
		var b:int=pair[1]
		var start:=a-15 if a>40 else a
		_rect(c,x-8,a,21,b-a,Color("48253942"))
		_rect(c,x-7,start,14,b-start,INK)
		_rect(c,x-6,start+1,12,b-start-3,rail)
		_rect(c,x-5,start+1,3,b-start-4,rail.lightened(0.31))
		_rect(c,x+3,start+1,2,b-start-3,rail.darkened(0.26))
		for y in range(start+6,b-10,10):
			_rect(c,x-5,y,10,1,rail.darkened(0.2))
			if not tiles: _rect(c,x-4,y+1,8,2,rail.lightened(0.14))
		for y in [start+14,b-7]:
			_rect(c,x-9,y-15,18,20,INK)
			_rect(c,x-7,y-13,14,16,rail)
			_rect(c,x-6,y-12,12,7,tone)
			_rect(c,x-7,y-4,14,2,GOLD)
			_rect(c,x-5,y-12,2,14,Color("ffffff4c"))
		if open:
			Art.sprite(c,"porch_objects",3,Rect2(x-14,b-40,28,29))
	_rect(c,x-5,188,10,42,Color("47242224"))
	for y in range(188,229,6): _rect(c,x-4,y,8,1,Color("ffeabf6d"))

static func room(c,site:int,left:int,right:int,tone:Color)->void:
	var tiles:=site in [3,4,5,14]
	var diner:=site>=6 and site<=11
	var board:=Color(FLOORS[site])
	var minute:=int(c._farm.minute_of_day)%1440
	var night:=minute>=1110 or minute<360
	var rain:bool=c._farm.weather_name() in ["Rain","Storm"]
	var wood:=Color("7d9e9c") if tiles else Color("98552f") if diner else Color("a16a41")
	var color:=tone.lerp(Color("994c38"),0.12)
	var wall:=Color("fff2da").lerp(tone,0.21)
	_rect(c,6,35,628,279,INK)
	_floor(c,site,board,tiles)
	_rect(c,11,39,618,50,wall)
	for x in range(11,629,13): _rect(c,x,39,1,49,wall.darkened(0.08))
	for y in [36,76,85,308]:
		_rect(c,8,y,624,5,INK)
		_rect(c,9,y+1,622,3,wood)
		_rect(c,9,y+1,622,1,wood.lightened(0.48))
	for x in [7,626]:
		_rect(c,x,36,7,275,wood)
		_rect(c,x+1,37,2,274,wood.lightened(0.45))
		for y in range(39,309,46): _rect(c,x-1,y,9,3,INK)
	for x in [46,left-37,263,376,right+37,594]: _window(c,x,night,c._farm.season_name(),rain)
	if diner or site in [2,12,14]:
		_awning(c,14,left-9,tone,site in [2,6,8,12,14])
		_awning(c,right+9,626,tone,site in [2,6,8,12,14])
	# Raised work zones, one dining rug, and a quiet strip of open floor.
	for side in [0,1]:
		var a:int=20 if side==0 else right+12
		var b:int=left-12 if side==0 else 620
		if diner or site in [2,13,15,16]:
			_rug(c,Rect2(a,102,b-a,61+(13 if side==1 else 0)),Color("985039") if side==0 else color)
			_rug(c,Rect2(a+6,248,b-a-12,47),Color("516e5b") if side==0 else Color("a4563d"))
		else:
			_rect(c,a,143,b-a,3,Color(tone,0.29))
			_rect(c,a,149,b-a,1,Color(tone,0.45))
	if tiles:
		for y in range(146,269,12): _rect(c,319,y,2,6,Color(tone,0.40))
	else:
		_rug(c,Rect2(275,124,90,60),color.lightened(0.06))
		for x in [297,320,343]:
			_stitch(c,x,154,12 if x==320 else 5,Color("ffdfa582"))
	if diner:
		# The clear cross aisle is lit by the service counter.
		c.draw_set_transform(Vector2(320,148),0,Vector2(1.0,0.67))
		for radius in range(26,116,15): c.draw_circle(Vector2.ZERO,radius,Color("ffda8208"))
		c.draw_set_transform(Vector2.ZERO)
	if night: _rect(c,11,88,618,220,Color("27153349"))
	for x in [left,right]:
		_partition(c,x,wood,tone,tiles,diner or site in [0,2,15])
	for x in [left+22,right-22]:
		if diner or site in [0,2,13,15,16]: _lamp(c,x,54 if site%2==0 else 59,tone,night)
		else:
			_rect(c,x-8,49,16,20,INK)
			_rect(c,x-7,50,14,18,Color("fff4dc"))
			if site==5:
				_rect(c,x-5,57,10,4,tone)
				_rect(c,x-2,54,4,10,tone)
			else:
				_rect(c,x-5,52,10,3,tone)
				for y in [58,61,64]: _rect(c,x-4,y,8 if y<64 else 5,1,tone)
	_rug(c,Rect2(284,272,72,42),tone)
	c.draw_polyline(PackedVector2Array([Vector2(314,299),Vector2(320,304),Vector2(326,299)]),GOLD,2)

static func counter(c,site:int,tone:Color)->void:
	var top:=Color("e2b47b") if site not in [3,4,5,14] else Color("edf3e8")
	_rect(c,254,115,134,22,Color("34202a41"))
	_rect(c,259,105,122,26,INK)
	_rect(c,261,107,118,21,Color("86432a"))
	for x in range(263,379,6):
		_rect(c,x,111,4,16,top.darkened(0.28))
		_rect(c,x,112,1,13,top.darkened(0.13))
	_rect(c,255,99,130,14,INK)
	_rect(c,257,100,126,11,top.darkened(0.32))
	_rect(c,257,100,126,8,top)
	_rect(c,257,107,126,1,Color("ffebba"))
	_rect(c,294,110,52,21,INK)
	_rect(c,295,111,50,19,tone)
	_rect(c,297,113,46,15,GOLD)
	_rect(c,298,114,44,13,tone)
	c.line(SIGNS[site],299,124,42,11,Color("fff4d0"),HORIZONTAL_ALIGNMENT_CENTER)
	if site in [6,7,8,9,10,11]:
		Art.sprite(c,"cafe" if site==11 else "bapsang",12 if site==11 else 10,Rect2(262,83,26,22))
		Art.sprite(c,"cafe" if site==11 else "bapsang",5 if site==11 else 9,Rect2(348,83,28,22))
		_steam(c,275,89)
	else:
		Art.sprite(c,"porch_objects" if site<6 else "bapsang",3,Rect2(263,78,25,27))
		_rect(c,348,88,23,15,INK)
		_rect(c,350,90,19,10,Color("617680"))
		_rect(c,355,103,10,2,INK)
