extends Control
## Preview a route without moving. Only an explicit walk request follows it on foot.
const Hills=preload("res://scripts/hill_stamps.gd")
const Shops=preload("res://scripts/shopping_street.gd")
const Lane=preload("res://scripts/side_street.gd")
const LANE_TAB:=Rect2(89,22,81,28)
var lane:=false
const WALK_TAB:=Rect2(461,22,68,28)
const START_BUTTON:=Rect2(401,312,206,27)
const D=preload("res://scripts/district.gd")
const Food=preload("res://scripts/eateries.gd")
const Service=preload("res://scripts/civic_service.gd")
const Walks=preload("res://scripts/civic_walks.gd")
const PAPER=Color("#fbefd7")
const INK=Color("#1d3e33")
const TEAL=Color("#295d47")
const GOLD=Color("#ffdc87")
const RUST=Color("#ad5128")
const FRAME=Rect2(34,70,358,229)
const EXIT=Rect2(532,22,76,30)
const STREETS=Rect2(174,22,90,28)
const SERVICES=Rect2(268,22,99,28)
const OUTINGS=Rect2(371,22,87,28)
const Park=preload("res://scripts/park.gd")
const OUTING_HINTS:=["달항아리","풍물 장단","단편 영화","박자 맞추기","두더지 잡기","이야기 읽기"]
const PURPOSES:=["묘목 지원","주간 소포","씨앗 할인","산불 예방 교육","순찰 돕기","상처 · 몸살 치료"]
signal closed
var selected:=0
var entries:Array=[]
var civic:=false
var outing:=false
var walk_map:=false
var strolling:=false
var _stuck:=0.0
var grid:AStarGrid2D
var grid_id:=""
var route:=PackedVector2Array()
var goal:=""
var tracked:=-1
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
	lane=false
	walk_map=false
	strolling=false
	civic=false
	outing=false
	tracked=-1
	goal=""
	route.clear()
	_area=null

func open_view(area)->void:
	_area=area
	_bounds=D.limits(area.id)
	_pos=area.avatar
	strolling=false
	_page(area.id=="village" and goal in D.OFFICES,area.id=="village" and goal!="" and goal in _outing_names())
	if area.id=="village":
		for site in Hills.SIZE:
			if Hills.title(site)==goal:_page(false,false,true)
		if goal in Shops.NAMES:_page(false,false,false,true)
	show()

func open_walk(area)->void:
	open_view(area)
	_page(false,false,true)

func _outing_names()->Array:
	var names:=["솔내주유소"]
	names.append_array(D.VENUES.slice(0,6))
	names.append("솔내공원")
	for stop in D.STOP_NAMES: names.append(stop+" 정류장")
	names.append_array(D.VENUES.slice(6))
	return names

func _page(public_map:bool,outdoor_map:=false,walk:=false,shops:=false)->void:
	lane=shops and _area.id=="village"
	walk_map=walk and _area.id=="village"
	outing=outdoor_map and _area.id=="village"
	civic=public_map and _area.id=="village" and not outing
	_entries()
	selected=0
	for i in entries.size():
		if entries[i][0]==goal: selected=i
	if walk_map and goal=="":
		var ledger=_area._farm.hills
		for i in Hills.SIZE:
			if (ledger.masks[Hills.VISIT_ORDER[i]]&(1<<_area._farm._season_index()))==0:
				selected=i
				break
	if civic or outing or walk_map or lane: _prepare()
	queue_redraw()

func _walk_tip()->String:
	# A festival call or an election notice can coincide with postcard delivery.
	# Keep it readable from the mailbox row that day, including after a reload.
	if walk_map and Hills.VISIT_ORDER[selected]==Hills.LETTER:
		var card:String=_area._farm.hills.letter(_area._farm.day)
		if card!="":return card
	return "↑↓ 장소 선택    Enter 길 안내    X 취소"

func _entries()->void:
	entries=[]
	if lane:
		for i in Shops.NAMES.size():
			entries.append([Shops.NAMES[i],Shops.DOORS[i],Lane.short_hours(_area._farm,i)])
		return
	if walk_map:
		var f=_area._farm
		for i in Hills.VISIT_ORDER:
			var tick:bool=(f.hills.masks[i]&(1<<f._season_index()))!=0
			entries.append([Hills.title(i),Hills.point(i),"도장 완료" if tick else Hills.ACTIONS[i]])
		return
	if outing:
		var names:=_outing_names()
		entries.append([names[0],D.GAS,"주유"])
		for i in 6:
			entries.append([names[i+1],D.entrance(D.ARTS[i]),OUTING_HINTS[i]])
		entries.append([names[7],Park.ENTRY,"산책과 운동"])
		for i in D.STOPS.size():
			entries.append([names[i+8],D.STOPS[i],"마을버스"])
		for i in range(6,D.ARTS.size()):
			entries.append([D.VENUES[i],D.entrance(D.ARTS[i]),"탁구·볼링 등" if i==6 else "당구·보드게임"])
		return
	if civic:
		for i in D.PUBLIC.size():
			var lot:Array=D.VILLAS[D.PUBLIC[i]]
			entries.append([D.OFFICES[i],D.entrance(Vector2(lot[1],lot[2])),PURPOSES[i]])
		return
	if _area.id=="village":
		for i in D.DINERS.size():
			var info:Dictionary=Food.PLACES[i]
			entries.append([info.title,D.entrance(D.DINERS[i]),info.hours])
		for shop in _area.SHOPS:
			entries.append([shop[0],shop[1],("장날" if _area.market_day() else "첫날 마중" if _area._farm.market_class_open() else "휴장") if shop[2]=="market" else "상점"])
		entries.append(["물가 정자",Vector2(1148,489),"새참"])
	else:
		var data:Array=_area._farm.coop.rows(_area._farm)
		for i in data.size():
			var item:Dictionary=data[i]
			entries.append([item.title if item.stage==0 else item.description,D.entrance(D.SITES[i]),("일손 %d/8" % mini(item.shifts,8)) if item.stage==0 else "운영 %d단계" % item.stage])
	for gate in _area.GATES[_area.id]:
		entries.append([gate[2]+" 가는 길",gate[1],"길목"])

	if _area.id=="village":
		for i in D.SCHOOLS.size():
			entries.append([D.SCHOOLS[i],D.entrance(D.SCHOOL_FEET[i]),"배움터"])

func track(area,i:int,name_:String,point:Vector2)->bool:
	strolling=false
	_area=area
	_bounds=D.limits(area.id)
	_prepare()
	route.clear()
	tracked=i
	target=point
	goal=name_
	follow()
	return area._near(point) or goal!=""

func _prepare()->void:
	if grid_id==_area.id: return
	grid_id=_area.id
	grid=AStarGrid2D.new()
	grid.region=Rect2i(Vector2i.ZERO,Vector2i(_bounds.size/CELL))
	grid.offset=_bounds.position+Vector2.ONE*(CELL*0.5)
	grid.cell_size=Vector2(CELL,CELL)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	if grid_id!="village":
		_scan(_bounds,false)
		return
	# Only inspect cells in lots, low walls, bridge banks and the park.
	# The space between these sites has no solid props.
	var bounds:=_bounds
	grid.fill_weight_scale_region(grid.region,1.22)
	for cell in _area.streets.grid:
		var r:=Rect2(Vector2(cell)*96.0,Vector2(96,96))
		var cells:=_cells(r)
		for x in range(cells.position.x,cells.end.x):
			for y in range(cells.position.y,cells.end.y):
				var id_:=Vector2i(x,y)
				grid.set_point_weight_scale(id_,_area.streets.path_cost(grid.get_point_position(id_)))
	_scan(Rect2(D.RIVER_X-75,bounds.position.y,150,bounds.size.y),true)
	for prop in _area.VILLAGE_PROPS+_area.BLOCKERS.village:
		_scan(prop.grow(9),false)
	_scan(D.PUMP.grow(16),false)
	for i in Shops.DOORS.size():_scan(Shops.footprint(i).grow(8),true)
	_scan(_area.Square.BOUNDS,false)
	_scan(Rect2(3725,2000,79,60),false)
	_scan(Park.PARK.grow(24),true)
	for foot in D.HillArt.FEET:
		_scan(Rect2(foot-Vector2(152,100),Vector2(304,114)),true)
	for r in D.HillWalk.WALLS:_scan(r.grow(6),true)
	for foot in D.HillWalk.TOR:_scan(Rect2(foot-Vector2(40,26),Vector2(80,33)),true)
	_area.Precinct._build()
	for row in _area.Precinct.rows:
		_scan(row.area.grow(16),true)

func _cells(r:Rect2)->Rect2i:
	var lo:=Vector2i(((r.position-grid.offset)/CELL).ceil())
	var hi:=Vector2i(((r.end-grid.offset)/CELL).ceil())
	return Rect2i(lo,hi-lo).intersection(grid.region)

func _scan(r:Rect2,tight:bool)->void:
	var cells:=_cells(r)
	for x in range(cells.position.x,cells.end.x):
		for y in range(cells.position.y,cells.end.y):
			var pt:=Vector2i(x,y)
			var p:=grid.get_point_position(pt)
			if _area.blocked(p) or (tight and (_area.blocked(p-Vector2(0,3)) or _area.blocked(p+Vector2(0,3)))):
				grid.set_point_solid(pt)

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
	if goal=="" or strolling: return
	if tracked>=0:
		var place:Dictionary=_area.heart_location(_area._farm,tracked)
		if not place.available:
			_area.message=goal+" · "+place.label
			cancel_pin()
			return
		if target.distance_to(place.pos)>CELL: route.clear()
		elif not route.is_empty() and route[-1].distance_to(place.pos)>CELL: route.clear()
		target=place.pos
	if _area.avatar.distance_to(target)<25.0:
		cancel_pin()
		return
	if not route.is_empty() and _area.avatar.distance_to(route[0])<25.0:
		while route.size()>1 and _area.avatar.distance_to(route[1])<15.0: route.remove_at(0)
		return
	route=grid.get_point_path(_walkable(_area.avatar),_walkable(target))
	if route.is_empty(): cancel_pin()

# Keep the same collisions, speed, pet and stamina as manual walking.
# A changing obstacle stops the walk rather than teleporting past it.
func step_walk(speed:float,dt:float)->void:
	if not strolling:return
	var before:Vector2=_area.avatar
	var left:=minf(50,speed*dt)
	while left>0.001 and not route.is_empty():
		var delta:Vector2=route[0]-_area.avatar
		if delta.length()<0.1:
			route.remove_at(0)
			continue
		var amount:=delta.limit_length(left)
		var old:Vector2=_area.avatar
		_area.move(amount)
		if _area.avatar.distance_squared_to(old)<0.001:break
		left-=amount.length()
	_stuck=_stuck+dt if before.distance_squared_to(_area.avatar)<0.01 else 0.0
	if _area.avatar.distance_to(target)<14 or route.is_empty() or _stuck>0.45:
		_area.message=goal+(" 도착  ·  E로 둘러보기" if _area._near(target) else " 근처예요. 방향키로 이동하세요.")
		if goal in ["기와집","빨간 지붕집"] and _area._near(target):
			_area.message=goal+" 앞이에요. F로 들어가서 T로 인사를 건네 보세요."
		if goal in D.Ridge.LABELS and _area._near(target):
			_area.message=goal+"에 다다랐어요. J로 다음 풍경을 찾아가세요."
		cancel_pin()

func scenic(area,index:int)->void:
	var n:String=D.Ridge.LABELS[index]
	var p:Vector2=D.Ridge.POINTS[index]
	if not track(area,-1,n,p) or route.is_empty():
		area.message=n+" 근처예요. J로 다른 풍경을 고르세요."
		return
	area._keys.clear()
	area.transport.kind="walk"
	area._farm.rider.dismount()
	_stuck=0
	strolling=true

func cancel_pin()->void:
	strolling=false
	_stuck=0.0
	tracked=-1
	route.clear()
	goal=""

func close_view()->void:
	if not visible: return
	hide()
	closed.emit()

func _guide(walk:=false)->void:
	strolling=false
	tracked=-1
	_prepare()
	route.clear()
	goal=entries[selected][0]
	target=entries[selected][1]
	follow()
	if walk and (walk_map or lane) and not route.is_empty():
		strolling=true
		_stuck=0
		_area.transport.kind="walk"
		_area._farm.rider.dismount()
		_area._keys.clear()
	close_view()

func walk_to(c,title:String,point:Vector2)->void:
	if track(c,-1,title,point) and not route.is_empty():
		strolling=true
		_stuck=0
		c._keys.clear()
		c.transport.kind="walk"
		c._farm.rider.dismount()
	else:c.message=title+" 근처에 도착했어요." if c._near(point) else "길이 막혔어요. 큰길에서 다시 출발해 보세요."

func spring_walk()->void:
	if _area.id!="village":return
	var c=_area
	close_view()
	var goal_point:Vector2=c.Square.CENTER+Vector2(0,24)
	walk_to(c,"샘물마당",goal_point)

func _input(e:InputEvent)->void:
	if not is_visible_in_tree(): return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if not e.pressed or e.echo: return
		var k:int=e.physical_keycode if e.physical_keycode else e.keycode
		match k:
			KEY_M,KEY_ESCAPE: close_view()
			KEY_J:spring_walk()
			KEY_X: cancel_pin();close_view()
			KEY_TAB:
				if _area.id=="village": _page(not civic)
			KEY_H:
				if _area.id=="village":_page(false,false,not walk_map)
			KEY_SPACE:
				if walk_map or lane:_guide(true)
			KEY_L:
				if _area.id=="village":_page(false,false,false,not lane)
			KEY_P:
				if _area.id=="village": _page(false,not outing)
			KEY_0,KEY_KP_0:
				if _area.id=="village":
					if civic or outing or walk_map or lane: _page(false)
					for i in entries.size():
						if entries[i][1]==_area.SHOPS[3][1]: selected=i
			KEY_UP,KEY_W: selected=posmod(selected-1,entries.size())
			KEY_DOWN,KEY_S: selected=posmod(selected+1,entries.size())
			KEY_ENTER,KEY_KP_ENTER: _guide()
			_:
				if k>=KEY_1 and k<=KEY_9 and k-KEY_1<entries.size(): selected=k-KEY_1
				elif k>=KEY_KP_1 and k<=KEY_KP_9 and k-KEY_KP_1<entries.size(): selected=k-KEY_KP_1
		queue_redraw()
	elif e is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if not e.pressed or e.button_index!=MOUSE_BUTTON_LEFT or e.double_click: return
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*e.position
		if EXIT.has_point(p): close_view();return
		if _area.id=="village" and WALK_TAB.has_point(p):_page(false,false,true);return
		if _area.id=="village" and LANE_TAB.has_point(p):_page(false,false,false,true);return
		if (walk_map or lane) and START_BUTTON.has_point(p):_guide(true);return
		if _area.id=="village" and (STREETS.has_point(p) or SERVICES.has_point(p) or OUTINGS.has_point(p)):
			if OUTINGS.has_point(p) and not outing: _page(false,true)
			elif SERVICES.has_point(p) and not civic: _page(true)
			elif STREETS.has_point(p) and (civic or outing or walk_map or lane): _page(false)
			return
		for i in entries.size():
			if _button(i).has_point(p) or _project(entries[i][1]).distance_to(p)<8:
				selected=i
				if walk_map or lane:queue_redraw()
				else:_guide()
				return

func _button(i:int)->Rect2:
	if civic: return Rect2(403,70+i*30,202,27)
	if entries.size()>13: return Rect2(403,65+i*17,202,16)
	return Rect2(403,65+i*20,202,19)

const DOWNTOWN:=Rect2(906,446,1733,1103)

func _project(p:Vector2)->Vector2:
	if lane:
		return FRAME.position+Vector2(6,8)+(p.clamp(DOWNTOWN.position,DOWNTOWN.end)-DOWNTOWN.position)/DOWNTOWN.size*(FRAME.size-Vector2(12,16))
	return FRAME.position+Vector2(7,10)+(p-_bounds.position)/_bounds.size*(FRAME.size-Vector2(14,20))

func _label(txt:String,p:Vector2,w:int,sz:int,tint:Color,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	draw_string(_area._font,p,txt,align,w,sz,tint)

func _tab(box:Rect2,title:String,active:bool)->void:
	draw_rect(box,PAPER if active else TEAL)
	if active: draw_rect(Rect2(box.position,Vector2(box.size.x,3)),GOLD)
	_label(title,box.position+Vector2(0,19),int(box.size.x),12,INK if active else PAPER,HORIZONTAL_ALIGNMENT_CENTER)

func _lane_map()->void:
	# A small district inset keeps the five neighbouring shop pins separate.
	var walk:=Color("f9e9bc")
	for line in [[Vector2(995,739),Vector2(1754,739),Vector2(1887,530)],[Vector2(1742,709),Vector2(2040,1012),Vector2(2038,1485)],[Vector2(1860,1334),Vector2(2038,1428),Vector2(2310,1425)],[Vector2(2038,1240),Vector2(2540,1240)]]:
		var path:=PackedVector2Array()
		for v in line:path.append(_project(v))
		draw_polyline(path,Color("928567"),11,true)
		draw_polyline(path,walk,8,true)
	for i in Shops.DOORS.size():
		var p:=_project(Shops.DOORS[i])
		var w:float=Shops.WIDTH[i]*.17
		draw_rect(Rect2(p.x-w/2,p.y-20,w,17),PAPER)
		draw_rect(Rect2(p.x-w/2-1,p.y-21,w+2,6),TEAL if i>=5 else RUST)
	_label("시장 앞",Vector2(80,148),110,12,INK)
	_label("학교 앞",Vector2(305,184),84,12,INK)
	_label("학원 골목",Vector2(169,282),95,11,INK)
	_label("중앙시장 정류장",_project(Vector2(1936,555)),120,11,INK)
	if not DOWNTOWN.has_point(_pos):_label("●  내 위치는 지도 밖",Vector2(43,177),130,11,TEAL)

func _preview()->void:
	# The map preview never touches the active walking route until confirmed.
	var points:=grid.get_point_path(_walkable(_pos),_walkable(entries[selected][1]))
	if points.size()<2: return
	for i in points.size(): points[i]=_project(points[i])
	draw_polyline(points,INK,4)
	draw_polyline(points,GOLD,2)

func _service_note()->void:
	var farm=_area._farm
	var duty:=Walks.bulletin(farm,selected)
	var line:String=duty.get("text","노란 길을 따라 입구에서  E")
	var left:=410
	if duty.has("pos"):
		# A raised red pin avoids hiding a facility number or the player's dot.
		var tip:=_project(duty.pos)
		var head:=tip-Vector2(0,16)
		for point in [head,Vector2(415,287)]:
			draw_circle(point,5.8,INK)
			draw_circle(point,4.5,Color("#e44838"))
			draw_circle(point,1.9,Color.WHITE)
		draw_line(head+Vector2(0,5),tip-Vector2(0,3),INK,1.6)
		left=425
	elif selected==5:
		var visit:Dictionary=farm.civic.status(farm,5)
		line=visit.line1 if visit.enabled else visit.line2
	_label(line,Vector2(left,291),605-left,11,INK)

func _draw()->void:
	if not visible or _area==null:return
	draw_rect(Rect2(0,0,640,360),Color("#182a24a8"))
	draw_rect(Rect2(18,12,604,336),PAPER)
	draw_rect(Rect2(18,12,604,47),INK)
	var town:bool=_area.id=="village"
	_label("솔내" if town else "서쪽 일터 지도",Vector2(35,42),135,17,GOLD)
	if town:
		_tab(LANE_TAB,"L  시내",lane)
		_tab(STREETS,"골목과 장터",not civic and not outing and not walk_map and not lane)
		_tab(SERVICES,"Tab  공공시설",civic)
		_tab(OUTINGS,"P  나들이",outing)
		_tab(WALK_TAB,"H 마실길",walk_map)
	else:_label("● 내 위치",Vector2(469,42),64,11,Color("#8ff2de"))
	_label("닫기  M",Vector2(534,42),73,12,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
	draw_rect(FRAME,Color("#bfd096"))
	for j in range(86):
		var v:=Vector2(fposmod(j*43.71,343)+42,fposmod(j*j*19.73,210)+80)
		draw_circle(v,3+j%4,Color("#97ad754d"))
	if lane:
		_lane_map()
	else:
		for road in (D.TOWN_ROADS if town else D.FIELD_ROADS):
			var line:=PackedVector2Array()
			for j in range(1,road.size(),2):
				line.append(_project(Vector2(road[j],road[j+1])))
			var paved:bool=town and D.TOWN_ROADS.find(road) in _area.streets.WIDTH
			draw_polyline(line,Color("#666e6b") if paved else Color("#f8e7b6"),float(road[0])*(.115 if paved else .15),true)
		if town:
			var line:=PackedVector2Array()
			for j in range(int(D.TOWN.position.y),int(D.TOWN.end.y)+1,10): line.append(_project(Vector2(D.river(j),j)))
			draw_polyline(line,Color("#598e97"),16,true)
			for j in D.BRIDGES:
				var mid:=_project(Vector2(D.river(j),j))
				draw_rect(Rect2(mid-Vector2(12,4),Vector2(24,8)),Color("#9c6035"))
		for house in (D.VILLAS if town else D.FARMS):
			var p:=_project(Vector2(house[1],house[2]))
			draw_rect(Rect2(p-Vector2(9,6),Vector2(18,10)),Color("#8b6f53"))
			draw_rect(Rect2(p-Vector2(11,9),Vector2(22,7)),Color("#546a61"))
		if town:
			for p in D.ARTS+[D.GAS]+D.HillArt.FEET:
				var center:=_project(p)
				draw_rect(Rect2(center-Vector2(10,6),Vector2(20,9)),Color("b68e61"))
				draw_rect(Rect2(center-Vector2(11,10),Vector2(22,5)),Color("73473a"))
			var park_origin:=_project(Park.PARK.position)
			draw_rect(Rect2(park_origin,_project(Park.PARK.end)-park_origin),Color("608a685e"))
	if civic or outing or walk_map or lane: _preview()
	var me:=_project(_pos)
	var overlaps:=false
	for i in entries.size():
		var b:=_button(i)
		var p:=_project(entries[i][1])
		var on:=selected==i
		if p.distance_to(me)<11:
			overlaps=true
			draw_circle(p,13,Color.WHITE)
			draw_circle(p,12,Color("#078d98"))
		draw_circle(p,10 if on else 7.7,RUST if on else Color("ac782e") if walk_map and entries[i][2]=="도장 완료" else Color("31557d") if outing and i>=8 and i<8+D.STOPS.size() else TEAL)
		_label(str(i+1),p+Vector2(-11,4),22,11,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
		draw_rect(b,TEAL if on else Color("#f1e3c8"))
		var baseline:=b.position+Vector2(0,18 if civic else 12 if entries.size()>13 else 14)
		_label(str(i+1),baseline+Vector2(3,0),18,11,GOLD if on else RUST,HORIZONTAL_ALIGNMENT_CENTER)
		_label(entries[i][0],baseline+Vector2(25,0),95,13 if civic else 11,PAPER if on else INK)
		_label(entries[i][2],baseline+Vector2(115,0),81,11 if civic else 10,GOLD if on else TEAL,HORIZONTAL_ALIGNMENT_RIGHT)
	if not overlaps:
		draw_circle(me,5,Color.WHITE)
		draw_circle(me,3.8,Color("#078d98"))
	var help_line:="↑↓ 선택    Enter 또는 클릭  길 안내    X 안내 끄기"
	if civic: help_line="1~6 선택    Enter 길 안내    X 안내 끄기    도착 후 F 입장·알바"
	elif outing: help_line="1~9 또는 ↑↓ 선택    Enter 또는 클릭  길 안내    X 안내 끄기    P 골목 지도"
	elif town: help_line="J 샘물마당 도착 후 End 두레   0 중앙시장   ↑↓ 선택   Enter 안내   X 끄기"
	if walk_map:
		var f=_area._farm
		var season:int=f._season_index()
		var score:String="%s 도장 %d/14  ·  사계절 %d/56"%[Hills.SEASONS[season],f.hills.count_at(season),f.hills.total()]
		_label(score+"    ·    내 위치",Vector2(36,316),356,11,TEAL)
		draw_circle(Vector2(36+_area._font.get_string_size(score+"   ",0,-1,11).x,312),3.8,Color("078d98"))
		_label(_walk_tip(),Vector2(36,335),360,11,INK)
		draw_rect(START_BUTTON,TEAL)
		_label("Space   "+entries[selected][0]+" 출발",Vector2(402,331),203,12,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	elif lane:
		_label(Lane.hours(_area._farm,selected),Vector2(405,273),200,12,TEAL)
		_label(Lane.ACT[selected],Vector2(405,293),200,11,RUST)
		_label("1~9 선택    Enter 길 안내    Space 걸어가기    E 도착 후 입장",Vector2(34,331),360,12,INK)
		draw_rect(START_BUTTON,TEAL)
		_label("Space   "+entries[selected][0]+" 출발",Vector2(402,331),203,12,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	else:_label(help_line,Vector2(34,331),575,12,INK)
	if civic:
		var opened:=Service.is_open(_area._farm,selected)
		_label(("운영 중" if opened else "닫힘") + "  ·  " + Service.HOURS[selected],Vector2(410,270),195,11,TEAL if opened else RUST)
		_service_note()
	if not town:
		var c=_area._farm.coop
		var next:="일터를 골라 길을 찾아보세요."
		if selected<c.SITES.size():
			var stage:int=c.stage(selected)
			if stage==0:next="%s부터 · 견습 8일" % c.opening_label(_area._farm,selected)
			elif selected>=4 and stage<3:next=c.opening_label(_area._farm,selected)+"부터 확장"
			else:next="운영 %d단계"%stage
		_label(next,Vector2(406,268),202,11,TEAL)
		_label("한 곳에 하루 한 번 · 인수는 선택",Vector2(406,288),202,11,INK)
