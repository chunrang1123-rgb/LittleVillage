extends RefCounted
## Original overland paintings. Shapes and animation are sampled in world space.
const Art := preload("res://scripts/minhwa_art.gd")

static func paint(c,view:Rect2,daytime:bool)->void:
	var snow:bool = c._farm.season_name()=="Winter"
	if c.id=="backmountain":
		if view.intersects(Rect2(24,53,600,300)): _foot(c,daytime,snow)
		if view.intersects(Rect2(248,485,372,370)): _temple(c,daytime,snow)
		if view.intersects(Rect2(1130,708,177,145)): _grave(c,snow)
		if view.intersects(Rect2(946,79,362,105)) and daytime:
			# A flower walk below the hillside, away from the forage anchors.
			var x:=1168+roundi(29*sin(c._clock*0.32))
			_person(c,9,x,150+13*sin(c._clock*0.32),2)
			if c._farm.weather_name()=="Rain":
				var y:=119+roundi(13*sin(c._clock*0.32))
				_poly(c,[x-19,y,x-11,y-10,x,y-13,x+12,y-10,x+19,y],"#a9422c")
				_line(c,x-19,y,x+19,y,"#f4c67b",2)
			else:
				Art.sprite(c,"market_life",1,Rect2(x+6,132+13*sin(c._clock*0.32),13,13))
	elif c.id=="range":
		if view.intersects(Rect2(24,53,600,254)): _pass(c,daytime,snow)
		if view.intersects(Rect2(1428,53,417,210)): _summit(c,snow)

static func _sign(c,x:float,y:float,label:String,w:float,ink:String="#603e2b",font:=10)->void:
	c._box(Rect2(x-w/2-1,y-1,w+2,font+6),"#d3a360","#402a29")
	c._r(Rect2(x-w/2,y,w,font+4),ink)
	c._t(label,Vector2(x-w/2,y+font+1),w,font,Color("#fff5d6"),HORIZONTAL_ALIGNMENT_CENTER)

static func _line(c,x:float,y:float,x1:float,y1:float,hue:String,thick:=1.0)->void:
	c.draw_line(Vector2(x,y),Vector2(x1,y1),Color(hue),thick)

static func _poly(c,path:Array,hue:String)->void:
	var arr:=PackedVector2Array()
	for i in range(0,path.size(),2):arr.append(Vector2(path[i],path[i+1]))
	c.draw_colored_polygon(arr,Color(hue))

static func _person(c,i:int,x:float,y:float,travel:float=0.0)->void:
	var phase:float=c._clock*0.65+i
	var foot:=Vector2(roundf(x+sin(phase)*travel),y)
	var height:=35+roundf(sin(phase*9.0)*absf(cos(phase))) if travel>0 else 35+roundf(sin(phase*3.0))
	c._ellipse_shadow(foot,26,7)
	Art.sprite(c,"neighbors",i,Rect2(foot.x-15,y-height,30,height),Color.WHITE,true,cos(phase)<0 if travel>0 else c.avatar.x<foot.x)

static func _tree(c,x:float,y:float,h:float,kind:int=4)->void:
	var tint:Color=c._season_tint(4)
	if kind==5 and c._farm.season_name()=="Autumn":tint=Color("#f7c765")
	c._ellipse_shadow(Vector2(x,y),h*0.78,h*0.19)
	c._object(kind,Vector2(x,y),Vector2(h*0.99,h),tint)

static func _steam(c,x:float,y:float)->void:
	for j in 6:
		var f:=fposmod(c._clock*0.44+j/6.0,1)
		c.draw_circle(Vector2(x+3*sin(f*7.0+j),y-25*f),2+f*3,Color(1,0.97,0.8,(1-f)*0.65))

static func _foot(c,day:bool,snow:bool)->void:
	# Cross-trail at the old bus turnaround. Red and green market awnings on
	# one side, a protected stand of pines and a shaded map on the other.
	c.scenery._ribbon(c,[30,51,193,115,187,201,184,278,189],36,1,Color("#eddcb9cb"))
	for b in [Rect2(48,79,199,87),Rect2(400,77,194,90),Rect2(47,212,141,66),Rect2(454,224,121,59)]:
		c._brush(4,b,6,b.position.x*0.02,c._season_tint(4),109)
	for p in [[72,120,77],[130,114,67],[194,116,74],[236,135,65],[68,270,69],[176,261,51]]:
		_tree(c,p[0],p[1],p[2],5)
	_store(c,100,163,"산채비빔밥","#b84d3a",day,snow)
	_store(c,182,148,"더덕 · 산나물","#387564",day,snow)
	if day:
		_person(c,7,177,161)
		for i in 3:
			Art.sprite(c,"market_life",[3,7,6][i],Rect2(142+21*i,148+int(i%2)*4,22,20))
		_person(c,8,133,165)
		# Enamel soup pot with a steaming lid and a hand-painted menu.
		c._box(Rect2(61,150,26,10),"#363036","#251e1d")
		c._box(Rect2(60,144,28,7),"#7b8481","#42332d")
		c._r(Rect2(69,141,9,3),"#322821")
		c._r(Rect2(62,145,22,1),"#b1cbd0")
		_steam(c,76,144)
		_person(c,6,66,192,24)
		c._object(15,Vector2(53,166),Vector2(24,26))
	c._object(2,Vector2(112,278),Vector2(112,71))
	_sign(c,111,226,"등산용품",57,"#2f454c")
	for j in 5:
		_line(c,130+j*5,270,135+j*5,245,"#5b3b27",2)
		_line(c,135+j*5,245,136+j*5,238,"#ce6126" if j%2 else "#efe39e",3)
	if day: _person(c,3,76,276,6)
	for p in [[430,135,103],[490,130,107],[557,140,99],[450,166,104],[551,167,94]]:
		_tree(c,p[0],p[1],p[2])
	c._object(7,Vector2(504,167),Vector2(76,59))
	_sign(c,510,124,"황장금표",51,"#4c5045")
	for i in range(5):
		c._r(Rect2(499+i*3,144+i%2,2,5),"#534537")
	c._object(10,Vector2(522,277),Vector2(114,78))
	_sign(c,522,230,"탐방 안내소",77,"#326050")
	c._box(Rect2(475,251,27,23),"#efe2ae","#704734")
	_line(c,481,268,488,257,"#38725f",3)
	_line(c,488,257,497,266,"#38725f",3)
	if day:
		_person(c,4,535,278,14)
		if c._farm._season_index() in [0,2]:
			c._r(Rect2(486,219,2,21),"#4e3925")
			for i in 12:
				c._r(Rect2(488+2*i,220+roundi(1.6*sin(c._clock*3+i*0.3)),2,10),"#e4682a" if i%2 else "#df5524")
	c._r(Rect2(357,301,4,35),"#76462e")
	_sign(c,360,300,"↓ 솔등사",56,"#435d38")
	_sign(c,360,316,"깊은 산 →",56,"#72513c")

static func _store(c,x:int,y:int,label:String,color:String,day:bool,snow:bool)->void:
	c._ellipse_shadow(Vector2(x,y),103,18)
	c._box(Rect2(x-40,y-58,80,57),"#b68454","#4f3a2d")
	for i in 10:
		c._r(Rect2(x-39,y-56+5*i,77,1),"#955d3e")
		for j in 3:c._r(Rect2(x-37+(13*i+j*31)%70,y-55+5*i,5,1),"#c6885c")
	c._r(Rect2(x-31,y-33,63,30),"#5a3730" if day else "#73614d")
	if day:
		c._r(Rect2(x-29,y-18,60,6),"#a3633e")
		for j in 4:
			c._box(Rect2(x-28+j*12,y-23,10,6),"#f9cb79","#795136")
	else:
		for i in 6:c._r(Rect2(x-30,y-31+i*5,61,1),"#4d4943")
	for j in 3:c._r(Rect2(x-35+j*34,y-35,4,35),"#633728")
	_poly(c,[x-42,y-62,x+42,y-62,x+46,y-39,x-46,y-39],"#e9d8b5" if not snow else "#e2ebeb")
	for j in 11:
		var a:=x-44+j*8
		if j%2==0:
			_poly(c,[a+1,y-60,a+8,y-60,a+9,y-37,a,y-37],color)
		c._r(Rect2(a,y-39,8,5+j%2),color if j%2==0 else "#f4dfae")
	_line(c,x-45,y-62,x+45,y-62,"#6c4a3a",3)
	_sign(c,x,y-56,label,78,color,11)
	for dx in [-37,33]:
		c._box(Rect2(x+dx,y-29,7,15),"#ef8b45" if day else "#885547","#632e2a")

# Curved slate eaves with a decorated green beam, tile ribs and painted brackets.
static func _roof(c,x:int,y:int,r:int,h:int,snow:bool)->void:
	var top:=y-h
	var side:=r*0.57
	c._r(Rect2(x-r+9,y-6,r*2-18,13),"#673924")
	c._r(Rect2(x-r+9,y-1,r*2-18,5),"#2f6051")
	for i in range(14,r*2-9,10):
		c._r(Rect2(x-r+i,y-1,4,7),"#c16b40")
		c._r(Rect2(x-r+i,y-1,4,3),"#f4c56a")
		c._r(Rect2(x-r+i+4,y,4,2),"#71c9a3")
	_poly(c,[x-side,top,x+side,top,x+r,y-11,x+r-2,y-6,x+r*0.6,y,x-r*0.6,y,x-r+2,y-6,x-r,y-11],"#314353")
	for i in range(-r,r+1,4):
		var f:=float(i)/r
		var hem:=y-rounded_hang(f)
		_line(c,x+i*0.57,top,x+i,hem,"#dce6e6" if snow else "#617883",2.5)
		for row in range(1,4):
			var start:=Vector2(x+i*0.57,top).lerp(Vector2(x+i,hem),row/4.0)
			c.draw_line(start,start+Vector2(3,0),Color("#273d4a"),1.1)
			c.draw_line(start+Vector2(0,1),start+Vector2(2,1),Color("#819294"),1)
		_line(c,x+i,hem,x+i+3,hem,"#182e38",3)
		c.draw_circle(Vector2(x+i,hem),1,Color("#d4c08b"))
	_line(c,x-side,top,x+side,top,"#23343f",6)
	_line(c,x-side,top-3,x+side,top-3,"#eff5ea" if snow else "#809092",2)
	for d in [-1,1]:
		_line(c,x+d*side,top-3,x+d*r,y-10,"#172c34",5)
		_line(c,x+d*side,top-5,x+d*r,y-12,"#f2fafa" if snow else "#899892",2)
		for at in [Vector2(x+d*side,top),Vector2(x+d*r,y-10)]:
			_line(c,at.x,at.y,at.x+d*4,at.y-8,"#293847",5)
			_line(c,at.x-2,at.y-3,at.x+d*3,at.y-9,"#acac96",2)

static func rounded_hang(f:float) -> int:
	return roundi(8*f*f*f*f)

static func _steps(c,x:int,y:int,width:int,n:int)->void:
	for i in n:
		c._box(Rect2(x-width*0.5-i,y+i*4,width+i*2,5),"#beb79f","#706e66")
		c._r(Rect2(x-width*0.5-i,y+i*4,width+i*2,1),"#ede1bb")
		c._r(Rect2(x+i%2*7,y+i*4,1,4),"#878171")

static func _temple(c,day:bool,snow:bool)->void:
	# Terrace, worn gravel and smaller setts down its centre. Brush paths
	# use world coordinates so grass does not show through past screen one.
	c.scenery._ribbon(c,[140,274,638,369,646,482,642,551,640],144,5,Color("#dfd1b7ad"))
	c.scenery._ribbon(c,[124,282,640,362,645,482,643,554,642],125,1,Color("#f7e6c4") if not snow else Color("#d2dcdf"))
	c.scenery._ribbon(c,[27,382,696,441,703,495,704,542,700],32,1,Color("#ead9ba") if not snow else Color("#d2dcdf"))
	for k in 15:
		var x:=466+posmod(k*19,6)
		var y:=630+k*5
		c._box(Rect2(x,y,24,6),"#bbb098","#958465")
		c._r(Rect2(x+1,y+1,20,1),"#d5c9ac")
		c._r(Rect2(x+4+k%3*5,y,1,5),"#857962")
	for x in [277,554]:
		for i in 7:
			var y:=637+i*8
			_poly(c,[x,y+4,x+9,y-1,x+21,y,x+21,y+7,x+12,y+10,x+1,y+9],"#665c53")
			_poly(c,[x+1,y+1,x+9,y-2,x+22,y,x+18,y+3,x+9,y+4],"#a79e89")
		c._object(12,Vector2(x+5,681),Vector2(36,23))
	for p in [[288,596,85],[366,571,86],[428,575,81],[555,591,91],[555,817,86],[471,830,81]]:
		_tree(c,p[0],p[1],p[2],5 if p[0] in [366,555] else 4)
	# Bell pavilion and the prayer hall share a granite platform.
	for x in [320,482]:
		var r:=46 if x==320 else 65
		c._ellipse_shadow(Vector2(x,619),r*2+12,26)
		for j in 3:
			c._box(Rect2(x-r,607+j*5,2*r,7),"#aba899","#6b6658")
			for k in range(3+j%2*9,2*r,19): c._r(Rect2(x-r+k,608+j*5,1,5),"#716e66")
		_steps(c,x,609,41,6)
		c._r(Rect2(x-r,604,r*2,5),"#7d3828")
		if x==482:
			c._r(Rect2(426,558,112,46),"#67402a")
			for a in [430,452,487,510]:
				c._box(Rect2(a,561,19,42),"#ccac70","#965130")
				c._r(Rect2(a+1,563,17,34),"#efd498")
				for j in 4:c._r(Rect2(a+2+j*4,563,1,34),"#855132")
				for j in 8:c._r(Rect2(a+1,564+j*4,17,1),"#855132")
			c._r(Rect2(472,562,14,41),"#422625")
			c.draw_circle(Vector2(479,588),4,Color("#ffce54"))
			c._r(Rect2(476,593,6,8),"#ffab42")
		else:
			c._r(Rect2(318,557,4,18),"#614025")
			_poly(c,[309,577,314,571,326,571,331,577,333,596,307,596],"#275752")
			for j in [578,581,592,596]:
				c._r(Rect2(307,j,26,2),"#c79b56")
			c.draw_circle(Vector2(320,587),4,Color("#c8a958"))
		for d in [-1,1]:
			var pillar:int=x+d*(r-9)
			c._box(Rect2(pillar-4,554,8,51),"#b94c35","#622a24")
			c._r(Rect2(pillar-3,559,2,42),"#ee8862")
			c._r(Rect2(pillar-6,601,12,5),"#c1bfac")
		_roof(c,x,555,r+10,30 if x==482 else 24,snow)
		_sign(c,x,551,"범종각" if x==320 else "솔등사",43,"#264140",11)
		# A small fish-shaped wind chime at the outer eave.
		var hook:=Vector2(x-r-8,548)
		var fish:=hook+Vector2(roundf(4*sin(c._clock*2.8)),22)
		c.draw_line(hook,fish,Color("#745636"),1)
		c.draw_circle(hook+Vector2(0,6),3.5,Color("#d99f42"))
		c.draw_circle(fish,3,Color("#4e8e83"))
		_poly(c,[fish.x+1,fish.y,fish.x+7,fish.y-3,fish.x+7,fish.y+3],"#366f64")
		c._r(Rect2(fish.x-2,fish.y-1,1,1),"#eda75e")
	# Windblown strings of paper lanterns mark the entrance to the courtyard.
	for x in [278,406,576]: c._r(Rect2(x-1,616,3,57),"#7a4b2c")
	for row in [[278,406],[406,576]]:
		var last:=Vector2(row[0],616)
		for j in range(1,11):
			var pt:=Vector2(lerpf(row[0],row[1],j/10.0),616+14*sin(j*PI/10))
			c.draw_line(last,pt,Color("#5d4438"),1)
			last=pt
			if j==10:continue
			var bulb:=pt+Vector2(roundf(2*sin(j+c._clock*2)),7)
			c.draw_line(pt,bulb,Color("#734734"))
			if not day:c.draw_circle(bulb,11,Color("#ffc44443"))
			c.draw_circle(bulb,5,Color(["#b13243","#ed9851","#20838a","#df6e82"][j%4]))
			c.draw_circle(bulb-Vector2(1,1),2.7,Color("#ffe1a0"))
			c._r(Rect2(bulb.x-1,bulb.y+4,2,5),"#ad4531")
	for k in [0,1]:
		var x:int=356+k*161
		var y:int=695+k*34
		c._ellipse_shadow(Vector2(x,y),35,11)
		_steps(c,x,y-5,27,2)
		for j in (3 if k==0 else 1):
			var h:int=y-16-12*j
			c._box(Rect2(x-8+j,h,16-j*2,10),"#c6c1aa","#746d65")
			c._box(Rect2(x-15+j*2,h-5,30-j*4,6),"#938d81","#64615c")
			c._r(Rect2(x-3,h+2,6,6),"#524539" if day else "#ffdd87")
		c.draw_circle(Vector2(x,y-50 if k==0 else y-26),4,Color("#c8bda5"))
	if day:
		var mx:=402+roundi(sin(c._clock*0.45)*24)
		c._ellipse_shadow(Vector2(mx,681),23,6)
		c._box(Rect2(mx-7,675,14,6),"#443731","#2f2829")
		_poly(c,[mx-7,660,mx+6,660,mx+10,677,mx-10,677],"#727984")
		_line(c,mx-5,660,mx+7,674,"#b3673c",4)
		c.draw_circle(Vector2(mx,654),9,Color("#585459"))
		c.draw_circle(Vector2(mx,655),8,Color("#cb905e"))
		c.draw_circle(Vector2(mx,654),7,Color("#edbb87"))
		c.draw_circle(Vector2(mx-7,656),2,Color("#d99d6d"))
		c._r(Rect2(mx-2,659,4,1),"#a86949")
		_line(c,mx-7,654,mx-5,650,"#f9d19f",2)
		for a in [-3,3]:
			c._r(Rect2(mx+a,654,3,1),"#6d4943")
			c._r(Rect2(mx+a,656,2,1),"#3e2f2d")
		c.draw_circle(Vector2(mx+5,662),2,Color("#7d5546"))
		for j in 6:c.draw_circle(Vector2(mx+7-j*2,662+roundi(2*sin(j*0.67))),1.1,Color("#7d5546"))
		var tip:=mx+15+roundi(7*sin(c._clock*3))
		_line(c,mx-2,666,tip,681,"#6c4831",2)
		_line(c,mx+7,667,mx+2,670,"#9299a1",3)
		c.draw_circle(Vector2(mx+5,671),2.1,Color("#fac38a"))
		for d in range(-3,4):_line(c,tip,679,tip+d+2,685,"#cda343" if d%2 else "#9b6c35",1.1)
		for k in 4:
			var ly:=679+posmod(k*7,6)
			var lx:=tip+6+posmod(k*17,11)
			_line(c,lx,ly,lx+3,ly+1,"#ba6031",2)
	if not day:
		for i in 9:
			var p:=Vector2(307+posmod(157*i,230)+8*sin(c._clock*0.66+i),646+posmod(i*13,54)+5*cos(c._clock*0.51+i))
			c.draw_circle(p,4,Color(1,0.93,0.22,0.14+0.12*sin(i+c._clock)))
			c.draw_circle(p,1,Color("#fcf6a9"))
	# Painted gateway on the lower edge of the precinct.
	for x in [477,554]:
		c._box(Rect2(x-5,772,10,55),"#b34f3c","#703533")
		c._box(Rect2(x-9,825,18,10),"#c9c1ac","#837e73")
	_roof(c,516,779,63,20,snow)
	_sign(c,516,775,"솔등산 솔등사",70,"#205954")

static func _grave(c,snow:bool)->void:
	c.scenery._ribbon(c,[62,1162,782,1230,777,1298,780],62,0,c._season_tint(0))
	_tree(c,1169,793,72)
	_tree(c,1291,794,60,5)
	c._ellipse_shadow(Vector2(1227,791),113,29)
	for i in range(32):
		var dx:=roundi(50*sqrt(1-pow(i/32.0,2)))
		c._r(Rect2(1227-dx,792-i,dx*2,1),"#cbd8d7" if snow else "#727645")
		c._r(Rect2(1228-dx,792-i,1.53*dx,1),"#edf5ed" if snow else "#99a04e")
		if i%3==0:c._r(Rect2(1227-dx+i*3%dx,792-i,6,1),"#e2d595")
		for n in 5:
			var gx:=1228-dx+posmod(i*31+n*117,2*dx)
			c._r(Rect2(gx,793-i,2+n%4,1),"#ced578" if n%2==0 else "#5a683a")
	c._object(12,Vector2(1264,798),Vector2(25,14))
	c._object(13,Vector2(1193,806),Vector2(16,11))
	c._box(Rect2(1190,765,15,35),"#9d9e93","#645e5b")
	c._box(Rect2(1186,797,22,6),"#b8b19d","#6f6354")
	c._r(Rect2(1192,768,3,27),"#e4d9bd")
	for i in 6:c._r(Rect2(1197,771+i*3,3,2),"#575557")
	_steps(c,1236,802,38,2)
	for j in 3: c.draw_circle(Vector2(1228+j*8,801),3,Color("#b54d32"))
	var minute:int=c._farm.minute_of_day
	if minute>=420 and minute<=640 and c._farm._season_index() in [0,2]:
		_person(c,15,1198,824)
		Art.sprite(c,"market_life",1,Rect2(1206,809,17,16))
	elif snow:
		for k in 5:
			for d in [-1,1]:
				var x:=1205+k*13
				var y:int=782+k*3+d*2
				c._r(Rect2(x,y,3,1.5),"#767a72")

# Jagged shelves break the sandy path into rocks with exposed vertical faces.
static func _shelf(c,x:int,y:int,w:int,h:int,snow:bool)->void:
	c._ellipse_shadow(Vector2(x+w/2,y),w+24,21)
	for i in range(0,w,25):
		var drop:=posmod(i*37+x,13)
		var l:=x+mini(i,w-25)
		var t:=y-h+drop
		var r:=l+28
		var b:=y-posmod(i*3+x,7)
		_poly(c,[l-5,b-4,l+2,t+7,r-13,t-4,r,t+3,r+3,b-7,r-13,b+1],"#443e3a")
		_poly(c,[l-5,b-6,l+2,t+7,r-13,t-4,r-8,t+6,r-13,b-4],"#746957")
		_poly(c,[l-4,b-8,l+2,t+7,r-13,t-4,l+7,b-11],"#a4977b")
		_poly(c,[l+1,t+9,r-9,t-7,r+3,t+3,r-6,t+14,l-3,t+15],"#dfebe8" if snow else "#667048")
		_line(c,l,t+8,r-9,t-6,"#f0f6f5" if snow else "#aeaf69",3)
		for j in 3:
			var stripe:=t+21+j*7
			if stripe<b-2:_line(c,l,stripe,r-14,stripe-4,"#a59e83",1.2)
		if i%2==0:c._object(7,Vector2(l+9,b+4),Vector2(31,26))

static func _pass(c,day:bool,snow:bool)->void:
	# The exposed pass has a wind sock, a lookout frame, and a roped ladder.
	_shelf(c,54,147,205,44,snow)
	_shelf(c,378,146,208,77,snow)
	for a in [[78,131,81],[198,135,102],[224,146,76],[415,108,65],[559,101,68]]:
		_tree(c,a[0],a[1],a[2])
	c._object(7,Vector2(481,142),Vector2(121,107))
	c._object(7,Vector2(550,142),Vector2(73,61))
	for x in [107,156]:
		_line(c,x-4,145,x,100,"#493728",5)
		_line(c,x-3,145,x+1,100,"#986b45",2)
	_line(c,104,144,157,104,"#704d37",3)
	_line(c,157,144,104,104,"#704d37",3)
	for j in 8:c._r(Rect2(115,105+j*5,11,2),"#f0c780")
	for x in [115,125]:c._r(Rect2(x,104,2,43),"#916740")
	c._box(Rect2(103,72,58,31),"#b66940","#51332b")
	for j in 4:
		c._box(Rect2(106+j*13,76,12,18),"#8ac4bf","#453d31")
		_line(c,108+j*13,90,115+j*13,79,"#e0e8d9",2)
	c._box(Rect2(98,99,69,6),"#926142","#463c2d")
	_poly(c,[94,76,102,65,156,65,168,76],"#904233")
	_line(c,96,74,168,74,"#ea9749",3)
	_sign(c,131,96,"산불감시",55,"#a93026",10)
	c._r(Rect2(168,61,2,45),"#695649")
	for j in 9:
		var dy:=roundi(3*sin(c._clock*3.1+j*0.6))
		c._r(Rect2(170+j*3,64+dy,3,11-j),"#db5a2a" if j%3!=1 else "#fff2d8")
	if day:
		_person(c,2,174,151,12)
		if c._farm._season_index() in [0,2]:
			c._box(Rect2(87,127,11,20),"#b84224","#552a2a")
			c._r(Rect2(90,132,5,9),"#eed485")
			c._r(Rect2(91,122,3,6),"#392f2d")
			_line(c,90,123,98,123,"#352c27",2)
		_person(c,3,238,164,10)
	# The staircase narrows near the top of the rocky wall.
	for i in 17:
		var half:=17+i
		var left:=323-half
		var y:=54+i*6
		c._box(Rect2(left,y,half*2,7),"#926042","#502c25")
		c._r(Rect2(left+2,y,half*2-4,3),"#d1a370" if not snow else "#cadce2")
		if i%4==0:
			for d in [-1,1]:
				c._box(Rect2(321+half*d,y-14,5,22),"#81604a","#4c3427")
				c._r(Rect2(321+half*d,y-14,5,3),"#e4d5ae")
	for d in [-1,1]:
		_line(c,323+d*17,42,323+d*33,140,"#422c23",4)
		_line(c,323+d*17,41,323+d*33,139,"#cfb899",2)
	_shelf(c,77,272,114,41,snow)
	c._object(7,Vector2(127,267),Vector2(94,81))
	_tree(c,96,250,61)
	_tree(c,554,268,87)
	c._object(1,Vector2(518,275),Vector2(106,80))
	_sign(c,518,233,"산지기 쉼터",68,"#61432c")
	Art.sprite(c,"market_life",5,Rect2(552,250,38,29))
	if day:
		_person(c,1,490,277,7)
		_steam(c,547,218)

# Stacked stones, with joints staggered from one layer to the next.
static func _tower(c,x:int,y:int,n:int,snow:bool)->void:
	var palette:=["#887665","#776c5e","#8d8c77","#655c57","#a09a82"]
	c._ellipse_shadow(Vector2(x,y),n*3,7)
	for row in n:
		var width:int=3+n-row
		var py:=y-4*row
		var dx:=-width
		while dx<width:
			var size:=mini(width-dx,5+posmod(dx*37+row*19,7))
			var l:=x+dx
			var tone:String=palette[posmod(dx*3+y+row,5)]
			var offset:=posmod(dx*13+row,3)
			c._r(Rect2(l,py-4,size,5),"#483d39")
			c._r(Rect2(l,py-3,maxi(size-1,1),3),tone)
			c._r(Rect2(l+1,py-4-offset,maxi(size-2,1),2+offset),tone)
			c._r(Rect2(l+1,py-4-offset,maxi(size-2,1),1),"#faf7eb" if snow else "#cdc3a6")
			dx+=size

static func _summit(c,snow:bool)->void:
	# Distant layers fade into a cloud bank. Cut at the east bank of the river.
	var night:bool=c._farm.minute_of_day<330 or c._farm.minute_of_day>=1130
	var fog:bool=c._farm.weather_name()!="Clear"
	var sky:=["#f2d4b3","#afd3d5","#86a8b0","#567d8b","#415f69"] if not night else ["#475376","#616a85","#485477","#434f69","#333c4c"]
	if snow and not night:sky=["#f1ebe8","#d9e3eb","#a4b9c6","#76899a","#596376"]
	_poly(c,[1536,52,1850,52,1850,118,1831,122,1774,96,1687,109,1641,96,1574,120,1548,103],sky[0])
	c.draw_circle(Vector2(1671,67),11,Color("#fef5c7"))
	for j in 4:
		var edge:=[1542,107]
		for i in range(0,310,5):
			var h:=69+j*8+roundi(7*sin(i*0.064+j*2.31)+1.8*sin(i*0.247+j*4.2)+3*sin(i*0.127-j))
			edge.append(1542+i)
			edge.append(h)
		edge.append_array([1848,119,1763,111,1674,115,1638,102,1587,115])
		_poly(c,edge,sky[j+1])
		for i in 4:
			var dx:float=1570+fposmod(i*89.0+c._clock*(1.8+j*0.83)+j*51,243)
			c._r(Rect2(dx,66+j*10+i%4,26-j*2,1+j%2),"#f4eddad8" if fog else "#f7f4d97f")
	# Three weathered cairns on the first rock, and a lower rock shelf east
	# of the entrance. Preserve the original mine doorway and footpath.
	c._object(7,Vector2(1567,134),Vector2(71,45))
	_tower(c,1550,116,9,snow)
	_tower(c,1596,113,11,snow)
	_tower(c,1571,129,15,snow)
	c._r(Rect2(1632,99,4,23),"#573121")
	_sign(c,1633,89,"솔마루봉",52,"#2d4943",10)
	_shelf(c,1723,133,80,35,snow)
	c._object(7,Vector2(1768,129),Vector2(82,51))
	c._object(7,Vector2(1810,210),Vector2(76,83))
	if night:
		for k in 17:
			var x:=1626+posmod(k*23,119)
			var y:=77+posmod(k*43,11)
			c.draw_circle(Vector2(x,y),0.75,Color(1,0.77,0.35,0.7+0.3*sin(c._clock+k)))
	else:
		for i in 3:
			var x:=1675+roundi(37*sin(c._clock*0.5)+i*9)
			var y:=73+roundi(4*cos(c._clock*0.78)+i*3)
			var flap:=roundi(2*sin(i+c._clock*2))
			_line(c,x-4,y+flap,x,y+1,"#425054",1.2)
			_line(c,x,y+1,x+4,y+flap,"#425054",1.2)
