extends RefCounted
## 640 × 130 living panorama for the three long-term activities. All variation
## comes from the landscape or the planted plot, never the simulation RNG.
const Art = preload("res://scripts/minhwa_art.gd")
const SKY := [Color("78c5dc"),Color("51a5cf"),Color("e59d6f"),Color("94aec8")]
const LIGHT := [Color("fdf1c8"),Color("d5f6ee"),Color("ffdb94"),Color("f9f4eb")]
const RIDGE := [Color("47776c"),Color("2f6261"),Color("90524b"),Color("4b657d")]
const HEDGE := [Color("598438"),Color("32673f"),Color("a55d35"),Color("668293")]
const GRASS := [Color("a8c85c"),Color("81b64b"),Color("d9a345"),Color("dbe6e7")]
const FLOWER := [Color("ffa0b1"),Color("f7f6df"),Color("ed662d"),Color("fffdf6")]
const INK := Color("352434")
const CREAM := Color("fff3ce")
const YELLOW := Color("ffcb5d")
const DARK := Color("1d4246")
# Glaze, lid fabric. The pots remain readable even when their seal is hidden.
const CLAY := [Color("866554"),Color("8a5d4a"),Color("a75a32"),Color("5f4141"),Color("954235"),Color("a4502e")]
const SEAL := [Color("ceb294"),Color("818951"),Color("db9b43"),Color("4c8990"),Color("c53c29"),Color("f38734")]
const BODY := [16,17,19,21,22,23,24,24,24,24,23,22,21,20,19,17,16]
var c
var s:int
var t:float
var weather:String

func paint(canvas,kind:int)->void:
	c=canvas
	s=c.f._season_index()
	t=c.clock
	weather=c.f.weather_name()
	match kind:
		0:_yard()
		1:_farm()
		2:_mountain()
		3:_pantry()
	if kind!=3:_air(kind)
	c=null

func _air(kind:int)->void:
	# In dry weather, pollen and leaves drift across the open hillside.
	var rain:=weather=="Rain"
	var snow:=weather=="Snow"
	if rain or snow:
		c.b(0,32,640,130,Color("3c517228") if rain else Color("e2f2ff15"))
	for j in (70 if rain else 45 if snow else 14):
		var phase:=fposmod(j*37.17+t*(2.1 if rain else .22 if snow else .14),1.0)
		var x:=fposmod(j*129+t*8+phase*(18 if rain else 25)+cos(t+j)*3,640)
		var y:=phase*127+32
		if kind==0 and (x<27 or (61<=y and y<=101 or 117<=y and y<=157) and x<606):continue
		if rain:
			c.b(x,y,1,4,Color("cfe7f26b"))
			c.b(x+1,y+4,1,3,Color("cfe7f26b"))
		elif snow or s==3:
			c.b(x,y,2+j%2,2+j%2,Color("fffafdcb"))
		elif (s==0 or s==2) and (kind==2 or x<110 or x>530):
			c.b(x,y,4,2,FLOWER[s])
			c.b(x+sin(t*4+j)*2,y-1,2,3,LIGHT[s])
		elif kind==2:
			c.b(x,161-127*phase,2,2,Color(CREAM,.44+.36*sin(t*3+j)))

func _sky(foot:int)->void:
	var wet:=weather=="Rain" or weather=="Snow"
	var glow:Color=LIGHT[s].lerp(Color("b7c8cc"),.6 if wet else 0)
	for j in 12:
		c.b(0,32+j*6,640,6,SKY[s].lerp(glow,.28+j*.065))
	if not wet:
		for j in 6:
			c.b(438+j*2,44-j*2,33-j*4,11+j*4,Color("ffefaf26"))
		c.b(444,44,21,11,CREAM)
		c.b(447,41,15,17,CREAM)
		c.b(450,39,9,21,CREAM)
	for j in 7:
		var x:=fposmod(j*131+t*1.9,774)-90
		var y:=35+(j*7)%14
		for k in 3:c.b(x+k*12,y-k*3,63-k*21,3,Color("fff9e797"))
	for layer in 3:
		var col:Color=RIDGE[s].lerp(glow,.6-.18*layer)
		for x in range(0,640,5):
			var a:=float(x)/36.0
			var y:=foot-32+10*layer+2*roundi(4*sin(a+layer)+2*cos(2*a-.8*layer)+cos(6*a+layer))
			c.b(x,y,5,foot-y+5,col)
			if layer==2:c.b(x,y-1-x%4,3,6,col.lightened(.06))
	for j in 38:
		var x:=j*17
		var y:=foot-j*13%8
		var leaf:Color=HEDGE[s].lerp(GRASS[s],.07*(j%7))
		c.b(x-4,y-6,23,15,leaf.darkened(.12))
		c.b(x,y-10,14,11,leaf)
		c.b(x+3,y-12,7,4,leaf.lightened(.15))
	for i in 3:
		var x:=16+fposmod(t*14+16*i,608)
		var y:=42+i%2*5+3*sin(t*.9)
		for n in [-1,1]:
			c.b(x+n*2,y,3,2,RIDGE[s])
			c.b(x+n*4,y+roundf(sin(5*t+i)*2),2,2,RIDGE[s])

func _flowers(x:int,y:int,n:int)->void:
	for i in n:
		var px:=x+i*7
		var py:=y-4-(i*11+x)%8
		var bend:=sin(t*1.8+px)*1.4
		c.b(px,py,2,y-py,HEDGE[s])
		c.b(px-3,py+4,6,2,GRASS[s])
		c.b(px+2,py+2,4,3,HEDGE[s].lightened(.14))
		if i%3!=0:
			c.b(px+bend-2,py-1,6,3,FLOWER[s])
			c.b(px+bend,py-3,2,6,FLOWER[s])
			c.b(px+bend,py-1,2,2,YELLOW if s!=3 else CREAM)

func _yard()->void:
	_sky(84)
	# Warm clay wall, a curving course of celadon-grey giwa and red rafters.
	c.b(26,55,588,34,Color("935837"))
	c.b(28,59,584,23,Color("d69f68"))
	for j in 6:
		var x:=29+j*116
		c.b(x-5,52,11,36,Color("643b30"))
		c.b(x-3,55,4,31,Color("a56339"))
		if j<5:
			c.b(x+6,59,105,4,Color("ad7045"))
			c.b(x+8,77,101,2,Color("e6b278"))
	for j in 74:
		var x:=24+j*8
		var y:=42-roundi(9*pow(absf((j-36.5)/36.5),9))
		c.b(x,y-1,8,19,Color("372f38"))
		c.b(x,y,8,11,Color("48526a"))
		c.b(x,y+1,3,10,Color("2a3847"))
		c.b(x+3,y+1,2,10,Color("76899b"))
		c.b(x,y-2,8,3,Color("303c4f"))
		c.b(x,y-2,8,1,Color("9babb3"))
		c.b(x+1,y+11,6,4,Color("667789"))
		c.b(x+2,y+12,4,2,Color("384758"))
		c.b(x+1,y+15,5,2,Color("a56339"))
		if s==3:c.b(x,y-3,8,5,Color("ecf4ed"))
	c.b(0,83,640,80,GRASS[s].darkened(.14))
	for j in [0,1]:
		# Two tiers of warm, uneven paving, leaving room to add more pots.
		var y:int=102+j*56
		c.b(29,y-20,580,36,Color("766052"))
		c.b(22,y+4,594,15,Color("755544"))
		for k in 16:
			var x:=23+k*37
			var stone:=Color("c7a480").lightened(k*13%9*.019)
			if s==3:stone=stone.lerp(Color("d8e0de"),.6)
			c.b(x+6,y-19,36,23,stone)
			c.b(x,y-8,37,12,stone.lightened(.085))
			c.b(x,y+5,36,13,stone.darkened(.26))
			c.b(x+1,y+5,35,2,stone)
			c.b(x+7,y-6,11,2,Color("e5cf9a"))
			c.b(x+20,y+11,8,3,Color("816556"))
	c.b(22,121,596,17,Color("9c8266"))
	c.b(22,121,596,4,Color("695043"))
	Art.tile(c,6,Rect2(29,82,581,80),Color(1,1,1,.15),134)
	Art.sprite(c,"courtyard",9+s,Rect2(-52,8,123,116))
	Art.sprite(c,"courtyard",8,Rect2(579,13,128,115))
	for x in [0,613]:
		_flowers(x,146,4)
		_flowers(x,162,6)
	var page:int=c.jar/10*10
	var here:int=c.h.onggi.slots.size()-page
	if here<=4:
		Art.sprite(c,"courtyard",7,Rect2(505,44,75,57))
	if here<=5:
		Art.sprite(c,"courtyard",6,Rect2(76,104,74,56))
		Art.sprite(c,"porch_objects",3,Rect2(478,108,60,52))
		Art.sprite(c,"world_objects",12,Rect2(537,115,58,47))
	for n in 10:
		var x:=87+n%5*116
		var y:=102+n/5*56
		if n+page<c.h.onggi.slots.size():
			_pot(n+page,x,y)
		elif n!=4 and (here>5 or n in [6,7,8]):
			for k in 4:
				c.b(x-7+k*3,y-8-k,4,2,Color("a28366"))
				c.b(x-7+k*3,y-8+k,4,2,Color("a28366"))
				c.b(x+7-k*3,y-8-k,4,2,Color("a28366"))
				c.b(x+7-k*3,y-8+k,4,2,Color("a28366"))

	if c.h.seed_day>0:_keeper()

func _pot(i:int,x:int,y:int)->void:
	var o=c.h.onggi
	var pot:Dictionary=o.slots[i]
	var selected:bool=i==c.jar
	var k:int=pot.k
	var clay:Color=CLAY[k]
	var lid:Color=SEAL[k]
	var edge:=Color("381f27")
	var finish:=clay.lightened(.27)
	var dark:=clay.darkened(.33)
	# Broad shoulders, a narrow foot, and reflected bands in the glaze.
	c.b(x-30,y-5,64,6,Color("3c29243f"))
	c.b(x-23,y-3,49,5,Color("4021227a"))
	if selected:
		for j in 4:
			c.b(x-33-j*4,y-45+j*4,66+j*8,46-j*5,Color("ffed8449"))
		c.b(x-39,y-1,78,3,YELLOW)
		var dy:=y-50+roundi(1.4*sin(t*4))
		for j in 4:c.b(x-6+2*j,dy+j*2,13-j*4,2,YELLOW)
	for j in BODY.size():
		var w:int=BODY[j]
		var a:=y-35+j*2
		c.b(x-w,a,w*2,3,edge)
		c.b(x-w+2,a,w*2-4,2,dark)
		c.b(x-w+3,a,w+9,2,clay if j<13 else dark)
		if j<11:c.b(x-w+6,a,4,2,finish)
		if j in [3,4,7]:c.b(x-w+7,a,3,2,Color("ffe7bc"))
		if j in [4,6,9,11,13]:c.b(x+w-5,a,2,2,clay.lightened(.14))
		if j>=11:c.b(x-w+8,a,2+j%3,2,clay.lightened(.065))
	for side in [-1,1]:
		c.b(x+side*23-4,y-29,9,5,edge)
		c.b(x+side*23-3,y-28,6,2,finish)
		c.b(x+side*23-2,y-27,4,2,dark)
	c.b(x-14,y-33,12,2,finish)
	c.b(x-12,y-33,6,1,CREAM)
	c.b(x-15,y-2,30,2,edge)
	for dy in [-29,-11]:
		c.b(x-19,y+dy,38,2,dark)
		c.b(x-12,y+dy,24,1,finish)
	c.b(x-17,y-38,34,5,edge)
	c.b(x-15,y-38,30,2,finish)
	if k:
		c.b(x-18,y-39,36,3,lid)
		c.b(x+12,y-36,5,7,lid)
		c.b(x+14,y-31,4,5,lid.lightened(.23))
		c.b(x-20,y-43,40,5,edge)
		c.b(x-17,y-45,34,5,dark)
		c.b(x-15,y-45,24,2,finish)
		c.b(x-5,y-47,10,3,edge)
		c.b(x-4,y-47,6,1,finish)
	else:
		c.b(x-17,y-40,34,3,edge)
		c.b(x-14,y-41,28,1,finish)
		c.b(x-13,y-39,26,2,Color("251b26"))
	if pot.stage==1:
		# Individual tied meju bricks drying beside the vessel.
		c.b(x+32,y-44,3,41,Color("734333"))
		c.b(x+20,y-44,25,3,Color("814f2b"))
		for n in 2:
			var px:=x+26+n*13
			var py:=y-33+n*6
			c.b(px,y-42,2,py-y+42,YELLOW)
			c.b(px-5,py,12,17,edge)
			c.b(px-4,py+1,10,14,Color("aa622d"))
			c.b(px-3,py+2,7,12,Color("e19a43"))
			c.b(px,py-1,2,17,CREAM)
			c.b(px-5,py+7,12,2,CREAM)
	if o.ready(c.f,i):
		_star(x+29,y-38,1.0)
		_star(x+33,y-26,.65)
	c.b(x-17,y-28,34,18,edge)
	c.b(x-16,y-27,32,16,CREAM if k else Color("e1c6a5"))
	c.txt(o.label(i),x-16,y-15,32,11,edge,true)
	c.b(x-54,y-20,29,17,INK)
	c.b(x-53,y-19,27,15,YELLOW if selected else DARK)
	c.txt(str(i+1),x-53,y-7,27,11,INK if selected else CREAM,true)

func _star(x:int,y:int,scale:float)->void:
	var a:=roundi((4+2*sin(t*4+x))*scale)
	c.b(x-2,y-a-2,5,a*2+5,Color("fff36b65"))
	c.b(x-a-2,y-2,a*2+5,5,Color("fff36b65"))
	c.b(x,y-a,1,2*a+1,YELLOW)
	c.b(x-a,y,2*a+1,1,YELLOW)
	c.b(x-1,y-1,3,3,Color.WHITE)

func _keeper()->void:
	# The house's starter lives on a separate stone, outside all ten hit areas.
	c.b(0,131,29,8,Color("6c5144"))
	c.b(0,130,29,4,Color("d6b882"))
	c.b(5,107,19,23,INK)
	c.b(2,111,25,16,INK)
	c.b(4,112,21,14,Color("5e3b31"))
	c.b(6,110,13,17,Color("955536"))
	c.b(6,111,2,8,Color("e2a064"))
	c.b(4,105,21,3,YELLOW)
	c.b(3,102,23,3,INK)
	c.b(7,100,15,2,Color("aa6030"))
	c.b(11,98,7,2,INK)
	c.b(8,112,14,13,CREAM)
	c.txt("씨",8,123,14,11,INK,true)
	_star(21,97,.7)

func _ginseng(x:int,y:int,days:int,large:bool)->void:
	var size:=2 if large else 1
	var bend:=roundi(sin(t*1.4+x)*size)
	var shoot:=mini(4,days/112)
	var stem:=Color("7c3529") if s==2 else Color("43602e")
	c.b(x-size*6,y-1,13*size,2,Color("38253165"))
	if s==3 or (days<28 and large):
		for j in 3:
			c.b(x+3*j-4,y-j*2,5,2,Color("977148"))
			c.b(x-3*j,y-j*2,5,1,Color("d29b59"))
		return
	var top:=y-4*size-shoot*size
	c.b(x-1,top,2,y-top,stem)
	var shade:=Color("758423") if s==2 else Color("22462e")
	var leaf:=Color("ed9d2a") if s==2 else Color("599134")
	var sun:=Color("f7da53") if s==2 else Color("b9d94d")
	for k in [-1,1]:
		var a:int=x+size*k*3+bend
		if large:
			# Five leaflets fan out at the end of each side stem.
			for j in 3:c.b(x+bend+j*2*k,top-j,3,2,stem)
			for dir in [Vector2(.2,1), Vector2(.96,.55), Vector2(.97,-.27),Vector2(.52,-.92),Vector2(-.35,-.87)]:
				var p:=Vector2(a,top-3)
				var d:=Vector2(dir.x*k,dir.y)
				var tip:=p+7*d
				c.b(p.x+4*d.x-2,p.y+4*d.y-1,5,5,shade)
				c.b(p.x+2*d.x-1,p.y+2*d.y-2,4,4,leaf)
				c.b(p.x+4*d.x-1,p.y+4*d.y-1,4,4,leaf)
				c.b(tip.x-1,tip.y-1,3,3,sun)
				c.b(p.x+3*d.x,p.y+3*d.y,2,2,sun)
			continue
		c.b(a-4*size,top-2*size,8*size,3*size,shade)
		c.b(a-3*size,top-3*size,6*size,3*size,leaf)
		c.b(a-2*size,top-4*size,4*size,2*size,sun)
		c.b(a+size*k*2-size,top,3*size,2*size,leaf)
		c.b(a+size*k*3,top+2*size,2*size,size,sun)
	c.b(x+bend-size,top-6*size,2*size,6*size,leaf)
	c.b(x+bend,top-7*size,size,4*size,sun)
	if days>=224 and s!=0:
		var cy:=top-8*size
		c.b(x+bend,cy,1,5*size,stem)
		c.b(x+bend-2*size,cy-2*size,5*size,3*size,Color("a82723"))
		c.b(x+bend-size,cy-3*size,3*size,3*size,Color("ff4528"))
		c.b(x+bend-2*size,cy-2*size,size,size,Color("fff4c6"))
		c.b(x+bend+size,cy-size,size,size,Color("ffc358"))
		if large:
			c.b(x+bend-5,cy-1,4,4,Color("ec3e22"))
			c.b(x+bend+2,cy,3,3,Color("c6281a"))
			c.b(x+bend-5,cy-1,2,2,Color("fff7b7"))

func _farm()->void:
	_sky(92)
	# A distant homestead with a soft trail of chimney smoke.
	for j in 7:
		c.b(327-j*2+sin(t+j)*2,50-j*3,4+j,5,Color(CREAM,.65-.08*j))
	Art.sprite(c,"hillside",1,Rect2(278,38,88,56))
	Art.sprite(c,"courtyard",9+s,Rect2(-25,28,98,74))
	Art.sprite(c,"courtyard",8,Rect2(552,19,109,82))
	c.b(0,92,640,72,GRASS[s])
	for j in 110:
		var x:=posmod(j*j*47+j*31,640)
		var y:=92+(j*43+j*j*7)%69
		c.b(x,y,7+j%19,2,HEDGE[s].lerp(GRASS[s],.68))
		if j%4==0:_flowers(x,y+5,2)
	# The footpath runs behind the lower terrace, then down between the beds.
	for j in range(35):
		var x:=322+roundi(17.0*sin(j*.14))
		c.b(x-j,92+2*j,13+2*j,2,Color("edae68") if s!=3 else Color("abbdd0"))
		c.b(x+sin(j)*10,92+2*j,3+j%5,1,Color(LIGHT[s],.63))
	Art.tile(c,0,Rect2(0,92,640,70),Color(1,1,1,.17 if s==3 else .40),97)
	for j in 64:
		var x:=j*10
		if x>307 and x<365:continue
		c.b(x,113,10,8,Color("674734"))
		c.b(x,113,9,6,Color("988373").darkened(.06*(j%4)))
		c.b(x+1,113,7,1,LIGHT[s])
		if j%7==3:_flowers(x,115,2)
	for j in 6:
		Art.sprite(c,"courtyard",1,Rect2(51+90*j+(47 if j>=3 else 0),75,63,19))
	Art.sprite(c,"world_objects",10,Rect2(116,51,72,54))
	Art.sprite(c,"courtyard",6,Rect2(176,71,49,36))
	Art.sprite(c,"courtyard",13,Rect2(524,75,59,34))
	# The panorama compresses large estates. Each visible shade section
	# represents a sample of the planted area, with its own growth stage.
	var land=c.h.land
	var scale:=mini(12,mini(6,land.capacity)+roundi(1.37*log(maxf(1,land.capacity/6.0))))
	var ages:=PackedInt32Array()
	var used:=0
	var focus:=-1
	for index in land.fields.size():
		var plot:Dictionary=land.fields[index]
		if plot.zone=="farm":
			if index==c.field:focus=used*scale/land.capacity
			used+=plot.units
			while ages.size()<scale and ages.size()*land.capacity/scale<used:
				ages.append(c.f.day-plot.start)
	var cover:int=land.cover_units
	var cut:int=land.prepared(c.f)
	# Keep even a small patch of rye in view after the farm scales up.
	if cover and ages.size()==scale:
		ages.resize(scale-1)
		focus=mini(focus,scale-2)
	if focus>=0:ages[focus]=c.f.day-land.fields[c.field].start
	for i in 12:
		var n:=i+6 if i<6 else i-6
		var x:=10+(i%6)*97+(52 if i%6>2 else 0)
		var y:=109 if i<6 else 158
		if n>=scale:continue
		var point:int=n*land.capacity/scale
		var days:=ages[n] if n<ages.size() else -1
		if n>=ages.size() and cover and (point<used+cover or n==ages.size()):
			_rye(x,y,cut>0 and (n==ages.size() or point-used<cut))
		else:_bed(x,y,days)
		if focus==n and days>0:_star(x+20,y-32,1.1)
	_flowers(0,161,3)
	_flowers(618,161,4)

func _rye(x:int,y:int,ready:bool)->void:
	_bed(x,y,-1)
	for i in 32:
		var u:=x+9+(i*37)%69
		var v:=y-3-(i*7)%10
		var h:=(18 if ready else 7)+(i*17)%6
		var sway:=sin(u*.05+t*2)*2
		c.b(u,v-h,2,h,Color("42632e"))
		c.b(u-2,v-h*.6,2,5,Color("9cbe42"))
		c.b(u+2,v-h*.8,2,6,Color("638b33"))
		c.b(u+sway,v-h-3,2,5,Color("c1d753"))
		if ready:
			c.b(u+sway-1,v-h-5,4,5,Color("ddac41"))
			c.b(u+sway,v-h-7,2,6,Color("ffe583"))

func _bed(x:int,y:int,days:int)->void:
	var soil:=Color("8c5233") if s!=3 else Color("b8c8ce")
	for j in 7:
		c.b(x+10-j*2,y-14+j*2,83,3,soil)
		if j%2==0:c.b(x+10-j*2,y-14+j*2,83,2,soil.darkened(.24))
	if days<0:
		for a in [x+6,x+73]:
			c.b(a,y-15,3,14,Color("743824"))
			c.b(a,y-15,3,3,CREAM)
		return
	for a in [x+13,x+89]:
		c.b(a,y-37,3,24,Color("483634"))
	c.b(x+6,y-14,84,7,Color("2a32337b"))
	for j in 5:
		_ginseng(x+11+15*j,y-4-j%2*2,days,false)
	for a in [x+1,x+80]:
		c.b(a,y-28,4,29,Color("4d3227"))
		c.b(a+1,y-28,1,25,Color("c59050"))
		c.b(a-1,y-19,6,3,Color("705034"))
	# Slanted woven shade panels with pale seams and front binding.
	for j in 7:
		var u:=x+10-j*2
		var v:=y-39+j*2
		c.b(u,v,87,3,Color("27415b"))
		c.b(u+1,v,85,2,Color("366994").darkened((j%3)*.085) if s!=3 else Color("edf0eb"))
		for m in [2,43,82]:c.b(u+m,v,2,3,Color("81b9ca"))
	c.b(x-3,y-25,87,4,Color("1f3148"))
	c.b(x-2,y-24,85,1,Color("5689a3"))

func _mountain()->void:
	_sky(102)
	var land=c.h.land
	var row:Dictionary=land.fields[c.field] if c.field>=0 and c.field<land.fields.size() else {}
	if row.get("zone","farm")=="farm":row={}
	var deep:bool=row.get("zone",c.zone)=="range"
	var shift:int=posmod(int(row.get("x",51))+int(row.get("y",0)),41)
	# Layered hanging branches and filtered light open onto the seed bed.
	for j in 32:
		var x:=(j*47+shift)%640
		var hue:Color=RIDGE[s].lerp(LIGHT[s],.33 if j%2 else .2)
		c.b(x,32+j%6,3+j%5,80,hue)
		for k in range(4):
			c.b(x-k*3,46+3*k+(j*7)%18,8+k*6,4,hue)
	c.b(0,32,640,79,Color("f4f4b128"))
	for j in range(11):
		var x:=j*61-5+shift
		var w:=70+((j*7+j*j*13+shift)%56)
		var texture:=8 if j%3 or deep else 9+s
		Art.sprite(c,"courtyard",texture,Rect2(x-w*.5,-20,w,124),Color("b1c8be") if deep else Color("d5dcb0"),true,j%3==1)
	var moss:Color=HEDGE[s].lerp(GRASS[s],.5 if not deep else .3)
	c.b(0,101,640,62,moss)
	for j in 48:
		var x:=j*97%640
		var y:=101+j*43%61
		c.b(x,y,15+j%24,3,Color(RIDGE[s],.25))
		c.b(x+5,y-3,7+j%15,2,Color(LIGHT[s],.29))
	for j in 22:
		var x:=j*34-51
		var width:=66+j%7
		for m in 3:
			c.b(x+m*3,96+(j%3)-m*3,width-m*6,8,moss.darkened(.35-.09*m))
	Art.tile(c,4,Rect2(0,101,640,61),Color(1,1,1,.21 if s==3 else .43),108)
	Art.sprite(c,"courtyard",15,Rect2(40,82,109,72))
	Art.sprite(c,"world_objects",7,Rect2(473,70,90,69))
	Art.sprite(c,"world_objects",13,Rect2(497,111,54,47))
	Art.sprite(c,"world_objects",14,Rect2(120,98,52,51))
	for x in [-98,530]:
		Art.sprite(c,"courtyard",8,Rect2(x,-57,204,204))
	for j in 50:
		var x:=posmod(j*73+shift,641)
		var y:=108+j*19%54
		if x<157 or x>471:
			_flowers(x,y,2)
		else:
			c.b(x,y,4+j%7,2,Color("d490486e") if s!=3 else CREAM)
	# Uneven lines of fallen leaves mark the patch, even under snow.
	var spots:=[]
	for j in 10:
		var x:int=[310,232,386,185,446,279,358,265,408,332][j]+(j*7+shift)%13
		var y:int=[135,126,133,148,147,156,153,119,156,111][j]+(j*17+shift)%5
		if j>=int(row.get("units",0)):continue
		for k in 5:
			c.b(x-13+k*3,y-3+k%3,15,3,Color("805136") if s!=3 else Color("a9bcc1"))
			c.b(x-8+4*k,y-2+k%5,6,2,Color("d5a257") if s!=3 else CREAM)
		spots.append(Vector2i(x,y))
	spots.sort_custom(func(a,b):return a.y<b.y)
	for p in spots:
		var days:int=c.f.day-row.start
		_ginseng(p.x,p.y,days,true)
		if days>=784:_star(p.x+13,p.y-21,.7)
	for k in [0,1,2]:
		for j in 32:
			c.b(213+k*71-j*3,32+j*4,18+k*7,4,Color("fff2ae20"))
			c.b(237+k*71-j*3,32+j*4,6,4,Color("fff2ae13"))

func _pantry()->void:
	# The six bays line up with the pantry buttons below. Each bay has its
	# own empty basket or crate and fills up as produce comes in.
	c.b(0,32,640,130,Color("422937"))
	for i in 6:
		var x:=61+i*103
		var live:bool=i==c.item
		var count:int=c.h.pantry[i]
		var glow:=Color("ffe898") if live else Color("ffc983")
		c.b(x-48,34,97,118,Color("74412c"))
		for j in 6:
			var u:=x-47+j*16
			c.b(u,34,15,110,Color("925032").darkened(.06*(j%3)))
			c.b(u+1,75,1,49,Color("e9af6455"))
			c.b(u+8,89+j*5%11,2,9,Color("5f332981"))
		# A row of hanji windows beyond the beams.
		c.b(x-45,40,91,39,Color("462633"))
		for j in 5:
			for k in 2:
				var a:=x-41+17*j
				var b:=44+16*k
				c.b(a,b,14,13,LIGHT[s].lerp(glow,.57))
				c.b(a,b,14,3,glow.darkened(.13))
				c.b(a+5,b,2,13,Color("e5aa6d"))
		c.b(x-46,79,93,4,Color("56332d"))
		c.b(x-46,79,93,1,Color("bc7437"))
		for j in range(4):
			c.b(x-43+j*4,83+4*j,15,17,Color("ffed9723"))
		for j in 5:
			c.b(x+39-j*5,83+5*j,7,5,Color("ffe49025"))
		c.b(x-48,121,97,15,Color("bc7144"))
		c.b(x-48,123,97,1,Color("f9bc70"))
		c.b(x-48,130,97,1,Color("8f4c33"))
		if live:
			for j in 4:
				c.b(x-47+5*j,47+j*7,94-j*10,87-j*8,Color("ffd04736"))
		if count>0:
			for j in mini(3,count):
				var u:int=x+[0,-21,21][j] if count==1 else x+[-20,19,0][j]
				var v:int=126 if count==1 else 127 if j==2 else 119
				if i<2:
					Art.sprite(c,"wildfoods",8,Rect2(u-23,v-58,46,56),Color("fae9ad") if i==0 else Color("ecffcd"),true,j%2==1)
					if i==0:c.b(u-12,v-20,22,3,Color("c84728"))
				else:_bottle(u,v,i)
		# One bamboo carrying basket for every harvest, even before filling.
		c.b(x-36,117,72,8,INK)
		c.b(x-33,124,66,10,INK)
		c.b(x-32,119,64,13,Color("a35c2e"))
		c.b(x-35,118,70,3,Color("edb65d"))
		c.b(x-34,119,68,1,Color("ffe29c"))
		for n in 10:
			c.b(x-30+n*6,121,3,10,Color("763d22"))
			c.b(x-31+n*6,122+n%2*3,5,4,Color("ebaa54"))
			c.b(x-31+n*6,128,5,2,Color("c58337"))
		if count>0:
			c.b(x-14,117,28,15,INK)
			c.b(x-13,118,26,13,CREAM)
			c.txt("99+" if count>99 else str(count),x-13,129,26,11,INK,true)
		c.b(x-48,134,97,25,Color("63362e"))
		c.b(x-48,134,97,3,Color("ba6a3b"))
		for side in [-1,1]:
			c.b(x+side*44-2,140,3,4,Color("dc954c"))
		c.b(x-36,138,72,18,INK)
		c.b(x-35,139,70,16,YELLOW if live else Color("eed1a1"))
		c.txt(c.h.NAMES[i],x-35,152,70,12,INK,true)
		if live:
			for j in [-1,1]:
				c.b(x+j*48-1,40,2,119,YELLOW)
			for y in [39,157]:c.b(x-49,y,98,2,YELLOW)
			_star(x+34,56+roundi(2*sin(t*1.8)),.94)
		for j in 3:
			var phase:=fposmod(t*.095+j*.28+i*.36,1)
			c.b(x-26+posmod(29*j+i*47,55)+sin(t+j)*3,106-phase*54,2,2,Color(CREAM,.69*sin(phase*PI)))
	for j in 7:
		var x:=10+j*103
		c.b(x-3,36,6,126,Color("422027"))
		c.b(x-2,36,3,122,Color("ac5d39"))
		c.b(x-4,37,8,6,Color("67372a"))
	c.b(0,32,640,6,Color("513029"))
	c.b(0,35,640,2,Color("bf7242"))

func _bottle(x:int,y:int,k:int)->void:
	var clay:Color=CLAY[k]
	var lid:Color=SEAL[k]
	if k==5:
		# Golden carrot wine in a corked bottle.
		c.b(x-7,y-56,14,26,INK)
		c.b(x-12,y-40,24,35,INK)
		c.b(x-15,y-36,30,30,INK)
		c.b(x-5,y-53,10,21,Color("a59975"))
		c.b(x-10,y-38,20,14,Color("bfad7e"))
		c.b(x-13,y-34,26,28,Color("d98420"))
		c.b(x+5,y-33,7,23,Color("a2481e"))
		c.b(x-9,y-35,4,25,Color("ffdf71"))
		c.b(x-4,y-55,8,6,Color("c58b4e"))
		c.b(x-8,y-49,16,4,Color("534d36"))
		c.b(x-6,y-49,12,2,CREAM)
		c.b(x-15,y-25,30,10,Color("ffd68c"))
		c.b(x-6,y-23,12,6,Color("d65729"))
		c.b(x-4,y-25,4,3,HEDGE[1])
		return
	for j in 12:
		var w:int=13+roundi(5*sin(j*.3))-(3 if k==3 else 0)
		var v:=y-34+2*j
		c.b(x-w,v,2*w,3,INK)
		c.b(x-w+2,v,2*w-4,2,clay.darkened(.24))
		c.b(x-w+3,v,w+4,2,clay)
		c.b(x-w+5,v,3,2,clay.lightened(.36))
	c.b(x-12,y-42,24,10,INK)
	c.b(x-10,y-40,20,7,clay)
	c.b(x-16,y-45,32,6,INK)
	c.b(x-15,y-43,30,5,lid)
	c.b(x-12,y-45,24,4,lid.lightened(.25))
	c.b(x-12,y-38,24,1,CREAM)
	c.b(x+4,y-39,4,9,lid)
	c.b(x+6,y-32,4,4,lid.lightened(.23))
	c.b(x-6,y-30,12,12,CREAM)
	c.b(x-4,y-28,8,8,lid)
	c.b(x-2,y-26,4,4,CREAM)
