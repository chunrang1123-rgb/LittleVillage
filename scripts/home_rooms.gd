extends Control
## A guided walk around a single floor. Selection changes are cosmetic;
## a second explicit action settles a meal, bath or tea service.
signal returned
const Art=preload("res://scripts/minhwa_art.gd")
const Actor=preload("res://scripts/rural_actor.gd")
const Wings=preload("res://scripts/home_wings.gd")
const Meal=preload("res://scripts/table_meal.gd")
const ROOMS:=["안방","아랫방","대청","부엌채","온돌 사랑방","누마루"]
const SPOTS:=[Vector2(1,1),Vector2(0,1),Vector2(2,1),Vector2(0,0),Vector2(1,0),Vector2(2,0)]
const ACTIONS:=["몸 상태 보기","달걀 한 상","아침 기록","감자 솥밥","온돌 찜질","다 함께 차 한잔"]
const RECOVER:=[Vector3i.ZERO,Vector3i(32,8,6),Vector3i.ZERO,Vector3i(55,10,8),Vector3i(35,18,10),Vector3i(60,24,28)]
const GOLD:=Color("#ffda86")
const PALE:=Color("#fff5d9")
const INK:=Color("#153934")
const InteriorView=preload("res://scripts/interior_view.gd")
var editor:=InteriorView.new()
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

func _ready()->void:
	position=Vector2.ZERO
	size=Vector2(640,360)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(editor)
	editor.returned.connect(_select)
	hide()

func _room(i:int)->Rect2:
	return Rect2(Vector2(47,48)+SPOTS[i]*Vector2(182,105),Vector2(182,104))

func _feet(i:int)->Vector2:
	return _room(i).position+Vector2(94,78)

func visit(f)->void:
	farm=f
	editor.close()
	farm.interior.enter(farm)
	choice=Wings.level(f)-1
	feet=_feet(0)+Vector2(0,14)
	facing=Vector2.DOWN
	clock=0
	_select(choice)
	show()

func leave()->void:
	editor.close()
	pending=false
	farm=null
	hide()

func _select(i:int)->void:
	if i<0 or i>=Wings.level(farm):return
	choice=i
	pending=false
	message=""
	var foods:=Meal.available(farm)
	vegetable="" if foods.is_empty() else foods.front()
	queue_redraw()

func _move(step:Vector2)->void:
	var j:=SPOTS.find(SPOTS[choice]+step)
	if j>=0 and j<Wings.level(farm):_select(j)
	else:_select(posmod(choice+(1 if step.x+step.y>0 else -1),Wings.level(farm)))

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
	match key:
		KEY_I:
			if not pending:editor.open_interior(farm,choice)
		KEY_ESCAPE,KEY_R:
			if pending:pending=false
			else:
				leave()
				returned.emit()
		KEY_ENTER,KEY_KP_ENTER,KEY_E:_use()
		_:
			if pending:return
			if key>=KEY_1 and key<=KEY_6:_select(key-KEY_1)
			elif key==KEY_Q and choice==1:
				var foods:=Meal.available(farm)
				if not foods.is_empty():
					vegetable=foods[(foods.find(vegetable)+1)%foods.size()]
					message=""
			elif key in [KEY_W,KEY_UP]:_move(Vector2.UP)
			elif key in [KEY_S,KEY_DOWN]:_move(Vector2.DOWN)
			elif key in [KEY_A,KEY_LEFT]:_move(Vector2.LEFT)
			elif key in [KEY_D,KEY_RIGHT]:_move(Vector2.RIGHT)
			elif key==KEY_TAB:_select((choice+1)%Wings.level(farm))
	queue_redraw()

func _gui_input(event:InputEvent)->void:
	if editor.visible or not visible or not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT:return
	accept_event()
	if Rect2(488,316,130,37).has_point(event.position):handle(KEY_I)
	elif Rect2(488,264,130,50).has_point(event.position):handle(KEY_ENTER)
	elif Rect2(493,4,134,38).has_point(event.position):handle(KEY_ESCAPE)
	elif not pending:
		for i in Wings.level(farm):
			if _room(i).has_point(event.position):_select(i)

func _process(delta:float)->void:
	if not visible or farm==null or editor.visible:return
	clock+=delta
	var dest:=_feet(choice)
	# Cross the completed front hall before turning toward the kitchen wing.
	var goal:=dest
	if dest.y<feet.y-0.1:goal=Vector2(dest.x,feet.y) if absf(dest.x-feet.x)>0.1 else dest
	elif dest.y>feet.y+0.1:goal=Vector2(feet.x,dest.y)
	walking=feet.distance_to(dest)>0.1
	facing=feet.direction_to(goal) if walking else Vector2.DOWN
	feet=feet.move_toward(goal,delta*404)
	queue_redraw()

func _rect(x:float,y:float,w:float,h:float,col:String)->void:
	draw_rect(Rect2(x,y,w,h),Color(col))

func _line(x:int,y:int,w:int,t:String,px:int,c:Color)->void:
	var font:=get_theme_default_font()
	while px>9 and font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
	draw_string(font,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_LEFT,w,px,c)

func _floor(i:int)->void:
	var r:=_room(i)
	var p:=r.position
	var x:=p.x
	var y:=p.y
	InteriorView.paint(self,farm,i,r,farm.interior.finish)
	var active:=i==choice
	if active:draw_rect(r.grow(-2),GOLD,false,3)
	_rect(x+6,y+80,110,20,"#ffdf95" if active else "#41291ee3")
	_line(int(x)+14,int(y)+94,96,"%d    %s"%[i+1,ROOMS[i]],12,INK if active else PALE)

func _draw()->void:
	if not visible or farm==null:return
	var tier:=Wings.level(farm)
	_rect(0,0,640,360,"#153934")
	_rect(0,39,640,224,["#80996c","#61925d","#b08a51","#bdcace"][farm._season_index()])
	for i in 6:
		if i<tier:continue
		var origin:=_room(i).position
		var tree:int=8 if i in [1,4] else 9+farm._season_index()
		Art.sprite(self,"courtyard",tree,Rect2(origin+Vector2(23,-1),Vector2(96,99)))
		if farm._season_index()!=3:
			Art.sprite(self,"courtyard",13,Rect2(origin+Vector2(110,60),Vector2(66,30)))
	Art.sprite(self,"courtyard",4,Rect2(5,183,41,47))
	Art.sprite(self,"courtyard",14,Rect2(593,101,45,64))
	for i in [3,4,5,1,0,2]:
		if i<tier:_floor(i)
	Actor.draw_actor(self,feet.round(),facing,walking,clock*17.0)
	_line(32,26,246,"우리 집   /   "+Wings.NAMES[tier-1],17,PALE)
	_line(289,25,208,"제 %d년   ·   방과 마루 %d칸"%[1+(farm.day-1)/112,tier],12,GOLD)
	_line(507,25,116,"Esc  돌아가기",12,PALE)
	_line(32,288,429,"%s   /   %s"%[ROOMS[choice],_service()],16,GOLD)
	_line(32,311,448,message if message!="" else _description(),13,PALE)
	_rect(490,277,120,34,"#ffda86" if pending else "#356b54")
	_line(503,299,97,"Enter  확인" if pending else ("E  이용하기" if _reason().is_empty() else "현재 상태"),13,INK if pending else PALE)
	var hint:="숫자나 방향키로 이동   ·   E 이용"
	if choice==1:hint+="   ·   Q 채소 바꾸기"
	elif tier>=4:hint+="   ·   솥밥과 찜질, 차는 하루에 하나만 골라요."
	_line(32,342,450,"Enter로 결정하고 Esc로 취소합니다." if pending else hint,12,Color("#bfddc5"))
	if not pending:
		_rect(490,317,120,33,"#ffda86")
		_line(504,339,96,"I   집 꾸미기",13,INK)
