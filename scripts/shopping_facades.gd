extends RefCounted
## Local façade coordinates. Baseline is the bottom of the shopfront.
const INK:="32313e"
const CREAM:="fff1ce"
const GOLD:="ffbc47"
const WALL:=["d27251","d3c6ad","eddcba","e5cf9c","b97757","ca7451","edd5b2","b6bfba","f8dab8"]
const FASCIA:=["b83027","1c3448","205485","6c3b29","1d6352","14645f","354469","354e80","753963"]
const TRIM:=["ffb22e","78dfac","e3ac58","ffc560","ffb451","b3e094","8dc8d6","ffbd31","ffc7a6"]
const HEIGHT:=[92,71,83,101,76,116,112,143,94]
const SideStreet=preload("res://scripts/side_street.gd")
var opened:=false
const POSTS:=["버거","운동화","빵집","돈가스","통닭","","","수학","음악"]
var c
var p:=Vector2.ZERO
var w:=0
var d:=0
var i:=0
var season:=0
var night:=false
var t:=0.0

func r(x:float,y:float,a:float,b:float,k)->void:
	c.draw_rect(Rect2(p+Vector2(x,y),Vector2(a,b)),Color(k) if k is String else k)

func l(x:float,y:float,u:float,v:float,k,b:float=1)->void:
	c.draw_line(p+Vector2(x,y),p+Vector2(u,v),Color(k) if k is String else k,b)

func label(text:String,x:float,y:float,a:float,px:int,k)->void:
	c._t(text,p+Vector2(x,y),a,px,Color(k),HORIZONTAL_ALIGNMENT_CENTER)

func dot(x:float,y:float,a:float,k)->void:
	c.draw_circle(p+Vector2(x,y),a,Color(k) if k is String else k)

func panel(x:int,y:int,a:int,b:int,k)->void:
	r(x-1,y-1,a+2,b+2,INK)
	r(x,y,a,b,k)
	r(x,y,a,1,Color(1,1,.85,.52))
	r(x,y+b-2,a,2,Color(0,0,0,.24))

func building(index:int,title:String,left:int,width:int,entry:Vector2)->void:
	i=index
	w=width
	d=int(entry.x)-left
	p=Vector2(left,entry.y-17)
	season=c._farm._season_index()
	t=c._clock
	night=c._farm.minute_of_day>=1080 or c._farm.minute_of_day<365
	opened=SideStreet.open(c._farm,i)
	var h:int=HEIGHT[i]
	var wall:=Color(WALL[i])
	var side:int=[10,-12,7,-13,-16,-17,20,19,-19][i]
	var shade:=Color("27202b55")
	# Silhouette of the building on the pavement, changing with the sun.
	var sun:=clampf((720.0-c._farm.minute_of_day)/380.0,-1,1)
	if not night:
		for j in 9:
			r(int(sun*(j+5)*2.4),j,w+4,1,Color(.18,.15,.23,.22-j*.014))
	r(-2,-8,w+9,13,shade)
	r(6,-4,w+10,7,shade)
	for j in abs(side):
		var x:int=w+j if side>0 else -j-1
		r(x,-h-j,1,h,wall.darkened(.27))
		r(x,-h-j,1,5,INK)
		r(x,-3-j,1,3,"564848")
		if j==absi(side)-1:r(x,-h-j,1,h,INK)
		elif j>2 and j<absi(side)-3:
			for row in range(-h+18,-17,29):
				r(x,row-j,1,14,"3a4147")
				if j%5!=0:r(x,row-j+6,1,7,"667174" if not night else "433f39")
	r(-1,-h,w+2,h+1,INK)
	r(0,-h,w,h-2,wall)
	# Exposed masonry and patched weathering on the older façades.
	if i in [0,4,5]:
		for y in range(-h+3,-3,5):
			r(0,y,w,1,Color("583c3c59"))
			for x in range(4 if y%2 else 11,w-5,13):
				r(x,y-4,1,4,Color("653d3049"))
				if (x*7+y)%6==0:r(x+1,y-3,11,3,Color("74322838"))
	else:
		for j in range(4,w-3,16):
			r(j,-h,1,h,Color("5d433939"))
			r(j+1,-h,1,h,Color("ffffff43"))
			r(j+3,-h+3,2,4+j%10,Color("5e44331a"))
	r(0,-7,w,7,"786150")
	r(0,-h+3,w,4,shade)
	# Parapet, tar paper, cooling plant, brass water tank and TV aerial.
	for j in absi(side):
		var x:int=j if side>0 else -j
		r(x-2,-h-j,w+4,1,INK if j in [0,11] else "849492")
		r(x,-h-j,w,1,"aeb4a8" if j>7 else "68787b")
	panel(-2,-h-2,w+4,5,"f4f7f2" if season==3 else "e2d1ad")
	var vent:=w-34 if i%2==0 else 9
	panel(vent,-h-19,21,12,"c6c7b8")
	dot(vent+7,-h-13,4,"667276")
	for j in 4:
		r(vent+12,-h-17+j*2,7,1,"7d8279")
	if i in [0,3,5,6,8]:
		var ax:=12 if i%2==0 else w-15
		l(ax,-h-6,ax,-h-32,INK,1.5)
		for j in 3:l(ax-7,-h-31+j*3,ax+7,-h-29+j*3,"594d47")
	else:
		panel(w-53,-h-24,22,16,"507e96")
		for yy in [-21,-13]:r(w-54,-h+yy,24,2,"8db8c3")
		r(w-49,-h-27,14,3,INK)
	r(2,-h+3,2,h-6,"f1dcac")
	for j in range(6,h-6,14):r(1,-j,4,2,"6f6660")
	if i==6:
		_high_school(title,h)
	elif i==5:
		_school(title,h)
	else:
		_shop(title,h)
	_silhouette(h)
	# Street-facing threshold. Leave both ends of the pavement unoccupied.
	r(d-15,-1,30,3,"b7a38b")
	r(d-13,2,26,1,"fff0cf")
	if "_npc_obstacles" in c and "view" in c:
		var rect:=Rect2(p+Vector2(-3,-h-13),Vector2(w+6,h+12))
		c._npc_obstacles.append(Rect2(c.PLAY.position+(rect.position-c.view.position)*c._zoom,rect.size*c._zoom))

func _glass(x:int,y:int,a:int,b:int,lit:bool)->void:
	panel(x,y,a,b,"fff1c9")
	r(x+1,y+1,a-2,b-3,"504238" if lit else "243951")
	r(x+2,y+3,a-4,b-6,"ffb957" if lit else "587e92")
	r(x+2,y+b-7,a-4,4,"e18b42" if lit else "41566a")
	l(x+3,y+b-4,x+9,y+3,Color("fffcc954"),3)
	r(x+int(a*.55),y+2,2,b-5,"d5cbb8")
	r(x-1,y+b,a+2,2,"675043")

func _windows(y:int,b:int,a:int)->void:
	for x in range(7,w-a-1,a+4):
		_glass(x,y,a,b,night and opened and (x+y*i)%5<3)

func _door()->void:
	panel(d-12,-32,24,32,"846448")
	_glass(d-10,-30,20,28,opened)
	r(d-10,-29,20,4,"3d3835")
	r(d-2,-17,1,8,CREAM)
	r(d+3,-17,1,8,CREAM)
	r(d-12,-4,24,3,"4d4340")
	dot(d,-27,1.2,GOLD if opened else "b94334")
	if opened and night:
		for j in range(9):r(d-9-j,j,18+j*2,1,Color(1,.71,.19,.33-j*.026))
	if not opened:
		l(d-5,-18,d,-22,CREAM)
		l(d+5,-18,d,-22,CREAM)
		panel(d-6,-18,12,5,"a63b2c")
		r(d-4,-16,8,1,CREAM)

func _shop(title:String,h:int)->void:
	var band:int=27 if i in [1,3] else 22
	if i!=1:_windows(-h+9,band,20 if i!=4 else 28)
	if i>=7:
		_windows(-h+43,23,23)
		if i==7:
			panel(3,-104,w-6,16,"b73d30")
			label("영어 · 과학   3층",3,-92,w-6,11,CREAM)
			panel(4,-75,w-8,14,"f4ce79")
			label("독서실   2층",4,-64,w-8,10,INK)
		else:
			panel(7,-78,w-14,15,"ddebd8")
			label("그림숲 미술   2층",7,-67,w-14,10,"304547")
	elif i==3:
		panel(14,-66,w-31,12,"255b58")
		label("2층   골목공방",14,-57,w-31,9,CREAM)
	elif i==1:
		r(0,-h+3,w,14,"1d2935")
		for j in 5:
			var x:=j*18
			l(x,-58,x+14,-66,"467a83",3)
			l(x+14,-66,x+22,-58,"669ea3",2)
	var sign:String=FASCIA[i]
	var trim:String=TRIM[i]
	r(2,-35,w-4,34,sign)
	for pair in [[5,d-19],[d+14,w-d-19]]:
		var x:int=pair[0]
		var a:int=pair[1]
		if a<10:continue
		_glass(x,-32,a,25,opened and (night or i in [0,2,4]))
		for j in range(x+4,x+a-6,9):
			if i==1:
				r(j,-18,6,3,"94e3bc" if j%2==0 else CREAM)
				r(j,-21,3,3,CREAM)
				r(j-1,-15,8,1,"463e3a")
			elif i==2:
				dot(j+2,-14,3.3,"a4592a")
				r(j-1,-16,6,2,"ffcb64")
				r(j-2,-11,9,1,"71513c")
			elif i==8:
				r(j,-21,7,10,CREAM)
				r(j+1,-21,3,6,INK)
			else:
				l(j,-30,j,-23,INK)
				r(j-2,-23,5,2,"f6843a")
				dot(j,-20,1.5,"fffab5")
				r(j-3,-14,9,2,"6b4231")
				r(j,-12,1,3,INK)
	_door()
	if not opened:sign=Color(sign).darkened(.23).to_html(false)
	panel(-2,-56,w+4,22,sign)
	r(0,-55,w,2,trim)
	var size:=13 if i!=7 else 14
	if opened and night:
		r(-3,-57,w+6,24,Color(1,.73,.18,.15))
		for j in range(0,w,9):dot(j+1,-54,1.5,"ffefa4")
	label(title,24,-39,w-29,size,CREAM if opened else "d5cab1")
	_emblem(13,-45)
	if i in [0,2,3,4]:
		for j in range(0,w-5,8):
			var shade:String=(CREAM if j%16==0 else sign) if i!=3 else ("663a27" if j%16==0 else "875438")
			r(j,-34,8,6,shade)
			r(j+1,-28,6,2,shade)
			r(j,-29,8,2,Color("2420343a"))
		if i==3:
			for j in 3:
				panel(d-12+j*8,-28,7,10,"983b26")
				r(d-10+j*8,-25,3,4,"edc58a")
	# Projecting enamel signs face up the street, independently lit.
	var post:String=POSTS[i]
	var q:=w+3 if i in [0,3,4,7] else -17
	var height:=post.length()*12+8
	r(q-5 if q>0 else q+7,-68,15,3,INK)
	panel(q,-74,15,height,sign)
	for k in post.length():
		label(post[k],q,-61+12*k,15,10,CREAM)
	for k in 3:
		dot(q+3+k*4,-71,1.2,(trim if (int(t*3)+k)%3 else "fffcce") if opened else "998b77")
	if i in [0,3,7]:
		l(w-8,-4,w-13,8,"3d2720",2)
		panel(w-14,-9,13,15,"703f30" if i!=7 else "436080")
		r(w-12,-6,9,3,CREAM)
		for j in 2:r(w-11,j*3,7,1,"ffcd66")
	if i in [2,4]:
		for x in [8,w-13]:
			panel(x,-5,9,8,"b7683c")
			dot(x+3,-8,5,"35583b")
			dot(x+5,-10,4,"7aaf51")
			dot(x+3,-10,2,"ff9d77")

func _emblem(x:int,y:int)->void:
	var a:=p
	p+=Vector2(x,y)
	match i:
		0:
			r(-7,-5,15,4,GOLD)
			r(-5,-7,11,2,GOLD)
			r(-8,-1,17,2,"8bce51")
			r(-7,1,15,3,"703016")
			r(-7,4,15,2,GOLD)
			for j in 3:r(-4+4*j,-5+j%2,2,1,CREAM)
		1:
			l(-6,-6,-3,3,"92edbd",3)
			l(-3,3,7,-6,"92edbd",3)
			l(-2,7,8,-2,CREAM,2)
		2:
			l(-5,5,4,-5,"aa632d",8)
			l(-6,4,3,-6,"ffcb66",6)
			for j in 3:l(-6+j*3,0-j*3,-3+j*3,3-j*3,CREAM,2)
		3:
			dot(0,0,7,CREAM)
			r(-5,-3,11,7,"ca722d")
			for j in 3:r(-4+j*3,-3,1,7,"843521")
		4:
			l(-5,6,1,0,CREAM,3)
			dot(2,-2,5,"ff9430")
			r(-1,-5,5,2,GOLD)
			dot(-6,6,2,CREAM)
		7:
			r(-7,-4,15,10,CREAM)
			r(0,-3,1,10,"655262")
			l(-5,-6,0,-4,"ffbc50",2)
			l(0,-4,5,-6,"ffbc50",2)
		8:
			dot(-3,4,3,CREAM)
			r(0,-7,2,12,CREAM)
			l(0,-7,6,-4,CREAM,2)
	p=a

func _school(title:String,h:int)->void:
	var accent:String=FASCIA[i]
	var center:=Color("eac48d" if i==5 else "887369")
	for j in 3:
		_windows(-h+10+j*30,18,21)
		r(0,-h+31+j*30,w,3,accent)
	r(d-25,-h-9,50,h+9,INK)
	r(d-24,-h-9,48,h+8,center)
	for x in [-21,18]:
		r(d+x,-h-9,4,h+8,"fae7ba")
		r(d+x+4,-h-8,1,h+7,"655245")
	panel(d-27,-h-14,54,6,accent)
	for j in 20:
		r(d-30+j,-h-14-j,60-j*2,1,"b76a43")
		r(d-30+j,-h-14-j,4,1,"153e42")
		r(d+27-j,-h-14-j,4,1,"153e42")
	dot(d,-h-22,4,"f4d196")
	for dx in [9,w-36]:
		panel(dx,-24,25,15,"704934")
		r(dx+2,-22,10,10,"fff0bd")
		r(dx+13,-22,10,10,"a5dcdc")
		for j in 3:r(dx+4,-20+j*3,6,1,"be7559")
	panel(d-12,-h-6,24,25,"5f4745")
	dot(d,-h+6,10,CREAM)
	var minute:float=c._farm.minute_of_day
	for j in 2:
		var ang:=TAU*minute/(60.0 if j==0 else 720.0)-PI/2
		var length:=8 if j==0 else 5
		l(d,-h+6,d+length*cos(ang),-h+6+length*sin(ang),INK,1.5)
	for x in [-13,-3,7]:
		_glass(d+x,-h+24,7,h-82,false)
	panel(d-39,-53,78,18,accent)
	label(title,d-39,-40,78,11,CREAM)
	r(d-22,-33,44,33,"58483f")
	_door()
	panel(d-26,-36,52,5,"bd9c74")
	for x in [-20,16]:
		r(d+x,-31,4,31,"f1d2ac")
	# School pennant, billowing in the same wind as the trees outside.
	var pole:=w-21 if i==5 else 18
	r(pole,-h-35,2,29,"646163")
	dot(pole+1,-h-35,2,GOLD)
	for x in 19:
		var wave:=int(sin(t*2-x*.3)*1.4)
		r(pole+2+x,-h-33+wave,1,11,accent)
		if x in [7,8,9,10,11]:
			r(pole+2+x,-h-30+wave,1,5,GOLD)

func _high_school(title:String,h:int)->void:
	# Newer concrete wing, glazed stairwell, staggered sunshades and rooftop solar panels.
	for y in [-99,-66,-34]:
		panel(3,y,d-30,23,"38545f")
		for x in range(5,d-37,13):
			r(x,y+2,11,17,"f5af62" if opened and night else "5888a0")
			r(x,y+2,11,6,"346276")
			l(x+1,y+15,x+8,y+3,"87b6c1",2)
			r(x,y+9,11,1,"d4d5c4")
		r(-2,y-2,d-24,4,"eae5d2")
		r(-2,y+2,d-24,2,Color("362e435e"))
		_glass(d+33,y+3,21,16,opened and night)
	for j in 3:
		var x:=5+j*30
		for k in 15:
			r(x+k*.35,-h-6-k,26,1,INK if k%7==0 else "23496e")
			for q in 4:r(x+k*.35+q*7,-h-6-k,1,1,"a4bed0")
	r(d-24,-h-19,55,h+18,"3c5969")
	for j in 3:
		r(d-20,-h-12+25*j,46,22,"7ea6b6")
		l(d-20,-h+9+25*j,d+25,-h-11+25*j,"ccddd4",3)
		for x in [-12,-3,6,15]:r(d+x,-h-12+25*j,2,22,"2c4455")
	r(d-26,-h-19,5,h+19,"efe0b5")
	r(d+25,-h-19,5,h+19,"eddab5")
	panel(d-29,-h-23,62,6,"e5d3ad")
	panel(d-29,-49,64,16,"31515c")
	label(title,d-29,-37,64,10,CREAM)
	r(d-26,-32,56,31,"3c3e45")
	_door()
	panel(d-33,-35,71,5,"ffd779")
	for dx in [-22,19]:r(d+dx,-29,4,28,"efc48a")
	# Technicians' wall-mounted public address horn and tree boxes.
	r(8,-h+12,3,6,"d9d8bf")
	r(11,-h+10,3,10,"fcf2d8")
	for x in [8,28,48,66]:
		r(x,-8,17,8,"9b694c")
		dot(x+6,-11,6,"385a42")
		dot(x+10,-12,5,"819954" if season!=3 else "ebeee4")

func _silhouette(h:int)->void:
	match i:
		0:
			# Motel-red burger diner with a marquee and a backlit burger.
			panel(-3,-h-4,w+6,9,"ae2929")
			for j in range(0,w,7):
				dot(j+2,-h,1.4,"ffcb49" if opened else "8c442f")
			r(w-17,-h-16,3,15,INK)
			dot(w-16,-h-20,16,INK)
			dot(w-16,-h-20,14,"fbe09e")
			dot(w-16,-h-20,11,"bc3526")
			_emblem(w-16,-h-20)
		1:
			# Glazed black-metal storefront, changing shoe display.
			for j in 3:
				var x:=d+21+16*j
				l(x,-13,x+6,-26,"425c69",3)
				l(x+2,-14,x+8,-26,"c5e8cb",1)
				r(x,-17,9,3,["e97760","b6d0ff","9ee386"][j])
				r(x,-19,4,3,"ffe6c5")
				r(x-1,-14,12,2,CREAM)
			r(1,-h,w-2,2,"82bbaf")
		2:
			# A patisserie under a slate mansard, with a little round attic window.
			for j in 29:
				r(-4+j,-h+5-j,w+8-j*2,1,["345878","224867","24547a","32648d","406d92"][j%5])
				for x in range(j,w-j,10):r(x,-h+5-j,1,1,"597c9a")
			r(24,-h-25,w-48,3,"182f50")
			r(-4,-h+4,w+8,3,"173e5f")
			r(-4,-h+3,w+8,1,"f6cc83")
			dot(d,-h-8,11,"102d4e")
			dot(d,-h-8,9,"f3ca81")
			dot(d,-h-8,7,"394f67")
			r(d-1,-h-15,2,14,CREAM)
			r(d-7,-h-9,14,2,CREAM)
		3:
			# The workshop above the diner shares an iron balcony and flower boxes.
			for dx in [6,w-26]:
				r(dx,-76,21,6,"9f5633")
				for j in 5:
					dot(dx+2+4*j,-78+j%2,3,"526e35")
					dot(dx+3+4*j,-80+j%2,1.5,"ff9781")
			r(3,-73,w-6,2,"493e3c")
			for j in range(5,w-2,6):r(j,-73,1,5,"554c46")
			for x in [6,w-9]:
				r(x-1,-29,4,25,"714531")
				if opened:
					dot(x,-22,5,"db5637")
					r(x-3,-24,6,5,"ffbc59")
		4:
			# The kitchen duct breathes only while the fryer is running.
			panel(w-18,-h-23,9,19,"98afa9")
			panel(w-20,-h-25,13,4,"627d71")
			if opened:
				for j in 4:
					var u:=fposmod(t*.55+j*.25,1)
					dot(w-13+sin(5*u)*4,-h-26-u*16,2+u*4,Color(1,.98,.86,.55*(1-u)))
			r(0,-h,w,8,"38716b")
			for x in range(-3,w,5):l(x,-h+8,x+5,-h,"729a83",2)
			r(-3,-h+8,w+6,3,"244041")
		7:
			for x in [9,w-15]:
				r(x,-h+1,6,h-61,"ca9070")
				r(x+1,-h+1,2,h-61,"efc499")
			panel(6,-h-11,w-12,15,"f5ebcf")
			label("자기주도 학습관",6,-h,w-12,10,"244765")
			for x in [3,w-7]:r(x,-31,4,29,"3f5362")
		8:
			# Rising roofline and a keyboard valance on the practice studios.
			for j in 25:
				r(-3+j*2,-h-j,w+6-j*2,1,"9a5355" if j%4 else "be7974")
			r(-5,-h,w+10,3,"633341")
			for x in range(0,w-2,5):
				r(x,-34,4,7,"f6deb3")
				if x%15:r(x+3,-34,2,4,INK)
			if opened:
				for j in 3:
					var pulse:=fposmod(t*.65+j*.33,1.)
					var x:=w+7+int(pulse*7)
					var y:=-52-int(pulse*23)
					dot(x,y,2,"70355a")
					r(x+1,y-7,1,7,"70355a")
					r(x+1,y-7,4,2,"70355a")
