extends Control
signal closed
const D=preload("res://scripts/district.gd")
const Fleet=preload("res://scripts/local_travel.gd")
const Map=preload("res://scripts/transit_map.gd")
const Street=preload("res://scripts/street_art.gd")
const Art=preload("res://scripts/minhwa_art.gd")
const PAPER=Color("fff0ce")
const INK=Color("233e36")
const GOLD=Color("ffd684")
const TAXI_NAMES:=["솔내공원","솔내병원","주유소","농장 입구"]
const TAXI_POINTS:=[Vector2(6382,994),Vector2(1332,965),D.GAS,Vector2(70,180)]
var kind:="walk"
var page:=""
var _area
var _farm
var pick:=0
var _font:=SystemFont.new()
var note:=""
var route:=PackedVector2Array()
var elapsed:=0.0
var _away:=false
var arrival:=Vector2.ZERO
var target:=""
var ride:=""
var paid:=0
var minutes:=0

func _ready()->void:
	hide()
	set_process(false)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter=MOUSE_FILTER_STOP
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT: _away=true
	if what==NOTIFICATION_APPLICATION_FOCUS_IN: _away=false

static func nearest(p:Vector2)->int:
	var best:=0
	for j in D.STOPS.size():
		if D.STOPS[j].distance_squared_to(p)<D.STOPS[best].distance_squared_to(p): best=j
	return best

static func stop(p:Vector2)->bool:
	return D.STOPS[nearest(p)].distance_to(p)<=37

static func service(c)->String:
	for v in c.traffic.vehicles:
		if v.kind in ["mart","coop","oil"] and v.action!="" and c.avatar.distance_to(v.pos)<69:
			return "oil" if v.kind=="oil" else "order"
	for dock in [c.traffic.MART,c.traffic.COOP]:
		if c.avatar.distance_to(dock)<48 and c._farm.minute_of_day>=360 and c._farm.minute_of_day<1200:return "order"
	return ""

func summary(c)->String:
	if kind=="walk": return "M 지도  ·  P 이동"
	var label:String=Fleet.NAMES[Fleet.MODES.find(kind)]
	if kind!="bike": label+=" %d%%"%c._farm.travel.rate(kind)
	return label+"  X 하차"

func open_view(area,category:="ride")->void:
	_area=area
	_farm=area._farm
	_area.suspended=true
	show()
	_switch(category)

func _switch(category:String)->void:
	page=category
	pick=0
	note=""
	if page=="bus" and not stop(_area.avatar):
		var j:=nearest(_area.avatar)
		point_to(D.STOP_NAMES[j]+" 정류장",D.STOPS[j])
		return
	queue_redraw()

func point_to(label:String,p:Vector2)->void:
	_area.guide.track(_area,-1,label,p)
	_finish(label+"까지 노란 점을 따라가세요.","bell")

func close_view()->void:
	hide()
	page=""
	route.clear()
	set_process(false)
	_farm=null
	_area=null

func _finish(s:String,fx:String)->void:
	var area=_area
	close_view()
	closed.emit()
	area.message=s
	if fx!="":area.road_sounds.cue(fx)

func _count()->int:
	return {"ride":7,"bus":5,"taxi":9,"fuel":2,"oil":1,"order":3}.get(page,0)

func _dist(i:int)->Vector2:
	return D.STOPS[i] if i<5 else TAXI_POINTS[i-5]

func _title(i:int)->String:
	return D.STOP_NAMES[i] if i<5 else TAXI_NAMES[i-5]

func ticket(i:int)->Array:
	var length:float=_area.avatar.distance_to(_dist(i))
	var bus:=page=="bus"
	var mins:=ceili(length/(159 if bus else 212))+(6 if bus else 3)
	var full:=40+ceili(length/93)
	var support:bool=not bus and _farm.travel.help_day<_farm.day
	var fare:=(0 if _area.market_day() and i==1 else 15) if bus else (ceili(full*0.5) if support else full)
	var warning:=""
	if length<40 or (bus and nearest(_area.avatar)==i): warning="현재 위치"
	elif bus and (_farm.minute_of_day<360 or _farm.minute_of_day>=1260): warning="운행 종료"
	elif _farm._active_offset()+mins>=1200: warning="취침 임박"
	elif _farm.coins<fare: warning="잔액 부족"
	elif _area.blocked(_dist(i)): warning="운행 중지"
	return [fare,mins,warning,support]

func _board(i:int)->void:
	var row:=ticket(i)
	if row[2]!="":
		note=row[2]+"   ·   다른 목적지를 선택해 주세요."
		queue_redraw()
		return
	ride=page
	target=_title(i)
	arrival=_dist(i)
	route=Map.path(_area.avatar,arrival)
	if route.size()<2:
		note="지금은 이곳에서 길을 찾지 못했어요."
		queue_redraw()
		return
	minutes=row[1]
	paid=row[0]
	_farm.coins-=paid
	if row[3]: _farm.travel.help_day=_farm.day
	_farm.tick(float(minutes)/_farm.GAME_MINUTES_PER_SECOND)
	_farm.rider.dismount()
	kind="walk"
	_area.park.reset()
	_area.guide.reset()
	_area.avatar=arrival
	_area.pet_position=arrival+Vector2(12,7)
	_area.facing=Vector2.DOWN
	_area.traffic.reset(_farm)
	page="trip"
	elapsed=0
	set_process(true)
	queue_redraw()

func _process(delta:float)->void:
	if _away or page!="trip":return
	elapsed+=delta
	queue_redraw()
	if elapsed>=3.65:
		_finish("%s 도착   ·   %d분 걸렸어요.   ·   %d원 결제"%[target,minutes,paid],"bell")

func _choose(i:int)->void:
	if i<0 or i>=_count():return
	pick=i
	match page:
		"ride":
			var k:String=Fleet.MODES[i]
			if i>=5: _switch(k)
			elif not _farm.travel.ready(k):
				note="G  주유소 길 안내  ·  킥보드는 밤새 충전돼요."
			else:
				kind=k
				_farm.rider.dismount()
				_finish(Fleet.NAMES[i]+"  ·  방향키로 이동   X 하차   G 주유소 안내","bell" if i<2 else "motor")
		"taxi","bus": _board(i)
		"fuel","oil":
			var old:int=_farm.coins
			note=_farm.travel.refill(_farm,i==1)
			if old!=_farm.coins: _finish(note,"fuel")
		"order":
			var old:int=_farm.coins
			note=_farm.travel.order(_farm,i)
			if old!=_farm.coins: _finish(note,"checkout")
	queue_redraw()

func rect(i:int)->Rect2:
	var n:=_count()
	if n>3:
		var cols:=3 if n>=7 else 2
		var w:=564.0/cols
		return Rect2(42+(i%cols)*w,85+floorf(i/float(cols))*65,w-8,58)
	return Rect2(239,100+i*55,350,46)

func _input(e:InputEvent)->void:
	if not visible or _away:return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if not e.pressed or e.echo:return
		var k:int=e.physical_keycode if e.physical_keycode else e.keycode
		if page=="trip":
			if k in [KEY_ENTER,KEY_ESCAPE,KEY_SPACE]:elapsed=4
			return
		if k in [KEY_ESCAPE,KEY_P]:_finish("","")
		elif k==KEY_L and page=="ride":
			var nearby:=service(_area)
			if nearby!="":_switch(nearby)
			else:
				note="마트·농협 앞이나 정차한 배달차 곁에서 이용하세요."
				queue_redraw()
		elif k==KEY_G: point_to("솔내주유소",D.GAS)
		elif k>=KEY_1 and k<=KEY_9:_choose(k-KEY_1)
		elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_E]:_choose(pick)
		elif k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
			var stride:=3 if _count()>=7 else 2 if _count()>3 else 1
			pick=posmod(pick+int({KEY_LEFT:-1,KEY_RIGHT:1,KEY_UP:-stride,KEY_DOWN:stride}[k]),_count())
			if k==KEY_DOWN and page=="ride" and pick in [0,1]: pick=6
			queue_redraw()
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
		get_viewport().set_input_as_handled()
		var q:Vector2=get_global_transform_with_canvas().affine_inverse()*e.position
		if page=="trip":elapsed=4
		elif Rect2(549,26,62,30).has_point(q):_finish("","")
		else:
			for i in _count():
				if rect(i).has_point(q):
					_choose(i)
					return

func label(s:String,x:float,y:float,w:float,size_:int,col:=PAPER,center:=false)->void:
	draw_string(_font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,w,size_,col)

func _draw()->void:
	if not visible or _farm==null:return
	draw_rect(Rect2(0,0,640,360),Color("101f28ba"))
	draw_rect(Rect2(24,20,592,320),INK)
	draw_rect(Rect2(25,21,590,318),Color("baa777"),false,1)
	if page=="trip":
		var at:=Map.draw(self,Rect2(40,86,560,175),route,clampf(elapsed/3.4,0,1))
		var travelled:=Map._progress(route,clampf(elapsed/3.4,0,1))
		var dir:=travelled[-1]-travelled[-2] if travelled.size()>1 else route[1]-route[0]
		Street.icon(self,ride,dir,Rect2(at-Vector2(24,26),Vector2(48,29)))
		label(("마실택시" if ride=="taxi" else "마을버스")+" 타고  "+target+" 가는 길",44,61,550,21,GOLD)
		label("소요 시간 %d분    ·    요금 %d원    ·    도착 %s"%[minutes,paid,_farm.time_text().right(5)],42,292,556,14,PAPER,true)
		label("Space  바로 도착",42,318,556,11,GOLD,true)
		return
	var data:Array={
		"ride":["마을 한 바퀴","공유 탈것은 마을에서만 이용해요.  ·  X 내리기   G 주유소 안내"],
		"taxi":["마실택시","하루 첫 탑승은 반값이에요." if _farm.travel.help_day<_farm.day else "오늘 첫차 할인은 사용했어요."],
		"bus":["솔내 마을버스","매일 06~21시  ·  오일장에는 중앙시장까지 무료"],
		"fuel":["솔내주유소","오토바이와 자동차가 연료를 함께 써요."],
		"oil":["찾아가는 주유차","배달 나온 기사님께 바로 기름을 받을 수 있어요."],
		"order":["마을 꾸러미","한 번에 한 꾸러미  ·  집으로 돌아가거나 하룻밤 자면 받아요."]}[page]
	label(data[0],43,48,355,19,GOLD)
	label(data[1],43,70,542,12)
	label("%d원"%_farm.coins,425,47,127,13)
	label("닫기",550,47,48,12,GOLD,true)
	for i in _count():
		var box:=rect(i)
		draw_rect(box,Color("ffe1a4") if pick==i else PAPER)
		if pick==i:draw_rect(box.grow(2),GOLD,false,1)
		var x:=box.position.x+9
		var y:=box.position.y
		var name_:=""
		var line:=""
		if page=="ride":
			var k:String=Fleet.MODES[i]
			Street.icon(self,k,Vector2.RIGHT,Rect2(x,y+4,52,46),true)
			x+=57
			name_=Fleet.NAMES[i]
			line="무료" if i==0 else ("잔량 %d%%"%_farm.travel.rate(k) if i<5 else ("목적지 고르기" if i==5 else ("탑승하기" if stop(_area.avatar) else "정류장 안내")))
		elif page in ["bus","taxi"]:
			var row:=ticket(i)
			name_=_title(i)
			line="%d분  ·  %d원"%[row[1],row[0]] if row[2]=="" else row[2]
		elif page=="order":
			var item:Array=Fleet.GOODS[i]
			name_="%s  × %d    ·    %d원"%[item[1],item[2],item[3]]
		else:
			name_=("%s   %d%%    ·    %d원"%["킥보드 충전" if i else "가득 주유",_farm.travel.rate("kick" if i else "car"),_farm.travel.quote(i==1)])
		label("%d   %s"%[i+1,name_],x,y+24 if line!="" else y+28,box.end.x-x,13,INK)
		if line!="": label(line,x,y+44,box.end.x-x,11,Color("79502b"))
	if page in ["fuel","order","oil"]:
		if page=="order": Street.icon(self,"coop",Vector2.RIGHT,Rect2(48,105,168,128))
		else: Art.sprite(self,"pumps",2,Rect2(46,92,174,144))
	elif page=="ride":
		label("L  배달 주문  ·  마트·농협 앞이나 정차한 배달차 곁에서",240,244,356,12,GOLD)
		label("킥보드는 자고 나면 자동으로 충전돼요.",240,264,350,11)
	label(note if note!="" else "숫자 또는 클릭으로 선택    ·    방향키와 Enter    ·    Esc 닫기",38,308,564,13,GOLD,true)
