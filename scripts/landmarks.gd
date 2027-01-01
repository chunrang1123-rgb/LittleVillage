extends RefCounted
## One roadside signature per site. All offsets are relative to the original
## threshold so a moved building always takes its details with it.
const Art=preload("res://scripts/minhwa_art.gd")
const Food=preload("res://scripts/eateries.gd")
const CIVIC="sign_civic"
const LANE="sign_lane"

# Frame, horizontal offset, vertical offset, footprint width.
# Vehicles are parked away from the counter and beside, not over, each façade.
const OFFICE:=[
	[5, 99, 7, 58], # roofed village bulletin
	[3, 104, 14, 76], # delivery van
	[4, 105, 15, 78], # co-op tractor
	[1, -105, 12, 92], # fire engine
	[0, 107, 18, 90], # police cruiser
	[2, 101, 16, 76], # ambulance
]
const DINER:=[
	[0,-85,4,32],[1,-84,2,32],[2,-85,7,41],
	[3,-47,3,36],[4,-87,5,35],[5,98,10,51]
]
const SHOPS:=[
	[8,83,5,43],[9,-84,6,43],[10,90,5,51],[11,-79,4,39]
]
const SCHOOL:=[[6,-110,10,75],[7,-95,6,58]]
const COTTAGE:=[
	[1,13,-1],[4,12,1],[5,15,-1],[6,14,-1],[7,13,1],[10,12,-1],
	[11,15,1],[14,14,1],[15,12,-1],[18,13,1],[19,15,-1]
]
const SIDE:=[[12,55,2,31],[14,61,1,41],[11,72,-12,34]]

static func add(rows:Array,foot:Vector2,spec:Array,atlas:String,place:String,index:int)->void:
	var anchor:=foot+Vector2(spec[1],spec[2])
	rows.append({"foot":foot,"anchor":anchor,"key":place,"index":index,"atlas":atlas,"frame":spec[0],"width":spec[3]})

static func plots(c)->Array:
	var rows:=[]
	for i in OFFICE.size(): add(rows,c.District.public_foot(i),OFFICE[i],CIVIC,"office",i)
	for i in SCHOOL.size(): add(rows,c.District.SCHOOL_FEET[i],SCHOOL[i],LANE,"school",i)
	for i in DINER.size(): add(rows,c.District.DINERS[i],DINER[i],LANE,"diner",i)
	for i in SHOPS.size():
		var house:Rect2=c.BLOCKERS.village[i]
		add(rows,Vector2(house.get_center().x,house.end.y),SHOPS[i],LANE,"shop",i)
	for spec in COTTAGE:
		var lot:Array=c.District.VILLAS[spec[0]]
		var width:int=[32,41,45,39][spec[1]-12]
		var dx:float=spec[2]*(lot[3]*0.5+width*0.5+5)
		add(rows,Vector2(lot[1],lot[2]),[spec[1],dx,7,width],LANE,"home",spec[0])
	for i in SIDE.size():
		var prop:Array=c.TOWN_PROPS[i]
		add(rows,Vector2(prop[1],prop[2]),SIDE[i],LANE,"yard",i)
	return rows

# Cached geometry has no references to the save, player or viewport. One town
# layout is shared across visits and during character changes.
static var _layout:Array=[]

static func footprint(row:Dictionary)->Rect2:
	var source:=Art.source_box(row.atlas,row.frame)
	if not source.has_area(): return Rect2()
	var size:=Vector2(row.width,roundf(float(row.width)*source.size.y/source.size.x))
	return Rect2(row.anchor-Vector2(size.x*0.5,size.y),size)

static func _bay(c,p:Vector2,width:float,winter:bool)->void:
	# A short gravel apron with painted corners keeps the vehicle grounded
	# without running a road across the lawn or covering the path to the desk.
	var half:=width*0.5+4.0
	var edge:=Color("#e8e6d8a3") if winter else Color("#fff3cfbb")
	c.draw_rect(Rect2(p-Vector2(half,18),Vector2(width+8,23)),Color("#aca49065"))
	for sign_ in [-1,1]:
		var a:=p+Vector2(sign_*half,-17)
		c.draw_line(a,a+Vector2(0,22),edge,1.4)
		var b:=a+Vector2(0,22)
		c.draw_line(b,b-Vector2(sign_*11,0),edge,1.4)
		for i in range(3):
			var marker:=p+Vector2(sign_*(half-9-4*i),-17)
			c.draw_rect(Rect2(marker,Vector2(4,2)),Color("#56453b") if i==1 else Color("#ffe095"))

static func _glints(c,row:Dictionary,box:Rect2,opacity:float,minute:int)->void:
	# Only a subdued reflection on service lights. No full-screen flashing.
	var dark:=minute<410 or minute>1100
	var shine:float=0.42+0.13*sin(c._clock*2.0)
	if row.key=="office" and row.frame in [0,1,2]:
		var a:Vector2=[Vector2(0.44,0.11),Vector2(0.21,0.19),Vector2(0.33,0.154)][row.frame]
		var b:Vector2=[Vector2(0.64,0.14),Vector2(0.36,0.215),Vector2(0.49,0.167)][row.frame]
		for j in 2:
			var p:Vector2=box.position+box.size*(a if j==0 else b)
			var hue:=Color("#57ccff") if row.frame==0 and j==0 else Color("#ff5342")
			hue.a=opacity*shine*(0.43 if dark else 0.26)
			c.draw_circle(p,7 if dark else 4,hue)
			c.draw_rect(Rect2(p-Vector2(1.5,1),Vector2(3,2)),Color(1.0,1.0,0.97,opacity*(shine+0.35)))
	if row.key=="diner" and Food.is_open(row.index,c._farm):
		if row.index in [2,3]:
			for n in 3:
				var u:=fposmod(float(c._clock)*0.58+float(n)/3.0,1.0)
				var pos:=box.get_center()+Vector2((6 if row.index==2 else 0)+sin(7*u)*2,4-box.size.y*0.5-u*16)
				c.draw_circle(pos,1.4+u,Color(1,1,0.91,opacity*(1-u)*0.67))
		if dark and row.index in [0,1,4]:
			c.draw_circle(box.get_center(),15,Color(1,0.7,0.28,opacity*0.18))

static func draw(c,view:Rect2,season:String,minute:int)->void:
	if _layout.is_empty(): _layout=plots(c)
	var visible:=view.grow(94)
	for row in _layout:
		var p:Vector2=row.anchor
		if not visible.has_point(p): continue
		var box:=footprint(row)
		if not box.has_area(): continue
		var vehicle:bool=(row.atlas==CIVIC and row.frame<5) or (row.key=="school" and row.index==0)
		var alpha:=0.43 if box.grow(7).has_point(c.avatar) else 1.0
		if vehicle: _bay(c,p,box.size.x,season=="Winter")
		c._ellipse_shadow(p,box.size.x*(0.93 if vehicle else 0.86),12 if vehicle else 6)
		var tint:=Color.WHITE
		if row.key=="diner" and not Food.is_open(row.index,c._farm): tint=Color("#d3cec1")
		tint.a=alpha
		Art.sprite(c,row.atlas,row.frame,box,tint,false)
		_glints(c,row,box,alpha,minute)
