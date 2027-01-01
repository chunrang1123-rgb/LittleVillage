extends RefCounted
const Rice=preload("res://scripts/paddy.gd")
const MENU:=10
const HAND:=11
const DUCK:=12
const SPRAY:=13
const LABELS:=["손으로 돌보기","오리 풀기","방제하기"]
const CROSS:=[KEY_RIGHT,KEY_DOWN,KEY_LEFT,KEY_UP]
var mode:=-1
var step:=0
var cells:=0
var targets:=0
var held:=false
var elapsed:=0.0
var time:=0.0
var hint:=""
var flash:=0.0

func busy()->bool:return mode>=0
func stop()->void:
	mode=-1
	held=false

func start(c,id:int)->void:
	c._hide_notes()
	mode=id
	held=false
	time=0
	elapsed=0
	step=0
	flash=0
	hint=""
	cells=0
	var first:int=(c._f.day*7+c._p.tier)%6
	targets=(1<<first)|(1<<((first+2)%6))|(1<<((first+3)%6))

func finish(c)->void:
	c._say(c._p.tend(c._f,mode-HAND) if mode>=HAND else c._p.perform(c._f,c.choice))
	c._pulse=1.7
	c._ding(1.24)
	stop()

func tick(c,dt:float)->void:
	time+=dt
	flash=maxf(0,flash-dt)
	if mode in [Rice.TILL,SPRAY] and held:
		elapsed+=minf(dt,.1)
		if elapsed>=2.4:finish(c)

func advance(c)->void:
	step+=1
	flash=.33
	hint=""
	c._ding(.7+step*.12)
	if step>=(4 if mode in [Rice.SEED,Rice.LEVEL] else 6 if mode==Rice.THRESH else 3):finish(c)

func press(c,k:int)->void:
	var use:=k in [KEY_E,KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]
	var n:=k-KEY_1 if k>=KEY_1 and k<=KEY_6 else k-KEY_KP_1 if k>=KEY_KP_1 and k<=KEY_KP_6 else -1
	if mode==MENU:
		if n<0 or n>2:return
		hint=c._p.care_reason(c._f,n)
		if hint=="":start(c,HAND+n)
	elif mode in [Rice.TILL,SPRAY]:
		if use:held=true
	elif mode in [Rice.SEED,HAND]:
		if n<0 or n>=(4 if mode==Rice.SEED else 6):return
		var bit:=1<<n
		if cells&bit:hint="이미 살펴본 자리예요."
		elif mode==HAND and not (targets&bit):hint="건강한 벼예요. 그대로 두어요."
		else:
			cells|=bit
			advance(c)
	elif mode==Rice.LEVEL:
		if k==CROSS[step]:advance(c)
		else:hint="물이 고루 퍼지도록 표시한 방향으로 밀어 주세요."
	elif mode==DUCK and use:
		advance(c)
	elif mode==Rice.THRESH:
		if k==(KEY_LEFT if step%2==0 else KEY_RIGHT):advance(c)
		else:hint="왼쪽, 오른쪽을 번갈아 눌러요."

func click(c,q:Vector2)->void:
	if mode==MENU:
		if q.y>=137 and q.y<250 and q.x>=32 and q.x<608:press(c,KEY_1+int((q.x-32)/192.0))
	elif mode==HAND and q.x>=32 and q.x<608:press(c,KEY_1+int((q.x-32)/96.0))
	elif mode==Rice.SEED and q.x>=64 and q.x<576:press(c,KEY_1+int((q.x-64)/128.0))
	elif mode==Rice.LEVEL:
		if q.x>=48 and q.x<592:press(c,CROSS[int((q.x-48)/136.0)])
	elif mode==Rice.THRESH:press(c,KEY_LEFT if q.x<320 else KEY_RIGHT)
	else:press(c,KEY_SPACE)

const DARK:=Color("272b37")
const CLAY:=Color("714432")
const WOOD:=Color("b77642")
const GILT:=Color("ffc865")
const AQUA:=Color("83bcb6")
const MILK:=Color("fff4d9")
const CHILLI:=Color("a04736")

func tab(c,x:int,y:int,w:int,text:String,live:=true)->void:
	c.box(x,y+4,w,28,Color("c9af88"))
	c.box(x,y,w,28,c.PINE if live else Color("ead6ad"))
	c.mid(text,x,y+19,w,13,MILK if live else CLAY)

func wheel(a,x:int,y:int,r:int)->void:
	a.circle(x,y,r,DARK)
	for n in 12:
		var spin:=elapsed*12.0+n*TAU/12
		a.box(x+cos(spin)*r-2,y+sin(spin)*r-2,6,6,Color("3d3b44"))
	a.circle(x,y,r-6,Color("63585a"))
	a.circle(x,y,r-9,Color("f9c982"))
	a.circle(x,y,4,CHILLI)

func tractor(c)->void:
	var a=c._art
	var x:=roundi(96+elapsed*187)
	var y:=188+roundi(sin(elapsed*39))
	c.box(0,133,640,107,WOOD)
	for j in 7:
		a.box(0,133+j*15,640,4,Color("ce9353"))
		a.box(0,133+j*15,x-45,11,CLAY)
		a.box(0,136+j*15,x-45,5,Color("552f2a"))
	for i in 145:
		a.box(i*47%640,139+i*19%100,4+i%7,2,Color("edb466") if i*47%640>x-45 else Color("a3663c"))
	a.box(x-89,y+5,130,8,DARK)
	for j in 4:
		a.box(x-89+j*12,y+6,7,16,DARK)
		a.box(x-95+j*12,y+17,12,6,Color("6a777e"))
	for i in 13:
		if held:a.box(x-63-i*3,y-17*sin(i+time*15)+2,6,4,CLAY)
	a.box(x-36,y-22,88,30,DARK)
	a.box(x+23,y-57,6,37,DARK)
	a.box(x+21,y-56,8,8,Color("646673"))
	a.box(x-35,y-55,46,36,DARK)
	a.box(x-32,y-52,40,30,Color("a6dad9"))
	a.box(x-14,y-51,2,32,Color("5e8490"))
	a.box(x-22,y-38,18,20,Color("4969a6"))
	a.box(x-19,y-44,13,12,Color("f7c78c"))
	a.box(x-20,y-46,14,5,DARK)
	a.box(x-14,y-40,2,3,DARK)
	a.box(x-25,y-48,24,5,GILT)
	a.box(x-21,y-51,16,4,WOOD)
	a.box(x-39,y-58,55,7,Color("ca4738"))
	a.box(x-36,y-59,49,3,Color("ff9571"))
	a.box(x-35,y-23,84,23,Color("bc3734"))
	a.box(x-37,y-23,85,6,Color("ff7d53"))
	a.box(x-1,y-14,27,3,Color("efb750"))
	for j in 5:a.box(x+30+j*3,y-14,2,11,DARK)
	a.box(x+45,y-16,7,8,MILK)
	wheel(a,x-21,y+5,24)
	wheel(a,x+35,y+10,16)
	for i in 4:
		a.box(x+20-i*8,y-65-i*6+sin(time*4+i)*2,7+i*4,6+i*2,Color(1,.99,.93,.4-.08*i))

func tray(c)->void:
	for j in 12:
		c.box(0,33+j*18,640,18,WOOD.darkened(.08*(j%3)))
		c.box(0,33+j*18,640,2,CLAY)
		for i in 6:c.box(i*116+j*31%68-32,39+j*18+(i*3)%8,23+j*7%60,1,Color("ce8f52"))
	c.box(55,72,530,158,CLAY)
	c.box(55,68,530,158,c.INK)
	for i in 4:
		var x:=64+128*i
		var full:bool=cells&(1<<i)
		c.box(x,78,126,137,Color("587964") if full else Color("888058"))
		for j in 5:
			for k in 4:
				var bx:=x+6+29*k
				var by:=83+j*26
				c.box(bx,by,26,24,Color("533833"))
				c.box(bx+2,by+2,22,20,Color("7c5034"))
				for l in 3:
					var ox:=bx+3+l*5+(j+k*3+l)%4
					var oy:=by+4+(k*5+j*7+l*9)%13
					c.box(ox,oy,5,3,GILT if full else CLAY)
					if full:c.box(ox+1,oy-1,3,2,MILK)
		tab(c,x+5,250,115,str(i+1)+("  파종 완료" if full else "  볍씨 뿌리기"),not full)

func wetland(c)->void:
	var a=c._art
	c.box(0,132,640,108,Color("457979"))
	for i in 14:c.box(0,133+i*8,640,8,AQUA.lerp(Color("839952"),i*.023))
	for j in 180:
		var x:=j*137%640
		var y:=j*47%102
		a.box(x+sin(time*3+j),133+y,4+j%13,2,Color(.89,.98,.86,.35))
		if j%3==0:
			var n:=5+j%9
			a.box(x,139+y,n,2,Color("517f65"))
			for d in [-1,0,1]:a.box(x+d*2,139+y-n*.7,2,n,Color("649a3a"))

func harrow(c)->void:
	var a=c._art
	c.box(0,34,640,206,Color("699047"))
	for i in 120:a.box(i*71%640,36+i*13%203,6,3,Color("87ac53"))
	for i in 4:
		var x:=53+i*136
		c.box(x-2,64,136,160,CLAY)
		c.box(x,64,132,156,Color("94c6ad") if i<step else Color("be9462"))
		for j in 51:
			var bx:=x+5+j*31%110
			var by:=67+j*41%142
			if i>=step:
				a.box(bx,by,10,6,Color("74442a"))
				a.box(bx+1,by-2,8,4,Color("9d5e3c"))
			else:a.box(bx+sin(time*4+j)*2,by,13,1,MILK)
		if i==step:
			for j in 3:
				a.box(x+22,112+13*j,92,8,CLAY)
				a.box(x+22,112+13*j,92,4,GILT)
			for j in 7:
				c.box(x+31+12*j,106,4,49,DARK)
				c.box(x+32+12*j,107,2,47,MILK)
			c.box(x+65,81,6,55,CLAY)
			c.box(x+67,84,3,48,WOOD)
		tab(c,x+3,250,126,["→   동쪽","↓   남쪽","←   서쪽","↑   북쪽"][i],i==step)

func seedlings(c)->void:
	var a=c._art
	for i in 6:
		var x:=80+i*96
		var pest:bool=(targets&~cells)&(1<<i)
		var bug:bool=c._p.problem(c._f)==2
		a.box(x-32,202,65,5,Color("558773"))
		a.box(x-22,200,44,7,Color("3a6857"))
		for j in 9:
			var sign_:int=j%2*2-1
			var h:=10+j*7%11
			for k in h:
				var dx:int=int(pow(k*.2,2)*sign_+j*1.4-6+sin(time*2+j)*k*.12)
				a.box(x+dx,198-k*3,6,7,Color("477732"))
				a.box(x+dx+2,198-k*3,3,5,Color("b3d858"))
		if pest and not bug:
			for j in 6:
				a.box(x+j,177-j*12,4,13,Color("547234"))
				a.box(x+j+3,178-j*12,2,12,Color("ecda7a"))
			for j in 11:
				a.box(x+j%3*4,118-j*2,6,5,Color("8d3857"))
				a.box(x+1+j%3*4,118-j*2,4,2,Color("f7a478"))
		elif pest:
			var dx:=roundi(7*sin(time*2+i))
			for j in [-1,1]:
				for n in 3:
					a.box(x+dx+9*j-6,147+n*7,12,3,DARK)
					a.box(x+dx+14*j-2,144+n*8,3,6,DARK)
				a.box(x+dx+6*j,132,2,10,DARK)
			a.box(x+dx-6,138,13,29,DARK)
			a.box(x+dx-10,143,21,19,DARK)
			a.box(x+dx-7,146,15,11,Color("5b4c48"))
			a.box(x+dx-3,150,4,4,GILT)
		if mode==HAND:tab(c,x-40,249,80,str(i+1)+("  완료" if cells&(1<<i) else ""),not cells&(1<<i))

func spray(c)->void:
	var a=c._art
	var x:=roundi(-30+elapsed*296)
	a.box(x-64,76,68,8,DARK)
	a.box(x-61,77,63,2,MILK)
	a.box(x-5,81,11,10,CHILLI)
	a.box(x-8,89,17,4,DARK)
	if held:
		for i in 50:
			var travel:=fposmod(time*2+i*.121,1.0)
			a.box(x+sin(35*i)*42*travel,92+travel*99,4,4,Color(.84,.97,1,.84))

func flock(c)->void:
	var a=c._art
	for i in 13:
		a.box(18+i*24,169,7,54,CLAY)
		a.box(18+i*24,169,4,49,WOOD)
	for y in [178,206]:
		a.box(12,y,303,10,CLAY)
		a.box(12,y,8+293,5,GILT)
	for j in 3:
		var m:=clampf((step-j-1)*.7+.4-flash,0,1) if j<step else 0.0
		var x:=roundi(62+j*82+(480-j*55)*m)
		a.duck(x,186+j*14,3,1,time+j)
	tab(c,177,249,286,"Space   오리를 물가로 보내기")

func thresh(c)->void:
	var a=c._art
	c.box(0,141,640,99,Color("d69f5d"))
	for i in 220:a.box(i*17%640,145+i*7%87,6+i%21,2,Color("eaba73"))
	for i in 6-step:a.sheaf(47+i*31,174+i%2*19,2)
	a.box(234,133,165,66,CLAY)
	a.box(242,126,149,56,WOOD)
	for j in 2:
		a.box(239+j*141,159,13,70,CLAY)
		a.box(239+j*141,161,5,63,WOOD)
	for i in 13:
		var x:=245+i*11
		a.box(x,127,5,51,DARK)
		for j in 4:a.box(x,128+j*13+int(flash*30),5,5,MILK)
	a.box(239,178,151,11,DARK)
	a.box(244,181,142,4,Color("788d8f"))
	a.box(278,199,78,5,DARK)
	a.box(269,206+int(flash*24),95,8,DARK)
	a.sheaf(315,110+int(flash*40),2)
	for i in step*26:
		var dx:=i*17%148
		var wobble:=sin(i*5)*5
		var dy:=198-absf(sin(dx*.021))*(i%21)*1.6+wobble
		a.box(438+dx,dy,7,4,CLAY)
		a.box(438+dx,dy-1,6,3,GILT)
	if flash>0:
		for i in 16:
			var m:=1-flash/.33
			a.box(398+m*129+i*3,156-sin(m*PI)*24+26*m+i%5*4,5,3,GILT)
	tab(c,85,248,221,"←    왼발로 밟기",step%2==0)
	tab(c,334,248,221,"오른발로 밟기    →",step%2==1)

func menu(c)->void:
	c.box(18,69,604,170,c.INK)
	c.mid(c._p.alert(c._f)+"    ·    어떻게 도울까요?",25,99,590,18,c.WHEAT)
	c.mid("오리와 약제는 같은 해에 함께 쓰지 않아요. 방제 뒤 사흘은 논둑 탐험을 쉬어요.",23,124,594,13,c.PAPER)
	for i in 3:
		var x:=32+i*192
		var price:int=c._p.fee(c._f,i)
		var valid:bool=c._p.care_reason(c._f,i)==""
		c.box(x,139,184,83,c.PINE if valid else Color("55484a"))
		c.mid(str(i+1)+"    "+LABELS[i],x,165,184,15,c.WHEAT)
		c.mid("기력 %d   ·   %d원"%[c._p.cost(c._f,[7,3,2][i]),price],x,186,184,12,MILK)
		var tip:String=["직접 찾아내기","+1포 / 단  ·  이삭 전","분무기로 돌보기"][i]
		if not valid:
			tip="오리 논" if i==2 and c._p.hired else "출수 이후" if i==1 and c._p.problem(c._f)>1 else "비용이나 기력 확인"
		c.mid(tip,x,207,184,11,c.JADE if valid else c.PAPER)
	c.mid("1   손으로 돌보기      2   오리 풀기      3   방제하기",10,276,620,15,c.PINE)

func draw(c)->void:
	c.box(0,240,640,79,c.PAPER)
	c.box(0,319,640,41,c.INK)
	var amount:="%d / 3"%step
	var text:=""
	var title:String=Rice.JOBS[mode] if mode<MENU else ["논 돌보기","논 살피기","오리 풀기","방제하기"][mode-MENU]
	if mode==Rice.TILL:tractor(c)
	if mode in [HAND,DUCK,SPRAY]:wetland(c)
	if mode in [Rice.TILL,SPRAY]:
		c.box(46,249,548,10,Color("dac692"))
		c.box(46,249,int(548*elapsed/2.4),10,c.PINE)
		c.mid("Space 또는 마우스 왼쪽 버튼 꾹 누르기",0,282,640,14,c.PINE)
		amount="%d%%"%roundi(elapsed*100/2.4)
		text="흙을 뒤집으며 한쪽 끝까지 달려요." if mode==Rice.TILL else "논 전체를 돌며 방제해요. 끝까지 가면 사흘간 논둑은 쉬어요."
	match mode:
		Rice.SEED:
			tray(c)
			text="번호나 모판을 눌러 네 판에 골고루 볍씨를 뿌려요."
			amount="%d / 4"%step
		Rice.LEVEL:
			harrow(c)
			text="동서남북으로 써레를 밀어 흙덩이를 부숴요."
			amount="%d / 4"%step
		Rice.THRESH:
			thresh(c)
			text="페달을 번갈아 밟아 볏단에서 낟알을 털어요."
			amount="%d / 6"%step
		HAND:
			seedlings(c)
			text="먹노린재가 붙은 벼 세 포기를 찾아 번호나 그림을 눌러요." if c._p.problem(c._f)==2 else "자주색 이삭이 달린 피 세 포기를 골라 뽑아요."
		DUCK:
			flock(c)
			text="한 마리씩 울타리 밖으로 안내해 주세요."
		SPRAY:
			seedlings(c)
			spray(c)
		MENU:
			menu(c)
			amount="선택"
			text="숫자 키 또는 원하는 방법을 클릭하세요."
	c.box(12,41,155,27,c.INK)
	c.mid(title,12,60,155,14,c.WHEAT)
	c.mid(hint if hint!="" else text,12,308,616,13,CHILLI if hint!="" else c.PINE)
	c.line("다랑논    /    "+title,16,345,200,14,c.WHEAT)
	c.mid(amount,207,345,226,14,c.JADE)
	c.mid("Esc   작업 취소",456,345,177,13,c.PAPER)
