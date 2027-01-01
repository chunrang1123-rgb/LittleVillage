extends RefCounted
## The trail marker is painted behind its interaction point so visitors
## can stand on the trail without covering the map, basin or post slot.
const Hills=preload("res://scripts/hill_stamps.gd")
const Paint=preload("res://scripts/hill_art.gd")
const INK:="392c33"
const PINE:="203f40"
const WOOD:="96533a"
const GOLD:="ffca68"
const MILK:="fff1c1"
const SNOW:="eff5ea"
const LEAF:="528646"
const FLAGS:=["ff7354","ffcf58","55c5ad","ee8669","ffbf48"]

static func draw(c)->void:
	var visible:Rect2=c.view.grow(110)
	for i in range(4,Hills.SIZE):
		var pos:Vector2=Hills.point(i)+Vector2(0,-17)
		if not visible.has_point(pos):continue
		var a:=Paint.new()
		a.canvas=c
		a.p=pos
		a.time=c._clock
		a.season=c._farm._season_index()
		a.snow=a.season==3
		var done:bool=c._farm.hills.done(c._farm.day,i)
		var w:int=[28,24,39,38,21,38,38,17,37,40][i-4]
		a.r(-w,-4,w*2,8,"39283770")
		a.r(-w+6,4,w*2-12,3,"3928374d")
		match i:
			Hills.WATER:_spring(a)
			Hills.HERBS:_basket(a)
			6,7,9:_lookout(a,i)
			8,12:_stones(a,i,done)
			Hills.DECK:_bench(a)
			Hills.LETTER:_mail(a,done)
			Hills.START:_start(a)
		var y:int=[-84,-64,-80,-80,-69,-83,-65,-82,-69,-98][i-4]
		_badge(a,i,y,done)

static func _badge(a,i:int,y:int,done:bool)->void:
	var label:=Hills.title(i)
	var w:int=label.length()*14+30
	a.r(-w/2+2,y-2,w-4,24,INK)
	a.r(-w/2,y,w,20,INK)
	a.r(-w/2+1,y+1,w-2,18,"1d514b" if done else "243443")
	a.r(-w/2+4,y,w-8,1,"79dcaa" if done else GOLD)
	a.canvas._t(label,a.p+Vector2(-w/2+16,y+15),w-20,14,Color(MILK),HORIZONTAL_ALIGNMENT_CENTER)
	var x:int=-w/2+9
	if done:
		a.bar(x-4,y+9,x-1,y+13,"7debbd",2)
		a.bar(x-1,y+13,x+5,y+6,"7debbd",2)
	else:
		var d:=roundi(sin(a.time*4))
		a.r(x-1,y+4+d,3,7,GOLD)
		a.r(x-1,y+13+d,3,2,GOLD)

static func _spring(a)->void:
	for x in [-23,16]:
		a.b(x,-43,8,42,WOOD)
		a.r(x+2,-39,2,33,"db9c58")
	a.b(-25,-44,50,12,WOOD)
	a.roof(0,-56,38,16,["283d46","476674","7ba5a5"],12)
	a.b(-5,-37,10,19,"739146")
	a.r(-3,-34,3,10,"d8e280")
	a.b(-27,-17,54,19,"747685",INK)
	for x in [-25,-8,9]:
		a.r(x,-16,15,14,"aaa395")
		a.r(x,-6,15,4,"7d797b")
	a.r(-23,-18,46,10,PINE)
	a.r(-21,-17,42,8,"58c5cb")
	a.r(-20,-16,40,2,"8de0cc")
	a.r(-4,-26,8,4,PINE)
	a.r(-2,-24,4,11,"75e5f4")
	a.r(-1,-24,2,11,SNOW)
	var t:=int(fmod(a.time*12,7))
	a.r(-4-t,-14,3,2,SNOW)
	a.r(1+t,-12,4,2,SNOW)

static func _blooms(a,x:int,y:int,n:int)->void:
	for j in n:
		var xx:int=x+j*7
		var yy:int=y-(j*7)%11+roundi(sin(a.time*2+j))
		a.r(xx,yy,2,y-yy+10,"436537")
		a.r(xx-3,yy+5,4,3,"98bd42")
		var tint:String=[["fff9dc","ffaaa1"],["ffe76a","fffcf7"],["ed8256","ffecad"],["ccd9e7","feffff"]][a.season][j%2]
		a.r(xx-4,yy-1,10,4,tint)
		a.r(xx-1,yy-4,4,10,tint)
		a.r(xx-1,yy-1,4,4,"ed9f37")

static func _basket(a)->void:
	for j in range(-5,6):
		a.r(j*4,-33+j*j/2,4,6,WOOD)
		a.r(j*4,-33+j*j/2,4,2,GOLD)
	_blooms(a,-24,-24,8)
	a.b(-22,-17,46,17,"c87d38")
	a.b(-25,-20,52,8,"ffbf60")
	for k in 2:
		for j in 5:a.r(-19+j*8+k*2,-11+k*5,5,3,"f2b96a")

static func _platform(a)->void:
	for x in [-35,28]:a.b(x,-32,8,36,WOOD)
	a.b(-39,-31,78,8,"cb7c39")
	a.r(-37,-30,74,2,SNOW if a.snow else GOLD)
	a.b(-39,-12,78,14,"ad633a")
	for j in range(-36,35,9):
		a.r(j,-10,7,7,"dda259")
		a.r(j,-10,7,2,SNOW if a.snow else MILK)

static func _lookout(a,i:int)->void:
	_platform(a)
	a.b(-16,-45,34,29,"badaa3")
	a.r(-13,-42,28,13,"7dd2dd")
	a.r(-10,-38,6,5,"fff3a4")
	for j in range(-5,6):
		a.r(j*2,-39+abs(j)*2,3,19-abs(j)*2,"628e72")
	if i==6:
		# A white heron looking out over the shallows.
		for x in [-25,-19]:a.r(x,-22,2,14,INK)
		a.r(-34,-29,19,10,"d0d9dc")
		a.r(-29,-32,13,11,SNOW)
		var dy:=roundi(sin(a.time*2)*2)
		a.r(-20,-42+dy,5,16-dy,SNOW)
		a.r(-21,-45+dy,10,7,SNOW)
		a.r(-15,-44+dy,2,2,INK)
		a.r(-11,-42+dy,10,2,GOLD)
	elif i==7:
		_blooms(a,-37,-19,5)
		var dx:=roundi(sin(a.time*1.3)*14)
		var dy:=roundi(cos(a.time*3)*3)-34
		for side in [-1,1]:
			a.r(-24+dx+side*3,dy,4,7,"ed8150")
			a.r(-24+dx+side*3,dy,4,3,GOLD)
		a.r(-23+dx,dy+1,2,6,INK)
	else:
		a.b(-30,-39,11,34,"627985")
		a.b(-36,-46,24,16,PINE)
		for x in [-34,-23]:
			a.b(x,-47,9,15,"5fb9b5")
			a.r(x+2,-44,4,3,SNOW)
	# Tripod with a glint on the lens.
	for d in [-1,1]:a.bar(23,-27,23+d*9,-6,INK,3)
	a.b(11,-38,24,15,"784443")
	a.r(14,-40,6,3,INK)
	a.b(18,-37,12,12,"638cac")
	if sin(a.time*2)>0.2:a.r(21,-34,4,3,SNOW)

static func _stones(a,i:int,done:bool)->void:
	if i==12:
		for k in 2:
			for j in 4:
				var x:int=-38+j*18+4*k
				a.b(x,-11-k*10,19,12,"8a8380")
				a.r(x+2,-10-k*10,15,3,SNOW if a.snow else "c2ae95")
	for j in (4 if done else 3):
		var w:=18-j*4
		var y:=-10-j*9
		var x:=-w+j%2*3
		a.r(x,y+2,2*w,8,INK)
		a.r(x+3,y,2*w-6,12,INK)
		a.r(x+2,y+3,2*w-4,6,"6d7581" if j%2==0 else "807263")
		a.r(x+4,y+1,2*w-8,4,SNOW if a.snow else "cdbfa8")
	var y:=roundi(sin(a.time*3)*2)-36
	a.r(13,y,9,3,GOLD)
	a.r(16,y-3,3,9,GOLD)

static func _bench(a)->void:
	_platform(a)
	a.b(-34,-23,68,9,"c58945")
	a.r(-33,-21,65,2,GOLD)
	a.b(-9,-15,18,9,"a63330")
	a.r(-6,-14,12,2,"e9833f")
	a.b(-23,-22,10,14,"6ca59b")
	a.r(-21,-23,6,2,MILK)
	for j in 3:
		var t:=fposmod(a.time*0.7+j/3.0,1.0)
		a.r(-19+2*sin(t*7),-24-9*t,3,3,"ffeed99e")

static func _mail(a,done:bool)->void:
	a.b(-12,-26,24,27,"c53a36")
	a.b(-17,-6,34,8,"723631")
	a.b(-17,-48,34,29,"ec4436")
	a.b(-19,-54,38,10,"d83637")
	a.r(-14,-51,28,2,SNOW if a.snow else "ff9572")
	a.r(-11,-41,22,5,INK)
	a.r(-8,-33,16,10,MILK)
	for d in [-1,1]:a.bar(0,-28,d*7,-33,WOOD,1)
	if done:a.r(-7,-42,14,3,MILK)
	a.r(17,-47,3,21,INK)
	a.r(19,-48+int(sin(a.time*3)),9,8,GOLD)

static func _start(a)->void:
	for x in [-37,30]:
		a.b(x,-69,8,70,WOOD)
		a.r(x+2,-65,2,60,"ec9955")
		a.b(x-2,-72,12,7,GOLD)
	a.b(-34,-52,68,43,"934f35")
	a.b(-29,-47,58,32,"f8dd96")
	for j in 12:
		a.r(-25+4*j,-32+6*sin(j*0.7),5,4,"cc7546")
		a.r(-17+j*2,-45+2*j,5,3,"5fb5ca")
	for x in [-21,14]:
		a.r(x,-41,7,10,LEAF)
		a.r(x-2,-37,11,5,LEAF)
	a.r(-3,-24,8,5,"dd473e")
	a.r(-1,-23,4,7,"dd473e")
	for j in 5:
		var x:=j*13-30
		var y:=int(-65+6*sin(j*0.8)+sin(a.time*3+j)*2)
		a.r(x,y,13,2,INK)
		for k in 4:a.r(x+1+k,y+2+k*2,10-k*2,2,FLAGS[j])
