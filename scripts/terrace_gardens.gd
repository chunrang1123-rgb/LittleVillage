extends RefCounted
## A short spring walk beside the clinic. Garden pieces are low, visual-only
## details. The original bench, tactile strip, steps, parking bays and street
## geometry remain in the precinct and road layers.
const A = preload("res://scripts/minhwa_art.gd")
const CLINIC := Rect2(1088,744, 468, 259)
const SCHOOL := Rect2(2337,1279, 440, 235)
const KINDER := Rect2(3244,1395, 340, 175)
const TREES := {"Spring":9, "Summer":10, "Autumn":11, "Winter":12}
const COLOURS := {
	"Spring":[Color("f18b9b"),Color("ffd979"),Color("fff5df")],
	"Summer":[Color("9199ed"),Color("98cfea"),Color("e6efff")],
	"Autumn":[Color("e97941"),Color("ffc857"),Color("f2adc0")],
	"Winter":[Color("d1563b"),Color("d8eaff"),Color("fffefa")]
}

static func _cherry(c, season:String, x:int, y:int, h:int, mirror:bool = false) -> void:
	var p := Vector2(x,y)
	var size := Vector2(1.25*h, h)
	var r := Rect2(p - Vector2(size.x*0.5, size.y), size)
	var fade := 0.38 if r.has_point(c.avatar) else 1.0
	c._ellipse_shadow(p, h*0.70, 11)
	A.sprite(c,"courtyard",TREES[season],r,Color(1,1,1,fade),true,mirror)

static func _wall(c, season:String, x:int, y:int, length:int) -> void:
	# Local river stone under a narrow giwa coping.
	var slabs := maxi(1,roundi(length/49.0))
	var size := float(length)/slabs
	for i in range(slabs):
		var left := x + i*size
		A.sprite(c,"courtyard",0,Rect2(left,y-22,size+1,23),Color.WHITE,false,i%2==1)
		if season=="Winter":
			c.draw_rect(Rect2(left,y-21,size+1,3),Color("eaf5fa"))
			c.draw_rect(Rect2(left+size*0.28,y-19,size*0.4,3),Color("f9fbfa"))

static func _steps(c, season:String, points:PackedVector2Array) -> void:
	var snow := season=="Winter"
	c.draw_polyline(points, Color("93a8ae74") if snow else Color("92745383"), 27)
	c.draw_polyline(points, Color("cadee3") if snow else Color("d4b787"), 24)
	for i in range(1,points.size()):
		var a := points[i-1]
		var b := points[i]
		var n := maxi(1,roundi(a.distance_to(b)/10.5))
		for j in n:
			var p := a.lerp(b, (j+0.5)/n).round()
			var w := 7 + posmod(i*3+j,4)
			var col := Color("dbded6") if snow else Color("ead7b9").darkened(0.045*posmod(i+j,3))
			c.draw_rect(Rect2(p.x-w,p.y-3,w*2,9),Color("6e594689"))
			c.draw_rect(Rect2(p.x-w-1,p.y-2,w*2+2,6),col)
			c.draw_rect(Rect2(p.x-w+1,p.y-4,w*2-2,9),col)
			c.draw_rect(Rect2(p.x-w+2,p.y-4,w+3,1),col.lightened(0.5))

static func _bed(c, season:String, x:int, y:int, radius:int) -> void:
	var winter := season=="Winter"
	var tones:Array=COLOURS[season]
	c._ellipse_shadow(Vector2(x,y),radius*2,7)
	for i in range(2*radius/5):
		var u := i*5-radius+3
		var r := Vector2(x+u,y-(i*11+i*i+x*3)%7)
		var h := 5 + (i*13+i*i+x)%5
		var leaf := Color("557b43") if season!="Autumn" else Color("856d33")
		c.draw_rect(Rect2(r.x-3,r.y-h,7,h),leaf.darkened(0.32))
		c.draw_rect(Rect2(r.x-3,r.y-h-1,6,h-2),leaf)
		c.draw_rect(Rect2(r.x-3,r.y-h,3,2),Color("abbe62"))
		if winter:
			c.draw_rect(Rect2(r.x-4,r.y-h-3,9,6),Color("c8dbec"))
			c.draw_rect(Rect2(r.x-3,r.y-h-4,7,4),Color("fbfaf1"))
			if i%4==2:c.draw_rect(Rect2(r.x,r.y-h,3,3),tones[0])
		else:
			var tint:Color=tones[posmod(i+x/6,3)]
			var f:=r-Vector2(0,h+1)
			c.draw_rect(Rect2(f.x-3,f.y,6,3),tint.darkened(0.23))
			c.draw_rect(Rect2(f.x-2,f.y-2,4,5),tint)
			c.draw_rect(Rect2(f.x-3,f.y-1,6,3),tint)
			c.draw_rect(Rect2(f.x-1,f.y,2,2),Color("fdcf53"))
			c.draw_rect(Rect2(f.x-2,f.y-2,2,1),Color("fff4dc"))

	if radius>=15 and not winter:
		var tint:Color={"Spring":Color("ffedf6"),"Summer":Color("b2deff"),"Autumn":Color("ffcf79")}[season]
		var w:=radius*1.65
		A.sprite(c,"world_objects",12,Rect2(x-w/2,y-0.62*w,w,0.62*w+1),tint,true,x%2==0)

static func _stone_lamp(c, x:int, y:int, winter:bool) -> void:
	var night:bool=c._farm.minute_of_day>=1080 or c._farm.minute_of_day<390
	var top:=Color("f0f7fb") if winter else Color("d8c6aa")
	c._ellipse_shadow(Vector2(x,y),17,5)
	for row in [[7,-3,4],[4,-11,8],[7,-13,3],[5,-20,7],[9,-22,3],[6,-24,2],[3,-27,3]]:
		var b:=Rect2(x-row[0],y+row[1],2*row[0],row[2])
		c.draw_rect(b,Color("5c5652"))
		c.draw_rect(Rect2(b.position,b.size-Vector2(2,1)),Color("a49280"))
		c.draw_rect(Rect2(b.position,Vector2(b.size.x-1,1)),top)
	c.draw_rect(Rect2(x-3,y-19,5,5),Color("ffe69c") if night else Color("574f4f"))
	if night:
		c.draw_circle(Vector2(x,y-16),14,Color("ffcc6530"))
		c.draw_circle(Vector2(x,y-16),9,Color("ffda8051"))

static func _litter(c, season:String, center:Vector2, extent:Vector2, count:int) -> void:
	var tints:Array=COLOURS[season]
	for i in count:
		var p:=center + Vector2(sin(i*12.51)*extent.x,cos(i*1.34)*extent.y)*sqrt((i+1.0)/count)
		var tint:Color=tints[i%3]
		if season=="Summer":tint=Color("91b449")
		if season=="Winter":tint=Color("e9f5fb")
		var w:=5 if season=="Winter" else 2
		c.draw_rect(Rect2(p.round(),Vector2(w+posmod(i,3),2)),tint)
		c.draw_rect(Rect2(p.round()-Vector2(1,1),Vector2(w,1)),tint.lightened(0.25))

static func ground(c, view:Rect2) -> void:
	var season:String=c._farm.season_name()
	if view.intersects(CLINIC):
		# The little side gate continues to the existing rest bench. Leave
		# the central wheelchair ramp straight and the ambulance bay clear.
		_steps(c,season,PackedVector2Array([Vector2(1155,998),Vector2(1155,982),Vector2(1163,967),Vector2(1158,942),Vector2(1169,927),Vector2(1189,928),Vector2(1202,935)]))
		_wall(c,season,1122,863,146)
		_wall(c,season,1406,863,80)
		_litter(c,season,Vector2(1166,906),Vector2(55,45),28)
		_litter(c,season,Vector2(1444,886),Vector2(31,18),17)
		_litter(c,season,Vector2(1239,964),Vector2(61,23),20)
		_cherry(c,season,1213,842,85,true)
		_cherry(c,season,1158,904,74)
		_cherry(c,season,1450,886,81,true)
		_bed(c,season,1206,886,23)
		_bed(c,season,1239,883,12)
		_bed(c,season,1426,892,20)
		_bed(c,season,1469,896,15)
		_bed(c,season,1134,919,18)
		_bed(c,season,1123,950,17)
		_bed(c,season,1122,969,15)
		_bed(c,season,1232,979,29)
		_bed(c,season,1294,980,9)
		_stone_lamp(c,1135,942,season=="Winter")
		_stone_lamp(c,1251,940,season=="Winter")
	if view.intersects(SCHOOL):
		_litter(c,season,Vector2(2438,1443),Vector2(53,34),26)
		_wall(c,season,2368,1446,77)
		_cherry(c,season,2418,1428,102,true)
		_cherry(c,season,2687,1415,55)
		_bed(c,season,2406,1460,31)
		_bed(c,season,2432,1474,13)
		_bed(c,season,2714,1504,13)
	if view.intersects(KINDER):
		_litter(c,season,Vector2(3470,1470),Vector2(39,18),14)
		_cherry(c,season,3477,1467,69,true)
		_bed(c,season,3494,1520,19)
		_bed(c,season,3246,1541,16)

static func _drift(c, season:String, center:Vector2, count:int) -> void:
	if season=="Summer":return
	var clock:float=c._clock
	var tones:Array=COLOURS[season]
	for i in count:
		var v:=fposmod(clock*(0.12+0.03*(i%3))+i*0.617,1.0)
		var p:=center+Vector2(29*sin(i*2.7)+13*sin(7*v+2*i)+v*21,86*v-69)
		var tint:Color=Color("fafdfd") if season=="Winter" else tones[i%3]
		tint.a=0.93*sin(PI*v)
		var width:=2 if sin(clock*3.0+i)>0 else 4
		c.draw_rect(Rect2(p.round(),Vector2(width,2)),tint)

static func front(c, view:Rect2) -> void:
	var season:String=c._farm.season_name()
	if view.intersects(CLINIC):
		_wall(c,season,1101,990,36)
		_stone_lamp(c,1135,990,season=="Winter")
		_stone_lamp(c,1174,990,season=="Winter")
		_drift(c,season,Vector2(1152,907),13)
		_drift(c,season,Vector2(1448,884),8)
	if view.intersects(SCHOOL):
		_drift(c,season,Vector2(2413,1437),11)
	if view.intersects(KINDER):
		_drift(c,season,Vector2(3473,1460),7)
