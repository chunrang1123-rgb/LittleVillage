extends Control
## Farm journal. Waypoints, seasonal specialization and voluntary meals.
const Art = preload("res://scripts/minhwa_art.gd")
const Career = preload("res://scripts/career.gd")
const Paths = preload("res://scripts/pathways.gd")
const Meal = preload("res://scripts/table_meal.gd")
const INK:=Color("#203e35")
const PALE:=Color("#fff4d6")
const GOLD:=Color("#ffd17c")
const PAPER:=Color("#f7ebc9")
const SOFT:=Color("#aac8b0")
const ACTIVE:=Color("#296b55")
const ICON:=[2,4,0,1,5,5,3,4]
const TIPS:=[
	["대문 남쪽 나무밭에서 E로 묘목을 심어요.","자란 나무를 베어 축사에 쓸 목재를 모아요."],
	["북쪽 뒷산에서 야생동물의 움직임을 살펴요.","함께 자란 자녀와 사냥을 떠날 수도 있어요."],
	["우물에서 E로 물을 뜨고 텃밭에 심고 물을 줘요.","첫 수확을 마치면 F3으로 밭을 넓혀 봐요."],
	["닭장 앞에서 E로 사료를 주고 달걀을 모아요.","달걀은 집밥에 쓰거나 마트에 팔 수 있어요."],
	["물가에서 F5로 낚싯대를 던지고 입질을 기다려요.","F8 어탁 수첩에서 낚은 고기를 다시 봐요."],
	["남쪽 계곡 물가에서 V로 잠수해 보세요.","공기가 남았을 때 돌아와 물빛 조가비를 챙겨요."],
	["연못 위 광산에 E로 들어가 광맥을 찾아요.","모은 광물은 마을 철물점에서 도구를 고칠 때 써요."],
	["광산에서 적과 싸워 보세요. 깊이마다 적이 달라요.","성인이 된 자녀와 함께하면 서로를 지켜 줄 수 있어요."]]
const GROW:=[
	["첫해","내 생활 찾기","산과 땅, 물과 동굴을 자유롭게 다녀요. 마을 일터에서 품삯도 벌어요."],
	["2년 차","주특기 하나","진로에서 C로 선택해요. 한 철 뒤에 바꿔도 일한 날은 남아요."],
	["3년 차","큰밭과 내 가게","각 일터에서 8번씩 도와요. 큰밭 105,000원 · 가게 120,000원"],
	["5년 차","판로 넓히기","큰밭 2단계와 가게 진열 8칸. 직원을 더 고용하고 계약 납품도 해요."],
	["10년 차","마을의 내일","최대 192포기와 18칸 진열대. 이장이 되면 마을 F4에서 산업을 정해요."]]
var host:Node
var selected:=0
var page:=0
var dish:=""
var note:=""
var confirm:=false

func setup(world:Node)->void:
	host=world
	size=Vector2(640,360)
	mouse_filter=Control.MOUSE_FILTER_STOP
	hide()

func browse()->void:
	selected=maxi(0,Paths.IDS.find(host.state.pathways.focus))
	_tab(0)
	show()

func _tab(index:int)->void:
	page=index
	note=""
	confirm=false
	if page==2:
		var food:=Meal.available(host.state)
		dish="" if food.is_empty() else food.front()
	queue_redraw()

func bookmark()->void:
	var f=host.state
	var well:bool=f.frontier and f.fields.water==0
	var points:=[host._ranch_marker(8),host.EXITS.backmountain,host._ranch_marker(39) if well else host._ranch_marker(0),host._ranch_marker(12),host.FISHING_SPOT,host.EXITS.creek,host.MINE_GATE,host.MINE_GATE]
	var names:=["나무밭","뒷산","우물" if well else "텃밭","닭장","연못","계곡","광산","광산"]
	hide()
	host._set_pin(points[selected],names[selected])

func _decide()->void:
	var f=host.state
	var id:String=Paths.IDS[selected]
	if page==2:
		if not host.Courtyard.BASE_YARD.has_point(host.player):note="집 울타리 안으로 들어와서 밥상을 차려요."
		elif confirm:
			note=Meal.eat(f,dish)
			confirm=false
			return
		else:note=Meal.reason(f,dish)
	elif page==0:
		if confirm and f.pathways.choose(f,id):
			note="이번 철 주특기는 %s입니다. 다른 일도 계속할 수 있어요."%Paths.JOBS[selected]
			confirm=false
			return
		note=f.pathways.reason(f,id)
	confirm=note.is_empty()

func _input_key(k:int)->void:
	if k==KEY_F1:hide()
	elif k==KEY_ESCAPE:
		if confirm:confirm=false
		else:hide()
	elif confirm:
		if k in [KEY_ENTER,KEY_KP_ENTER]:_decide()
	elif k==KEY_TAB:_tab((page+1)%3)
	elif k==KEY_M:_tab(0 if page==2 else 2)
	elif k==KEY_O:
		hide()
		host._open_skills()
	elif page==0:
		note=""
		if k>=KEY_1 and k<=KEY_4:selected=(k-KEY_1)*2
		elif k==KEY_LEFT or k==KEY_RIGHT:selected=selected^1
		elif k==KEY_UP:selected=posmod(selected-2,8)
		elif k==KEY_DOWN:selected=(selected+2)%8
		elif k==KEY_C:_decide()
		elif k in [KEY_ENTER,KEY_KP_ENTER]:bookmark()
	elif page==2:
		if k in [KEY_LEFT,KEY_RIGHT]:
			var foods:=Meal.available(host.state)
			if not foods.is_empty():dish=foods[posmod(foods.find(dish)+(1 if k==KEY_RIGHT else -1),foods.size())]
			note=""
		elif k in [KEY_ENTER,KEY_KP_ENTER]:_decide()

func _click(p:Vector2)->void:
	if Rect2(541,24,63,35).has_point(p):_input_key(KEY_ESCAPE)
	elif confirm:
		if Rect2(437,257,154,35).has_point(p):_decide()
		elif Rect2(301,257,131,35).has_point(p):confirm=false
	elif Rect2(258,24,279,35).has_point(p):_tab(floori((p.x-258)/93))
	elif page==0:
		if Rect2(47,78,185,208).has_point(p):_input_key(KEY_1+floori((p.y-78)/52))
		elif Rect2(257,86,325,37).has_point(p):
			selected=(selected & ~1)+int(p.x>419)
			note=""
		elif Rect2(437,257,154,35).has_point(p):_decide()
		elif Rect2(257,257,172,35).has_point(p):bookmark()
	elif page==2:
		if Rect2(435,257,155,35).has_point(p):_decide()
		elif Rect2(225,104,355,55).has_point(p):_input_key(KEY_LEFT if p.x<402 else KEY_RIGHT)

func handle(event:InputEvent)->void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:_click(get_local_mouse_position())
	elif event is InputEventKey and event.pressed and not event.echo:
		_input_key(event.physical_keycode if event.physical_keycode!=0 else event.keycode)
	queue_redraw()
func box(r:Rect2,c:Color,radius:=6)->void:
	var style:=StyleBoxFlat.new()
	style.set_corner_radius_all(radius)
	style.bg_color=c
	draw_style_box(style,r)

func line_at(x:int,y:int,w:int,t:String,px:int,c:Color)->void:
	var font:=get_theme_default_font()
	while px>9 and font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
	draw_string(font,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_LEFT,w,px,c)


func _button(x:int,y:int,w:int,label:String,on:bool=false)->void:
	box(Rect2(x,y,w,27),GOLD if on else ACTIVE,6)
	line_at(x+11,y+18,w-18,label,12,INK if on else PALE)

func _draw()->void:
	if not visible:return
	var f=host.state
	box(Rect2(0,0,640,360),Color("#0c211f85"),0)
	box(Rect2(31,23,578,317),Color("#182626ab"),14)
	box(Rect2(31,19,578,317),Color("#153f37"),14)
	line_at(49,48,196,"솔내 생활 수첩   /   %d년 차"%(1+(f.day-1)/112),15,PALE)
	for i in 3:_button(258+i*93,29,86,["진로","성장 길잡이","집밥  M"][i],page==i)
	line_at(549,47,51,"Esc  닫기",11,SOFT)
	match page:
		0:_paths(f)
		1:_road(f)
		2:_table(f)
	var hints:String=["1~4 분야   ↑↓ 이동   ←→ 세부 일   O 능력치   Tab 다음 쪽   M 집밥","마당 F4  일손 배정   ·   마을 F4  이장 회의   ·   Tab 다음 쪽","←→ 채소 고르기    Enter 밥상 차리기    M 진로로 돌아가기"][page]
	var hint:String=note if note!="" else hints
	if confirm:
		hint=("달걀 1개와 %s 1개로 차릴까요?"%f.CROPS[dish].label if page==2 else "%s 선택 후 28일 동안 유지됩니다. 결정할까요?"%Paths.JOBS[selected])
		box(Rect2(254,254,332,40),PAPER)
		_button(303,260,126,"Esc  취소")
		_button(439,260,139,"Enter  확인",true)
	line_at(51,319,541,hint,12,GOLD if confirm or note!="" else PALE)

func _paths(f)->void:
	var p=f.pathways
	line_at(50,72,185,"체험한 분야   %d / 4"%p.breadth(),11,SOFT)
	for i in 4:
		var y:=78+52*i
		var on:=selected/2==i
		box(Rect2(47,y,185,47),GOLD if on else Color("#215346"))
		var c:=INK if on else PALE
		var index:int=ICON[selected if on else 2*i]
		Art.sprite(self,Career.ART[index][0],Career.ART[index][1],Rect2(54,y+7,32,32))
		line_at(93,y+18,71,"%d   %s"%[i+1,Paths.NAMES[i]],13,c)
		line_at(93,y+36,134,Paths.JOBS[2*i]+"  ·  "+Paths.JOBS[2*i+1],11,c)
		var stage:="주특기" if p.domain()==Paths.DOMAINS[i] else ("체험" if p.sampled(2*i) or p.sampled(2*i+1) else "첫걸음")
		line_at(179,y+18,52,stage,10,c if on else SOFT)
	box(Rect2(243,67,350,230),PAPER,9)
	for k in 2:
		var i:=(selected & ~1)+k
		_button(257+165*k,82,157,Paths.JOBS[i]+("   ·  체험함" if p.sampled(i) else ""),i==selected)
	line_at(258,130,319,TIPS[selected][0],12,INK)
	line_at(258,149,319,TIPS[selected][1],12,INK)
	var id:String=Paths.IDS[selected]
	var rank:int=p.level(selected)
	var effect:String="기력 절약" if rank==1 else "기력 절약   ·   생산량 +%d"%(rank-1)
	match id:
		"hunt","dungeon":effect="공격력 +%d"%rank
		"water":effect="입질 대응 시간 +%.2f초"%(0.15*rank)
		"dive":effect="잠수 공기 +%d초"%(2*rank)
	var status:String="적용 중" if id==p.focus else "선택하면"
	line_at(258,177,319,"%s    %d단계   /   %s"%[status,rank,effect],12,ACTIVE)
	box(Rect2(258,186,320,6),Color("#d9cda9"))
	if p.days[selected]>0:box(Rect2(258,186,320*float(p.days[selected])/42,6),ACTIVE)
	box(Rect2(364,184,2,10),INK,0)
	line_at(258,211,320,"전문 활동 %d일   ·   14일과 42일에 성장해요."%p.days[selected],11,INK)
	var msg:String=p.reason(f,id)
	if msg.is_empty():msg="주특기로 직접 일한 날마다 하루씩 쌓여요."
	line_at(258,238,322,msg,11,ACTIVE)
	_button(257,260,171,"Enter   길 안내")
	_button(439,260,139,"C   주특기 선택",p.reason(f,id).is_empty())

func _road(f)->void:
	box(Rect2(47,66,546,231),PAPER)
	for i in 5:
		var y:=71+i*45
		var active:bool=f.day>=[1,113,225,449,1009][i]
		box(Rect2(57,y+3,74,35),ACTIVE if active else Color("#e3d5b0"))
		line_at(68,y+25,61,GROW[i][0],13,PALE if active else INK)
		line_at(145,y+15,426,GROW[i][1],13,ACTIVE)
		line_at(145,y+33,435,GROW[i][2],11,INK)

func _table(f)->void:
	box(Rect2(47,67,546,230),PAPER)
	line_at(62,94,500,"마당에서 차리는 한 끼    /    하루 한 번",15,INK)
	box(Rect2(61,105,150,52),Color("#ead7aa"))
	Art.sprite(self,"supplies",5,Rect2(69,114,34,34))
	line_at(107,136,100,"달걀  %d개"%f.item_count("egg"),13,INK)
	box(Rect2(225,105,352,52),Color("#ead7aa"))
	line_at(238,136,22,"◀",14,INK)
	line_at(545,136,22,"▶",14,INK)
	var label:String="채소를 수확해 보세요" if dish=="" else "%s  %d개"%[f.CROPS[dish].label,f.item_count(dish)]
	if dish!="":
		var b:=Rect2(273,112,38,38)
		if dish=="onion":host.book.Onion.icon(self,dish,b)
		else:Art.sprite(self,"crops",host.book.CROP_ART.find(dish),b)
	line_at(320,136,220,label,14,INK)
	line_at(62,182,512,"달걀 1개 + 채소 1개     /     기력 +32    체력 +8    마나 +6",13,ACTIVE)
	var text:="채소를 조금 남겨 두면 장에 다녀와서 금방 한 끼를 차릴 수 있어요."
	if f.family.spouse>=0:text="“내가 달걀 부칠게. 밭에서 뭐 좀 따다 줄래?”"
	if not f.family.children.is_empty():text="“오늘은 우리 밭에서 딴 걸로 같이 먹자.”"
	if f.table_day==f.day:text="오늘은 밥상을 치웠어요. 내일 또 함께해요."
	line_at(62,210,510,text,12,INK)
	line_at(62,237,510,f.household.summary(),11,ACTIVE)
	if not confirm:line_at(62,278,350,"재료는 차리기로 결정할 때만 씁니다.",11,INK)
	_button(438,260,139,"Enter  밥상 차리기",f.table_day!=f.day)
