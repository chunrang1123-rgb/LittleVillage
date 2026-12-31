extends Control
## A paper map that marks real, walkable approaches. It never moves the player.
const D=preload("res://scripts/district.gd")
const Food=preload("res://scripts/eateries.gd")
const PAPER=Color("#fbefd7")
const INK=Color("#1d3e33")
const TEAL=Color("#295d47")
const GOLD=Color("#ffdc87")
const RUST=Color("#ad5128")
const FRAME=Rect2(34,70,358,229)
const EXIT=Rect2(532,22,76,30)
signal closed
var selected:=0
var entries:Array=[]
var grid:AStarGrid2D
var grid_id:=""
var route:=PackedVector2Array()
var goal:=""
var target:=Vector2.ZERO
var _area
var _bounds:=Rect2()
var _pos:=Vector2.ZERO
const CELL=12
func _ready()->void:
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP

func reset()->void:
	hide()
	goal=""
	route.clear()
	_area=null

func open_view(area)->void:
	_area=area
	_entries()
	_bounds=D.limits(area.id)
	_pos=area.avatar
	selected=0
	for i in entries.size():
		if entries[i][0]==goal: selected=i
	show()
	queue_redraw()

func _entries()->void:
	entries=[]
	if _area.id=="village":
		for i in D.DINERS.size():
			var info:Dictionary=Food.PLACES[i]
			entries.append([info.title,D.entrance(D.DINERS[i]),info.hours])
		for shop in _area.SHOPS:
			entries.append([shop[0],shop[1],("장날" if _area.market_day() else "휴장") if shop[2]=="market" else "상점"])
		entries.append(["물가 정자",Vector2(318,272),"새참"])
	else:
		var data:Array=_area._farm.coop.rows(_area._farm)
		for i in data.size():
			var item:Dictionary=data[i]
			entries.append([item.title if item.stage==0 else item.description,D.entrance(D.SITES[i]),("일손 %d/2" % mini(item.shifts,2)) if item.stage==0 else "운영 %d단계" % item.stage])
	for gate in _area.GATES[_area.id]:
		entries.append([gate[2]+" 가는 길",gate[1],"길목"])

func _prepare()->void:
	if grid_id==_area.id: return
	grid_id=_area.id
	grid=AStarGrid2D.new()
	grid.region=Rect2i(Vector2i.ZERO,Vector2i(_bounds.size/CELL))
	grid.offset=_bounds.position+Vector2.ONE*(CELL*0.5)
	grid.cell_size=Vector2(CELL,CELL)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in grid.region.size.x:
		for y in grid.region.size.y:
			var pt:=Vector2i(x,y)
			if _area.blocked(grid.get_point_position(pt)): grid.set_point_solid(pt)

func _walkable(p:Vector2)->Vector2i:
	var at:=Vector2i(((p-grid.offset)/CELL).round())
	var near:=at
	var dist:=INF
	for x in range(at.x-2,at.x+3):
		for y in range(at.y-2,at.y+3):
			var q:=Vector2i(x,y)
			if not grid.is_in_boundsv(q) or grid.is_point_solid(q): continue
			var d:=grid.get_point_position(q).distance_squared_to(p)
			if d<dist:
				near=q
				dist=d
	return near

func follow()->void:
	if goal=="": return
	if _area.avatar.distance_to(target)<25.0:
		cancel_pin()
		return
	if not route.is_empty() and _area.avatar.distance_to(route[0])<25.0:
		while route.size()>1 and _area.avatar.distance_to(route[1])<15.0: route.remove_at(0)
		return
	route=grid.get_point_path(_walkable(_area.avatar),_walkable(target))
	if route.is_empty(): goal=""

func cancel_pin()->void:
	route.clear()
	goal=""

func close_view()->void:
	if not visible: return
	hide()
	closed.emit()

func _guide()->void:
	_prepare()
	route.clear()
	goal=entries[selected][0]
	target=entries[selected][1]
	follow()
	close_view()

func _input(e:InputEvent)->void:
	if not is_visible_in_tree(): return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if not e.pressed or e.echo: return
		var k:int=e.physical_keycode if e.physical_keycode else e.keycode
		match k:
			KEY_M,KEY_ESCAPE: close_view()
			KEY_X: cancel_pin();close_view()
			KEY_UP,KEY_W: selected=posmod(selected-1,entries.size())
			KEY_DOWN,KEY_S: selected=posmod(selected+1,entries.size())
			KEY_ENTER,KEY_KP_ENTER: _guide()
			_:
				if k>=KEY_1 and k<=KEY_9 and k-KEY_1<entries.size(): selected=k-KEY_1
		queue_redraw()
	elif e is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if not e.pressed or e.button_index!=MOUSE_BUTTON_LEFT or e.double_click: return
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*e.position
		if EXIT.has_point(p): close_view();return
		for i in entries.size():
			if _button(i).has_point(p) or _project(entries[i][1]).distance_to(p)<8:
				selected=i
				_guide()
				return

func _button(i:int)->Rect2:
	return Rect2(403,65+i*20,202,19)

func _project(p:Vector2)->Vector2:
	return FRAME.position+Vector2(7,10)+(p-_bounds.position)/_bounds.size*(FRAME.size-Vector2(14,20))

func _label(txt:String,p:Vector2,w:int,sz:int,tint:Color,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	draw_string(_area._font,p,txt,align,w,sz,tint)

func _draw()->void:
	if not visible or _area==null:return
	draw_rect(Rect2(0,0,640,360),Color("#182a24a8"))
	draw_rect(Rect2(18,12,604,336),PAPER)
	draw_rect(Rect2(18,12,604,47),INK)
	var town:bool=_area.id=="village"
	_label("솔내마을 골목 지도" if town else "서쪽 일터 지도",Vector2(35,42),233,17,GOLD)
	_label("●  내 위치",Vector2(434,42),90,11,Color("#8ff2de"))
	_label("닫기  M",Vector2(534,42),73,12,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
	draw_rect(FRAME,Color("#bfd096"))
	for j in range(86):
		var v:=Vector2(fposmod(j*43.71,343)+42,fposmod(j*j*19.73,210)+80)
		draw_circle(v,3+j%4,Color("#97ad754d"))
	for road in (D.TOWN_ROADS if town else D.FIELD_ROADS):
		var line:=PackedVector2Array()
		for j in range(1,road.size(),2):
			line.append(_project(Vector2(road[j],road[j+1])))
		draw_polyline(line,Color("#f8e7b6"),float(road[0])*0.19,true)
	if town:
		var line:=PackedVector2Array()
		for j in range(-210,625,10): line.append(_project(Vector2(D.river(j),j)))
		draw_polyline(line,Color("#598e97"),16,true)
		for j in D.BRIDGES:
			var mid:=_project(Vector2(D.river(j),j))
			draw_rect(Rect2(mid-Vector2(12,4),Vector2(24,8)),Color("#9c6035"))
	for house in (D.VILLAS if town else D.FARMS):
		var p:=_project(Vector2(house[1],house[2]))
		draw_rect(Rect2(p-Vector2(9,6),Vector2(18,10)),Color("#8b6f53"))
		draw_rect(Rect2(p-Vector2(11,9),Vector2(22,7)),Color("#546a61"))
	for i in entries.size():
		var b:=_button(i)
		var p:=_project(entries[i][1])
		var on:=selected==i
		draw_circle(p,10 if on else 7.7,RUST if on else TEAL)
		_label(str(i+1),p+Vector2(-11,4),22,11,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
		draw_rect(b,TEAL if on else Color("#f1e3c8"))
		_label(str(i+1),b.position+Vector2(3,14),18,11,GOLD if on else RUST,HORIZONTAL_ALIGNMENT_CENTER)
		_label(entries[i][0],b.position+Vector2(25,14),95,11,PAPER if on else INK)
		_label(entries[i][2],b.position+Vector2(115,14),81,10,GOLD if on else TEAL,HORIZONTAL_ALIGNMENT_RIGHT)
	var me:=_project(_pos)
	draw_circle(me,5,Color.WHITE)
	draw_circle(me,3.8,Color("#078d98"))
	_label("↑↓  장소 선택     Enter 또는 클릭  길 안내     X  안내 끄기",Vector2(34,331),575,12,INK)
	if not town:
		_label("이틀 일손을 도우면 인수할 수 있어요.",Vector2(406,268),202,11,TEAL)
		_label("한 곳에서 하루 한 번 일할 수 있어요.",Vector2(406,288),202,11,INK)
