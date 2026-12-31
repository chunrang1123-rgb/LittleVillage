extends RefCounted
## Only ephemeral input and drawing. The venue owns the clock and rewards.
const IDEAL:=[36,41,59,70,73,71,63,52,37]
const LANES:=[0,1,2,1,0,1,2,0,2,1,2,0]
const KEYS:=[KEY_A,KEY_S,KEY_D]
const TINT:=[Color("a4efdd"),Color("ffd875"),Color("ffabb3")]
const SUSTAIN:=0.61
const HOLES:=[4,0,8,2,6,1,5,7,3,4]
var clay:=[]
var band:=4
var glazed:=false
var touched:=false
var drag:=false
var held:=-1
var source:=-1
var hammer:=Vector2(500,176)

func reset()->void:
	cancel_input()
	clay=[36,37,38,39,40,41,42,43,44]
	band=4
	touched=false
	glazed=false
	hammer=Vector2(500,176)

func cancel_input()->void:
	drag=false
	held=-1
	source=-1

func fit()->int:
	var diff:=0
	for i in 9:diff+=absi(clay[i]-IDEAL[i])
	return maxi(0,100-roundi(diff/3.0))

func shape(p:Vector2)->void:
	var row:=clampi(roundi((p.y-74)/17.0),0,8)
	var radius:=clampi(roundi(absf(p.x-320)),29,84)
	if drag and row!=band:
		for i in range(band,row,signi(row-band)):
			clay[i]=roundi(lerpf(clay[band],radius,float(i-band)/(row-band)))
	band=row
	clay[row]=radius
	touched=true

func accept(c)->void:
	if not touched:
		c._feedback("먼저 흙을 빚어 주세요",false)
		return
	drag=false
	glazed=true
	c._play(5)

func beat(c,n:int)->float:
	return c.FIRST+c.INTERVAL*n+floori(n/3.0)*0.52

func note(c,lane:int,down:bool,device:int)->void:
	if not down:
		if source==device and held>=0:
			held=-1
			source=-1
			c._feedback("끝까지 눌러요",false)
		return
	if held>=0:return
	for i in 12:
		if absf(c.elapsed-beat(c,i))>0.21:continue
		if c._hit.has(i):return
		c._hit[i]=false
		if lane!=LANES[i]:c._feedback("다른 줄이에요",false)
		elif i%3==2:
			held=i
			source=device
		else:
			c._hit[i]=true
			c._feedback("좋아요!")
		return
	c._feedback("박자를 들어요",false)

func advance(c)->void:
	if c.site==3:
		if c._last<11 and c.elapsed>=beat(c,c._last+1):
			c._last+=1
			c._play(c.NOTES[c._last])
		if held>=0 and c.elapsed>=beat(c,held)+SUSTAIN-0.07:
			c._hit[held]=true
			c._feedback("길게 성공!")
			held=-1
			source=-1
		if c.elapsed>beat(c,11)+SUSTAIN+0.48:c._finish()
	elif c.site==4:
		var i:=floori(c.elapsed/c.TURN)
		if i>=10:c._finish()
		elif i!=c._last:
			c._last=i
			c._play(hole(c,i))

func hole(c,n:int)->int:
	return (HOLES[n]+c._day-1+c._round*4)%9

func center(i:int)->Vector2:
	return Vector2(191+128*(i%3),93+66*floori(i/3.0))

func strike(c,i:int)->void:
	var k:=floori(c.elapsed/c.TURN)
	if k>=10 or c._hit.has(k):return
	var target:=hole(c,k)
	hammer=center(i)
	c._hit[k]=i
	if i==target:
		c._feedback("왕관을 잡았다!" if k%4==3 else "쏙!")
		c._play(10)
	else:
		c._feedback("다람쥐는 친구예요" if k>=2 and i==(target+2+k%5)%9 else "빈 구멍!",false)
		c._play(0,true)

func key(c,e:InputEventKey)->bool:
	var k:int=e.physical_keycode if e.physical_keycode else e.keycode
	if k==KEY_ESCAPE:return false
	if c.site==0 and not glazed:
		if k not in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:return false
		if e.pressed:
			match k:
				KEY_LEFT,KEY_RIGHT:
					clay[band]=clampi(clay[band]+(3 if k==KEY_RIGHT else -3),29,84)
					touched=true
				KEY_UP:band=maxi(0,band-1)
				KEY_DOWN:band=mini(8,band+1)
		return true
	if c.site==3 and k in KEYS:
		if not e.echo:note(c,KEYS.find(k),e.pressed,k)
		return true
	if c.site==4:
		if e.pressed and not e.echo:
			if k>=KEY_1 and k<=KEY_9:strike(c,k-KEY_1)
			if k>=KEY_KP_1 and k<=KEY_KP_9:strike(c,k-KEY_KP_1)
		return true
	return false

func mouse(c,e:InputEventMouse,p:Vector2)->void:
	var button:bool=e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT
	var down:bool=button and e.pressed
	if c.site==0 and not glazed:
		if button and not down:drag=false
		if drag or (down and Rect2(225,59,190,165).has_point(p)):
			shape(p)
			drag=true
	elif c.site==3 and button:
		if not down:note(c,-1,false,0)
		elif absf(p.x-178)<28 and p.y>=101 and p.y<242:
			note(c,floori((p.y-101)/47),true,0)
	elif c.site==4:
		hammer=p
		if down:
			for i in 9:
				if Rect2(center(i)-Vector2(55,33),Vector2(110,66)).has_point(p):
					strike(c,i)
					break

func paint(c)->void:
	c.Art.sprite(c,"season_places",c._season,Rect2(14,42,612,197),Color("ac8f7e"),false)
	for x in [15,154,476,618]:
		c.draw_rect(Rect2(x,41,8,188),Color("683c27"))
		c.draw_rect(Rect2(x,41,2,188),Color("b37744"))
	c.draw_rect(Rect2(14,187,612,57),Color("81452b"))
	for y in range(188,244,9):c.draw_rect(Rect2(14,y,612,2),Color("b1683c"))
	c._closeup("pastimes",4,Rect2(23,64,149,157))
	c._closeup("pastimes",5,Rect2(468,66,142,122))
	c._closeup("pastimes",7,Rect2(433,146,72,82))
	c._box(Rect2(214,44,212,193),Color("442e2bb6"),12)
	for i in 3:c._box(Rect2(231+i*4,225-i*5,178-i*8,7),Color("422532") if i!=1 else Color("cb8c52"))
	var color:=Color(c.GLASS[c.pick if c.progress==0 else c._choice[0]]) if glazed else Color("cd8054")
	var rim:=Color(c.RIMS[c.pick if c.progress==2 else c._choice[2]]) if glazed else Color("e39d6c")
	for y in 136:
		var j:=floori(y/17.0)
		var w:=roundi(lerpf(clay[j],clay[j+1],(y%17)/17.0))
		var v:=74+y
		c.draw_rect(Rect2(318-w,v,w*2+4,1),c.INK)
		c.draw_rect(Rect2(320-w,v,w*2,1),color.darkened(0.24))
		c.draw_rect(Rect2(324-w,v,w*1.67,1),color)
		c.draw_rect(Rect2(320-w*0.65,v,w*0.21,1),color.lightened(0.25))
		if not glazed and (y+int(c.elapsed*15))%13==0:c.draw_rect(Rect2(320-w,v,w*2,1),Color("ffe5c535"))
	c._box(Rect2(316-clay[0],67,clay[0]*2+8,10),rim)
	c._box(Rect2(322-clay[0],68,clay[0]*2-4,4),Color("57332e"))
	c._box(Rect2(320-clay[8],208,clay[8]*2,7),rim)
	if glazed:
		var motif:int=c.pick if c.progress==1 else c._choice[1]
		if c.progress>=1:
			var size:=minf(94,2.0*float(clay.slice(2,7).min())-4)
			c._closeup("courtyard",[8,9,11][motif],Rect2(320-size/2,143-size/2,size,size))
		c._box(Rect2(243,47,154,17),c.INK)
		c._text("손맛   %d%%"%fit(),245,60,150,12,c.GOLD)
	else:
		for i in 9:
			for side in [-1,1]:
				var p:=Vector2(320+side*IDEAL[i],74+17*i)
				if i<8:c.draw_dashed_line(p,Vector2(320+side*IDEAL[i+1],p.y+17),c.GOLD,2,4)
				c.draw_circle(Vector2(320+side*clay[i],p.y),5 if i==band else 2,c.MINT if i==band else Color.WHITE)
		if c.mode=="play":
			c._text(c._note if c._flash>0 else "금빛 선을 따라 흙을 당겨요    ·    모양 %d%%"%fit(),25,284,590,16,c.GOLD)
			c._text("마우스 드래그    ↑ ↓ 높이    ← → 폭",15,340,386,14,c.CREAM,HORIZONTAL_ALIGNMENT_LEFT)
			c._button(c.PLAY,"Enter   유약 고르기",c.GOLD if touched else c.CREAM,c.INK)

func sing(c)->void:
	c.Art.sprite(c,"season_places",c._season,Rect2(16,41,608,204),Color("69638d"),false)
	c._lights()
	c._closeup("pastimes",11,Rect2(20,72+4*sin(c.elapsed*8),120,151))
	c._box(Rect2(142,48,468,45),Color("221935ea"))
	for i in 12:
		c._text(c.SONG[i],154+i*36+4*floori(i/3.0),77-4*int(i==c._last),30,20,c.MINT if c._hit.get(i,false) else c.GOLD if i==c._last else c.CREAM)
	for i in 3:
		var y:=124+47*i
		c._box(Rect2(147,y-21,464,42),Color("27203df4"))
		c.draw_line(Vector2(175,y),Vector2(606,y),Color("624877"),2)
		c.draw_circle(Vector2(178,y),20,TINT[i])
		c.draw_circle(Vector2(178,y),17,c.INK)
		c._text("ASD"[i],157,y+6,42,17,TINT[i])
	for n in 12:
		var x:float=178+(beat(c,n)-c.elapsed)*154
		var y:int=124+47*LANES[n]
		if c._hit.get(n,false) or x>598:continue
		var col:Color=TINT[LANES[n]]
		if n%3==2 and x+SUSTAIN*154>178:
			var left:=maxf(178,x)
			c._box(Rect2(left,y-7,minf(x+SUSTAIN*154,605)-left,14),Color.WHITE if held==n else col,6)
		if x<165:continue
		c.draw_circle(Vector2(x,y),12,col)
		c.draw_circle(Vector2(x,y),6,Color("402845"))
	if c.mode=="play":
		c._text(("누르고 있어요" if held>=0 else c._note if c._flash>0 else "세 줄의 선율")+"     %d / 12"%c.points,24,284,592,17,c.MINT)
		c._text("A   S   D    또는 왼쪽 원을 클릭해요. 긴 음은 꼬리가 지날 때까지 꾹!",12,341,616,15,c.CREAM)

func arcade(c)->void:
	c.Art.sprite(c,"season_places",2,Rect2(15,42,610,207),Color("8eab9d"),false)
	c._box(Rect2(111,45,416,219),Color("834832"),18)
	c._box(Rect2(118,49,402,210),Color("be7b40"),16)
	c._closeup("pastimes",8,Rect2(17,126,95,89))
	c._closeup("pastimes",9,Rect2(521,127,102,95))
	var k:=mini(9,floori(c.elapsed/c.TURN))
	var target:=hole(c,k)
	for i in 9:
		var p:=center(i)
		c._box(Rect2(p+Vector2(-54,-7),Vector2(108,34)),Color("e7ad5b"),16)
		c._box(Rect2(p+Vector2(-51,-9),Vector2(102,31)),Color("522637"),15)
		c._text(str(i+1),int(p.x)-52,int(p.y)+12,26,14,c.CREAM)
		if i!=target and (k<2 or i!=(target+2+k%5)%9):continue
		var dy:=10.0*absf(cos(PI*c.elapsed/c.TURN))
		var h:=64-dy if c._hit.get(k,-1)!=i else 27.0
		c._closeup("pastimes",2 if i!=target else int(k%4==3),Rect2(p+Vector2(-29,19-h),Vector2(64,h)))
	if c.mode=="play":
		c._text(("%d / 10   ·   %d점"%[k+1,c.points])+("     "+c._note if c._flash>0 else ""),20,291,600,16,c.GOLD)
		c.draw_rect(Rect2(19,300,602*(1-fposmod(c.elapsed,c.TURN)/c.TURN),4),c.GOLD)
		c._text("구멍 클릭   또는   숫자 1~9      ·      다람쥐는 보내 주세요!",12,341,616,15,c.CREAM)
		if Rect2(45,53,540,214).has_point(hammer):
			c._closeup("pastimes",3,Rect2(hammer+Vector2(-8,-58+15*int(c._flash>0.3)),Vector2(58,60)))
