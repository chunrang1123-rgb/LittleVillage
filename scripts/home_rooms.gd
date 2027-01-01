extends Control
## A walkable cutaway, shared by the front door and the renovation preview.
## The farm retains the outdoor position. Indoor navigation is transient.
signal returned
signal stepped_out
signal bedtime
const Plan=preload("res://scripts/house_plan.gd")
const MapArt=preload("res://scripts/home_map_art.gd")
const Television=preload("res://scripts/home_tv.gd")
const Cooking=preload("res://scripts/home_cooking.gd")
const Wings=preload("res://scripts/home_wings.gd")
const Meal=preload("res://scripts/table_meal.gd")
const InteriorView=preload("res://scripts/interior_view.gd")
const ROOMS:=Plan.ROOMS
const ACTIONS:=["몸 상태 보기","달걀 한 상","아침 기록","감자 솥밥","온돌 찜질","다 함께 차 한잔"]
const RECOVER:=[Vector3i.ZERO,Vector3i(32,8,6),Vector3i.ZERO,Vector3i(55,10,8),Vector3i(35,18,10),Vector3i(60,24,28)]
const GOLD:=Color("#ffda86")
const PALE:=Color("#fff5d9")
const INK:=Color("#153934")
const SOFT:=Color("#c0e0c9")
const VIEW:=Vector2(320,168)
const DIRECTIONS:={KEY_W:Vector2.UP,KEY_UP:Vector2.UP,KEY_S:Vector2.DOWN,KEY_DOWN:Vector2.DOWN,
	KEY_A:Vector2.LEFT,KEY_LEFT:Vector2.LEFT,KEY_D:Vector2.RIGHT,KEY_RIGHT:Vector2.RIGHT}
const LABELS:={"tv":"솔내방송","cook":"요리하기","exit":"마당으로","sleep":"잠자기","jars":"장독 살피기","stock":"식재료 확인","study":"농장 일지"}
var editor:=InteriorView.new()
var tv:=Television.new()
var cooking:=Cooking.new()
var plan:=Plan.new()
var farm
var choice:=0
var pending:=false
var message:=""
var vegetable:=""
var clock:=0.0
var feet:=Vector2.ZERO
var walking:=false
var facing:=Vector2.DOWN
var last_day:=0
var stride:=0.0
var overview:=false
var camera:=Vector2.ZERO
var zoom:=1.0
var pressed:={}
var route:=PackedVector2Array()
var retiring:=false
var quick_entry:=false
var edit_from:=-1

func _ready()->void:
	position=Vector2.ZERO
	size=Vector2(640,360)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter=Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events=true
	for child in [editor,tv,cooking]:add_child(child)
	editor.returned.connect(_after_edit)
	tv.returned.connect(_resume)
	cooking.returned.connect(_resume)
	hide()

func visit(f,from_yard:=false)->void:
	leave()
	farm=f
	farm.interior.enter(f)
	quick_entry=from_yard
	clock=0
	stride=0
	overview=false
	plan.build(f,0)
	if from_yard:
		_arrive(Plan.THRESHOLD,Vector2.UP)
	else:
		_shortcut(Wings.level(f)-1)
	show()

func leave()->void:
	_stop()
	editor.close()
	tv.close()
	cooking.close()
	pending=false
	retiring=false
	farm=null
	hide()

func _resume()->void:
	_stop()
	message=""
	queue_redraw()

func _stop()->void:
	pressed.clear()
	route.clear()
	walking=false

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:_stop()

func _after_edit(i:int)->void:
	# Rebuild after a move or A/B swap. If the editor opened from the
	# cellar or shared hall, closing it should not teleport us upstairs.
	if edit_from==i:
		plan.build(farm,plan.storey)
		if plan.walkable(feet):
			_arrive(feet,facing)
			return
	plan.build(farm,Plan.floor_for(i))
	_arrive(plan.landing(i),Vector2.UP if i not in [2,3] else Vector2.DOWN)

func _shortcut(i:int)->void:
	if i<0 or i>=Wings.level(farm):return
	if plan.storey!=Plan.floor_for(i):plan.build(farm,Plan.floor_for(i))
	_arrive(plan.landing(i),Vector2.UP if i not in [2,3] else Vector2.DOWN)

func _arrive(at:Vector2,look:Vector2)->void:
	_stop()
	feet=at
	facing=look
	choice=plan.area_at(feet)
	_refresh_food()
	_adjust_camera()
	queue_redraw()

func _refresh_food()->void:
	pending=false
	retiring=false
	message=""
	var foods:=Meal.available(farm)
	vegetable="" if foods.is_empty() else foods.front()

func _stairs(action:String)->void:
	var previous:=plan.storey
	var next:=previous+(1 if action=="up" else -1)
	if not plan.build(farm,next):return
	_arrive(Vector2(-299 if mini(previous,next)<0 else 299,73),Vector2.DOWN)

func exploring()->bool:
	return visible and not (editor.visible or tv.visible or cooking.visible or pending or retiring)

func _adjust_camera()->void:
	var bounds:=plan.bounds
	zoom=0.49 if overview and bounds.size.y>350 else (0.76 if overview else 0.90)
	if not overview and bounds.size.y<350:zoom=0.795
	var half:=Vector2(320,138)/zoom
	var slack:Vector2=(bounds.size*.5-half+Vector2(14,12)).max(Vector2.ZERO)
	if bounds.size.y<350:slack.y=0
	var center:=bounds.get_center()
	var focus:=feet
	if choice<0 and bounds.size.y>350:focus.y=feet.y
	camera=center if overview else focus.clamp(center-slack,center+slack)
	camera=(camera*zoom).round()/zoom

func _step(motion:Vector2)->void:
	var before:=feet
	feet=plan.slide(feet,motion)
	var moved:=feet.distance_to(before)
	walking=moved>.001
	if motion!=Vector2.ZERO:facing=motion.normalized()
	if not walking:return
	stride+=moved*.16
	message=""
	var next:=plan.area_at(feet)
	if choice!=next:
		choice=next
		_refresh_food()
	_adjust_camera()

func release(key:int)->void:
	pressed.erase(key)

func advance(delta:float)->void:
	if not exploring():return
	clock+=delta
	var speed:=196.0 if pressed.has(KEY_SHIFT) or farm.rider.running else 115.0
	var dir:=Vector2.ZERO
	for key in pressed:dir+=DIRECTIONS.get(key,Vector2.ZERO)
	if dir.length_squared()>0:
		_step(dir.normalized()*speed*delta)
	elif not route.is_empty():
		while not route.is_empty() and feet.distance_to(route[0])<0.1:route.remove_at(0)
		if not route.is_empty():
			_step((route[0]-feet).limit_length(speed*delta))
			if not walking:route.clear()
		else:walking=false
	else:walking=false
	queue_redraw()

func _info(action:String)->String:
	match action:
		"study":
			return "아침 일지   ·   "+farm.household.summary()
		"jars":
			var jars=farm.heirloom.onggi
			var ready:=0
			for i in jars.slots.size():
				if jars.ready(farm,i):ready+=1
			return "숙성 중인 독 %d개   ·   손볼 때가 된 독 %d개   ·   마당 F10에서 관리"%[jars.slots.size()-jars.empty_count()-ready,ready]
		"stock":
			var h=farm.heirloom
			return "감자 %d개   달걀 %d개   쌀 %d포     |     된장 %d   간장 %d   고추장 %d묶음"%[farm.item_count("potato"),farm.item_count("egg"),farm.paddy.rice+farm.paddy.premium,h.pantry[2],h.pantry[3],h.pantry[4]]
	return ""

func _interact()->void:
	var target:=plan.near(feet)
	if not target.is_empty():
		_stop()
		match target.action:
			"tv":tv.watch(farm)
			"cook":cooking.open(farm)
			"up","down":_stairs(target.action)
			"exit":
				leave()
				stepped_out.emit()
			"sleep":retiring=true
			_:message=_info(target.action)
	elif choice>=0 and choice<6:
		_stop()
		_use()
	elif choice==6:message=_info("study")
	elif choice==8:message=_info("stock")
	elif choice==9:message=_info("jars")
	else:message="시설 가까이 다가가면 이용할 수 있어요."

func _reason()->String:
	if not is_instance_valid(farm) or choice>=Wings.level(farm):return "방을 다시 선택해 주세요."
	var v=farm.vitals
	if choice==0:return "기력 %d / %d    체력 %d / %d    마나 %d / %d"%[v.stamina,v.max_stamina,v.health,v.max_health,v.mana,v.max_mana]
	if choice==1:return Meal.reason(farm,vegetable)
	if choice==2:return farm.household.summary()
	if farm.improvements.room_day==farm.day:return "오늘은 푹 쉬었어요. 내일 다시 한 가지를 골라요."
	if choice==3 and farm.item_count("potato")<1:return "감자 한 개를 가져오면 뜨끈한 솥밥을 지을 수 있어요."
	if v.stamina==v.max_stamina and v.health==v.max_health and v.mana==v.max_mana:return "지금은 든든해요. 일하고 돌아와서 쉬어요."
	return ""

# One service per day, with a small non-stacking bonus from its setting.
func _service()->String:
	var m=farm.interior
	if choice==3 and m.has_in(3,"island"):return "대면 주방에서 감자 솥밥"
	if choice==4:
		if m.has_in(4,"sauna") and m.has_in(4,"bath"):return "편백욕과 사우나"
		if m.has_in(4,"bath"):return "편백 반신욕"
		if m.has_in(4,"sauna"):return "사우나"
	if choice==5 and m.has_in(5,"fireplace"):return "벽난로 곁에서 차 한잔"
	return ACTIONS[choice]

func _benefit()->Vector3i:
	var amount:Vector3i=RECOVER[choice]
	var m=farm.interior
	if choice==3 and m.has_in(3,"island"):amount.x+=5
	if choice==4:
		if m.has_in(4,"bath"):amount.y+=4
		if m.has_in(4,"sauna"):amount.x+=6
	if choice==5 and m.has_in(5,"fireplace"):amount.z+=8 if farm._season_index()==3 else 4
	return amount

func _description()->String:
	var why:=_reason()
	if why!="":return why
	var amount:=_benefit()
	var cost:="하루 한 번"
	if choice==1:cost="달걀 1개와 %s 1개"%farm.CROPS[vegetable].label
	elif choice==3:cost="감자 1개"
	return "%s    ·    기력 +%d   체력 +%d   마나 +%d"%[cost,amount.x,amount.y,amount.z]

func _use()->void:
	var why:=_reason()
	if why!="":
		message=why
		pending=false
		return
	if not pending:
		message=""
		pending=true
		last_day=farm.day
		return
	pending=false
	if last_day!=farm.day:
		message="날이 바뀌었어요. 다시 골라 주세요."
		return
	if choice==1:
		message=Meal.eat(farm,vegetable)
		return
	if choice==3 and not farm.remove_item("potato",1):return
	var gain:=_benefit()
	farm.vitals.recover(gain.x,gain.y,gain.z)
	farm.improvements.room_day=farm.day
	message=["김이 모락모락 나는 감자 솥밥을 먹었어요.","구들장에 등을 대니 뻐근하던 몸이 부드럽게 풀려요.","산바람을 맞으며 따뜻한 차를 마셨어요."][choice-3]
	if choice==4 and _service()!=ACTIONS[4]:message="따뜻한 물과 나무 향에 하루의 피로가 풀려요." if farm.interior.has_in(4,"bath") else "사우나에서 몸을 데우니 어깨가 가뿐해졌어요."
	if choice==5 and farm.interior.has_in(5,"fireplace"):message="장작 타는 소리를 들으며 다 같이 차를 마셨어요."

func handle(key:int)->void:
	if editor.visible:
		editor.handle(key)
		return
	if tv.visible:
		tv.handle(key)
		return
	if cooking.visible:
		cooking.handle(key)
		return
	if retiring or pending:
		if key==KEY_ESCAPE:
			retiring=false
			pending=false
		elif key in [KEY_ENTER,KEY_KP_ENTER]:
			if retiring:
				leave()
				bedtime.emit()
			else:_use()
		queue_redraw()
		return
	if DIRECTIONS.has(key):
		route.clear()
		pressed[key]=true
		_step(DIRECTIONS[key]*3.0)
	elif key==KEY_SHIFT:pressed[key]=true
	elif key>=KEY_1 and key<=KEY_6:_shortcut(key-KEY_1)
	else:
		match key:
			KEY_ESCAPE,KEY_R:
				if overview:
					overview=false
					_adjust_camera()
				else:
					leave()
					if quick_entry:stepped_out.emit()
					else:returned.emit()
			KEY_I:
				_stop()
				edit_from=choice if choice in range(6) else 0
				editor.open_interior(farm,edit_from)
			KEY_E,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:_interact()
			KEY_F:
				if choice in range(6):
					_stop()
					_use()
			KEY_M:
				overview=not overview
				_adjust_camera()
			KEY_TAB:_shortcut((choice+1)%Wings.level(farm))
			KEY_Q:
				if choice==1:
					var foods:=Meal.available(farm)
					if not foods.is_empty():
						vegetable=foods[(foods.find(vegetable)+1)%foods.size()]
						message=""
	queue_redraw()

func _gui_input(event:InputEvent)->void:
	if not visible or not event is InputEventMouseButton or not event.pressed:return
	if editor.visible or tv.visible or cooking.visible:return
	accept_event()
	var p:Vector2=event.position
	if event.button_index==MOUSE_BUTTON_RIGHT:handle(KEY_ESCAPE)
	elif event.button_index==MOUSE_BUTTON_LEFT:
		if p.y<32 and p.x>527:handle(KEY_ESCAPE)
		elif p.y>301 and p.x>491:handle(KEY_ENTER)
		elif retiring or pending:return
		elif p.y<32 and p.x>435:handle(KEY_I)
		elif p.y<32 and p.x>357:handle(KEY_M)
		elif p.y>301 and choice in range(6):handle(KEY_F)
		elif p.y>31 and p.y<302:
			var world:Vector2=(p-VIEW)/zoom+camera
			var near:=plan.near(feet)
			if not near.is_empty() and plan.hit(near,world):
				_interact()
			else:
				_stop()
				route=plan.route(feet,world)
				if route.is_empty():message="그곳까지 갈 수 없어요. 빈 바닥을 선택해 주세요."
	queue_redraw()

func _rect(x:float,y:float,w:float,h:float,col:String)->void:
	draw_rect(Rect2(x,y,w,h),Color(col))

func _line(x:int,y:int,w:int,t:String,px:int,c:Color)->void:
	var font:=get_theme_default_font()
	while px>9 and font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
	draw_string(font,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_LEFT,w,px,c)

func _badge(at:Vector2,label:String)->void:
	var p:=((at-camera)*zoom+VIEW).round()
	var w:=int(get_theme_default_font().get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x)+16
	_rect(p.x-w/2,p.y-9,w,19,"#1b3934e4")
	_line(int(p.x)-w/2+8,int(p.y)+4,w-12,label,11,PALE)

func _action_name(kind:String)->String:
	if kind=="up":return "2층으로" if plan.storey==0 else "1층으로"
	if kind=="down":return "지하로" if plan.storey==0 else "1층으로"
	return LABELS.get(kind,"")

func _draw()->void:
	if not visible or farm==null or tv.visible or cooking.visible or editor.visible:return
	draw_set_transform(VIEW-camera*zoom,0,Vector2.ONE*zoom)
	MapArt.paint(self)
	draw_set_transform(Vector2.ZERO)
	if overview:
		for id in plan.rooms:
			var b:Rect2=plan.rooms[id]
			_badge(b.get_center(),(str(id+1)+"  " if id<6 else "")+ROOMS[id])
		for piece in plan.pieces:
			if piece.builtin and piece.action in ["up","down","tv","cook","exit"]:
				_badge(piece.box.get_center()+Vector2(0,24),_action_name(piece.action))
	_rect(0,0,640,31,"#143832")
	_rect(0,30,640,1,"#c39d60")
	var loc:String=ROOMS[choice] if choice>=0 else Plan.HALL[plan.storey]
	_line(13,21,179,"우리 집    /    %s    %s"%[Plan.FLOORS[plan.storey],loc],14,PALE)
	_line(208,20,142,"%s  %d일     %02d:%02d"%[["봄","여름","가을","겨울"][farm._season_index()],farm.season_day(),farm.minute_of_day/60,farm.minute_of_day%60],13,GOLD)
	_line(362,20,75,"M   가까이" if overview else "M   평면도",12,SOFT)
	_line(448,20,76,"I   꾸미기",12,SOFT)
	_line(540,20,92,"Esc   돌아가기",12,SOFT)
	_rect(0,302,640,58,"#143832")
	_rect(0,302,640,1,"#d8ae6b")
	var target:=plan.near(feet)
	var button:="E  이용"
	var prompt:="왼쪽은 TV, 오른쪽은 조리대예요."
	if plan.storey<0:prompt="저온 곳간과 발효실   ·   서쪽 계단으로 올라가요."
	elif plan.storey>0:prompt="서가에서 아침 일지를 볼 수 있어요. 동쪽 계단으로 내려가요."
	elif plan.tier>=3:prompt="왼쪽 TV   ·   오른쪽 조리대   ·   서쪽 지하"+("   ·   동쪽 2층" if plan.tier>=4 else "")
	var hint:="WASD · 방향키 · 클릭 이동     Shift 달리기     E 이용"
	if choice in range(6):
		prompt=_description()
		hint="F  "+_service()+("    Q  채소 바꾸기" if choice==1 else "")+"     ·     숫자 1~%d  방 이동"%plan.tier
		button="E  "+_service()
	elif choice==6:button="E  농장 일지"
	elif choice==8:button="E  식재료"
	elif choice==9:button="E  장독"
	if not target.is_empty():
		button="E  "+_action_name(target.action)
		if target.action=="tv":prompt="솔내방송   ·   날씨, 마을 이야기와 장터 시세"
		elif target.action=="cook":prompt="우리 집 부엌   ·   제철 요리와 차를 준비해요."
		elif target.action=="sleep":prompt="이불을 펴고 내일 아침까지 쉬어요."
	if not message.is_empty():prompt=message
	if pending or retiring:
		button="Enter  확인"
		hint="Esc   취소"
		prompt="오늘 하루를 마치고 아침까지 잘까요?" if retiring else _service()+"    /    "+_description()
	_line(17,325,465,prompt,14,GOLD)
	_line(17,347,465,hint,12,SOFT)
	_rect(491,312,135,36,"#ffda86" if pending or retiring else "#397258")
	_line(501,335,115,button,13,INK if pending or retiring else PALE)
