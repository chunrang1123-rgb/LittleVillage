extends RefCounted
## Distinct landmarks along the southern walk and east pass. The trees
## are soft scenery. This never changes gameplay RNG or path collision.
const H=preload("res://scripts/hill_walk.gd")
const ART=preload("res://scripts/minhwa_art.gd")
const LABELS:=["물레방아","메밀꽃길","자작나무 고개","다랑논"]
const POINTS:=[Vector2(3685,2085),Vector2(4644,2137),Vector2(7885,-1402),Vector2(1868,2140)]
const ROUGH:=[
	[207,-1298,3],[555,-1178,3],[1532,-1367,4],[2078,-1196,3],[2995,-1324,4],[3768,-2232,1],[4070,-1178,2],[4810,-1291,3],
	[155,650,3],[1010,-956,2],[2403,-479,3],[2951,-312,2],[3576,419,2],[4192,768,2],[4984,979,3],
	[3052,615,1],[1746,-1098,1],[1423,742,2],[568,1412,2],[207,1693,4],[1027,1334,2],[2233,1099,2],[3345,1362,1],[5099,1716,4],
	[7487,1014,4],[7729,1233,3],[8033,1425,3],[8282,992,4],[8375,550,3],[7587,572,2],[7663,-57,3],[8403,-22,5],
	[7500,-482,2],[8188,-534,3],[7801,-867,2],[8416,-1047,4],[7526,-1456,4],[8090,-1459,3],[8356,-2313,4],
	[8166,-2558,5],[8390,-2733,3],[7604,-2491,2],[7663,-2848,4],[8112,-3101,5]]
const ROWS:=[
	[629,-349,77,44],[1256,722,100,46],[825,-1065,125,53],[3193,-1128,81,56],[2357,-514,82,38],[2949,-379,93,60],
	[4693,-508,88,64],[5160,544,92,51],[2942,1364,99,44],[1436,1488,121,61],[4194,365,146,62],
	[7687,517,91,54],[8225,609,115,74],[7948,1140,144,62],[7611,1538,122,73],[8005,-860,123,72]]
static func ground(c,v:Rect2)->void:
	var s:int=c._farm._season_index()
	var ext:=v.grow(106)
	# Low sloped retaining banks. Grass tops spill past the stone courses.
	for j in 14:
		var p:=Vector2(7544+posmod(j*133,394),-1450+j*156+sin(j*4.5)*35)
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
	for j in range(96):
		var x:=75+j*89
		if absf(x-4579)<80:continue
		var p:=Vector2(x,-3152+sin(j*3.43)*29)
		if ext.has_point(p):c._object(7,p,Vector2(154,116),Color("a0b197" if s<2 else "d8ba98" if s==2 else "dfebef"))
	if v.end.x<7492:return
	# Parallel earth contours between the mill valley and the birch pass.
	for j in range(8):
		var center:=Vector2(7933+124*sin(3.5*j),-1478+288*j)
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
			if p.x>=7400 and p.y<0 or p.x<7400 and p.y< -1144:
				c._object(7,p-Vector2(0,14),Vector2(78,64),Color("abb2a1" if s!=3 else "d9e6ea"))
			H._tree(c,v,p,57+(clump[0]+j*7)%41,s,j+clump[0],2 if p.x>7456 and p.y<0 else (j+clump[1])&1)
	if v.end.x<7437:return
	for j in 50:
		var p:=Vector2(8540+sin(j*6.12)*15,-3217+j*65)
		if ext.has_point(p) and absf(p.y-180)>86:H._tree(c,v,p,82+j%4*9,s,j,j%3)
	if not v.intersects(Rect2(7456,-1195,538,996)):return
	for i in range(26):
		var p:=Vector2(7441+posmod(i*79,553),-1082+posmod(i*131,780))
		if absf(p.x-8564)<36:continue
		H._tree(c,v,p,105+i%5*7,s,40+i,2)

static func mark(c,v:Rect2)->void:
	for i in POINTS.size():
		var p:Vector2=POINTS[i]+Vector2(33,-17)
		if not v.grow(45).has_point(p):continue
		c.draw_rect(Rect2(p-Vector2(2,20),Vector2(5,21)),Color("75452d"))
		c.draw_rect(Rect2(p-Vector2(32,30),Vector2(68,18)),Color("f7d891"))
		c.draw_rect(Rect2(p-Vector2(31,29),Vector2(66,16)),Color("315649"))
		c._t(LABELS[i],p-Vector2(31,17),66,10,Color("fff6d7"),HORIZONTAL_ALIGNMENT_CENTER)
