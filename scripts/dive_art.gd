extends RefCounted
## Habitat silhouettes, field subjects and the diver's waterproof notebook.
const Log=preload("res://scripts/dive_log.gd")
const TOP:=[Color("4ab6ce"),Color("66ceb6"),Color("86bd9a"),Color("5fbdbd"),Color("609ebc")]
const BASE:=[Color("14285d"),Color("134257"),Color("15464f"),Color("164361"),Color("1e2945")]
const DARK:=Color("152f40")
const GOLD:=Color("ffdb8a")
const WHITE:=Color("fff5d7")
const MINT:=Color("95ffde")
const DUSK:=Color("293953")

static func backdrop(c)->void:
	var zone:int=c._index
	var t:float=c._clock
	var lo:Color=BASE[zone]
	var hi:Color=TOP[zone]
	for n in 3:
		var tint:=lo.lerp(hi,.42-.13*n)
		for i in 54:
			var y:=178+n*34+roundf(sin(i*.47+n*4)*18+cos(i*.71+n)*11)
			c._bar(i*12,y,13,294-y,tint)
	if zone==0:
		for j in 11:
			var x:=float(j*58)
			var y:=274-(j*15+6)%59
			for d in [-1,1]:
				var p:=Vector2(x,280)
				for n in 5:
					var q:=p+Vector2(5*d+sin(t+j+n*.5)*3,-(290-y)*.3)
					c.draw_line(p,q,Color("195875"),4)
					c.draw_line(q,q+Vector2(-12*d,-7),Color("206985"),3)
					p=q
		for i in 4:
			var p:=Vector2(46+157*i,238+i%2*17)
			c.draw_arc(p,40,PI,TAU,15,Color("164866"),21)
	elif zone==1:
		for j in 12:
			var px:=float(28+j*55)
			var y:=float(248+(j*19)%34)
			var r:=float(20+j*17%30)
			c.draw_circle(Vector2(px,y),r,Color("215c61"))
			c.draw_arc(Vector2(px,y),r,PI+.3,TAU-.8,9,Color("448976"),4)
		for j in [14,403,566]:
			for k in 8:
				var x:=float(j+k*5)+2*sin(k+t*1.8)
				c._bar(x,55,2+k%4,87+k%5*9,Color("acffff3a"))
				c.draw_circle(Vector2(x,136+fmod(k*7+t*35,36)),2.4,Color("b5f7dc7e"))
	elif zone==2:
		for j in 10:
			var p:=Vector2(18+j*69,272)
			for k in 11:
				var q:=p+Vector2(sin(k*.4+t*.45+j)*3,-19)
				c.draw_line(p.round(),q.round(),Color("356f58"),2)
				p=q
			c._bar(p.x-17,61,34,5,Color("6d9958"))
			c._bar(p.x-22,57,44,5,Color("a4c762"))
			if j%2:
				for n in 3:c._bar(p.x-7+n*5,56-n%2*4,4,7,Color("ffc7c3"))
	elif zone==3:
		for x in [50,246,462]:
			c._bar(x,57,29,220,Color("286475"))
			c._bar(x+5,57,9,210,Color("307384"))
			c._bar(x-6,74,41,7,Color("397d85"))
			for i in 12:c._bar(x+5*i%21,113+i*13,9,2,Color("21596d"))
		for n in 13:
			var a:=fposmod(t*50+n*97,740)-46
			var y:=80+n*29%185
			c._bar(a,y,41,1,Color("95eddb8a"))
			for d in [-1,1]: c.draw_line(Vector2(a+41,y),Vector2(a+36,y+d*3),Color("95eddb8a"),1)
	else:
		# Slates and paper windows survive as silhouettes in the flooded valley.
		for j in 5:
			var x:=float(j*147+18)
			var y:=float(187+j%3*21)
			c._bar(x,y,112,88,Color("25475b"))
			for k in 4:
				c._bar(x+k*26+6,y+9,20,32,Color("326078"))
				c._bar(x+k*26+15,y+9,2,32,Color("234258"))
			for k in 8:
				c._bar(x-9+k*4,y-k*4,130-k*8,5,DUSK if k%2 else Color("33526a"))
			for d in [-1,1]:
				for k in 6:c._bar(x+56+d*(60+k*2),y-2-k*2,5,7,DUSK)
		for x in [488,590]:
			c._bar(x,126,11,155,Color("28394a"))
			c._bar(x+1,127,3,137,Color("576479"))
			c._bar(x-4,263,19,19,Color("47536a"))
		for k in 7:
			c._bar(470+k*6,127-k*5,148-k*12,6,Color("25384a"))
			c._bar(470+k*6,126-k*5,148-k*12,2,Color("44667a"))
		c._bar(537,131,4,28,Color("526984"))

static func icon(c,pos:Vector2,zone:int,n:int,muted:=false)->void:
	var x:=pos.x
	var y:=pos.y
	var style:=zone*3+n
	var g:=MINT if zone in [1,3] else GOLD
	if n==1:
		var k:Color=[Color("d7e3ea"),Color("f0aa8f"),Color("ff994f"),Color("ecc54f"),Color("85ad72")][zone]
		for side in [-1,1]:
			c.draw_line(pos+Vector2(15,0),pos+Vector2(24+sin(c._clock*7)*3,side*7),k,5)
			c.draw_line(pos+Vector2(0,side*4),pos+Vector2(8,side*10),k.darkened(.26),4)
		for j in range(-4,5):
			var w:=roundi(sqrt(20-j*j)*3.9)
			c._bar(x-w,y+j*2,w*2,2,k.lightened(.11) if j>=2 else k)
		for j in 4:
			c._bar(x+j*5-5,y-6+j%2,2,11 if zone==0 else 4,DUSK if zone!=1 else Color("ca6c88"))
		c._bar(x-11,y-3,3,3,DARK)
		c._bar(x-11,y-3,1,1,WHITE)
	elif style==0:
		for i in 5:
			var a:=TAU*i/5-PI/2
			c.draw_line(pos,pos+Vector2.from_angle(a)*15,Color("ff9279"),6)
			c.draw_line(pos,pos+Vector2.from_angle(a)*11,Color("ffcf8f"),2)
		c.draw_circle(pos,5,Color("f79362"))
	elif style==2 or style==3:
		c.draw_circle(pos,12,g.darkened(.25))
		for j in range(1,4):c.draw_arc(pos,3*j,.3,5.1,13,g,2)
		for i in 4:c._bar(x+4+i*3,y+3,5,9-i*2,g)
		c._bar(x-5,y-7,4,3,WHITE)
	elif style==5:
		for k in 7:
			var h:=fposmod(c._clock*18+k*11,25)
			c.draw_circle(pos+Vector2(10*sin(k+h*.2),9-h),1.5+k%3,WHITE,false,1.0)
		c._bar(x-14,y+11,28,3,Color("8bd8d3"))
	elif style==6:
		c._bar(x-19,y+4,38,5,Color("92b866"))
		for j in 5:
			var h:=14-absf(j-2)*3
			c._bar(x-11+j*4,y+5-h,6,h,Color("ffecd9") if j%2 else Color("ffcfd1"))
		c._bar(x-3,y,8,5,GOLD)
	elif style==8:
		c.draw_circle(pos+Vector2(0,-12),4,g,false,2)
		c._bar(x-2,y-10,4,21,g)
		c._bar(x-9,y-5,18,3,g)
		c.draw_arc(pos,13,0,PI,10,g,4)
	elif style in [9,11]:
		for j in 6:
			var px:=x+(j%3-1)*11+(j/3)*5
			c._bar(px-5,y-4+j/3*8,11,7,Color("96c5b0"))
			c._bar(px-5,y-4+j/3*8,10,2,WHITE)
	elif style==12:
		c.draw_circle(pos,12,Color("915236"))
		c._bar(x-7,y-11,14,6,Color("915236"))
		c._bar(x-11,y-14,22,4,Color("c78051"))
		c._bar(x-6,y-6,2,7,Color("ffbd80"))
		c._bar(x-7,y+9,14,4,Color("603b32"))
	elif style==14:
		c.draw_circle(pos+Vector2(0,-3),10,Color("59c9ec"))
		c._bar(x-10,y-3,20,13,Color("59c9ec"))
		c._bar(x-6,y-8,3,14,Color("b5f9ff"))
		c._bar(x-4,y-15,8,4,GOLD)
		c._bar(x-13,y+7,26,4,GOLD)
		c._bar(x-3,y+11,6,4,GOLD)
	if muted:c._bar(x-35,y-22,70,44,Color("162f41c9"))

static func targets(c)->void:
	for j in 3:
		var p:Vector2=c.subject(j)
		var took:bool=(c.photos&(1<<j))!=0
		var near:bool=c.nearby()==j
		var tone:Color=MINT if near else WHITE
		icon(c,p,c._index,j)
		if took:
			c.draw_line(p+Vector2(13,-15),p+Vector2(17,-11),MINT,2)
			c.draw_line(p+Vector2(17,-11),p+Vector2(24,-19),MINT,2)
			continue
		var w:=30 if j==1 else 22
		for sx in [-1,1]:
			for sy in [-1,1]:
				var corner:=p+Vector2(w*sx,20*sy)
				c.draw_line(corner,corner-Vector2(sx*7,0),tone,1.6)
				c.draw_line(corner,corner-Vector2(0,sy*7),tone,1.6)
		if near:
			var dy:=p.y-40 if p.y>=102 else p.y+25
			c._bar(p.x-38,dy,76,16,DARK)
			c._text(Log.FINDS[c._index][j],p.x-38,dy+12,76,10,MINT,true)

static func notebook(c)->void:
	var zone:int=c._review
	var logbook=c._farm.dives
	c._bar(0,51,640,309,Color("122535ee"))
	c._bar(41,67,558,227,Color("f8eac9"))
	c.draw_rect(Rect2(46,72,548,217),Color("ac8857"),false,1)
	c._text("수중 사진첩     /     "+Log.NAMES[zone],66,98,354,17,DARK)
	c._text("사진 %d / 15"%logbook.total(),426,98,140,13,DARK,true)
	for j in 3:
		var known:bool=(logbook.masks[zone]&(1<<j))!=0
		var x:=67+174*j
		c._bar(x,110,160,76,DARK)
		c._bar(x+4,114,152,68,TOP[zone].lerp(BASE[zone],.5) if known else Color("385260"))
		if known:icon(c,Vector2(x+80,147),zone,j)
		else:c._text("?",x,156,160,24,Color("87a8ae"),true)
		c._text(Log.FINDS[zone][j] if known else ["왼쪽 물가","가운데 물고기","오른쪽 끝"][j],x,205,160,13,DARK,true)
		var row:String=Log.NOTES[zone][j] if known else "근처에서 Space로 촬영"
		for k in 3:c._text(row.substr(k*13,13),x,223+k*14,160,11,DARK,true)
	c._text("◀      %d / 5     ▶    ·    ← →  장소 넘기기     B  사진첩 닫기"%(zone+1),55,281,526,12,DARK,true)
	c._text("5장  금빛 오리발     ·     10장  광각 렌즈     ·     15장  물빛 잠수복",0,324,640,13,GOLD,true)
	c._text("귀환 %d회     최고 기록  석영 %d개     ·     %s"%[logbook.sessions,logbook.best,c.PRIZES[logbook.rank()]],0,345,640,11,WHITE,true)
