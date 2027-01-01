extends RefCounted
## North of the old town: four clearings and a narrow river gap.
## All plant positions use world coordinates, independent of the simulation RNG.
const Art=preload("res://scripts/minhwa_art.gd")
# West edge, bottom of the lower course, stonework width.
const WALLS:=[
	Rect2(133,-1045,147,9),Rect2(705,-853,157,9),Rect2(1132,-955,131,9),
	Rect2(1646,-1024,173,9),Rect2(2240,-1190,134,9),Rect2(2755,-1098,145,9),
	Rect2(3176,-963,117,9),Rect2(3702,-1050,156,9)]
# Foot of a mixed cluster, species, scale. East of the gallery, white trunks
# replace the broad pines. Planting never extends across a road or door.
const GROUPS:=[
	[118,-1293,0,105],[235,-1105,1,92],[195,-821,0,75],[424,-1254,1,84],[401,-760,1,95],
	[739,-1124,0,84],[783,-1356,0,101],[812,-857,1,83],[877,-1519,0,84],
	[1140,-1304,0,72],[1130,-839,1,91],[1230,-1461,1,74],[1220,-966,0,81],
	[1630,-786,0,97],[1778,-1367,0,113],[1772,-1032,1,79],[1919,-861,0,91],[1860,-1519,0,76],
	[2275,-1260,0,100],[2275,-859,1,88],[2451,-1258,1,79],[2357,-1464,0,96],
	[2671,-1450,2,112],[2723,-734,1,73],[2856,-1117,2,80],[2934,-1349,2,108],
	[3015,-770,1,80],[3239,-981,2,100],[3319,-1355,2,85],[3362,-1519,2,89],
	[3836,-847,2,98],[3824,-1061,2,82],[3950,-1440,0,98],[3970,-1312,2,85]]
const FIELDS:=[
	Rect2(698,-1260,161,73),Rect2(1056,-1113,243,102),Rect2(1238,-1371,67,100),
	Rect2(1554,-1153,134,91),Rect2(1730,-930,202,92),Rect2(2811,-886,146,66)]
const TOR:=[Vector2(225,-1380),Vector2(875,-1283),Vector2(1751,-1324),Vector2(2290,-1401),Vector2(2810,-1251),Vector2(3940,-928)]
const TINT:=[Color("87ba48"),Color("5b9136"),Color("d5a040"),Color("93adbc")]
const PALE:=[Color("e8e88d"),Color("b9dd70"),Color("f9cf70"),Color("fffdf5")]
const ACCENT:=[Color("fd9db5"),Color("9b90ec"),Color("e57636"),Color("eff8fa")]

static func blocked(p:Vector2)->bool:
	if p.y>=-696:return false
	for b in WALLS:
		if b.has_point(p):return true
	for r in TOR:
		if absf(p.x-r.x)<34 and p.y>=r.y-18 and p.y<=r.y:return true
	return false

static func _patch(c,p:Vector2,r:float,h:float,tint:Color)->void:
	for y in range(-3,4):
		var w:=int(r*sqrt(1-y*y/13.0))
		c.draw_rect(Rect2(p.x-w,p.y+h*y,2*w,h+0.3),tint)

static func terrain(c)->void:
	var v:Rect2=c.view
	if v.position.y>=-696:return
	var s:int=c._farm._season_index()
	# Irregular grass washes, pale wind streaks and occasional foot-high flowers.
	var wide:=v.grow(77)
	for gx in range(maxi(0,floori(wide.position.x/87.0)),mini(47,ceili(wide.end.x/87.0))):
		for gy in range(11):
			var i:=gx*41+gy*107
			var p:=Vector2(gx*87+posmod(i*13,83),-1620+gy*84+posmod(i*7,69))
			if not wide.has_point(p) or absf(p.x-2086)<75 or p.y> -724:continue
			_patch(c,p,35+i%39,3+i%5,Color(TINT[s] if i%3!=0 else PALE[s],0.13))
			for k in 8:
				var xy:=p+Vector2((k*29+i)%66-33,(k*47+i)%30-15)
				c.draw_rect(Rect2(xy,Vector2(2+k%6,1+k%2)),Color(PALE[s] if k%2==0 else TINT[s],0.71))
				if k%3==0 and i%5==0:
					c.draw_rect(Rect2(xy+Vector2(1,-3),Vector2(2,3)),ACCENT[s])
	for b in FIELDS:
		if v.intersects(b.grow(13)):_grain(c,b,s)
	# Mountains meet the headwater banks on either side of the river.
	if v.position.y<=-1530:
		for i in 56:
			var p:=Vector2(i*74,-1603+roundi(24*sin(i*0.61)))
			if absf(p.x-2086)<93 or not v.grow(120).has_point(p):continue
			c._object(7,p,Vector2(132,126),Color("96ac94" if s<2 else ("cfb590" if s==2 else "b1c4d2")))
			_tree(c,p+Vector2(21,34),67+i%4*8,s,i,0 if i<42 else 2)
			_tree(c,p+Vector2(-11,39),48+i%3*6,s,2*i,1 if i%4==1 else 0)

static func _grain(c,b:Rect2,s:int)->void:
	# Low ridges follow the contours. Summer shoots bloom white in autumn.
	var soil:=Color("916735" if s<3 else "98acb0")
	var leaf:Color=[Color("909748"),Color("56823e"),Color("948344"),Color("c9d9dd")][s]
	var blooms:Color=[Color("c9d479"),Color("c2df8c"),Color("fff7da"),Color("f6faf6")][s]
	for i in int(b.size.y/13):
		var p:=b.position+Vector2(7*sin(0.81*i),i*13)
		var w:=b.size.x-8-absf(2*i-7)
		c.draw_rect(Rect2(p,Vector2(w,13)),Color(soil,0.72))
		c.draw_rect(Rect2(p+Vector2(0,1),Vector2(w,9)),Color(leaf,0.83))
		var drift:=0.0 if s==3 else sin(c._clock*1.58+i*0.68)*1.6
		for j in int(w/6):
			var root:=p+Vector2(3+j*6,9+posmod(i*3+j*13,5))
			var tip:=root+Vector2(roundf(drift),-6-(i*63+j*41)%6)
			c.draw_line(root,tip,leaf,3)
			c.draw_rect(Rect2(tip+Vector2(-2,1),Vector2(5,2)),blooms.darkened(0.12))
			c.draw_rect(Rect2(tip+Vector2(0,-1),Vector2(3,3)),blooms)
			if s==2:c.draw_rect(Rect2(tip+Vector2(-4,-3),Vector2(2,2)),Color.WHITE)

static func _stone(c,b:Rect2,s:int)->void:
	var slate:=[Color("766f60"),Color("878276"),Color("9d8f7d"),Color("948473"),Color("65645e")]
	c.draw_rect(Rect2(b.position+Vector2(1,1),b.size+Vector2(5,3)),Color("33362556"))
	c.draw_rect(b.grow_individual(0,7,0,0),Color("47453b"))
	for layer in 3:
		var x:int=int(b.position.x)
		while x<b.end.x:
			var k:=x*67+layer*193
			var w:=mini(int(b.end.x-x),7+k%14)
			var p:=Vector2(x,b.end.y-5-layer*5)
			var stone:Color=slate[k%5]
			c.draw_rect(Rect2(p,Vector2(w-1,4)),stone)
			c.draw_rect(Rect2(p+Vector2(1,-1),Vector2(maxi(w-3,1),2)),stone.lightened(0.26))
			if layer==2 and (k%4!=0 or s==3):
				c.draw_rect(Rect2(p+Vector2(-1,-3),Vector2(w+1,3)),Color("e9f4fc") if s==3 else TINT[s].darkened(0.18))
			x+=w

static func _birch(c,p:Vector2,h:float,s:int,n:int,alpha:float)->void:
	var bark:=Color("f6ecd1",alpha)
	var rim:=Color("57483a",alpha)
	var lean:=1 if n%2==0 else -1
	var neck:=p+Vector2(lean*3,-h*0.47)
	var top:=p+Vector2(lean*2,-h*0.92)
	for part in [[p,neck,6],[neck,top,4]]:
		c.draw_line(part[0],part[1],rim,part[2]+1)
		c.draw_line(part[0]-Vector2(1,0),part[1]-Vector2(1,0),bark,part[2]-1)
	for k in 8:
		var at:=p.lerp(neck,k/8.0).round()
		c.draw_rect(Rect2(at.x-3+k%3,at.y,2+k%2,1+k%2),rim)
	var hue:Color=[Color("8cb84d"),Color("53964d"),Color("f3ab32"),Color("eff7f9")][s]
	for k in 7:
		var side:=1 if k%2==0 else -1
		var point:=neck.lerp(top,k/7.0)
		var tip:=point+Vector2(side*h*(0.165-k*0.014),-h*0.13)
		c.draw_line(point,tip,rim,2)
		c.draw_line(point-Vector2(0,1),tip-Vector2(0,1),bark,1)
		for t in (2 if s==3 else 5):
			var key:=n*151+k*83+t*617
			var at:=tip+Vector2((key%18)-9,(key*13)%15-7)
			var radius:=float(9+key%4) if s<3 else 4.0
			var tone:=hue.darkened(0.06*(key%6))
			c.draw_rect(Rect2(at.x-radius,at.y-radius+4,radius*2,radius*2-6),Color(tone,alpha))
			c.draw_rect(Rect2(at.x-radius+3,at.y-radius+1,radius*2-6,radius*2),Color(tone,alpha))
			c.draw_rect(Rect2(at+Vector2(-4,-radius*0.75),Vector2(8,3)),Color(hue.lightened(0.32),alpha))
			c.draw_rect(Rect2(at+Vector2(3,1),Vector2(3,2)),Color(PALE[s],alpha))

static func _tree(c,p:Vector2,h:float,s:int,n:int,kind:int)->void:
	if not c.view.intersects(Rect2(p.x-h*0.67,p.y-h-24,h*1.34,h+34)):return
	var alpha:=0.28 if absf(p.x-c.avatar.x)<h*0.53 and c.avatar.y<=p.y+6 and c.avatar.y>=p.y-h else 1.0
	c._ellipse_shadow(p,h*0.63 if kind<2 else h*0.37,10)
	if kind==2:
		_birch(c,p,h,s,n,alpha)
		return
	var index:int=8 if kind==0 else [9 if n%3!=0 else 10,10,11,12][s]
	var tint:=Color("c7d8df" if s==3 and kind==0 else "ffffff",alpha)
	Art.sprite(c,"courtyard",index,Rect2(p.x-h*0.61,p.y-h,h*1.22,h),tint,true,n%2==1)

static func details(c)->void:
	if c.view.position.y>=-696:return
	var s:int=c._farm._season_index()
	var wide:Rect2=c.view.grow(155)
	for r in TOR:
		if not wide.has_point(r):continue
		for j in 3:
			var h:=float([73,55,37][j])
			var at:Vector2=r+Vector2([-13,11,22][j],j*3-6)
			c._object(7,at,Vector2(h+5,h),Color("bdcbd3" if s==3 else "dad1bf"))
		c._object(13,r+Vector2(-19,4),Vector2(37,21))
	for b in WALLS:
		if c.view.intersects(b.grow(16)):_stone(c,b,s)
	for i in GROUPS.size():
		var item:Array=GROUPS[i]
		var p:=Vector2(item[0],item[1])
		if not wide.has_point(p):continue
		for j in (3 if item[2]<2 else 5):
			var at:=p+Vector2([-29,22,-3,40,-46][j],[0,6,13,19,24][j])
			var h:float=item[3]*(1.0-0.10*((j+i)%4))
			_tree(c,at,h,s,i*7+j,item[2] if j!=1 or item[2]==2 else 1-item[2])
		if s!=3:
			c._object(12,p+Vector2(18,22),Vector2(25,16))
			for j in 4:
				var t:float=fposmod(c._clock*0.21+i*0.27+j*0.28,1.0)
				var airy:=p+Vector2(j*16-30+14*sin(t*5.5+j),86*t-74)
				var color:Color=PALE[s] if s==1 else ACCENT[s]
				c.draw_rect(Rect2(airy,Vector2(2+roundf(sin(t*17)),2)),color)
