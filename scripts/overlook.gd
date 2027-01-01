extends RefCounted
## Distinct landmarks along the southern walk and east pass. The trees
## are soft scenery. This never changes gameplay RNG or path collision.
const H=preload("res://scripts/hill_walk.gd")
const ART=preload("res://scripts/minhwa_art.gd")
const LABELS:=["물레방아","메밀꽃길","자작나무 고개","다랑논"]
const POINTS:=[Vector2(1912,1295),Vector2(2510,1347),Vector2(4262,-675),Vector2(1010,1350)]
const ROUGH:=[
	[112,-619,3],[300,-554,3],[828,-656,4],[1123,-564,3],[1619,-633,4],[2037,-762,1],[2200,-554,2],[2600,-615,3],
	[84,434,3],[546,-434,2],[1299,-176,3],[1595,-86,2],[1933,309,2],[2266,498,2],[2694,612,3],
	[1650,415,1],[944,-511,1],[769,484,2],[307,846,2],[112,998,4],[555,804,2],[1207,677,2],[1808,819,1],[2756,1010,4],
	[4047,631,4],[4178,749,3],[4342,853,3],[4477,619,4],[4527,380,3],[4101,392,2],[4142,52,3],[4542,71,5],
	[4054,-178,2],[4426,-206,3],[4217,-386,2],[4549,-483,4],[4068,-706,4],[4373,-709,3],[4517,-843,4],
	[4414,-1088,5],[4535,-1263,3],[4110,-1021,2],[4142,-1378,4],[4385,-1631,5]]
const ROWS:=[
	[340,-106,77,44],[679,473,100,46],[446,-493,125,53],[1726,-527,81,56],[1274,-195,82,38],[1594,-122,93,60],
	[2537,-192,88,64],[2789,377,92,51],[1590,820,99,44],[776,887,121,61],[2267,280,146,62],
	[4155,362,91,54],[4446,412,115,74],[4296,699,144,62],[4114,914,122,73],[4327,-382,123,72]]
static func ground(c,v:Rect2)->void:
	var s:int=c._farm._season_index()
	var ext:=v.grow(106)
	# Low sloped retaining banks. Grass tops spill past the stone courses.
	for j in 14:
		var p:=Vector2(4078+posmod(j*133,394),-1450+j*156+sin(j*4.5)*35)
		if not ext.grow(125).has_point(p):continue
		for k in 9:
			var at:=p+Vector2(k*19,roundi(6*sin(k*.54+j)+k*1.1))
			H._patch(c,at-Vector2(0,25),21,12,Color(H.TINT[s],.24))
			H._stone(c,Rect2(at,Vector2(21,8)),s)
	for spec in ROWS:
		var r:=Rect2(spec[0],spec[1],spec[2],spec[3])
		if not v.grow(20).intersects(r):continue
		c.draw_rect(r.grow(3),Color("807247"))
		c.draw_rect(r,Color("76513c" if s!=3 else "cbd2c6"))
		for x in range(1,spec[2]-5,10):
			c.draw_rect(Rect2(r.position+Vector2(x,0),Vector2(7,r.size.y)),Color("a77c54" if s!=3 else "ecebdc"))
			for y in range(6,spec[3],12):
				if s<3:ART.sprite(c,"crops",[14,15,(spec[0]+x)%10][s],Rect2(r.position+Vector2(x-3,y-6),Vector2(13,12)))
	for j in range(52):
		var x:=75+j*89
		if absf(x-2086)<80:continue
		var p:=Vector2(x,-1682+sin(j*3.43)*29)
		if ext.has_point(p):c._object(7,p,Vector2(154,116),Color("a0b197" if s<2 else "d8ba98" if s==2 else "dfebef"))
	if v.end.x<4050:return
	# Parallel earth contours between the mill valley and the birch pass.
	for j in range(8):
		var center:=Vector2(4288+124*sin(3.5*j),-1478+288*j)
		if not ext.grow(77).has_point(center):continue
		for k in 10:
			H._patch(c,center+Vector2(k*27-135,sin(k*.45+j)*19),60,7,Color(H.PALE[s],.11))

static func trees(c,v:Rect2)->void:
	var s:int=c._farm._season_index()
	var ext:=v.grow(142)
	for clump in ROUGH:
		var root:=Vector2(clump[0],clump[1])
		if not ext.has_point(root):continue
		for j in clump[2]:
			var p:=root+Vector2(j*34-19,cos(j*2.6+root.x)*25.0)
			if c.Precinct.contains(p) or c.streets.margin(p)<27:continue
			if absf(p.x-c.District.river(p.y))<70:continue
			if p.x>=4000 and p.y<0 or p.x<4000 and p.y< -536:
				c._object(7,p-Vector2(0,14),Vector2(78,64),Color("abb2a1" if s!=3 else "d9e6ea"))
			H._tree(c,p,57+(clump[0]+j*7)%41,s,j+clump[0],2 if p.x>4030 and p.y<0 else (j+clump[1])&1)
	if v.end.x<4020:return
	for j in 50:
		var p:=Vector2(4605+sin(j*6.12)*15,-1747+j*65)
		if ext.has_point(p) and absf(p.y-180)>86:H._tree(c,p,82+j%4*9,s,j,j%3)
	if not v.intersects(Rect2(4030,-1195,538,996)):return
	for i in range(26):
		var p:=Vector2(4022+posmod(i*79,553),-1082+posmod(i*131,780))
		if absf(p.x-4240)<36:continue
		H._tree(c,p,105+i%5*7,s,40+i,2)

static func mark(c,v:Rect2)->void:
	for i in POINTS.size():
		var p:Vector2=POINTS[i]+Vector2(33,-17)
		if not v.grow(45).has_point(p):continue
		c.draw_rect(Rect2(p-Vector2(2,20),Vector2(5,21)),Color("75452d"))
		c.draw_rect(Rect2(p-Vector2(32,30),Vector2(68,18)),Color("f7d891"))
		c.draw_rect(Rect2(p-Vector2(31,29),Vector2(66,16)),Color("315649"))
		c._t(LABELS[i],p-Vector2(31,17),66,10,Color("fff6d7"),HORIZONTAL_ALIGNMENT_CENTER)
