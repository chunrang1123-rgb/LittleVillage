extends RefCounted
## Hand-placed valley details. Only the animation clock moves visitors;
## no farm RNG or new save data is required.
const Ink=preload("res://scripts/minhwa_art.gd")

static func _window(c,x:int,y:int,w:int,h:int,lit:bool,lattice:=false)->void:
	c._box(Rect2(x,y,w,h),"#795039","#442e27")
	for i in range(x+2,x+w-4,5):
		c._r(Rect2(i,y+1,4,h-2),"#ffcf77" if lit else "#426071")
		c._r(Rect2(i,y+2,3,3),"#ffeaae" if lit else "#90b9b8")
		if lattice:
			c._r(Rect2(i+1,y+1,1,h-2),"#905532")
	c._r(Rect2(x,y+h*0.54,w,1),"#684331")
	c._r(Rect2(x-1,y+h,w+2,1),"#e5b879")

static func _steps(c,x:int,y:int,w:int)->void:
	for i in 3:
		c._r(Rect2(x-i,y+i*3,w+i*2,3),"#775848")
		c._r(Rect2(x-i,y+i*3,w+i*2,2),"#c19771")
		c._r(Rect2(x-i,y+i*3,w/2,1),"#f1d1a0")

static func _lantern(c,x:int,y:int,lit:bool)->void:
	if lit:
		for r in [11,8,6]:
			c.draw_circle(Vector2(x,y+5),r,Color("#ffad4420"))
	c._r(Rect2(x-2,y,4,12),"#502927")
	c._r(Rect2(x-3,y+2,6,8),"#af3530")
	c._r(Rect2(x-2,y+2,3,7),"#ff9a42" if lit else "#dc5033")
	c._r(Rect2(x-1,y+3,1,5),"#ffde69" if lit else "#ff8454")
	c._r(Rect2(x-1,y+11,1,3),"#fc9940")

static func _pension(c,lit:bool,snow:bool)->void:
	c._ellipse_shadow(Vector2(201,110),140,22)
	# Pine siding, a gable over the entry and a sunny shared balcony.
	c._box(Rect2(151,70,101,40),"#885034","#412e28")
	for y in range(73,108,3):
		c._r(Rect2(152,y,99,2),"#db9251" if y%2 else "#ca8048")
		for j in 4:c._r(Rect2(155+j*24+posmod(y*j,12),y,6,1),"#f1c680")
	for x in [152,168,194,214,246]:
		c._r(Rect2(x,78,4,30),"#623c25")
		c._r(Rect2(x+1,80,1,28),"#aa6338")
	_window(c,171,89,21,18,lit)
	_window(c,155,87,11,14,lit)
	for x in [198,221]:_window(c,x,86,22,15,lit)
	c._r(Rect2(181,90,2,17),"#472e22")
	c._r(Rect2(183,99,2,2),"#fff69d")
	c._box(Rect2(144,106,114,7),"#98603d","#4e3425")
	c._r(Rect2(145,107,111,2),"#df9960")
	for bounds in [Rect2(146,99,22,2),Rect2(195,99,62,2)]:
		for i in range(int(bounds.position.x),int(bounds.end.x),5):
			c._r(Rect2(i,99,2,10),"#563021")
			c._r(Rect2(i,100,1,6),"#d88e46")
		c._r(bounds,"#482c26")
		c._r(Rect2(bounds.position+Vector2(0,-1),bounds.size),"#ffd991")
	_steps(c,170,109,23)
	# Standing seam metal roof and separate gabled room.
	c._r(Rect2(144,77,114,6),"#422e2c")
	for j in 13:
		var length:=91+j*2
		c._r(Rect2(155-j,63+j,length,1),["#2f5d60","#39696a","#407678","#4b8380"][j%4])
		for k in 12:
			c._r(Rect2(156-j+k*8+floori(j*k/5.4),63+j,2,1),"#29474c")
	for j in 3:
		c._r(Rect2(143-j,76+j,116+2*j,1),["#79aca1","#35636a","#172f3c"][j])
	c._r(Rect2(154,62,93,2),"#e6f3ee" if snow else "#8abba8")
	for j in 24:
		var w:=j+2
		c._r(Rect2(182-w,56+j,w*2,1),"#c37a42" if j%3 else "#9c5939")
		for d in [-1,1]:
			c._r(Rect2(180+w*d,56+j,6,2),"#3f3430")
			c._r(Rect2(180+w*d,55+j,4,1),"#f8f8ec" if snow else "#98c3ac")
	_window(c,176,66,12,11,lit)
	c._box(Rect2(155,77,53,12),"#216064","#ffdd96")
	c._t("달여울 펜션",Vector2(154,86),55,9,Color("#fff1c6"),HORIZONTAL_ALIGNMENT_CENTER)
	if lit:
		for x in range(210,257,7):
			c.draw_circle(Vector2(x,80+roundi(2*sin((x-210)*PI/45.0))),1.5,Color("#ffecaf"))
	for x in [148,213,249]:
		Ink.sprite(c,"porch_objects",3,Rect2(x-5,100,13,14))
	Ink.sprite(c,"courtyard",6 if c._farm.weather_name() in ["Rain","Snow"] or snow or lit else 14,Rect2(253,90,37,21))

static func _restaurant(c,lit:bool,snow:bool,serving:bool)->void:
	c._ellipse_shadow(Vector2(524,124),163,25)
	c._box(Rect2(468,89,111,34),"#e8cb95","#664232")
	for x in [469,491,511,536,558,575]:
		c._r(Rect2(x,93,4,29),"#763723")
		c._r(Rect2(x,98,1,23),"#ad6742")
	for x in [474,494,539,559]:_window(c,x,99,16,17,lit,true)
	_window(c,515,99,20,23,lit,true)
	c._r(Rect2(524,99,2,23),"#4c3227")
	c._box(Rect2(463,121,121,5),"#977257","#51372d")
	c._r(Rect2(465,122,117,1),"#d2aa7b")
	_steps(c,513,123,23)
	# Wide Korean tiled roof with gently upturned corners.
	for j in 22:
		var spread:=floori(0.037*j*j+j*0.6)
		c._r(Rect2(485-spread,71+j,78+spread*2,1),"#354455" if j%4 else "#56606d")
		for k in range(-11,12):
			var offset:=roundi((37+spread)*k/11.0)
			c._r(Rect2(523+offset,71+j,3,1),"#253140")
			c._r(Rect2(524+offset,71+j,1,1),"#95a0a4")
	c._r(Rect2(482,69,84,3),"#202b34")
	c._r(Rect2(482,69,84,1),"#f4fcff" if snow else "#778091")
	for side in [-1,1]:
		for j in 5:
			c._r(Rect2(523+side*(41+j),68-floori(j/2),2,3),"#c3d3dd" if snow else "#414859")
	for x in range(452,596,3):
		var y:=93-roundi(8*pow(absf(x-524)/72.0,6.0))
		c._r(Rect2(x,y-2,3,7),"#4a2c26")
		c._r(Rect2(x,y-3,3,4),"#3a4b5d")
		c._r(Rect2(x,y-3,2,1),"#e9f8fd" if snow else "#8795a7")
		c._r(Rect2(x,y+2,2,1),"#ce7d52")
	for x in [477,568]:_lantern(c,x,96,lit)
	c._box(Rect2(492,86,65,14),"#803525","#ffc67a")
	c._t("솔잎 삼계탕",Vector2(492,97),65,11,Color("#fff4cf"),HORIZONTAL_ALIGNMENT_CENTER)
	Ink.sprite(c,"courtyard",4,Rect2(561,109,29,21))
	Ink.sprite(c,"bapsang",2 if serving else 0,Rect2(449,104,29,29))
	if serving:
		for i in 4:
			var lift:=fposmod(c._clock*8+i*4,16.0)
			c.draw_circle(Vector2(463+sin(lift*0.5)*2,109-lift),1+lift*0.12,Color(1,1,0.9,(16-lift)*0.035))
	Ink.sprite(c,"bapsang",3,Rect2(475,115,20,15))
	Ink.sprite(c,"park",5,Rect2(536,118,19,15))

static func _parasol(c,x:int,y:int,accent:String)->void:
	c._ellipse_shadow(Vector2(x,y),39,10)
	c._r(Rect2(x-1,y-22,3,25),"#663b2a")
	c._r(Rect2(x-1,y-24,1,25),"#f0bc7b")
	c._r(Rect2(x-2,y-34,5,4),"#724033")
	for j in 10:
		var halfwidth:=3+j*2
		var yy:=y-31+j
		c._r(Rect2(x-halfwidth-1,yy,halfwidth*2+2,1),"#703929")
		c._r(Rect2(x-halfwidth,yy,halfwidth*2,1),accent)
		for d in [-1,1]:
			c._r(Rect2(x+d*(j+1)-floori(j/2.0),yy,j+1,1),"#fff1c8")
	for i in 5:
		c._r(Rect2(x-21+i*8, y-21,9,3),accent if i%2==0 else "#ecd69c")
		c._r(Rect2(x-20+i*8,y-18,7,1),"#904025")

static func _deck(c,summer:bool,guests:bool,wet:bool)->void:
	c._ellipse_shadow(Vector2(160,274),96,15)
	for x in [125,156,194]:c._r(Rect2(x,270,5,8),"#4e3224")
	c._box(Rect2(120,251,84,23),"#784b32","#462923")
	for j in 6:
		c._r(Rect2(121,252+j*3,82,2),"#bb7a45" if j%2 else "#ce8b51")
		c._r(Rect2(123+posmod(j*11,60),252+j*3,16,1),"#edbd79")
	c._r(Rect2(120,270,84,1),"#e1a662")
	if not wet:
		c._box(Rect2(130,254,65,14),"#e4bb7e","#bc5634")
		for x in [132,135,188,191]:c._r(Rect2(x,255,1,12),"#a85536")
		_parasol(c,128,261,"#f26647")
	if guests:
		var bob:=roundi(sin(c._clock*1.7))
		Ink.sprite(c,"bapsang",6,Rect2(134,240+bob,22,25-bob))
		Ink.sprite(c,"bapsang",7,Rect2(173,239-bob,24,25+bob))
		Ink.sprite(c,"bapsang",5,Rect2(153,250,21,18))
		if summer:
			c._box(Rect2(204,264,16,12),"#269598","#263d41")
			c._r(Rect2(203,265,18,3),"#f8eacd")
			c._r(Rect2(209,268,6,3),"#ffe98f")
			c.draw_circle(Vector2(211,260),5,Color("#35642d"))
			for x in [208,211,214]:c._r(Rect2(x,257,1,7),"#7fb340")
	elif c._farm.season_name()=="Winter":
		c._r(Rect2(121,250,82,4),"#dfedf0")

static func _head(c,x:int,y:int,dir:int,cap:String)->void:
	c._r(Rect2(x-5,y-4,11,8),"#472731")
	c._r(Rect2(x-4,y-5,9,11),"#472731")
	c._r(Rect2(x-4+dir,y-2,9,6),"#ffce98")
	c._r(Rect2(x-3+dir,y+4,7,1),"#f3ad79")
	c._r(Rect2(x-5,y-5,11,3),cap)
	c._r(Rect2(x-3,y-6,7,2),cap)
	c._r(Rect2(x-5,y-2,3,2),cap)
	c._r(Rect2(x-3,y-5,5,1),"#ffedc3")
	c._r(Rect2(x-3+dir*2,y,7,2),"#21384a")
	for dx in [-2,2]:c._r(Rect2(x+dx+dir*2,y,1,1),"#b3e9f9")
	c._r(Rect2(x+dir*2,y+3,1,1),"#ab5339")

static func _swimmers(c)->void:
	var time:float=c._clock
	# Keep both lanes to the west of the bridge, away from fishing tackle.
	var x:=roundi(143+sin(time*0.39)*80)
	var y:=roundi(205+sin(time*1.2))
	var d:=1 if cos(time*0.39)>0 else -1
	var stroke:=time*5
	for j in 6:
		var age:=fposmod(time*2.4+j*0.17,1.0)
		var yy:=y+5+roundi((1+age*4)*(1 if j%2 else -1))
		c._r(Rect2(x-d*(14+age*21),yy,4,1),"#b7efddaa")
		c.draw_circle(Vector2(x-d*(10+age*8),yy-absf(sin(age*PI))*5),1.1,Color("#d7f8efaa"))
	c._r(Rect2(x-4-6*d,y+3,10,5),"#19506a")
	c._r(Rect2(x-4-6*d,y+3,10,2),"#37d9db")
	for leg in [-1,1]:
		c._r(Rect2(x-14*d-3,y+5+leg*2+roundi(sin(stroke*2)*leg),5,2),"#fec18e")
	for side in [-1,1]:
		var hand:=Vector2(x+cos(stroke)*10*side,y+4+side*(3+sin(stroke)*3))
		var elbow:=Vector2(x-5*d,y+4+side*6)
		c.draw_line(Vector2(x-3*d,y+5),elbow,Color("#e5793c"),4)
		c.draw_line(elbow,hand,Color("#ffc789"),2)
	_head(c,x,y,d,"#f3523b")
	c._r(Rect2(x-5,y+5,12,1),"#ddffff")
	c._r(Rect2(x-10,y+9,17,1),"#a6ecdfce")
	# An inner tube drifts in the slow water while its passenger dangles their feet.
	x=roundi(154+sin(time*0.25-1.1)*38)
	y=roundi(220+sin(time*2))
	c._ellipse_shadow(Vector2(x,y+6),25,7)
	for j in 16:
		var a:=TAU*j/16+sin(time*0.9)*0.18
		c.draw_circle(Vector2(x+10*cos(a),y+3+4*sin(a)),3,Color("#ffb03c" if j%4<2 else "#fff1d1"))
	c._r(Rect2(x-4,y-2,9,9),"#e55838")
	for side in [-1,1]:
		c._r(Rect2(x+side*7-2,y+1,4,3),"#ffd198")
		c._r(Rect2(x+side*3-1,y+8+roundi(sin(time*4)*side),3,2),"#f8b774")
	_head(c,x,y-4,-1,"#1a99b8")
	if sin(time*1.4)>0.15:
		var hand:=Vector2(x-9+roundi(sin(time*8)*2),y-4)
		c.draw_line(Vector2(x-7,y+1),hand,Color("#f6bd88"),2.4)
		c.draw_circle(hand,1.8,Color("#ffdaa7"))
		c._r(Rect2(x-4,y-1,4,1),"#ba4428")
		c._r(Rect2(x-3,y,2,1),"#ed8177")
	c._r(Rect2(x-6,y+5,13,3),"#ffcb4e")
	c._r(Rect2(x-6,y+10,16,1),"#b0f1eac0")

static func _bank(c,snow:bool)->void:
	# Pebbles and little ripples along the shallows keep the east bank quiet.
	for plot:Rect2 in [Rect2(31,191,245,43),Rect2(364,191,244,43)]:
		c.draw_rect(plot,Color("#168b9f60") if not snow else Color("#89bfbf50"))
		for j in 25:
			var x:=int(plot.position.x)+posmod(j*139,229)
			var y:=194+posmod(j*47,37)
			var offset:=roundi(3.0*sin(c._clock*2+j*1.6))
			c._r(Rect2(x+offset,y,6+offset,1),"#bbf4e987")
			c._r(Rect2(x+4+offset,y+1,7,1),"#6296a999")
			if j%3!=0:
				y=(187 if j%2 else 238)+roundi(2*sin(x*0.073))
				c._r(Rect2(x,y,5,2),"#544f4299")
				c._r(Rect2(x+1,y-1,3,2),"#c1b48c")
	for x in [246,413]:
		c._r(Rect2(x,158,3,26),"#74422c")
		c._r(Rect2(x+1,158,1,25),"#eda969")
		c.draw_arc(Vector2(x+1,168),6,0,TAU,20,Color("#f9e9c4"),4)
		for i in 4:c.draw_arc(Vector2(x+1,168),6,PI*0.5*i,PI*(0.25+0.5*i),4,Color("#e34327"),4)

static func draw(c,swimming:bool,shelter:bool,serving:bool)->void:
	var season:String=c._farm.season_name()
	var minute:int=c._farm.minute_of_day
	var snow:=season=="Winter"
	var wet:bool=c._farm.weather_name() in ["Rain","Snow"]
	var dark:=minute<430 or minute>1110
	var guests:=not snow and not wet and minute>=650 and minute<1050
	var leaf:=10 if season=="Summer" else (9 if season=="Spring" else (11 if season=="Autumn" else 12))
	for p:Vector3 in [Vector3(55,115,59),Vector3(83,105,43),Vector3(134,103,45),Vector3(385,115,58),Vector3(428,112,42),Vector3(591,116,49),Vector3(66,293,62),Vector3(99,285,44),Vector3(545,275,41),Vector3(584,297,60)]:
		c._ellipse_shadow(Vector2(p.x,p.y),p.z*0.8,9)
		Ink.sprite(c,"courtyard",leaf if int(p.x)%4!=2 else 8,Rect2(p.x-p.z/2,p.y-p.z,p.z,p.z))
	for x in [43,96,235,385,545,560,587]:
		c._object(7 if x%3==0 or snow else 12,Vector2(x,279+posmod(x,15)),Vector2(26,18))
	_flagstones(c,Vector2(292,265),Vector2(197,281),7)
	_flagstones(c,Vector2(368,263),Vector2(457,272),6)
	_flagstones(c,Vector2(479,143),Vector2(527,134),4)
	Ink.sprite(c,"courtyard",15,Rect2(169,118,27,14))
	_bank(c,snow)
	_pension(c,shelter and dark,snow)
	_restaurant(c,serving and dark,snow,serving)
	if serving:_host(c,wet)
	if swimming:_swimmers(c)
	_deck(c,season=="Summer",guests,wet or snow)
	if wet and shelter:
		Ink.sprite(c,"neighbors",15,Rect2(228,85,19,24))
	if guests:
		_parasol(c,396,273,"#258e94")
		Ink.sprite(c,"porch_objects",0,Rect2(381,262,18,16))
		_dog_walk(c)
	else:
		Ink.sprite(c,"park",1,Rect2(474,264,34,18))

static func _flagstones(c,start:Vector2,end:Vector2,n:int)->void:
	for j in n:
		var p:=start.lerp(end,float(j)/n).round()
		var odd:=j%2
		p.y+=(-1 if odd else 1)
		c._r(Rect2(p.x-4,p.y-1,10,5),"#675543a9")
		c._r(Rect2(p.x-5,p.y-2,12,4),"#a4987b" if odd else "#bea788")
		c._r(Rect2(p.x-3,p.y-3,8,1),"#dfcfac")
		c._r(Rect2(p.x+2,p.y,2,1),"#908676")

static func _host(c,wet:bool)->void:
	# The cook carries a serving from the outdoor pot
	# to the veranda. At busy times the owner greets the guests.
	var happy:bool=c.avatar.distance_to(Vector2(525,135))<38 and not wet
	var beat:=fposmod(c._clock,16.0)
	var t:=clampf((beat-3.0)/4.0,0.0,1.0)-clampf((beat-10.0)/4.0,0.0,1.0)
	var going:bool=(beat>3 and beat<7) or (beat>10 and beat<14)
	var x:=roundi(453+t*41)
	var y:=roundi(137+sin(t*PI)*6)
	if wet:
		x=554
		y=124
		going=false
	var step:float=sin(c._clock*(10.0 if going else 2.25))
	if going:y-=roundi(absf(step)*1.6)
	var wave:bool=happy or (c._farm.minute_of_day>=700 and c._farm.minute_of_day<820)
	var h:=30+roundi(step)
	var flip:bool=beat>=10
	var alpha:=clampf((c.avatar.distance_to(Vector2(x,y))-6.0)/12.0,0.25,1.0)
	c._ellipse_shadow(Vector2(x,y),20,6)
	Ink.sprite(c,"yeon_folk",5,Rect2(x-11,y-h,22,h),Color(1,1,1,alpha),true,flip)
	if wet:return
	if wave:
		var y2:=137+roundi(sin(c._clock*4.0))
		var visible:=clampf((c.avatar.distance_to(Vector2(560,137))-5.0)/12.0,0.25,1.0)
		c._ellipse_shadow(Vector2(560,138),18,6)
		Ink.sprite(c,"yeon_folk",1,Rect2(548,y2-30,24,30),Color(1,1,1,visible),true,true)
		var side:=-1
		for j in [-1,0,1]:
			var a:=Vector2(560+11*side,y2-16+j*3)
			var b:=a+Vector2(side*(3+sin(c._clock*7)),j*2)
			c.draw_line(a,b,Color("#fff0a2"),1.4)
	if going and not flip:
		c._r(Rect2(x-2,y-12,12,2),"#672b1d")
		Ink.sprite(c,"bapsang",8,Rect2(x-1,y-18,10,7))
	elif beat<3.0:
		var end:=Vector2(x+12+sin(c._clock*3)*2,y-23)
		c.draw_line(Vector2(x+5,y-12),end,Color("#63331f"),2)
		c.draw_circle(end,2.0,Color("#e2e6dd"))

static func _dragonfly(c,x:int,y:int)->void:
	var beat:float=sin(c._clock*22)
	for side in [-1,1]:
		c.draw_line(Vector2(x,y),Vector2(x-4,y+side*(3+beat*1.5)),Color("#edf8f5ca"),1.6)
		c.draw_line(Vector2(x,y),Vector2(x+3,y+side*(3+beat)),Color("#edf8f5ca"),1)
	c._r(Rect2(x-4,y,7,1),"#b12c21")
	c._r(Rect2(x+1,y-1,2,2),"#f57032")

static func _dog_walk(c)->void:
	# The pup and its owner pause to watch a dragonfly at the water's edge.
	var t:float=c._clock
	var phase:=sin(t*0.48)
	var x:=roundi(464+46*clampf(phase*1.28,-1.0,1.0))
	var idle:=absf(phase)>0.78
	var flip:=cos(t*0.48)<0
	var y:=277+roundi(3*phase)
	var dy:=roundi(sin(t*2.0)) if idle else roundi(absf(sin(t*10))*2)
	var dir:=(-1 if flip else 1)
	c._ellipse_shadow(Vector2(x,y),27,7)
	Ink.sprite(c,"neighbors",14,Rect2(x-15,y-33-dy,30,33),Color.WHITE,true,flip)
	if not idle:
		c._r(Rect2(x-6,y+1,4,1),"#ede1b8")
		c._r(Rect2(x+1,y,4,1),"#ede1b8")
	elif sin(t*5)>0:
		var ax:=x+dir*13
		c._r(Rect2(ax,y-23,1,4),"#ffbd42")
		c._r(Rect2(ax,y-18,1,1),"#ffc744")
	_dragonfly(c,x+dir*16+roundi(10*sin(t*2.0)),y-29+roundi(7*sin(t*1.9)))
