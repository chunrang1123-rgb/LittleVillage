extends RefCounted
## Coordinates are the player's feet. Fixed access lanes surround each editable
## 9 x 4 grid, even with a full storage layout or a house from an old save.
const Model=preload("res://scripts/interior.gd")
const Wings=preload("res://scripts/home_wings.gd")
const ROOMS:=["안방","아랫방","대청","부엌채","온돌 사랑방","누마루","서재","햇살 마루","저온 곳간","발효실"]
const FLOORS:={-1:"지하 1층",0:"1층",1:"2층"}
const HALL:={-1:"저장고",0:"생활마루",1:"전망 복도"}
const THRESHOLD:=Vector2(0,85)
const STEPS:=6
var tier:=1
var storey:=0
var hall:=Rect2()
var rooms:Dictionary={}
var doors:Dictionary={}
var areas:Array[Rect2]=[]
var obstacles:Array[Rect2]=[]
var pieces:Array[Dictionary]=[]
var bounds:=Rect2()
var nav:AStarGrid2D
var _nav_origin:=Vector2i.ZERO

static func allowed(level:int,floor_id:int)->bool:
	return floor_id==0 or (floor_id==-1 and level>=3) or (floor_id==1 and level>=4)

static func floor_for(room:int)->int:
	return 0 if room<4 else (1 if room<8 else -1)

func build(f,floor_id:int)->bool:
	var level:=Wings.level(f)
	if not allowed(level,floor_id):return false
	tier=level
	storey=floor_id
	rooms.clear()
	doors.clear()
	pieces.clear()
	areas.clear()
	obstacles.clear()
	nav=null
	var w:=350 if tier==1 else 704
	hall=Rect2(-w/2,0,w,128)
	areas.append(hall.grow(-9))
	bounds=hall
	match storey:
		0:
			_room(0,0 if tier==1 else -178,true)
			if tier>=2:_room(1,178,true)
			if tier>=3:_room(2,-197,false)
			if tier>=4:_room(3,197,false)
			_fixture("tv",-90,31,50,40,"tv")
			_fixture("cook",90,31,58,43,"cook")
			_fixture("exit",0,135,66,22,"exit")
			if tier>=3:_fixture("down",-299,50,66,52,"down")
			if tier>=4:_fixture("up",299,50,66,52,"up")
			if tier>=2:_furn("plant",-326 if tier<3 else -234,35)
			if tier>=2:_furn("vase",326 if tier<4 else 234,35)
		1:
			_room(4 if tier>=5 else 6,-178,true)
			_room(5 if tier>=6 else 7,178,true)
			_fixture("down",299,50,66,52,"down")
			_fixture("study",-81,39,78,55,"study")
			_furn("bonsai",79,34)
			_furn("lamp",-313,33)
			_furn("bench",-279,105)
			_furn("plant",-325,108)
			_furn("tea",43,105)
			_furn("armchair",100,107)
			_furn("armchair",-12,107)
		-1:
			_room(8,-178,true)
			_room(9,178,true)
			_fixture("up",-299,50,66,52,"up")
			_fixture("cellar",-82,42,76,48,"stock")
			_fixture("jars",84,38,68,43,"jars")
			_furn("lamp",233,33)
			_furn("cabinet",300,36)
	for row in f.interior.items:
		if not rooms.has(row.room):continue
		var origin:Vector2=rooms[row.room].position+Vector2(46,76)
		var tile:=Vector2(28,19)
		var footprint:=Model.footprint(row)
		var box:=Rect2(origin+Vector2(footprint.position)*tile,Vector2(footprint.size)*tile)
		_add(row.kind,box,row.rotation,row.palette)
	pieces.sort_custom(func(a,b):return a.depth<b.depth)
	return true

func _room(id:int,center:int,north:bool)->void:
	var b:=Rect2(center-172,-208 if north else 128,344,208)
	rooms[id]=b
	bounds=bounds.merge(b)
	areas.append(Rect2(b.position+Vector2(12,49),Vector2(320,148)))
	# Door strips overlap the room and the common passage, including the
	# thickness of the back wall where the south rooms meet the living room.
	var d:=Rect2(center-30,-18 if north else 115,60,32 if north else 71)
	doors[id]=d
	areas.append(d)
	match id:
		6:
			_fixture("study",center-74,-120,78,55,"study")
			_furn("desk",center+14,-86,"study")
			_furn("armchair",center+7,-55)
			_furn("lamp",center+117,-120)
			_furn("bookcase",center+66,-124,"study")
			_furn("plant",center-105,-55)
		7:
			_furn("sofa",center,-114)
			_furn("tea",center,-55)
			_furn("plant",center-100,-115)
			_furn("bonsai",center+100,-115)
			_furn("armchair",center+86,-62)
			_furn("gramophone",center-98,-65)
		8,9:
			for side in [-1,1]:
				_fixture("cellar" if id==8 else "jars",center+side*86,-111,76 if id==8 else 68,48 if id==8 else 43,"stock" if id==8 else "jars")
				_furn("cabinet" if id==8 else "chest",center+side*105,-47,"stock" if id==8 else "jars")
			if id==8:_furn("fridge",center,-113,"stock")
			else:_fixture("jars",center,-79,68,43,"jars")

func _fixture(kind:String,x:int,y:int,w:int,h:int,action:String)->void:
	var box:=Rect2(x-w/2,y-h,w,h)
	var solid:=Rect2(x-w/2,y-16,w,16)
	if action in ["up","down"]:solid=box
	if action!="exit":obstacles.append(solid.grow(5))
	pieces.append({"kind":kind,"box":box,"depth":y,"action":action,"builtin":true,"at":solid})

func _furn(kind:String,x:int,y:int,action:="")->void:
	var size:=Vector2(Model.size_of(kind,0))*Vector2(28,19)
	_add(kind,Rect2(Vector2(x-size.x/2,y-size.y),size),0,0,action)

func _add(kind:String,box:Rect2,rotation:int,palette:int,action:="")->void:
	if action.is_empty():
		if kind=="tv":action="tv"
		elif kind in ["stove","island"]:action="cook"
		elif kind in ["bed","blanket"]:action="sleep"
		elif kind=="fridge":action="stock"
	var flat:=kind in ["rug","blanket"]
	if not flat:obstacles.append(box.grow(2))
	pieces.append({"kind":kind,"box":box,"depth":-999 if flat else box.end.y,
		"action":action,"builtin":false,"at":box,"rotation":rotation,"palette":palette})

func area_at(p:Vector2)->int:
	for id in rooms:
		if rooms[id].has_point(p):return id
	return -1

func landing(id:int)->Vector2:
	var b:Rect2=rooms[id]
	return Vector2(b.get_center().x,b.end.y-18 if b.position.y<0 else b.position.y+37)

func walkable(p:Vector2)->bool:
	for rect in areas:
		if rect.has_point(p):
			for block in obstacles:
				if block.has_point(p):return false
			return true
	return false

func slide(from:Vector2,delta:Vector2)->Vector2:
	var n:=maxi(1,ceili(delta.length()/3.0))
	var step:=delta/n
	var p:=from
	for i in n:
		if walkable(p+Vector2(step.x,0)):p.x+=step.x
		if walkable(p+Vector2(0,step.y)):p.y+=step.y
	return p

func near(p:Vector2)->Dictionary:
	var best:={}
	var distance:=34.0
	for piece in pieces:
		if piece.action=="":continue
		var b:Rect2=piece.at
		var d:=p.distance_to(p.clamp(b.position,b.end))
		if piece.action=="exit" and p.y<99:continue
		if d<distance and area_at(p)==area_at(b.get_center()):
			best=piece
			distance=d
	return best

func _prepare_grid()->void:
	nav=AStarGrid2D.new()
	_nav_origin=Vector2i(bounds.position)
	nav.region=Rect2i(Vector2i.ZERO,Vector2i(bounds.size)/STEPS+Vector2i.ONE)
	nav.cell_size=Vector2.ONE*STEPS
	nav.offset=Vector2(_nav_origin)
	nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	for y in nav.region.size.y:
		for x in nav.region.size.x:
			var id:=Vector2i(x,y)
			if not walkable(nav.get_point_position(id)):nav.set_point_solid(id)

func _node(p:Vector2,radius:int)->Vector2i:
	var center:=Vector2i(((p-Vector2(_nav_origin))/STEPS).round())
	var result:=Vector2i(-1,-1)
	var dist:=INF
	for y in range(center.y-radius,center.y+radius+1):
		for x in range(center.x-radius,center.x+radius+1):
			var id:=Vector2i(x,y)
			if not nav.region.has_point(id) or nav.is_point_solid(id):continue
			var d:=p.distance_squared_to(nav.get_point_position(id))
			if d<dist:
				result=id
				dist=d
	return result

# Aim at the walking space in front of an appliance. Its screen may lie
# inside a wall, with a completely different room on the other side.
func hit(piece:Dictionary,point:Vector2)->bool:
	var b:Rect2=piece.box
	if not piece.builtin:
		var height:int=preload("res://scripts/interior_furniture.gd").RISE.get(piece.kind,0)
		b=b.grow_side(SIDE_TOP,height*.78)
	return b.has_point(point)

func destination(point:Vector2)->Vector2:
	for index in range(pieces.size()-1,-1,-1):
		var piece:Dictionary=pieces[index]
		if piece.action=="" or not hit(piece,point):continue
		if piece.action=="exit":return Vector2(0,110)
		if not piece.builtin and piece.at.has_point(point):return point
		var front:=Vector2(piece.at.get_center().x,piece.at.end.y+13)
		if walkable(front):return front
		return piece.at.get_center()
	return point

func route(from:Vector2,to:Vector2)->PackedVector2Array:
	if nav==null:_prepare_grid()
	var start:=_node(from,1)
	var end:=_node(destination(to),7)
	if start.x<0 or end.x<0:return PackedVector2Array()
	return nav.get_point_path(start,end)
