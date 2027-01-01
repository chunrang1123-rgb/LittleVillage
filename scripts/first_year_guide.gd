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
	["텃밭","내 손으로 심기","작물 앞 Space로 직접 돌보거나 E로 바로 일해요."],
	["살림","가계 꾸리기","마당에서 Home을 누르면 매달 28일 밤에 내는 생활비를 확인해요."],
	["농지","산자락 농장","서쪽 벌판에서 F10으로 땅을 보러 가요. 첫 파종에 쓸 돈도 챙겨요."],
	["시설","비닐하우스와 온실","작물을 끝까지 길러 수확한 경험이 쌓이면 U로 시설을 넓혀요."],
	["장터","내가 고르는 판로","수확한 작물을 직접 팔거나 산지에서 바로 출하할 수 있어요."]]
var host:Node
var selected:=0
var page:=0
var dish:=""
var note:=""
var confirm:=false
var offer_id:=0
var celebrating:=false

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
	celebrating=false
	note=""
	confirm=false
	if page==3:offer_id=0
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
	if page==3:
		if offer_id==1 and f.neighborhood.feast>0:
			celebrating=true
			return
		if confirm:
			note=f.neighborhood.act(f,offer_id)
			celebrating=offer_id==1 and f.neighborhood.feast>0
			confirm=false
		else:
			note=f.neighborhood.reason(f,offer_id)
			confirm=note.is_empty()
		return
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
	if celebrating:
		if k in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_F1]:
			celebrating=false
			note=""
		return
	if k==KEY_F1:hide()
	elif k==KEY_ESCAPE:
		if confirm:confirm=false
		else:hide()
	elif confirm:
		if k in [KEY_ENTER,KEY_KP_ENTER]:_decide()
	elif k==KEY_TAB:_tab((page+1)%4)
	elif k==KEY_G:_tab(3)
	elif k==KEY_M:_tab(0 if page==2 else 2)
	elif k==KEY_O:
		hide()
		host._open_skills()
	elif page==3:
		if k in [KEY_ENTER,KEY_KP_ENTER]:_decide()
		elif k>=KEY_1 and k<=KEY_5:
			offer_id=k-KEY_1
			_decide()
		elif k in [KEY_UP,KEY_DOWN]:
			offer_id=posmod(offer_id+(1 if k==KEY_DOWN else -1),5)
			note=""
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
	if celebrating:_input_key(KEY_ESCAPE)
	elif Rect2(541,24,63,35).has_point(p):_input_key(KEY_ESCAPE)
	elif confirm and page==3:
		if Rect2(476,266,106,28).has_point(p):_decide()
		elif Rect2(352,266,112,28).has_point(p):confirm=false
	elif confirm:
		if Rect2(437,257,154,35).has_point(p):_decide()
		elif Rect2(301,257,131,35).has_point(p):confirm=false
	elif Rect2(220,24,320,35).has_point(p):_tab(floori((p.x-220)/80))
	elif page==3:
		if Rect2(356,101,226,165).has_point(p):_input_key(KEY_1+floori((p.y-101)/33))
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
	if celebrating:
		_feast(f)
		return
	box(Rect2(31,23,578,317),Color("#182626ab"),14)
	box(Rect2(31,19,578,317),Color("#153f37"),14)
	line_at(49,48,165,"솔내 생활 수첩   /   %d년 차"%(1+(f.day-1)/112),15,PALE)
	for i in 4:_button(220+i*80,29,75,["진로","성장 길잡이","집밥  M","이웃  G"][i],page==i)
	line_at(549,47,51,"Esc  닫기",11,SOFT)
	match page:
		0:_paths(f)
		1:_road(f)
		2:_table(f)
		3:_neighbors(f)
	var hints:String=["1~4 분야   ↑↓ 이동   ←→ 세부 일   O 능력치   Tab 다음 쪽   M 집밥","마당 F4  일손 배정   ·   마을 F4  이장 회의   ·   Tab 다음 쪽","←→ 채소 고르기    Enter 밥상 차리기    M 진로로 돌아가기","1~5 선택    ↑↓ 이동    Enter 확인    ·    같은 주 나눔 꾸러미는 한 가지만"][page]
	var hint:String=note if note!="" else hints
	if confirm:
		hint=("달걀 1개와 %s 1개로 차릴까요?"%f.CROPS[dish].label if page==2 else "%s 선택 후 28일 동안 유지됩니다. 결정할까요?"%Paths.JOBS[selected])
		if page==3:hint=["기력 10과 2시간 30분을 들여 이웃을 도울까요?","세 시간 동안 온 마을이 모이는 잔치를 열까요?","이번 주에는 당근 씨앗을 받을까요?","이번 주에는 사료를 받을까요?","이번 주에는 주먹밥을 받을까요?"][offer_id]
		if page==3:
			_button(352,267,112,"Esc  취소")
			_button(476,267,106,"Enter  확인",true)
		else:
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
		var active:bool=[true,true,f.enterprise.tier>0,f.enterprise.tier>1,f.enterprise.cycles>0][i]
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

func _neighbors(f)->void:
	var n=f.neighborhood
	var r:int=n.rank()
	var earned:=mini(n.score(),n.GOAL)
	var got:Array=n.conditions(f)
	box(Rect2(47,66,546,231),PAPER)
	box(Rect2(56,75,281,55),Color("#ead7aa"))
	line_at(66,94,258,"%s   ·   신뢰 %d / %d   ·   지지 호감 +%d"%[n.RANKS[r],n.score(),n.GOAL,2*r],13,INK)
	box(Rect2(66,102,260,6),Color("#cfba8c"),3)
	if earned>0:box(Rect2(66,102,maxi(2,260*earned/n.GOAL),6),ACTIVE,3)
	var today:bool=n.worked==f.day
	var count:int=n.actions if n.last==f.day else 0
	var line:="오늘 내 일 완료" if today else "오늘 일 %d/3회"%count
	if n.count(f.day,false)>=4:line="이번 주 내 일 완료"
	line_at(66,123,260,"내 일 %d/4일   ·   이웃 %d/2일   ·   %s"%[n.count(f.day,false),n.count(f.day,true),line],11,INK)
	line_at(63,149,272,"내 일   같은 일 세 번 또는 두 종류의 일을 해요.",12,ACTIVE)
	line_at(63,166,272,"이웃   알바·의뢰·큰밭 납품·봉사·품앗이 중 하나",12,ACTIVE)
	line_at(63,183,272,"각각 하루 +1  ·  7일마다 갱신  ·  쉬어도 유지",11,INK)
	line_at(63,208,269,"솔내 잔칫날   ·   "+("함께한 날 "+f.Council.stamp(n.feast) if n.feast else "네 가지를 이루면 열려요"),13,INK)
	var rows:=["신뢰 %d / %d"%[n.score(),n.GOAL],"이웃 일손 %d / %d일"%[n.help,n.SHARES],"한 분야 달인 달성","일터 인수, 이장 당선, 4단계 집 중 하나"]
	for i in 4:
		line_at(66,227+i*18,260,("완료   " if got[i] else "준비   ")+rows[i],12,ACTIVE if got[i] else INK)
	line_at(354,90,231,f.Council.stamp(f.day)+"   /   "+("잔치 뒤의 나눔" if n.feast else "오늘 할 수 있는 일"),13,INK)
	var buttons:=["1   "+n.task(f.day),"2   잔칫날 다시 보기" if n.feast else "2   솔내 잔치 열기    ·    3시간"]
	for j in 3:buttons.append("%d   나눔 꾸러미   ·   %s ×%d"%[j+3,n.NAMES[j],2 if n.feast else 1])
	for j in 5:
		var ok:bool=(j==1 and n.feast>0) or n.reason(f,j).is_empty()
		var on:bool=offer_id==j
		box(Rect2(353,101+33*j,229,28),GOLD if on else (ACTIVE if ok else Color("#e6d8b6")))
		line_at(362,120+33*j,212,buttons[j],12,INK if on or not ok else PALE)
	if not confirm:line_at(354,282,230,"품앗이   07~16시  ·  기력 10  ·  150분",11,INK)

func _feast(f)->void:
	var n=f.neighborhood
	box(Rect2(37,23,566,314),Color("#153f37"),14)
	box(Rect2(50,35,540,287),PAPER,9)
	box(Rect2(61,46,518,132),Color("#354c51"),6)
	box(Rect2(61,133,518,45),Color("#866041"),3)
	for i in 13:
		var x:=77+i*40
		var y:=54+int(11*sin(PI*i/12.0))
		draw_line(Vector2(x-16,y-1),Vector2(x+24,y+1),Color("#f4d7a0"),1.5)
		box(Rect2(x,y,10,12),[GOLD,Color("#f87953"),Color("#a9d4ad")][i%3],4)
	Art.sprite(self,"homesteads",mini(2,f.improvements.home(f)-1),Rect2(210,65,220,80))
	for i in 8:
		var x:=77+i*49+(93 if i>=4 else 0)
		Art.sprite(self,"neighbors",[1,5,4,12,10,8,13,6][i],Rect2(x,90,45,72))
	Art.sprite(self,"bapsang",5,Rect2(267,119,107,58))
	Art.sprite(self,"bapsang",7,Rect2(369,129,56,47))
	Art.sprite(self,"bapsang",6,Rect2(214,129,62,47))
	line_at(72,203,495,"솔내 잔칫날     /     "+f.Council.stamp(n.feast),17,INK)
	line_at(72,226,500,"“처음 오던 날, 그 작은 호미 한 자루 들고 서 있던 게 엊그제 같은데.”",13,INK)
	line_at(72,246,500,"순덕 어르신이 비워 둔 자리를 톡톡 두드린다. “자, 우리 식구 다 모였네.”",13,INK)
	line_at(72,272,500,"솔내의 어른  ·  이제 이웃들이 나눔 꾸러미를 두 배로 챙겨 줍니다.",12,ACTIVE)
	line_at(72,300,311,"내일도 아침 여섯 시에 하루가 시작돼요.",12,INK)
	_button(423,281,144,"Enter   마을로 돌아가기",true)
