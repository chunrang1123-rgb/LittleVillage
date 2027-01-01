extends RefCounted
## Region-local movement and observation. A sighting never shares the hit list,
## collision grid or daily reward of the optional outdoor battle.
const Book=preload("res://scripts/mountain_journal.gd")
const Trees=preload("res://scripts/glade_art.gd")
const Cliffs=preload("res://scripts/ridge_fauna_art.gd")
const Trail=preload("res://scripts/trail_walk.gd")
const JournalPage=preload("res://scripts/sighting_page.gd")
const REACH:=130.0
const SPEED:=[32,45,51,42,50,28,49,30,23,33,36,19]
const WANDER:=[36,39,51,58,53,46,43,51,52,42,73,7]
var creatures:Dictionary={}
var page:=-1
var badge:=""
var t:=0.0
var target:=-1
var timebox:=-1
var guide:=-1

static func draw_creature(c:CanvasItem,i:int,p:Vector2,clock:float,left:bool,moving:bool,k:float)->void:
	if i<=5:Trees.paint(c,Book.IDS[i],p,clock,left,moving,k)
	else:Cliffs.paint(c,Book.IDS[i],p,clock,left,moving,k)

func reset()->void:
	creatures.clear()
	page=-1
	guide=-1
	badge=""
	t=0
	target=-1
	timebox=-1

func populate(area)->void:
	var f=area._farm
	var stamp:int=f.day*24+floori(f.minute_of_day/60.)
	if timebox==stamp:return
	timebox=stamp
	for i in Book.IDS.size():
		if Book.zone(i)!=area.id or not Book.appears(i,f.day,f.minute_of_day):
			creatures.erase(i)
			continue
		if not creatures.has(i):
			creatures[i]={"p":Book.HOME[i],"left":i%2==1 and i!=11,"moving":false,"flee":0.0,"away":Vector2.ZERO,"startle":0.0}

func _clear(area,i:int,p:Vector2)->bool:
	if i==10:return Trail.Lake.inside(p-Trail.BASIN,false,-8.) and p.y>890
	return not area.blocked(p) and p.distance_to(area.wild.HOME)>71

func _step(area,i:int,b:Dictionary,dt:float)->void:
	var home:Vector2=Book.HOME[i]
	var p:Vector2=b.p
	var d:=p.distance_to(area.avatar)
	var phase:float=t*(.42+.04*(i%4))+area._farm.day*1.37+i*4
	var wish:Vector2=home+Vector2(clampf(1.45*cos(phase),-1,1)*WANDER[i],sin(phase*2.)*(2 if i==11 else 9))
	var speed:float=SPEED[i]
	b.startle=maxf(0,b.startle-dt)
	b.flee=maxf(0,b.flee-dt)
	if i==0 and d<111 and area.avatar.distance_to(home)<131:
		wish=area.avatar+area.avatar.direction_to(p)*41
	elif i==11:
		b.left=false
	elif i!=10 and d<(89 if area._held([KEY_SHIFT]) or area._farm.rider.running or area._farm.rider.mounted else 40) and area.walking and b.startle<=0:
		b.flee=.75
		b.startle=3.4
		b.away=p+(area.avatar.direction_to(p)*104.0)
	if b.flee>0:
		wish=b.away
		speed*=4.6
	elif b.startle>0: wish=p
	elif i not in [0,10,11] and absf(cos(phase))>.84 and p.distance_to(home)<WANDER[i]+3:
		wish=p
		if d<125:b.left=area.avatar.x<p.x
	# Test the actual terrain and slide along banks. Bounded steps keep the
	# motion stable on long frames and when the runner arrives from a bridge.
	var q:=p.move_toward(wish,minf(speed*dt,6.))
	if not _clear(area,i,q):
		var beside:=Vector2(q.x,p.y)
		if _clear(area,i,beside):q=beside
		elif _clear(area,i,Vector2(p.x,q.y)):q=Vector2(p.x,q.y)
		else:q=p
	b.moving=p.distance_squared_to(q)>.0001
	if absf(q.x-p.x)>.025 and i!=11:b.left=q.x<p.x
	b.p=q

func advance(area,dt:float)->void:
	t+=dt
	populate(area)
	for i in creatures:_step(area,i,creatures[i],dt)
	target=nearest(area)

func nearest(area)->int:
	var best:=REACH+32
	var choice:=-1
	for i in creatures:
		var b:Dictionary=creatures[i]
		var d:float=b.p.distance_to(area.avatar)
		if d<best and (i==10 or d<REACH) and b.startle<=0 and area.sight().grow(-4).has_point(b.p):
			best=d
			choice=i
	return choice

func open(area)->void:
	populate(area)
	var f=area._farm
	var journal=f.mountain_journal
	page=nearest(area)
	badge=""
	if page>=0:
		var fresh:bool=journal.observe(page,f)
		if fresh:
			badge="첫 만남" if journal.entries[Book.IDS[page]][3]==1 else "다시 만난 날"
		else:badge="오늘의 관찰"
		if guide==page:guide=-1
	else:
		page=guide if guide>=0 else (0 if area.id=="backmountain" else 6)
	area._keys.clear()
	area.walking=false
	area.queue_redraw()

func key(area,k:int)->void:
	match k:
		KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D,KEY_TAB:
			page=posmod(page+(-1 if k in [KEY_LEFT,KEY_A] else 1),Book.IDS.size())
			badge=""
		KEY_ESCAPE,KEY_B:page=-1
		KEY_ENTER,KEY_KP_ENTER:
			if Book.zone(page)==area.id:
				guide=-1 if guide==page else page
				page=-1
			else:badge="다른 산길에 있어요"
	area._keys.clear()
	area.queue_redraw()

func scene(area)->void:
	var season:int=area._farm._season_index()
	for i in creatures:
		var b:Dictionary=creatures[i]
		var p:Vector2=b.p.round()
		if not area.view.grow(58).has_point(p):continue
		if i==10:
			for n in 3:
				var v:=fposmod(t+n*.49,1.47)/1.47
				for side in [-1,1]:
					var q:=p+Vector2(side*(25+14*v),-2+v*5)
					area.draw_line(q,q+Vector2(6*side,1),Color(.87,1,1,1-v),1.7)
		if i==11:
			for r in 5:area.draw_circle(p-Vector2(0,14),46-6*r,Color("ffc44614"))
		var scale:=1.18 if i in [1,2,3] else 1.06
		draw_creature(area,i,p,t*(1.7 if b.flee>0 else 1.)+i,b.left,b.moving,scale)
		if i==7 and season<2:
			var kid:=p+Vector2(34 if b.left else -34,8)
			if not area.blocked(kid):draw_creature(area,i,kid,t*1.25+.32,b.left,b.moving,.63)
		if i==10:
			for n in 5:
				area.draw_rect(Rect2(p.x-16+7*n,p.y-2+round(sin(4*t+n)),6,2),Color("bdffffa0"))
		if area.wild.active:continue
		if b.startle>2.5:area._tag(p-Vector2(0,46),"!",35,true)
		elif target==i:
			var lift:=54. if i==4 else (39. if i not in [1,2,3] else 33.)
			area._tag(p-Vector2(0,lift+2*sin(3*t)),"B  관찰",56,true)
	var forest:bool=area.id=="backmountain"
	if not forest and area.view.has_point(Vector2(1576,495)):area._tag(Vector2(1576,495),"바윗골 계곡",73)
	var marker:Vector2=Vector2(720,455) if forest else Vector2(1414,647)
	if area.view.has_point(marker):
		area._tag(marker,"↓ 달비연못" if forest else "↓ 솔비폭포",72)
	var pool:=Trail.POND if forest else Trail.BASIN
	if area.view.has_point(pool+Vector2(-127,-52)):
		area._tag(pool+Vector2(-127,-52),"달비연못" if forest else "솔비폭포",75)

func hint(area)->String:
	if target>=0 and creatures.has(target):
		var known:bool=Book.IDS[target] in area._farm.mountain_journal.entries
		return "B  %s 관찰하기   ·   %s"%[Book.NAMES[target] if known else "살며시", "낯익은 발소리에 꼬리를 흔들어요." if target==0 else "한 발 물러서서 지켜보세요."]
	if guide>=0:
		var v:Vector2=Book.HOME[guide]-area.avatar
		var compass:String=["동","남동","남","남서","서","북서","북","북동"][posmod(roundi(v.angle()*4./PI),8)]
		var line:String=Book.CLUES[guide] if not creatures.has(guide) else "발소리를 낮추고 천천히 다가가세요."
		return "%s  ·  %s쪽 %dm  ·  %s  ·  B 수첩"%[Book.ZONES[guide],compass,roundi(v.length()/10),line]
	if area.bank()!="":
		if area.bank()=="pond":return "달비연못   ·   보름 무렵 밤에 물에 뜬 달을 보러 오는 손님이 있대요."
		if area.avatar.distance_to(Trail.BASIN)<184:return "솔비폭포   ·   이른 아침과 저녁에 잔물결 사이로 수달이 고개를 내밀어요."
		return "B 산길 수첩   ·   물소리를 따라 작은 발자국을 찾아보세요."
	return ""
