extends RefCounted
## Scenic detours are independent of time, ore and monster claims.
## The caller handles persistence and the return to the mine.
const Actor=preload("res://scripts/rural_actor.gd")
const NAMES:=["물소리굴","금빛고드름굴","검은너울굴"]
const REGIONS:=["삼척 환선굴에서 얻은 영감","동해 천곡황금박쥐동굴에서 얻은 영감","제주 만장굴에서 얻은 영감"]
const TITLES:=[
	["지하 물길","비단폭포","다랑논 닮은 휴석"],
	["종유석","박쥐 쉼터","석주"],
	["용암선반","용암유선","용암석주"]]
const NOTES:=[
	["다리 아래로도 물이 흘러요. 멀리서 폭포 소리가 들려요.",
	"찬 물안개가 뺨에 닿아요. 물살이 깊은 굴 안까지 길을 냈어요.",
	"물에 녹아 있던 석회질이 쌓여 작은 논둑 같은 턱을 만들었어요."],
	["천장에서 물이 똑똑 떨어져요. 종유석은 이렇게 아래로 자라요.",
	"등불을 낮췄어요. 박쥐가 쉬는 곳에서는 조용히 지나가요.",
	"바닥에서 자라난 석순이 종유석과 이어져 돌기둥이 됐어요."],
	["옛 용암이 흐르던 높이에 바위 선반이 남았어요.",
	"벽에 나란히 난 줄무늬를 따라가니 용암이 흐른 길이 보여요.",
	"천장에서 흘러내린 용암이 굳었어요. 석회암 기둥과 태생이 달라요."]]
const VERBS:=[["귀 기울이기","물살 살피기","물빛 비추기"],["물방울 관찰","등불 낮추기","석주 올려다보기"],["높이 재기","흐름 그리기","기둥 그리기"]]
const STARTS:=[Vector2i(1,6),Vector2i(21,6),Vector2i(11,7)]
const SPOTS:=[
	[Vector2i(5,4),Vector2i(11,2),Vector2i(20,5)],
	[Vector2i(18,3),Vector2i(10,6),Vector2i(2,2)],
	[Vector2i(5,4),Vector2i(11,1),Vector2i(20,4)]]
const PATHS:=[
	["RRRRUURRRRRRUURRRRRDDDRRRR","RRRRUURRRRRRDDDRRRRRUU","RRRRUULLLUU"],
	["LLLUUULLLLDDDLLLLUUUULLLLLLLL","LLLLLLLUUU","LLLUUULLLLUUULLLLDD"],
	["UUULLLLLL","UUUUUURRRRRRDDD","UUURRRRRRRRR","ULLLLLLUU","URRRRRRUU"]]
const DARK:=Color("102029")
const GOLD:=Color("ffd578")
const MINT:=Color("90f3d9")
const WHITE:=Color("fff4dc")
const PALETTE:=[
	["132835","1b3d49","235969","30757b","40737a","142630","0b1a25","6dddd2"],
	["211c31","40304a","654053","8e5865","9f7167","2c253c","191727","ffa856"],
	["171d2c","2a3446","464660","584553","9c5845","302534","191625","ff8359"]]
const ARROWS:={"U":Vector2i.UP,"D":Vector2i.DOWN,"R":Vector2i.RIGHT,"L":Vector2i.LEFT}
var index:=0
var pos:=Vector2i.ZERO
var seen:=0
var complete:=false
var message:=""
var trail:Dictionary={}
var _colors:Array[Color]=[]
var _face:=Vector2.RIGHT
var _from:=Vector2.ZERO
var _last:=-1
var _time:=0.0
var _previous_phase:=-1.0
var _move_at:=-1.0
var _echo:=-4.0
var _flash:=-4.0

func begin(which:int)->void:
	index=clampi(which,0,2)
	pos=STARTS[index]
	seen=0
	complete=false
	_last=-1
	_previous_phase=-1.0
	_move_at=-1.0
	_time=0
	_echo=-4.0
	_flash=-4.0
	_face=[Vector2.RIGHT,Vector2.LEFT,Vector2.UP][index]
	_from=_point(pos)
	message=["물소리를 따라 나무다리 위 세 곳을 살펴보세요.","박쥐를 깨우지 않게 등불을 낮출 곳을 찾아요.","갈림길 양쪽과 위쪽에서 용암의 흔적을 그려 보세요."][index]
	trail.clear()
	trail[pos]=true
	for strand in PATHS[index]:
		var p:=pos
		for a in strand:
			p+=ARROWS[a]
			trail[p]=true
	_colors.clear()
	for tint in PALETTE[index]:_colors.append(Color(tint))

func _point(p:Vector2i)->Vector2:
	return Vector2(44+24*p.x,100+24*p.y)

func _location()->Vector2:
	return _from.lerp(_point(pos),clampf((_time-_move_at)*10,0.0,1.0))

func step(dir:Vector2i)->void:
	if dir.length_squared()!=1:return
	_face=Vector2(dir)
	if not trail.has(pos+dir):
		message="난간 밖은 보호 구역이에요. 나무 길을 따라 걸어요."
		return
	_from=_location()
	_move_at=_time
	pos+=dir
	var k:int=SPOTS[index].find(pos)
	if k>=0:
		message=NOTES[index][k] if seen&(1<<k) else TITLES[index][k]+"   ·   E  "+VERBS[index][k]
	elif complete:message="세 곳을 모두 기록했어요. 언제든 갱도로 돌아갈 수 있어요."
	else:message=["수면 위로 비치는 금빛 표식을 찾아요.","동굴 속 돌은 손대지 않고 눈으로만 살펴요.","갈림길에서 위로 오르면 동굴 벽을 볼 수 있어요."][index]

func act()->void:
	var k:int=SPOTS[index].find(pos)
	if k<0:
		message="금빛 표식이 있는 곳까지 다가가서 E를 누르세요."
		_echo=_time
		return
	_last=k
	seen|=(1<<k)
	complete=seen==7
	_flash=_time
	message=NOTES[index][k]

func _glow(c,p:Vector2,r:int,tint:Color)->void:
	for i in range(4,0,-1):
		c.draw_circle(p,r*i/4.0,Color(tint,0.055))

func _cliffs(c)->void:
	var col:=_colors
	c._box(0,0,640,360,col[0])
	for band in 4:
		for i in 81:
			var x:=i*8
			var cut:=roundi(16*sin(0.024*x+band*1.9)+8*sin(0.11*x+band))
			var y:int=204-30*band+cut+((i*7+band)%11)-abs(i-40)
			c._box(x,32,8,y-32,col[3-band])
			if i%3==0:c._box(x+2,y-10,3,16,col[3-band])
	for side in 2:
		for i in 13:
			var x:=572+i*5 if side else 60-i*5
			var y:=38+i*13
			c._box(x-8,y,12,245-y,col[1])
			for j in 7:
				var h:=5+posmod(i*19+j*31,17)
				c._box(x-8,y+19*j,12,h,col[0])
	for j in 23:
		var x:=j*29+4
		var h:=12+int(absf(sin(j*4.33))*49)
		_peak(c,x,31,9+j%7,h,false,col[1],col[0])
	for i in 108:
		var x:=i*6
		var y:=40+roundi(7*sin(x*.064))+posmod(i*7,11)+maxi(0,abs(i-54)-34)*3
		c._box(x,20,7,y-20,col[6])
		c._box(x,y,6,2+i%6,col[5])

func _peak(c,x:int,base:int,w:int,h:int,up:bool,lit:Color,shade:Color)->void:
	for i in range(0,h,4):
		var r:=maxi(1,roundi(w*pow(1.0-float(i)/h,1.35))+int((i+x)%11==0))
		var y:=base-i-4 if up else base+i
		c._box(x-r,y,2*r+1,4,shade)
		c._box(x-r,y,r+1,4,lit.darkened(.11 if i%16==0 else 0))
		if r>5:c._box(x-r+2,y,2,4,lit.lightened(.2))

func _water(c)->void:
	var t:=_time
	var col:=_colors
	var surface:=181 if index==0 else 207
	for j in 10:
		c._box(0,surface+j*12,640,12,col[2].lerp(col[0],j/10.))
	for j in 164:
		var x:=posmod(j*197,630)
		var y:=surface+(j*71)%108
		var s:=sin(t*1.85+j*.736)
		c._box(x+int(s*5),y,5+j%17,1+j%2,Color(col[7],.14+.105*s))
	for j in 55:
		var x:=j*12
		if j%7==0:continue
		var h:=posmod(j*17,22)
		_peak(c,x,surface+2,10,h,true,col[1],col[5])

func _fall(c,x:int,y:int,w:int,foot:int)->void:
	_glow(c,Vector2(x+w/2.,foot),72,Color("79edde"))
	c._box(x-6,y-2,w+12,7,Color("306270"))
	c._box(x,y,w,foot-y,Color("3493a6"))
	for i in range(0,w,3):
		var px:=x+i
		var cyc:=int(_time*118)+i*29
		c._box(px,y+i%4,2,foot-y-5,Color("60c7ce") if i%9 else Color("89dbd4"))
		for k in 3:
			var py:=y+posmod(cyc+k*41,foot-y-12)
			c._box(px,py,2,8+i%7,Color("c4f9ee"))
	for j in 18:
		var px:=x-10+(j*17)%(w+16)
		var py:=foot+int(3*sin(_time*4+j))
		c._box(px,py-3,7,4,Color("c0fff2"))
		c._box(px+4,py-8-j%5,2,2,Color("9aede7"))
		c._box(px-4,py+j*3,7+j%9,2,Color("84ddea",.52-j*.025))

func _rim(c,r:Rect2,t:Color)->void:
	for i in range(0,int(r.size.y),2):
		var w:=roundi(sqrt(maxf(0,1-pow((i+1.0)*2/r.size.y-1,2)))*r.size.x*.5)
		c._box(roundi(r.get_center().x)-w,int(r.position.y)+i,2*w,2,t)

func _river(c)->void:
	_fall(c,238,74,42,149)
	_fall(c,208,146,48,222)
	_fall(c,276,147,17,219)
	_fall(c,407,71,18,188)
	for j in 19:
		c._box(180+j*7,143+j%5,10,8,Color("58bec0"))
	for k in 4:
		var p:=Vector2(508+k*3,120+k*15)
		_rim(c,Rect2(p-Vector2(32+5*k,4),Vector2(64+10*k,15)),Color("386c6c"))
		_rim(c,Rect2(p-Vector2(32+5*k,7),Vector2(64+10*k,15)),Color("b1d6be"))
		_rim(c,Rect2(p-Vector2(29+5*k,7),Vector2(58+10*k,11)),Color("369a9f"))
		c._box(int(p.x)-14,int(p.y)-3,19,2,Color("c8fff2"))
	for j in 4:
		var r:=fposmod(_time*14+j*11,42)
		c.draw_arc(Vector2(114,220),r,PI,TAU,24,Color("acf2ec",.75-r/60),1.5)
	if seen&1:
		for j in 6:
			var a:=fposmod(_time*.55+j*.12,1)
			c._box(70+int(a*104),202+int(sin(8*a)*10),7,2,Color("e1f9de"))

	if seen&2:
		for i in 28:
			var h:=fposmod(i*.115+_time*.54,1)
			var mist:=Vector2(233+53*sin(i*9.6+h*.6),219-65*h)
			c.draw_circle(mist,2+4*h,Color("def7ed",.24*(1-h)))
		for i in 4:
			var tint:Color=[Color("fe9a83"),GOLD,MINT,Color("87bcff")][i]
			c.draw_arc(Vector2(258,167),59.0+i*2.2,3.7,5.62,45,Color(tint,.24+.12*sin(_time*1.8)),2.4)
	if seen&4:
		for j in 4:
			_glow(c,Vector2(508+j*3,120+j*15),18+int(7*sin(_time*3+j)),MINT)

func _bat(c,x:int,y:int,k:int)->void:
	var flap:=roundi(sin(_time*8+k)*5)
	for side in [-1,1]:
		c._box(x+side*5-3,y-3,6,3,Color("d67946"))
		c._box(x+side*8-2,y-3+flap/2,4,3,Color("eea65c"))
		c._box(x+side*10-2,y-3+flap,4,3,Color("ed9452"))
		c._box(x+side*4-2,y-1,4,3,Color("301d29"))
		c._box(x+side*7-2,y-1+flap/2,3,3,Color("301d29"))
		c._box(x+side*9-1,y-1+flap,2,2,Color("301d29"))
	c._box(x-2,y-2,4,7,Color("251923"))
	c._box(x-1,y-1,2,4,Color("df773a"))

func _limestone(c)->void:
	var t:=_time
	for j in 14:
		var x:=40+j*42
		var h:=32+(j*23)%79
		_peak(c,x,46,11+j%13,h,false,Color("a07465"),Color("604654"))
		_peak(c,x+17,212,7+j%16,25+(j*19)%84,true,Color("815467"),Color("432e48"))
		if j%3==2:
			var drop:=fposmod(t*.71+j*.316,1)
			var y:=46+h+roundi(drop*drop*(142-h))
			c._box(x-1,y,2,4,Color("b6d9de"))
			c._box(x-3,189,7,1,Color("b6d9de",drop))
	_glow(c,Vector2(503,111),80,Color("ffe6aa"))
	for j in 5:
		_peak(c,450+j*19,42,13,55+(j*43)%64,false,Color("f3c185"),Color("a9776a"))
	_glow(c,Vector2(95,114),77,Color("ffe2a4"))
	_peak(c,94,177,34,91,true,Color("efbd85"),Color("945762"))
	_peak(c,94,35,33,92,false,Color("f8d8a0"),Color("a56963"))
	c._box(91,107,7,24,Color("b67965"))
	for j in 4:
		c._box(87+j*4,94+j%3*7,3,25+j%2*15,Color("d89064") if j%2 else Color("fad8a1"))
	if seen&1:
		for j in 4:
			var drip:=fposmod(t*.9+.33*j,1)
			var x:=455+j*19
			c._box(x,97+roundi(drip*drip*68),2,4,Color("b5e8ff",.9-.4*drip))
	for j in 5:
		var x:=290+j*19
		c._box(x,65+j%3*9,8,11,Color("2b1b2b"))
		c._box(x+3,66+j%3*9,3,7,Color("e99c4a"))
	if seen&2:
		c._box(0,32,640,257,Color("0d1c41",.46))
		_glow(c,Vector2(226,186),63,Color("f09958"))
		for j in 3:
			_bat(c,212+roundi(44*sin(t*.91+j*2.3)),182+roundi(16*cos(t*1.23+j)),j)
		_bat(c,331+roundi(29*sin(t*.96)),143+roundi(21*cos(t)),3)

func _lava(c)->void:
	var t:=_time
	for j in 84:
		var x:=j*8
		var y:=139+int(sin(j*.23)*12)+j%9
		c._box(x,y,8,165,_colors[5])
		for k in 4:
			c._box(x,y+13*k,8,3+posmod(j*k,6),_colors[2])
		var n:=int(sin(j*.12)*8)
		for k in 4:
			c._box(x,66+n+k*6,8,2,Color("b0775d" if seen&2 else "865951"))
		c._box(x,113+int(sin(j*.09)*5),8,5,Color("c07f54"))
		c._box(x,118+int(sin(j*.09)*5),8,10,Color("4a3540"))
	for j in 8:
		var p:=Vector2(100+j*51,254+10*sin(j))
		_glow(c,p,32,Color("ffae67"))
		c._box(int(p.x)-8,int(p.y),16,6,Color("342b36"))
		c._box(int(p.x)-5,int(p.y),10,2,Color("ffbe72"))
		for k in range(1,12):
			c._box(int(p.x)-k*2,int(p.y)-k*6,k*4,6,Color("fd9556",.22-.017*k))
	for k in 6:
		c._box(40+k*10,163-k*14,80-k*9,11,Color("62404a"))
		c._box(40+k*10,163-k*14,80-k*9,3,Color("d8925b") if seen&1 else Color("98584b"))
	_glow(c,Vector2(533,121),93,Color("f7b073"))
	for j in 39:
		var w:=14+roundi(23*pow(absf(j-17)/20.,2))+j%4
		var x:=530+roundi(sin(j*.36)*2)
		c._box(x-w,34+j*4,w*2,5,Color("55303b"))
		c._box(x-w+3,34+j*4,w,5,Color("a85541"))
		c._box(x-w+6,34+j*4,4+j%4,5,Color("ec9859"))
		c._box(x+3,34+j*4,4+j%6,5,Color("78403b"))
	if seen:
		for j in 9:
			var a:=fposmod(t*.25+j*.1,1)
			c._box(40+int(a*559),110+roundi(sin(a*6.5)*4),7,2,Color("fed48d"))

	if seen&4:
		var pulse:=.55+.23*sin(t*2.8)
		for j in 17:
			var w:=16+roundi(23*pow(absf(2*j-17)/20.,2))
			for side in [-1,1]:
				c._box(530+side*(w+4),47+j*8,2,5,Color(GOLD,pulse))
			c._box(530+w+9,47+j*8,6 if j%4==0 else 3,1,Color(GOLD,pulse))

func _foreground(c)->void:
	for j in 36:
		var h:=posmod(j*173,39)+1+maxi(0,6-mini(j,35-j))*6
		_peak(c,5+j*18,296,17,h,true,_colors[5],_colors[6])

func _boardwalk(c)->void:
	var dim:bool=index==1 and seen&2
	for tile in trail:
		var p:=_point(tile)
		var x:=int(p.x)
		var y:=int(p.y)
		var v:bool=trail.has(tile+Vector2i.DOWN) or trail.has(tile+Vector2i.UP)
		var b:bool=trail.has(tile+Vector2i.DOWN)
		if not b:
			c._box(x-12,y+10,24,4,Color("4b352f"))
			c._box(x-12,y+14,24,3,Color("1f2028"))
			c._box(x-10,y+17,4,7,Color("1f2028"))
		if not trail.has(tile+Vector2i.UP):
			c._box(x-12,y-21,24,2,Color("29202c"))
			c._box(x-12,y-22,24,1,Color("dc9d60"))
			c._box(x-12,y-17,24,1,Color("a67a58"))
			c._box(x-12,y-23,3,13,Color("493232"))
		c._box(x-12,y-12,24,24,Color("432e31"))
		for j in 4:
			var a:=Color("aa7453") if (tile.x+j+tile.y)%3 else Color("97644b")
			if v:
				c._box(x-11,y-11+6*j,22,5,a)
				c._box(x-11,y-11+6*j,22,1,Color("dca573"))
			else:
				c._box(x-11+j*6,y-10,5,20,a)
				c._box(x-11+j*6,y-10,1,20,Color("ca8759"))
		c._box(x-3,y-1,6,2,Color("f4c77e") if v else Color("e5ac6d"))
		if tile in SPOTS[index]:
			c._box(x-11,y-11,22,22,Color("0c2630",.8))
			var k:int=SPOTS[index].find(tile)
			var tone:=MINT if seen&(1<<k) else GOLD
			c.draw_rect(Rect2(x-11,y-11,22,22),tone,false,2)
			if tile!=pos:c._text("✓" if seen&(1<<k) else str(k+1),x-10,y+5,20,13,tone,HORIZONTAL_ALIGNMENT_CENTER)
		elif tile==STARTS[index]:
			c.draw_rect(Rect2(x-11,y-11,22,22),MINT,false,2)
		elif (tile.x+tile.y)%5==0 and not b:
			c._box(x-3,y+7,5,12,Color("45322f"))
			if not dim:
				_glow(c,p+Vector2(0,6),15,GOLD)
				c._box(x-3,y+4,5,5,GOLD)
				c._box(x-2,y+5,3,3,WHITE)
	if dim:c._box(0,32,640,257,Color("0d1c41",.16))
	for k in 3:
		var pt:=_point(SPOTS[index][k])
		if pos!=SPOTS[index][k] and not seen&(1<<k):
			var top:=pt-Vector2(0,21+roundi(sin(_time*4+k)*2))
			_glow(c,top,14,GOLD)
			c._box(int(top.x)-5,int(top.y)-6,10,4,GOLD)
			c._box(int(top.x)-3,int(top.y)-2,6,2,GOLD)
			c._box(int(top.x)-1,int(top.y),2,2,GOLD)
		if k==_last and _time-_flash<.75:
			var a:=(_time-_flash)/.75
			c.draw_arc(pt,10+22*a,0,TAU,32,Color(MINT,1-a),2)
	if _time-_echo<.85:
		for k in 3:
			if not seen&(1<<k):c.draw_arc(_point(SPOTS[index][k]),15,0,TAU,32,Color(GOLD,.8),2)

func draw(c,phase:float)->void:
	if trail.is_empty():return
	# MineView wraps its clock. Keep local effect lifetimes monotonic.
	if _previous_phase>=0:
		_time+=clampf(phase-_previous_phase,0,.2)
	_previous_phase=phase
	_cliffs(c)
	if index!=2:_water(c)
	match index:
		0:_river(c)
		1:_limestone(c)
		2:_lava(c)
	for i in 38:
		var x:=fposmod(5+i*201+7*_time,640)
		var y:=fposmod(i*93+_time*(3 if index==0 else -5),241)+39
		c._box(int(x),int(y),1+i%2,1+i%2,Color(_colors[7],.25+.23*sin(i+_time)))
	_foreground(c)
	_boardwalk(c)
	var player:=_location()
	if index!=1 or not (seen&2):_glow(c,player-Vector2(0,18),33,GOLD)
	Actor.draw_actor(c,player+Vector2(0,4),_face,_time-_move_at<.18,_time*17,false,false,c._farm.wardrobe.look() if c._farm!=null and "wardrobe" in c._farm else {})
	var current:int=SPOTS[index].find(pos)
	if current>=0 and not (seen&(1<<current)):
		c._box(int(player.x)-10,int(player.y)-53,20,16,DARK)
		c._text("E",int(player.x)-10,int(player.y)-41,20,11,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	c._box(0,0,640,33,DARK)
	c._box(0,32,640,1,_colors[7])
	if complete:
		for k in 6:
			var a:=k*TAU/6
			var pt:=Vector2(381,16)+Vector2(cos(a),sin(a))*5
			c._box(roundi(pt.x),roundi(pt.y),3,3,GOLD)

	c._text(NAMES[index],14,22,117,15,WHITE)
	c._text(REGIONS[index],137,21,246,11,_colors[7])
	var n:=int(bool(seen&1))+int(bool(seen&2))+int(bool(seen&4))
	c._text("탐방 완료" if complete else "관찰  %d / 3"%n,392,21,87,12,MINT if complete else WHITE,HORIZONTAL_ALIGNMENT_RIGHT)
	c._text("Esc  갱도 복귀",492,21,131,12,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	c._box(0,289,640,71,DARK)
	c._box(0,289,640,1,_colors[4])
	c._text(message,15,314,608,14,WHITE)
	for k in 3:
		var tone:=MINT if seen&(1<<k) else GOLD
		var x:=16+k*134
		c._box(x,327,19,19,Color("224244"))
		c._text(str(k+1),x,341,19,11,tone,HORIZONTAL_ALIGNMENT_CENTER)
		c._text(TITLES[index][k],x+24,341,106,11,tone)
	c._text("방향키 이동   ·   E 관찰",421,341,203,12,WHITE,HORIZONTAL_ALIGNMENT_RIGHT)
