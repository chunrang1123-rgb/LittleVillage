extends RefCounted
## Short horizontal colour bands keep the roots grounded at both zoom limits.
## An entirely local travelling wave moves the blades on windy days.
const PALETTE:=[
	[Color("275e40"),Color("498745"),Color("80b342"),Color("c8dd6c")],
	[Color("194d38"),Color("327441"),Color("63a342"),Color("acd85a")],
	[Color("763f26"),Color("a9662b"),Color("e29530"),Color("ffd76a")],
	[Color("635843"),Color("957858"),Color("cab180"),Color("eff5e7")]]
const STEM:=Color("623d28")
const SILK:=Color("fff0b2")
const SNOW:=Color("eff7ef")
const DARK:=Color("21392e")
const SHADOW:=Color("21362272")
const FLOWER:=[Color("ffe2ee"),Color("bbb8fc"),Color("ffbe3b"),SNOW]
var c
var t:float
var season:int
var wind:float
var shade:Color
var green:Color
var lit:Color
var ray:Color
var wet:bool
var winter:bool

func begin(area)->void:
	c=area
	t=c._clock
	season=c._farm._season_index()
	winter=season==3
	wet=c._farm.weather_name()=="Rain"
	wind=1.95 if c._farm.weather_name()=="Wind" else .85 if wet else .61
	var palette:Array=PALETTE[season]
	shade=palette[0]
	green=palette[1]
	lit=palette[2]
	ray=palette[3]

func finish()->void:
	c=null

func px(x:float,y:float,w:float,h:float,col:Color)->void:
	c.draw_rect(Rect2(roundf(x),roundf(y),w,h),col)

func strand(a:Vector2,b:Vector2,col:Color,w:=1.6)->void:
	c.draw_line(a.round(),b.round(),col,w,false)

func tuft(p:Vector2,n:int,kind:int,scale_:float,bend:float)->void:
	var h:float=[10,16,27,24,29,11][kind]*scale_
	var q:=p+Vector2(bend+h*.22*(n%3-1),-h)
	px(p.x-5,p.y,11,2,SHADOW)
	if scale_<.28:
		for i in 3:px(p.x-4+i*4,p.y-3+i%2,2,4,shade if i==0 else lit)
		return
	var lean:=bend*.52
	strand(p,q,shade,2)
	for j in 4:
		var d:float=(1 if j%2 else -1)*(3+(n+j*5)%8)*minf(1,scale_+.08)
		var k:=p+Vector2(d*.52+lean,-h*.26)
		var tip:=p+Vector2(d+lean,-h*(.46+.06*((n+j)%5)))
		strand(p,k,shade if j<2 else green,3.0)
		strand(k,tip,lit if j>=2 else green,2.0)
		px(tip.x,tip.y,2,1,ray)
	if scale_<.9:return
	if winter and kind in [0,5]:
		px(p.x-4,p.y-3,9,2,SNOW)
		return
	var x:=q.x
	var y:=q.y
	match kind:
		0:
			px(x-4,y-1,9,3,green)
			px(x-1,y-4,4,4,lit)
			px(x-2,y-7,6,5,Color("a5335a"))
			px(x-1,y-9,4,6,Color("ff8db2"))
			px(x-1,y-8,2,2,Color("ffe8cc"))
		1:
			var u:=q+Vector2(2+bend,-5-n%5)
			strand(q,u,shade,4.2)
			strand(q+Vector2(-1,-1),u,ray,2.6)
			for j in 3:px(lerpf(x,u.x,j/3.0)-2,y-2*j,3,1,SILK)
		2,3:
			var fine:=kind==2
			var a:=q+Vector2((5 if fine else 2)+bend,-8)
			var plume:Color=SNOW if winter else SILK if fine and season==2 else Color("dfb86d") if season==2 else ray
			strand(q,a,lit,2.0)
			for j in 4:
				var f:=q.lerp(a,j*.21)
				strand(f,f+Vector2(2+bend+j%2,-5+j*.45),plume,1.6 if fine else 3)
			if fine:strand(a,a+Vector2(3,-3),SNOW,1)
		4:
			px(x-2,y-10,4,13,Color("603626"))
			px(x-1,y-10,2,10,Color("ae5e29"))
			px(x,y-13,1,4,STEM)
			px(x-1,y-10,1,6,SNOW if winter else GOLD_HAIR)
		5:
			var petal:Color=FLOWER[(n/3+season)%4]
			px(x-3,y-1,7,3,petal)
			px(x-1,y-3,3,7,petal)
			px(x,y,2,2,Color("e99922"))

const GOLD_HAIR:=Color("eaae5b")
func _clump(x:float,y:float,n:int,r:int)->void:
	px(x-r,y-r*.41,2*r,r,shade)
	px(x-r*.75,y-r*.76,r*1.5,r,green)
	px(x-r*.6,y-r,r,r*.82,lit)
	for j in 7:
		var a:=x-r+posmod(n*3+j*7,r*2-3)
		var b:=y-r*.8+posmod(n+j*3,r)
		px(a,b,3+j%2*2,2,ray if j%2 else green)
		if j==0 and season!=3:px(a,b,2,2,Color("d24938"))
	if winter:px(x-r*.8,y-r,r*1.6,4,SNOW)

func bush(p:Vector2,n:int,willow:bool,bend:float)->void:
	var x:=p.x
	var y:=p.y
	px(x-19,y-3,39,7,SHADOW)
	if willow:
		var tip:=p+Vector2(bend-4,-36)
		strand(p,tip,STEM,7)
		strand(p+Vector2(-2,0),tip+Vector2(-2,0),Color("9a713a"),2)
		for i in 6:
			var start:=tip+Vector2(-19+i*8,-(i*7%11)+3)
			strand(p+Vector2(-3,-13),start,STEM,3)
			if not winter:_clump(start.x,start.y,n+i,12)
		for i in 17:
			var u:=tip+Vector2(-24+i*3,1-6*sin(i*.19))
			var length:=12+(n+i*19)%18
			var v:=u+Vector2(bend+4*sin(t*1.7+i*.3),length)
			if winter:
				strand(u,u.lerp(v,.74),STEM,.9)
				continue
			strand(u,v,green,2.0)
			for j in 4:
				var a:=u.lerp(v,.11+.26*j)
				px(a.x-1,a.y,3,5,ray if i%4==1 else lit)
		return
	for i in 6:
		var size_:=6+(n+i*3)%6
		_clump(x-15+i*6+bend*.34,y-size_-6*sin(i*.63),n+i,size_)

func group(p:Vector2,kind:int,n:int,scale_:float,harvest:bool)->void:
	var bend:=wind*(2.0*sin(2.13*t-p.x*.018)+1.6*cos(1.3*t-p.y*.038))
	if kind>=6:
		bush(p,n,kind==7,bend)
		return
	var count:=8 if harvest else 5 if kind in [3,4] else 4
	var r:=24 if harvest else 14
	px(p.x-r,p.y-4,2*r,6,Color("3f512732"))
	px(p.x-r*.72,p.y-6,r*1.44,11,Color("55722729"))
	for j in count:
		var x:=p.x-r+float(2*r*j)/count+3+2*sin(n+j*4)
		var y:=p.y-6+((n+j*5)%10)
		var height:=scale_*(1.0+((n+j*11)%9)*.031)
		if not harvest:height*=.92
		tuft(Vector2(x,y),n+j,kind,height,bend*(.8+.4*sin(.5*j+t)))
	if harvest and scale_>=1 and not winter and not wet and kind==0:
		var x:=p.x+23*sin(2*t+n)
		var y:=p.y-27+7*cos(3*t+n)
		var span:=2+3*absf(sin(16*t))
		px(x-span,y-1,span*2,3,Color("fff099"))
		px(x,y,1,4,STEM)

func spark(p:Vector2,i:int,close:bool)->void:
	if close:
		for j in [-1,1]:
			px(p.x+j*27-2,p.y-3,4,8,DARK)
			px(p.x+j*27-1,p.y-4,2,7,SILK)
	var a:=fposmod(t*1.09+i*2.6,3.0)
	if a<1.5 or close:
		var x:=p.x+14*sin(i*10+t*.8)
		var y:=p.y-28+3*cos(t*3)
		var w:float=4 if close else 1+2*absf(sin(a*2.1))
		px(x-w,y,2*w+1,1,SILK)
		px(x,y-w,1,2*w+1,SNOW)

func sickle(p:Vector2,dt:float)->void:
	var u:=minf(1.0,dt/.38)
	if u<1:
		var h:=p+Vector2(27-54*u,4-16*sin(PI*u))
		strand(h,h+Vector2(9,-11),STEM,5)
		strand(h+Vector2(9,-11),h+Vector2(-7,-19),DARK,5)
		strand(h+Vector2(8,-10),h+Vector2(-9,-19),SNOW,3)
		strand(h+Vector2(-9,-19),h+Vector2(-17,-12),SNOW,3)
	for j in 16:
		var a:=dt/.83
		var x:=p.x+cos(j*3.16)*(15+a*35)*sin(j*6.7)
		var y:=p.y-5-(16+(j*17)%28)*4*a*(1-a)
		px(x,y,2+j%3,3,ray if j%2 else green)
