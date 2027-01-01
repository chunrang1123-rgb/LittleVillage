extends RefCounted
## Close-up worktables. No persistent writes here: the enclosing room awards
## only after the cup is emptied or the final sift finishes.
const INK:=Color("362931")
const WOOD:=Color("915334")
const OAK:=Color("da9354")
const PAPER:=Color("fff2d6")
const MINT:=Color("9fdcbd")
const GOLD:=Color("ffdd88")
const TEA:=["녹차","감잎차","뽕잎차"]
const TASTE:=["첫 모금에 맑은 풀 향이 나요.","은은한 단맛 뒤로 가을 산 냄새가 남네요.","구수한 향이 천천히 퍼져요."]
const COLOR:=[Color("88a948"),Color("c36a30"),Color("b8a448")]
const TEA_STAGES:=["찻잎 고르기","물 따르기","향 우리기","한 모금씩"]
const MILL_STAGES:=["메밀 고르기","맷돌 돌리기","가루 체치기"]
const SORT:=[0,1,0,0,1]
const LEFT:=[KEY_LEFT,KEY_A]
const RIGHT:=[KEY_RIGHT,KEY_D]
const UP:=[KEY_UP,KEY_W]
const DOWN:=[KEY_DOWN,KEY_S]
const TAP:=[KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]
var tea:=false
var stage:=0
var steps:=0
var kind:=0
var level:=0.0
var held:=0
var elapsed:=0.0
var motion:=0.0
var warn:=""
var ttl:=0.0
var easing:=0.0
var clock:=0.0
var seed_offset:=0
var finished:=false

func setup(r)->void:
	tea=r.site==3
	seed_offset=(r._farm.day-1)%SORT.size()
	kind=0
	level=0
	clock=0
	finished=false
	advance(0)

func advance(next:int)->void:
	stage=next
	steps=0
	easing=0
	warn=""
	held=0
	elapsed=0
	motion=0

func stop_input()->void:
	if held!=0:level=0
	held=0

func _mistake(s:String)->void:
	warn=s
	ttl=1.25

func tick(dt:float)->void:
	clock+=dt
	elapsed+=dt
	easing=move_toward(easing,steps,dt*5.0)
	motion=maxf(0,motion-dt)
	ttl=maxf(0,ttl-dt)
	if ttl==0:warn=""
	if held!=0:level=minf(1.0,level+dt/1.8)

func strength()->float:
	return clampf(elapsed/(3.5+kind*.55),0,1)

func ready()->bool:
	return strength()>=.48 and strength()<=.85

func right_grain()->bool:
	return SORT[(steps+seed_offset)%SORT.size()]==1

func release(r,key:int)->void:
	if finished or held==0 or key!=held:return
	held=0
	if level>=.56 and level<=.90:
		r._ring(.96)
		advance(2)
	elif level>.9:
		level=0
		_mistake("물이 넘쳤어요. 물을 비우고 다시 부어 봐요.")
	else:_mistake("조금 더 부어도 돼요. 길게 눌렀다가 초록 칸에서 떼세요.")

func press(r,k:int)->void:
	if finished:return
	warn=""
	if tea:_tea(r,k)
	else:_mill(r,k)

func _tea(r,k:int)->void:
	match stage:
		0:
			if k in [KEY_1,KEY_2,KEY_3]:kind=k-KEY_1
			elif k in [KEY_KP_1,KEY_KP_2,KEY_KP_3]:kind=k-KEY_KP_1
			else:return
			r._ring(1+.1*kind)
			advance(1)
		1:
			if k in TAP and held==0:held=k
		2:
			if k not in TAP:return
			if ready():
				r._ring(1.25)
				advance(3)
			elif strength()<.48:_mistake("찻잎이 아직 안 펴졌어요. 향이 조금 더 퍼지게 기다려요.")
			else:
				elapsed=0
				_mistake("살짝 쓴맛이 돌아요. 새 물에 다시 우리고 있어요.")
		3:
			if k not in TAP or motion>0:return
			steps+=1
			motion=.68
			r._ring(1.14+steps*.07)
			if steps==3:
				finished=true
				r._finish()

func _mill(r,k:int)->void:
	match stage:
		0:
			if k not in LEFT and k not in RIGHT:return
			if (k in RIGHT)!=right_grain():
				_mistake("둥근 돌은 오른쪽, 갈색 세모 메밀은 왼쪽 바구니에 담아요.")
				return
			steps+=1
			motion=.34
			r._ring(1.0+steps*.07)
			if steps==5:advance(1)
		1:
			if k not in LEFT and k not in RIGHT:return
			if (steps%2==0)!=(k in LEFT):
				_mistake("손을 바꿔서 반대쪽 어처구니를 밀어 봐요.")
				return
			steps+=1
			r._ring(.65+steps*.05)
			motion=.32
			if steps==8:advance(2)
		2:
			if k not in UP and k not in DOWN:return
			if (steps%2==0)!=(k in UP):
				_mistake("올렸다가 아래로 톡톡 털어 주세요.")
				return
			steps+=1
			motion=.3
			r._ring(1.1 if steps%2 else .85)
			if steps==6:
				finished=true
				r._finish()

func click(r,pt:Vector2)->void:
	if pt.y<80 or pt.y>359:return
	if tea:
		if stage==0:
			if pt.x<84 or pt.x>=555:return
			press(r,KEY_1+floori((pt.x-84)/157))
		else:press(r,KEY_SPACE)
	elif stage==2:press(r,KEY_UP if pt.x<320 else KEY_DOWN)
	else:press(r,KEY_LEFT if pt.x<320 else KEY_RIGHT)

func _hint()->String:
	if warn!="":return warn
	if tea:
		match stage:
			0:return "1 · 2 · 3   마시고 싶은 찻잎을 고르세요. 찻잎 접시를 눌러도 돼요."
			1:return "Space 또는 마우스를 길게 누르고 초록 칸에서 떼어 물을 맞추세요."
			2:return "향이 알맞게 퍼졌어요. 지금 Space를 눌러요!" if ready() else "초록 칸까지 우러나면 Space 또는 클릭" if strength()<=.85 else "진하게 우러났어요. Space를 눌러 다시 우려 보세요."
			_:return "Space 또는 클릭으로 천천히 세 모금 마셔요.    %d / 3"%steps
	match stage:
		0:return "갈색 세모 메밀은 ←  ·  둥근 돌은 →     %d / 5"%steps
		1:return "← → 번갈아 눌러 맷돌 돌리기     %d / 8"%steps
		_:return "↑ ↓ 번갈아 눌러 가루 체치기     %d / 6"%steps

# All coordinates below are game pixels. Draw the same table from above for
# sorting, in oblique projection for grinding and at cup height for pouring.
var c

func b(x:float,y:float,w:float,h:float,col:Color)->void:
	c.draw_rect(Rect2(roundf(x),roundf(y),roundf(w),roundf(h)),col)

func oval(x:float,y:float,w:float,h:float,col:Color)->void:
	for i in range(-int(h),int(h)+1,2):
		var rx:=roundi(w*sqrt(maxf(0,1-i*i/(h*h))))
		b(x-rx,y+i,2*rx+1,2,col)

func stroke(x:float,y:float,dx:float,dy:float,w:int,col:Color)->void:
	c.draw_line(Vector2(x,y),Vector2(dx,dy),col,w)

func _back(flat:bool)->void:
	var wall:=Color("39473e") if tea else Color("653d32")
	b(0,32,640,328,wall)
	if not flat:
		for x in range(0,640,32):
			b(x,76,2,167,wall.darkened(.23))
		for i in 2:
			var x:=38+i*434
			b(x-6,87,142,105,INK)
			b(x,91,130,96,Color("98ced4"))
			oval(x+86,121,18,18,Color("ffe4ac"))
			for n in 26:
				var y:=132+sin(i+n*.21)*13
				b(x+n*5,y,5,187-y,Color("609184"))
				b(x+n*5,151+sin(n*.5)*9,5,37-sin(n*.5)*9,Color("375e55"))
			for j in 3:b(x+29+j*33,90,4,98,WOOD)
			for j in 2:b(x,119+j*36,130,4,WOOD)
			b(x-10,187,150,7,OAK)
	var y0:=77 if flat else 222
	for y in range(y0,310,24):
		b(0,y,640,24,WOOD)
		b(0,y+2,640,20,Color("b67643"))
		b(0,y+3,640,2,Color("d99558"))
		for i in 13:b(fposmod(y*13+i*37,635),y+8+(y+i*3)%12,28+i%12,2,Color("9a572f80"))
	for i in 3:
		var x:=i*180-24
		b(x,298,132,3,Color("ffe2be54"))
	b(0,303,640,57,INK)

func _header(tint:Color)->void:
	var names:Array=TEA_STAGES if tea else MILL_STAGES
	var w:=568/names.size()
	b(0,33,640,45,Color("efe1bf"))
	for i in names.size():
		var x:=36+i*w
		var on:bool=i==stage
		c._box(Rect2(x,40,w-5,31),tint if on else Color("dbc198"))
		c._text(("✓" if i<stage else str(i+1))+"   "+names[i],x,61,w-5,13,PAPER if on else INK)

func _pot(level_now:float)->void:
	var angle:=.43 if held else .05
	var pos:=Vector2(246,169)
	if held:pos.y+=sin(clock*6)*2
	c.draw_set_transform(pos,angle)
	var celadon:=Color("609c82")
	for i in 2:
		c.draw_arc(Vector2(-13,-16),41-i*3,PI,TAU,24,INK if i==0 else OAK,11-i*3)
	stroke(25,-2,67,-20,23,INK)
	stroke(25,-2,67,-20,16,celadon)
	stroke(58,-17,83,-21,9,INK)
	stroke(58,-17,82,-21,5,PAPER)
	oval(-8,4,60,37,INK)
	oval(-8,3,56,33,celadon)
	oval(-5,-16,43,12,Color("aed3ae"))
	oval(-8,-29,37,6,INK)
	oval(-8,-32,35,6,celadon)
	oval(-10,-39,8,8,OAK)
	for i in 6:oval(-43+i*13,6+(i%2)*6,3,4,PAPER)
	b(-36,34,53,5,INK)
	c.draw_set_transform(Vector2.ZERO)
	if held:
		var lip:=pos+Vector2(81,-18).rotated(angle)
		for j in 25:
			b(lip.x+j*.95,lip.y+j*j*.07,6,4,Color("c0e7ee"))
			if (j+int(clock*15))%4==0:b(lip.x+1+j*.95,lip.y+j*j*.07,3,3,PAPER)
	oval(365,250,75,8,Color("70391c"))
	oval(365,245,77,7,OAK)
	b(309,201,112,43,INK)
	b(313,203,104,38,Color("d2d4bd"))
	oval(365,201,56,10,INK)
	oval(365,201,51,7,PAPER)
	oval(365,202,46*level_now+1,5,Color("94c4c2"))
	b(358,212,14,27,INK)
	b(361,214,8,23,Color("7b563a"))
	b(361,237-roundi(22*level_now),8,roundi(22*level_now),Color("8ddbd2"))
	for y in [217,224,231]:b(373,y,9,2,INK)

func _gauge(v:float,a:float,z:float)->void:
	b(158,269,324,19,INK)
	b(162,273,316,11,Color("d5b076"))
	b(162+316*a,273,(z-a)*316,11,Color("4b9a65"))
	b(159+v*316,264,7,29,INK)
	b(161+v*316,266,3,25,PAPER)

func _leaves()->void:
	for k in 3:
		var x:=162+157*k
		oval(x,182,67,57,Color("643922"))
		oval(x,176,67,57,PAPER)
		oval(x,176,58,48,Color("d5d0b5"))
		oval(x,177,52,43,Color("f5e8ca"))
		for i in 18:
			var pos:=Vector2(x+cos(i*1.8)*i*1.86,176+sin(i*.9)*i*1.46)
			c.draw_set_transform(pos,i*.91)
			oval(0,0,11,5,Color("425535"))
			oval(0,-1,10,4,COLOR[k].darkened(.03*(i%8)))
			b(-9,0,19,1,GOLD)
		c.draw_set_transform(Vector2.ZERO)
		c._button(Rect2(x-61,244,122,34),str(k+1)+"   "+TEA[k],c._tone,PAPER)

func _steep()->void:
	oval(320,236,128,14,Color("71412c"))
	oval(320,230,129,14,Color("edbd7f"))
	oval(320,226,110,12,WOOD)
	c._cup(Vector2(320,189),2.1,strength())
	oval(320,164,66,11,Color("feeace").lerp(COLOR[kind],strength()))
	for i in 5:
		var dx:float=cos(clock+i*4)*37
		oval(320+dx,164+sin(clock+i)*5,2+strength()*6,3,COLOR[kind].darkened(.27))
	_gauge(strength(),.48,.85)

func _sip()->void:
	var lift:=sin(motion*PI/.68)
	oval(320,242,93,15,Color("813d2c"))
	oval(320,237,86,14,GOLD)
	oval(320,234,64,9,WOOD)
	var y:=211-40*lift
	c._cup(Vector2(320,y),1.4,.57)
	oval(320,y-16,maxf(4,41-steps*11),6,COLOR[kind])
	for signum in [-1,1]:
		var x:int=320+signum*62
		stroke(x+signum*32,255,x,y+6,30,INK)
		stroke(x+signum*32,255,x,y+6,25,Color("487e71"))
		oval(x,y+4,18,15,INK)
		oval(x,y+3,16,13,Color("edb580"))
		for j in 3:b(x-signum*11-3,y-4+6*j,10,4,Color("ffd0a3"))
	for j in 3:
		b(276+j*31,277,25,7,Color("ffdd87") if j<steps else Color("6f4936"))

func _grain()->void:
	for k in 2:
		var x:=157+k*326
		oval(x,183,72,47,INK)
		oval(x,180,68,44,OAK)
		oval(x,180,60,39,Color("694230"))
		for j in 24:
			var dx:=x+cos(j*TAU/24)*65
			var dy:=180+sin(j*TAU/24)*42
			b(dx-2,dy-2,5,4,GOLD)
		for i in steps:
			if SORT[(i+seed_offset)%5]!=k:continue
			oval(x-26+i*13,176+i%2*13,9,7,Color("84817a") if k==1 else Color("ddab70"))
		c._button(Rect2(x-78,242,156,34),"←  메밀" if k==0 else "돌  →",c._tone,PAPER)
	oval(320,184,64,58,PAPER)
	oval(320,183,59,53,Color("e1d2b3"))
	oval(320,185,56,48,Color("fff2d8"))
	if right_grain():
		oval(320,184,31,26,INK)
		oval(320,183,28,23,Color("818482"))
		oval(313,175,16,11,Color("b9b6aa"))
		b(334,188,6,4,INK)
	else:
		for j in 26:
			b(320-j,156+j*2,2*j+1,3,INK)
			if j>2 and j<25:b(322-j,156+j*2,2*j-3,2,Color("a86432") if j>8 else OAK)
		stroke(320,161,319,202,3,GOLD)

func _grind()->void:
	oval(320,242,143,19,Color("76422e"))
	c._mill(Vector2(320,191),1.95,easing*PI*.5)
	for i in steps*6:
		b(218+i*37%199,240+i%9,4,4,PAPER)
	for j in 2:
		c._button(Rect2(102+j*344,166,92,41),["←  왼손","오른손  →"][j],c._tone if j==steps%2 else Color("ead9b5"),PAPER if j==steps%2 else INK)

func _sift()->void:
	var dy:=roundf(13*cos(easing*PI))
	var x:=320+roundf(sin(clock*31)*motion*20)
	oval(320,243,106,17,Color("80472c"))
	oval(320,237,106,15,GOLD)
	oval(320,233,97,14,WOOD)
	if steps>0:oval(320,230,11+steps*13,6+steps*3,PAPER)
	for i in 37:
		var y:=fposmod(clock*127+i*11,65)
		if y<45 or motion>.03:b(252+i*73%132,162+y,3,4,PAPER)
	b(x-87,136+dy,174,32,INK)
	b(x-84,138+dy,168,27,OAK)
	for i in 24:b(x-78+i*7,145+dy,3,16,WOOD)
	oval(x,136+dy,87,13,INK)
	oval(x,135+dy,84,11,GOLD)
	oval(x,135+dy,78,8,Color("e5ddc1"))
	for j in 2:c._button(Rect2(102+j*344,166,92,41),["↑  들기","↓  털기"][j],c._tone if j==steps%2 else Color("ead9b5"),PAPER if j==steps%2 else INK)

func draw(r)->void:
	c=r
	_back(stage==0)
	_header(c._tone)
	if tea:
		match stage:
			0:_leaves()
			1:
				_pot(level)
				_gauge(level,.56,.90)
			2:_steep()
			3:_sip()
	else:
		match stage:
			0:_grain()
			1:_grind()
			2:_sift()
	if stage>0 and tea:c._text(TEA[kind],219,107,202,15,GOLD)
	c._text(_hint(),20,329,600,14,PAPER if warn=="" else Color("ffac96"))
	c._text("Esc   체험 취소    ·    키보드나 마우스로 진행할 수 있어요.",30,349,580,11,GOLD)
	c=null
