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
	var shadow_y:=y-16 if id==2 else y-11 if id in [4,42,37] else y-4
	var alpha:=0.40 if foot.y<y-4 and absf(foot.x-x)<w*0.45+7 and foot.y>y-w-12 else 1.0
	# Offset shadows ground the transparent painted sprites.
	for i in 2:
		c.draw_set_transform(Vector2(x-2+i*2,shadow_y),0,Vector2(1,0.21))
		c.draw_circle(Vector2.ZERO,w*(0.49-i*0.11),Color("39203535"))
	c.draw_set_transform(Vector2.ZERO)
	if id>=96:
		if id==98 and alpha<1.0:
			_plaque(c,x,y-18,w,"무인발급",Color(c.TINT[c.site]))
			return
		_fixture(c,id,x,y,w)
		return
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

static func room(c,site:int,left:int,right:int,tone:Color,home:=false)->void:
	var tiles:=(not home and site in [0,1,3,4,5,8,12,14]) or (home and site in [2,4,6])
	var diner:=not home and site>=6 and site<=11
	var board:=Color(FLOORS[site])
	if home:board=Color(["c98f4f","8d5c3e","b6b0a3","dba25b","f3e2bf","d29462","a0bbb4","b9774f","d5a571","dbaa6d","d2a679","a58b6c","bc7952"][site])
	var minute:=int(c._farm.minute_of_day)%1440
	var night:=minute>=1110 or minute<360
	var rain:bool=c._farm.weather_name() in ["Rain","Storm"]
	var wood:=Color("7d9e9c") if tiles else Color("98552f") if diner else Color("a16a41")
	var color:=tone.lerp(Color("994c38"),0.12)
	var wall:=Color("fff2da").lerp(tone,0.21)
	if home:wall=Color(["fff3ce","b18152","9fb7ad","dcad70","fffaf0","dca575","b9ddd3","c78469","ddba82","ebb986","f6f3db","b3a694","d78b73"][site])
	elif tiles:wall=Color("fffbf0").lerp(tone,0.11)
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
	if home:
		_home(c,site,left,right,wood,tone,tiles,night,rain,wall)
	elif site<6:
		_civic(c,site,tone,night,rain)
	else:
		var open_shop:=diner or site in [12,14]
		var mid:=clerk(site)
		for x in [48,201,440,592]:
			_window(c,x,night,c._farm.season_name(),rain)
		if open_shop:
			_awning(c,14,mid-103,tone,site in [2,6,8,12,14])
			_awning(c,mid+108,626,tone,site in [2,6,8,12,14])
		elif site in [15,16]:
			_rect(c,207,41,220,40,INK)
			_rect(c,209,43,216,36,Color("335d4b"))
			_rect(c,234,73,23,2,Color("fff6cc"))
			c.line("가  나  다",219,64,63,12,GOLD)
			c.line("1 + 1 = 2",354,66,66,12,Color.WHITE)
		else:
			_rect(c,15,77,610,6,tone)
		_zoning(c,site,tone)
		for side in 2:
			var x:=int([111 if mid>230 else 315,522 if mid<415 else 333][side])
			_plaque(c,x,54 if open_shop else 45,85,HEADERS[site][side],tone)
		for x in [mid-112,mid+111]:
			if diner:_lamp(c,x,48 if site%2==0 else 55,tone,night)
	if night: _rect(c,11,88,618,220,Color("27153342"))
	_rug(c,Rect2(284,272,72,42),tone)
	c.draw_polyline(PackedVector2Array([Vector2(314,299),Vector2(320,304),Vector2(326,299)]),GOLD,2)


static func _home(c,site:int,left:int,right:int,wood:Color,tone:Color,tiles:bool,night:bool,rain:bool,wall:Color)->void:
	if site in [7,11,12]:
		for j in 5:
			for x in range(13+(j%2)*13,608,27):
				_rect(c,x,42+8*j,24,7,wall.darkened(.06*(1+(x+j)%4)))
	var wide:=site in [2,4,6]
	if wide:
		for x in [46,106,242,301,360,463,522,581]:
			_window(c,x,night,c._farm.season_name(),rain)
		for x in [17,253,567]:
			_rect(c,x,41,8,40,Color("5294a0"))
			_rect(c,x+8,41,2,40,Color("afcbd0"))
	else:
		for x in [54,left-47,241,397,right+40,584]:
			_window(c,x,night,c._farm.season_name(),rain)
	for x in [left,right]:
		if divider(site,x==left):_partition(c,x,wood,tone,tiles,false)
	var start:=right+13
	var end:=609
	if site in [0,1,3,7,9,11,12]:
		# Warm oil-paper flooring with a dark timber threshold.
		_rect(c,start,91,end-start,213,INK)
		_rect(c,start+2,93,end-start-4,209,Color("ebbb77"))
		for y in range(93,295,39):
			for x in range(start+2,end-5,42):
				_rect(c,x,y,minf(end-x-2,41),minf(38,302-y),Color("fff0a8").darkened(.026*posmod(x*17+y,5)))
		_rug(c,Rect2(start+10,221,end-start-21,67),Color("a95b4c") if site%2 else Color("527c81"))
	if site in [1,2,3,5,6,7,9,11,12]:
		# Worn boards on familiar paths and faded plaster near the door.
		for n in 41:
			var tx:=178+posmod(n*47+site*5,229)
			var ty:=177+posmod(n*17+site*11,63)
			_rect(c,tx,ty,6+n%12,1,Color("f9e3bb40"))
			_rect(c,tx+3,ty+1,3+n%8,1,Color("834f363d"))
	if site in [0,3,5,8,10]:
		_rug(c,Rect2(29,229,left-48,65),Color("41685d") if site%2 else tone)
	if site in [0,3,7,9,10]:
		_lamp(c,265,46,tone,night)
		_lamp(c,375,46,tone,night)
	match site:
		1,8:
			for x in range(24,left-19,14):
				_rect(c,x,41,11,43,wood)
				_rect(c,x+1,42,3,40,wood.lightened(.2))
			for y in [50,63,77]: _rect(c,20,y,left-28,2,INK)
		2,6:
			# Floats over the fishing gear; a knotted net in the seaward house.
			var n:=2 if site==2 else 8
			var ox:=502 if site==2 else 63
			for j in n:
				var pos:=Vector2(ox+j*14,55+abs(j-n/2))
				c.draw_line(pos-Vector2(0,18),pos+Vector2(0,26),INK,1)
				c.draw_circle(pos,5,INK)
				c.draw_circle(pos,4,Color("d8503b") if j%2 else GOLD)
				if site==6 and j>0:
					for k in 3:
						var knot:=pos+Vector2(0,6*k+9)
						c.draw_line(knot,knot-Vector2(7,7),INK,1)
						c.draw_line(knot,knot+Vector2(7,-7),INK,1)
		4:
			for x in [38,92,146]:
				_rect(c,x,44,42,31,INK)
				_rect(c,x+1,45,40,29,Color.WHITE)
				_rect(c,x+3,47,36,25,Color("81bab9"))
				c.draw_circle(Vector2(x+9,55),5,Color("fffbcb"))
				_poly(c,[Vector2(x+3,72),Vector2(x+22,51),Vector2(x+39,72)],Color("40586d") if x!=92 else Color("8a6559"))
		12:
			# Patchwork blanket drying over the sewing bench.
			for j in 8:
				for k in 4:
					var shade:=Color(["a84946","f3c65c","477361","426d8d","e0c1a0"][posmod(j*2+k,5)])
					_rect(c,101+j*10,41+k*8,10,8,shade)
					_rect(c,101+j*10,41+k*8,9,1,shade.lightened(.22))
			_rect(c,96,39,90,3,INK)

static func craft(c,site:int,x:int,y:int)->void:
	# Small, household-specific objects on the same low wooden table.
	_rect(c,x-31,y-35,62,23,INK)
	_rect(c,x-30,y-34,60,20,Color("c98648"))
	_rect(c,x-28,y-31,56,13,Color("eab675"))
	if site==12:
		for j in 4:
			var hue:=Color(["c54f4c","45756c","f1c449","6382a1"][j])
			for k in 2:
				_rect(c,x-29+j*8,y-34+9*k,8,9,hue.lightened(k*.32))
		_rect(c,x-11,y-49,30,8,INK)
		_rect(c,x+11,y-45,9,21,INK)
		_rect(c,x-11,y-46,6,12,INK)
		_rect(c,x-9,y-37,1,10,INK)
		_rect(c,x+9,y-53,6,4,Color("b93c39"))
		_rect(c,x-8,y-48,23,1,GOLD)
		c.draw_circle(Vector2(x+19,y-44),7,INK)
		c.draw_circle(Vector2(x+19,y-44),4,Color("e2b874"))
		c.draw_circle(Vector2(x+19,y-44),2,INK)
	elif site==5:
		for j in 4:
			_rect(c,x-26+j*14,y-37,2,20,INK)
			_rect(c,x-25,y-34+j*4,47,1,Color("94603d"))
	elif site==8:
		_rect(c,x-29,y-32,59,7,Color("94603d"))
		_rect(c,x-27,y-31,55,4,Color("ffcd8c"))
		_rect(c,x-14,y-42,24,13,INK)
		_rect(c,x-12,y-41,20,10,Color("ac5341"))
		_rect(c,x-6,y-47,5,12,Color("384552"))
	else:
		for j in range(-20,25,11):
			_slip(c,x+j-5,y-31,Color("5a7a4c"))

static func divider(site:int,on_left:bool)->bool:
	return site in ([0,2,3,5,6,8,11] if on_left else [0,1,3,5,6,7,9,11,12])

# The position shared by the counter art, interaction target and pathfinding
# is the public edge of the desk, not the position of the clerk's feet.
# Coordinates are shared by the drawing, walking grid, mouse hit and E target.
# The central aisle always leads to the door even at an offset counter.
const STORE_DESKS:=[
	Rect2(100,122,152,34),Rect2(388,112,140,34),Rect2(198,136,150,34),
	Rect2(78,102,152,34),Rect2(401,120,164,34),Rect2(135,133,158,34),
	Rect2(244,99,162,34),Rect2(423,113,150,34),Rect2(99,109,150,34),
	Rect2(296,112,142,34),Rect2(334,138,136,34)
]
const CIVIC_DESKS:=[
	Rect2(66,115,214,35),Rect2(395,108,184,35),Rect2(218,96,192,35),
	Rect2(69,147,125,35),Rect2(417,130,164,35),Rect2(184,112,207,35)]
const CIVIC_STAFF:=[156,496,320,132,508,264]
const CIVIC_GLAZING:=[
	[43,315,378,595],[42,225,290,354],[52,186,451,588],
	[44,111,178,586],[46,272,336,400],[44,109,387,581]]

static func _call_number(c,x:int,minute:int)->void:
	_rect(c,x-33,43,66,25,INK)
	_rect(c,x-31,45,62,21,Color("20373c"))
	c.line("대기 "+str(1+(minute/7)%8)+"명",x-31,60,62,11,Color("8efee2"),HORIZONTAL_ALIGNMENT_CENTER)

static func _dial(c,x:int,m:int)->void:
	var mid:=Vector2(x,59)
	c.draw_circle(mid,17,INK)
	c.draw_circle(mid,15,Color("fff7dc"))
	for k in 12:
		c.draw_circle(mid+Vector2.UP.rotated(k*TAU/12)*12,1,INK)
	c.draw_line(mid,mid+Vector2.UP.rotated(m*TAU/720)*8,INK,2)
	c.draw_line(mid,mid+Vector2.UP.rotated(m*TAU/60)*11,INK,1)
	c.draw_circle(mid,2,Color("be4836"))

static func _civic(c,site:int,tone:Color,night:bool,rain:bool)->void:
	var minute:=int(c._farm.minute_of_day)
	var desk:Rect2=CIVIC_DESKS[site]
	var y:=int(desk.end.y)
	var a:=int(desk.position.x)
	var b:=int(desk.end.x)
	var x:=clerk(site)
	var trim:=tone.lightened(.13)
	_rect(c,14,72,612,11,tone)
	_rect(c,14,72,612,2,trim)
	_rect(c,a,87,b-a,y-89,Color(tone,.22))
	_rect(c,a+3,y-2,b-a-6,5,Color("351f3141"))
	for k in CIVIC_GLAZING[site]:
		_window(c,k,night,c._farm.season_name(),rain)
	match site:
		0:
			# Filing office. The blue floor stripe follows the left counter.
			_plaque(c,107,50,66,"민원 · 토지",tone)
			_call_number(c,231,minute)
			_dial(c,426,minute)
			_plaque(c,518,48,92,"문서 발급",tone)
			_mark(c,Vector2(319,267),Vector2(319,194),tone)
			_mark(c,Vector2(319,194),Vector2(x,194),tone)
			_mark(c,Vector2(x,194),Vector2(x,160),tone)
			for j in [189,233,277]:
				c.draw_polyline(PackedVector2Array([Vector2(j+5,189),Vector2(j,194),Vector2(j+5,199)]),Color("f8ebac"),2)
		1:
			# Airmail stripes and parcel weighing area.
			for k in range(16,613,16):
				_poly(c,[Vector2(k,78),Vector2(k+8,78),Vector2(k+13,83),Vector2(k+5,83)],[Color("fff7e6"),Color("7cbac7")][(k/16)%2])
			_plaque(c,142,47,92,"우편 분류",tone)
			_dial(c,408,minute)
			_plaque(c,553,46,76,"소포 접수",tone)
			for j in 4:
				_rect(c,454,155+16*j,84,2,Color("9f5e47a0"))
				_rect(c,455,157+16*j,83,1,Color("fff8c885"))
		2:
			# Grain counter under an awning with bundles at each end.
			_awning(c,14,228,tone,true)
			_awning(c,394,626,tone,true)
			_plaque(c,117,54,73,"육묘장",tone)
			_plaque(c,517,54,75,"수매장",tone)
			for beam in [236,390]:
				_rect(c,beam,38,9,49,INK)
				_rect(c,beam+2,39,5,47,Color("965534"))
				_rect(c,beam+2,39,1,47,Color("e3ad69"))
			_rug(c,Rect2(244,140,150,59),Color("9d693f"))
			for j in [259,378]:_stitch(c,j,166,9,Color("fbe8948a"))
		3:
			# Roll-up turnout door with a visibly unobstructed exit lane.
			_rect(c,211,36,195,54,INK)
			for j in 7:
				_rect(c,215,39+7*j,187,6,Color("807f7d"))
				_rect(c,215,39+7*j,187,2,Color("bebfb9"))
			_rect(c,214,81,189,5,Color("d9492d"))
			_plaque(c,309,49,105,"출동 전용",tone)
			_plaque(c,494,51,106,"방화복 · 장비",tone)
			_rect(c,226,90,166,213,Color("493f4845"))
			for j in [210,398]:
				for v in range(90,299,11):
					_rect(c,j,v,10,11,INK)
					for k in 10:_rect(c,j+k,v+5-k/2,1,6,GOLD)
			for v in [126,168,210,252]:
				c.draw_polyline(PackedVector2Array([Vector2(291,v-8),Vector2(309,v),Vector2(327,v-8)]),Color("fff3b796"),5)
		4:
			_plaque(c,183,48,104,"교통안전 체험",tone)
			_plaque(c,518,46,111,"생활안전 상담",tone)
			# The practice crossing lives next to the signal simulator.
			_rect(c,21,180,206,87,Color("4b575f"))
			_rect(c,22,181,204,85,Color("626e74"))
			for j in range(27,213,28):_rect(c,j,222,14,3,GOLD)
			for j in range(185,263,10):_rect(c,106,j,39,6,Color("fff6df"))
			for j in [183,261]:_rect(c,24,j,200,2,Color("fff6df"))
		5:
			_plaque(c,176,45,70,"외래",tone)
			_call_number(c,318,minute)
			_plaque(c,491,47,72,"진료실",tone)
			_rect(c,427,88,197,92,Color("c5eddf"))
			_rect(c,425,68,13,111,INK)
			for k in 5:_rect(c,426+k*2,69,2,109,Color("6fc4ab").lightened((k%2)*.33))
			for v in range(83,170,14):_rect(c,426,v,10,2,Color("e1fff8"))
			for j in [154,184,214,244]:
				_rect(c,368,j,5,18,Color("3f9a93"))
			_mark(c,Vector2(373,210),Vector2(520,210),Color("408986"))
			c.draw_polyline(PackedVector2Array([Vector2(516,205),Vector2(523,210),Vector2(516,215)]),tone,3)
			_rect(c,48,224,136,3,Color("96c7ba"))

static func _monitor(c,x:int,y:int)->void:
	_rect(c,x-2,y-7,4,7,INK)
	_rect(c,x-10,y-2,20,3,INK)
	_rect(c,x-13,y-20,26,16,INK)
	_rect(c,x-11,y-18,22,12,Color("536572"))
	_rect(c,x-8,y-15,16,1,Color("819ba3"))
	_rect(c,x+7,y-8,2,1,Color("84efaa"))

static func _civic_counter(c,site:int,tone:Color)->void:
	var desk:Rect2=CIVIC_DESKS[site]
	var a:=int(desk.position.x)
	var b:=int(desk.end.x)
	var x:=clerk(site)
	var y:=int(desk.end.y)
	var top:Color=[Color("d9ddd3"),Color("f1e2c6"),Color("d69a54"),Color("839193"),Color("b2c2d0"),Color("f2f7ee")][site]
	var mid:=int(desk.get_center().x)
	_bench(c,mid,y,b-a,top)
	_rect(c,a+4,y-4,b-a-8,2,tone)
	match site:
		0:
			_monitor(c,x-38,y-25)
			_slip(c,x+22,y-27,tone)
			_plaque(c,x,y-19,55,"민원",tone)
			_plaque(c,b-37,y-19,58,"토지",tone)
			_rect(c,b-74,y-44,3,27,INK)
			_rect(c,b-73,y-43,2,24,Color("97bab6"))
			_monitor(c,b-36,y-25)
		1:
			_rect(c,a+3,y-15,b-a-6,11,tone)
			_monitor(c,x+36,y-24)
			_rect(c,a+9,y-27,44,7,INK)
			_rect(c,a+10,y-26,42,3,Color("a8bbc7"))
			_rect(c,a+15,y-44,31,17,INK)
			_rect(c,a+16,y-43,29,15,Color("c3824c"))
			_rect(c,a+27,y-43,6,15,Color("f3cc84"))
			_slip(c,x-43,y-28,tone)
			_plaque(c,x,y-19,48,"우편",tone)
		2:
			Art.sprite(c,"interiors",8,Rect2(a+8,y-54,38,35))
			_slip(c,x+22,y-26,tone)
			_rect(c,b-29,y-42,17,22,INK)
			_rect(c,b-27,y-40,13,17,Color("daedac"))
			_rect(c,b-24,y-35,7,2,tone)
			_plaque(c,x,y-19,69,"영농 상담",tone)
		3:
			_monitor(c,a+20,y-23)
			_rect(c,b-22,y-54,2,23,INK)
			_rect(c,b-25,y-41,13,19,INK)
			_rect(c,b-23,y-38,9,5,Color("90ab91"))
			for i in 3:_rect(c,b-23,y-31+i*3,9,1,Color("879394"))
			_plaque(c,x,y-19,64,"안전 점검",tone)
		4:
			_rect(c,a+5,y-15,b-a-10,10,tone)
			_monitor(c,x-48,y-25)
			_slip(c,x+24,y-26,tone)
			_plaque(c,x,y-19,65,"민원 상담",tone)
		5:
			_monitor(c,x-40,y-25)
			_slip(c,x+24,y-27,tone)
			_rect(c,b-35,y-43,9,24,tone)
			_rect(c,b-42,y-36,23,9,tone)
			_plaque(c,x,y-19,55,"접수",tone)
			_plaque(c,x+61,y-19,52,"수납",tone)

static func counter(c,site:int,tone:Color,left:int,right:int)->void:
	if site<6:
		_civic_counter(c,site,tone)
		return
	var top:=Color("edf3e8") if site==14 else Color("e2b47b")
	var mid:=clerk(site)
	var width:=right-left
	c.draw_set_transform(Vector2(0,STORE_DESKS[site-6].position.y-99))
	_bench(c,(left+right)/2,133,width,top)
	_plaque(c,mid,114,57,SIGNS[site],tone)
	if site in [6,7,8,9,10,11]:
		Art.sprite(c,"cafe" if site==11 else "bapsang",12 if site==11 else 10,Rect2(mid-45,83,26,22))
		Art.sprite(c,"cafe" if site==11 else "bapsang",5 if site==11 else 9,Rect2(mid+28,83,28,22))
		_steam(c,mid-32,90)
		if site in [8,11]: Art.sprite(c,"interiors",0,Rect2(right-49,70,45,42))
		if site in [9,10,7]: Art.sprite(c,"bapsang",11,Rect2(left+8,79,36,31))
	elif site in [15,16]:
		_slip(c,mid+30,99,tone)
		Art.sprite(c,"porch_objects",3,Rect2(left+5,81,31,31))
	else:
		_monitor(c,mid-32,107)
		_slip(c,mid+21,100,tone)
	c.draw_set_transform(Vector2.ZERO)

# Fixtures have the same anchors and feet as atlas props.
static func _plaque(c,x:int,y:int,width:int,caption:String,hue:Color)->void:
	_rect(c,x-width/2-1,y-1,width+2,17,INK)
	_rect(c,x-width/2,y,width,15,hue.darkened(.25))
	_rect(c,x-width/2+1,y+1,width-2,12,hue)
	c.line(caption,x-width/2+1,y+11,width-2,10,Color("fff5d8"),HORIZONTAL_ALIGNMENT_CENTER)

static func _bench(c,x:int,y:int,w:int,top:Color)->void:
	var a:=x-w/2
	_rect(c,a+2,y-24,w-4,23,INK)
	_rect(c,a+4,y-19,w-8,16,top.darkened(.33))
	for j in range(a+7,a+w-6,7):
		_rect(c,j,y-16,1,13,top.darkened(.51))
		_rect(c,j+1,y-16,1,13,top.darkened(.19))
	_rect(c,a,y-32,w,18,INK)
	_rect(c,a+1,y-31,w-2,16,top.darkened(.30))
	_rect(c,a+1,y-31,w-2,13,top)
	_rect(c,a+1,y-19,w-2,1,top.lightened(.5))

static func _slip(c,x:int,y:int,stamp:Color)->void:
	_rect(c,x,y,17,13,Color("88634b"))
	_rect(c,x,y-1,16,11,Color("fff6de"))
	_rect(c,x+2,y,11,2,stamp)
	for dy in [4,6,8]: _rect(c,x+2,y+dy,10,1,Color("b5ada2"))
	_rect(c,x+12,y+6,3,3,Color("bb4a31"))

static func _fixture(c,id:int,x:int,y:int,w:int)->void:
	var a:=x-w/2
	var hue:=Color(c.TINT[c.site])
	var brass:=Color("d69842")
	var top:=Color("db9d55")
	match id:
		96,97:
			_bench(c,x,y,w,Color("f1ce91") if id==96 else Color("d6e2dc"))
			_slip(c,a+7,y-30,hue)
			_slip(c,x,y-29,Color("b3453c"))
			_rect(c,x+w/2-16,y-33,11,9,INK)
			_rect(c,x+w/2-15,y-32,9,7,brass)
			for n in 3: _rect(c,x+w/2-14+3*n,y-38+n,1,7,hue)
			if id==97:_plaque(c,x,y-17,61,"서류 작성",hue)
		98:
			_rect(c,a+5,y-70,w-10,68,INK)
			_rect(c,a+6,y-69,w-12,65,Color("dbe2de"))
			_rect(c,a+8,y-62,w-16,29,hue)
			_rect(c,a+10,y-60,w-20,25,Color("c4f4f5"))
			for i in 2:
				for j in 2:_rect(c,a+12+i*15,y-57+j*10,12,8,Color("21868c") if i else hue)
			_rect(c,a+2,y-32,w-4,8,INK)
			_rect(c,a+3,y-31,w-6,5,Color("87949a"))
			_rect(c,a+12,y-22,w-24,3,INK)
			_rect(c,a+15,y-20,w-30,10,Color("fffbda"))
			_plaque(c,x,y-79,w,"무인발급",hue)
		99:
			_bench(c,x,y,w,top)
			_rect(c,a+9,y-50,36,23,INK)
			_rect(c,a+10,y-49,34,21,Color("bd7244"))
			_rect(c,a+10,y-49,34,7,Color("e6aa60"))
			_rect(c,a+23,y-49,7,21,Color("fae0a8"))
			_rect(c,a+32,y-38,9,6,Color("fffae8"))
			_slip(c,x+3,y-31,Color("ce4f36"))
			for i in 3:
				_rect(c,x+w/2-29,y-35-i*4,24,5,INK)
				_rect(c,x+w/2-28,y-34-i*4,22,3,brass)
			_plaque(c,x,y-17,62,"소포 포장" if c.site==1 else "포장대",hue)
		100:
			for z in [a+17,a+w-17]:
				_rect(c,z-14,y-5,29,5,INK)
				for k in 4:
					_rect(c,z-3-k*2,y-27+k*6,k*4+7,6,Color("f9e3b9") if k==1 else Color("dc5a33"))
		101:
			_rect(c,x-1,y-62,3,58,INK)
			_rect(c,x-13,y-8,27,4,INK)
			_rect(c,x-4,y-61,18,3,INK)
			_rect(c,x+4,y-57,11,22,INK)
			_rect(c,x+5,y-56,9,20,Color("f2ffff"))
			_rect(c,x+5,y-46,9,9,Color("7fbfbe"))
			c.draw_polyline(PackedVector2Array([Vector2(x+9,y-35),Vector2(x+9,y-16),Vector2(x+19,y-14),Vector2(x+29,y-22)]),Color("3d7773"),2)
		102,104:
			_bench(c,x,y,w,top if id==102 else Color("c4c9bf"))
			for j in range(a+8,a+w-28,36):
				var n:=posmod(j/36,4)
				if id==104:Art.sprite(c,"bapsang",8+n,Rect2(j,y-51,33,30))
				elif c.site in [11,14]: Art.sprite(c,"cafe",[1,5,7,4][n],Rect2(j,y-49,28,27))
				else:Art.sprite(c,"bapsang",[10,9,14,13][n],Rect2(j,y-46,27,24))
			if id==104:_plaque(c,x,y-17,72,"반찬 셀프",hue)
		103:
			for d in [-10,7]:_rect(c,x+d,y-19,4,18,INK)
			_rect(c,a+3,y-23,w-6,10,INK)
			_rect(c,a+4,y-22,w-8,8,Color("b64331") if c.site==8 else Color("925e33"))
			_rect(c,a+5,y-22,w-10,3,Color("ff9965") if c.site==8 else Color("ebbc74"))
		105,106:
			_bench(c,x,y,w,Color("f6c07b") if id==106 else Color("cad7ce"))
			for j in range(a+3,a+w-29,32):
				Art.sprite(c,"interiors",8 if id==106 else 11,Rect2(j,y-55,32,34))
				_rect(c,j+7,y-22,19,6,Color("fff2c8"))
				_rect(c,j+9,y-21,6,2,INK)
				_rect(c,j+19,y-21,4,2,hue)
			if id==106:
				var name:="복례네" if x<150 else "도래골"
				var label:="%s  %d일 출하"%[name,c._farm.season_day()]
				_plaque(c,x,y-17,w-13,label,hue)
		107:
			for j in range(a+5,a+w-7,12):
				var h:=34+posmod(j*7,29)
				_rect(c,j,y-h,11,h,INK)
				_rect(c,j+1,y-h+1,9,h-2,top.lightened((j%4)*.13))
				_rect(c,j+4,y-h+4,2,h-6,brass)
			for k in [9,24]:_rect(c,a,y-k,w,4,INK)

		108:
			_rect(c,x-2,y-62,4,52,INK)
			_rect(c,x-24,y-69,48,18,INK)
			c.line("kg",x-19,y-57,39,10,Color("acfd9f"),HORIZONTAL_ALIGNMENT_RIGHT)
			c.line("20",x-19,y-57,21,10,Color("acfd9f"),HORIZONTAL_ALIGNMENT_LEFT)
			_rect(c,a,y-14,w,14,INK)
			_rect(c,a+2,y-13,w-4,5,Color("9daeb5"))
			_rect(c,a+3,y-8,w-6,6,Color("556773"))
			Art.sprite(c,"desks",15,Rect2(x-24,y-54,48,45))

const HEADERS:=[
	["서류 작성","문서 발급"],["우편 분류","소포 접수"],["모종 판매","벼 수매"],["방화복","구조 장비"],["분실물","교통안전"],["외래 대기","진료실"],
	["튀김 주방","포장 주문"],["오늘의 안주","창가 자리"],["어묵 한 꼬치","포장마차"],["묵은지 찌개","온돌방"],["면 뽑는 곳","배달 주문"],["원두 볶는 날","동네 책장"],
	["우리 고장 채소","냉장 식품"],["수리 접수","목재 절단"],["시원한 음료","과자와 간식"],["자연 관찰","학급 문고"],["소꿉놀이","미술 놀이"]]

static func clerk(site:int)->int:
	if site<6:return CIVIC_STAFF[site]
	return int(STORE_DESKS[site-6].get_center().x)

static func _mark(c,p:Vector2,q:Vector2,ink:Color)->void:
	c.draw_line(p,q,ink,3)
	var side:=(q-p).normalized().orthogonal()*3
	c.draw_line(p+side,q+side,ink.lightened(.36),1)

static func _zoning(c,site:int,tone:Color)->void:
	if site in [12,14]:
		var till:=clerk(site)
		for x in [till-34,till+34]:
			for y in range(150,242,24): _rect(c,x,y,2,15,Color(tone,.6))
		for y in [152,183,214]:_rect(c,till-26,y,53,2,Color(tone,.6))
	elif site==9:
		_rug(c,Rect2(364,95,254,204),Color("b0613f"))
		for j in range(3):
			for i in range(2):
				_stitch(c,423+i*119,128+j*65,21,Color("f4cb9268"))
	elif site==16:
		for j in range(4):
			for i in range(5):
				var dye:=Color(["95bc91","f6c075","be9391","8dbbbc"][posmod(i+j*3,4)])
				_rect(c,23+i*47,144+j*37,46,36,dye)
				_stitch(c,46+i*47,162+j*37,10,dye.lightened(.35))
	elif site==15:
		_rect(c,30,91,580,77,Color("6b423443"))
		_rect(c,30,168,580,4,INK)
		_rect(c,30,168,580,2,GOLD)
	elif site in [7,8,11]:
		_rug(c,Rect2(370 if site==8 else 26,226,240,71),tone)
	else:
		_rug(c,Rect2(clerk(site)-48,STORE_DESKS[site-6].end.y-8,96,56),tone)
		_stitch(c,clerk(site),int(STORE_DESKS[site-6].end.y+22),14,Color("ffdd9188"))
