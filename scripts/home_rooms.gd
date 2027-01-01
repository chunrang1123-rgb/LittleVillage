extends Control
## A guided walk around a single floor. Selection changes are cosmetic;
## a second explicit action settles a meal, bath or tea service.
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
const SCENES:=[
	[["interiors",0,8,10,52,65],["porch_objects",3,127,35,41,43]],
	[["interiors",3,14,6,69,52],["interiors",1,126,28,43,48]],
	[["interiors",13,125,12,46,56],["homesteads",3,13,48,61,30]],
	[["interiors",6,5,10,66,61],["interiors",5,123,25,48,51]],
	[["interiors",13,6,9,58,58],["interiors",0,122,21,47,48]],
	[["porch_objects",1,117,28,52,45],["porch_objects",3,8,17,50,48]]
]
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
	hide()

func _room(i:int)->Rect2:
	return Rect2(Vector2(47,48)+SPOTS[i]*Vector2(182,105),Vector2(182,104))

func _feet(i:int)->Vector2:
	return _room(i).position+Vector2(94,78)

func visit(f)->void:
	farm=f
	choice=Wings.level(f)-1
	feet=_feet(0)+Vector2(0,14)
	facing=Vector2.DOWN
	clock=0
	_select(choice)
	show()

func leave()->void:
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

func _description()->String:
	var why:=_reason()
	if why!="":return why
	var amount:Vector3i=RECOVER[choice]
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
	var gain:Vector3i=RECOVER[choice]
	farm.vitals.recover(gain.x,gain.y,gain.z)
	farm.improvements.room_day=farm.day
	message=["김이 모락모락 나는 감자 솥밥을 먹었어요.","구들장에 등을 대니 뻐근하던 몸이 부드럽게 풀려요.","산바람을 맞으며 따뜻한 차를 마셨어요."][choice-3]

func handle(key:int)->void:
	match key:
		KEY_ESCAPE,KEY_R:
			if pending:pending=false
			else:leave()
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
	if not visible or not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT:return
	accept_event()
	if Rect2(488,264,130,50).has_point(event.position):handle(KEY_ENTER)
	elif Rect2(493,4,134,38).has_point(event.position):handle(KEY_ESCAPE)
	elif not pending:
		for i in Wings.level(farm):
			if _room(i).has_point(event.position):_select(i)

func _process(delta:float)->void:
	if not visible or farm==null:return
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
	_rect(x,y,182,104,"#5d382a")
	var dark:=i in [1,3]
	for row in 8:
		var tone:String=["#cc8f57","#d9a062","#d59c60"][(i+row)%3]
		if dark:tone=["#b8794a","#c48453","#be7946"][row%3]
		_rect(x+5,y+30+9*row,172,8,tone)
		for col in 2:_rect(x+24+col*74+(row%3)*12,y+30+9*row,1,8,"#9f6742")
	_rect(x+5,y+4,172,30,"#ffe6af")
	for c in 3:
		var wx:=x+9+56*c
		_rect(wx,y+5,51,26,"#6b4027")
		if i==5:
			Art.sprite(self,"courtyard",9+farm._season_index(),Rect2(wx+1,y+5,49,25),Color.WHITE,false)
		else:
			_rect(wx+2,y+7,47,22,"#ffe7a5" if farm.minute_of_day<1050 else "#ffb854")
			for j in 7:_rect(wx+7+6*j,y+7,1,22,"#be8d5c")
			for j in 2:_rect(wx+2,y+14+7*j,47,1,"#ba8a5b")
	_rect(x+4,y+34,174,4,"#865132")
	for j in 2:
		_rect(x+1+175*j,y,5,102,"#603723")
		_rect(x+2+175*j,y+2,2,96,"#b77c44")
	if i in [0,4]:
		_rect(x+65,y+48,62,33,"#774833")
		_rect(x+65,y+46,62,32,"#c15b43" if i==0 else "#60867e")
		draw_rect(Rect2(x+68,y+49,56,26),Color("#f9e8b0"),false,1.0)
		_rect(x+72,y+52,46,6,"#ffecc3")
	for row in SCENES[i]:
		Art.sprite(self,row[0],row[1],Rect2(p+Vector2(row[2],row[3]),Vector2(row[4],row[5])))
	if i==3:
		for j in 3:
			var a:=fposmod(clock*0.63+float(j)/3,1)
			draw_circle(p+Vector2(39+3*sin(clock*4+j),27-a*22),3+a*3,Color(1,1,1,0.6*(1-a)))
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
	_line(32,288,429,"%s   /   %s"%[ROOMS[choice],ACTIONS[choice]],16,GOLD)
	_line(32,311,448,message if message!="" else _description(),13,PALE)
	_rect(490,277,120,34,"#ffda86" if pending else "#356b54")
	_line(503,299,97,"Enter  확인" if pending else ("E  이용하기" if _reason().is_empty() else "현재 상태"),13,INK if pending else PALE)
	var hint:="숫자나 방향키로 이동   ·   E 이용"
	if choice==1:hint+="   ·   Q 채소 바꾸기"
	elif tier>=4:hint+="   ·   솥밥과 찜질, 차는 하루에 하나만 골라요."
	_line(32,342,572,"Enter로 결정하고 Esc로 취소합니다." if pending else hint,12,Color("#bfddc5"))
