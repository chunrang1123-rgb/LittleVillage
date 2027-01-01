extends Control
## F4 on the farm. Hiring has a separate confirmation, never saved to disk.
const Art:=preload("res://scripts/minhwa_art.gd")
const INK:=Color("#183f35")
const LEAF:=Color("#2d684d")
const GOLD:=Color("#ffdc8a")
const PAPER:=Color("#f8edd3")
const IVORY:=Color("#fff9e9")
const RIM:=Color("#ccb892")
const MUTED:=Color("#735b44")
const RUST:=Color("#9a522d")
const CLOSE:=Rect2(530,23,74,25)
const KIN:=Rect2(179,69,113,28)
const HIRE:=Rect2(327,86,129,29)
const SOW:=Rect2(327,148,268,29)
const KEEP:=Rect2(464,86,132,29)

var host:Node
var confirming:=false
var notice:=""
var _hover:=Vector2(-1,-1)
var _font:=SystemFont.new()

func setup(world:Node)->void:
	host=world
	size=Vector2(640,360)
	mouse_filter=Control.MOUSE_FILTER_STOP
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	_font.allow_system_fallback=true
	hide()

func open_board()->void:
	confirming=false
	notice=""
	_hover=Vector2(-1,-1)
	show()
	queue_redraw()

func _job(i:int)->Rect2:
	return Rect2(327+137*(i%2),186+31*floori(i/2.0),132,26)

func _child(i:int)->Rect2:
	return Rect2(204,142+47*i,88,26)

func _click(p:Vector2)->int:
	if CLOSE.has_point(p):return KEY_F4
	if KIN.has_point(p):return KEY_1
	if HIRE.has_point(p):return KEY_ENTER if confirming else KEY_2
	if SOW.has_point(p):return KEY_0
	if KEEP.has_point(p):return KEY_3
	for i in 4:
		if _job(i).has_point(p):return KEY_4+i
	for i in 2:
		if _child(i).has_point(p):return KEY_8+i
	return 0

func handle(event:InputEvent)->void:
	if not visible:return
	var k:=0
	if event is InputEventMouseMotion:
		_hover=get_local_mouse_position()
		queue_redraw()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		k=_click(get_local_mouse_position())
	elif event is InputEventKey and event.pressed and not event.echo:
		k=event.physical_keycode if event.physical_keycode!=0 else event.keycode
	else:return
	var f=host.state
	var h=f.household
	if confirming:
		confirming=false
		if k in [KEY_ENTER,KEY_KP_ENTER]:
			h.hired=true
			notice="내일 아침부터 일손을 불러요. 2를 누르면 언제든 그만둘 수 있어요."
		else:
			notice="고용을 취소했어요."
			if k==KEY_F4:hide()
	elif k in [KEY_ESCAPE,KEY_F4]:hide()
	elif k==KEY_0:notice=h.toggle_seed(f)
	elif k==KEY_1:notice=h.set_family(f,not h.family_on)
	elif k==KEY_2:
		if h.hired:
			h.hired=false
			notice="내일부터는 일손을 부르지 않아요."
		else:
			confirming=true
			notice="월말 정산 · 하루 최대 %d원. Enter로 고용, Esc로 취소해요."%(h.WAGE*h.LIMIT)
	elif k==KEY_3:
		h.reserve=h.RESERVES[(h.RESERVES.find(h.reserve)+1)%h.RESERVES.size()]
		notice="품삯을 내고도 %d원이 남을 때만 일을 맡겨요."%h.reserve
	elif k>=KEY_4 and k<=KEY_7:
		h.toggle_task(k-KEY_4)
		notice="내일부터 선택한 일만 맡겨요." if h.tasks or h.sow!="" else "맡길 일이 없어요. 일손을 부르지 않아요."
	elif k in [KEY_8,KEY_9]:
		var i:=k-KEY_8
		if i>=f.family.children.size():return
		if f.party.adult(f,i) and h.busy(f,i):
			notice=h.plan_hunt(f,i)
		else:notice=f.party.choose(f,-1 if f.party.member==i else i)
	queue_redraw()

func _box(r:Rect2,c:Color,border:Color,radius:=7)->void:
	var s:=StyleBoxFlat.new()
	s.set_corner_radius_all(radius)
	s.bg_color=c
	s.border_color=border
	s.set_border_width_all(1)
	draw_style_box(s,r)

func _line(x:int,y:int,w:int,s:String,px:=12,c:=INK,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	while px>9 and _font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
	draw_string(_font,Vector2(x,y),s,align,w,px,c)

func _button(r:Rect2,label:String,on:=false,enabled:=true,warn:=false)->void:
	var color:=RUST if warn else LEAF if on else PAPER if enabled else Color("#e6dcc6")
	if enabled and r.has_point(_hover):color=color.lightened(0.14) if on or warn else color.darkened(0.08)
	_box(r,color,INK if on or warn else RIM,5)
	_line(int(r.position.x)+3,int(r.get_center().y)+4,int(r.size.x)-6,label,12,IVORY if on or warn else INK if enabled else MUTED,HORIZONTAL_ALIGNMENT_CENTER)

func _family(f,h)->void:
	var kin=f.family
	_box(Rect2(32,61,273,199),IVORY,RIM)
	_line(44,88,133,"우리 집 일손",15)
	_button(KIN,"1  가족 도움 켜짐" if h.family_on else "1  가족 도움 꺼짐",h.family_on,kin.spouse>=0)
	if kin.spouse<0:
		Art.sprite(self,"yeon_days",2,Rect2(46,105,112,81),Color.WHITE,false)
		_line(168,126,125,"혼자서도 괜찮아요.",13)
		_line(168,149,125,"일손을 부르면 바쁜")
		_line(168,168,125,"아침을 나눌 수 있어요.")
		_line(45,209,249,"혼례를 올리면 배우자가 두 가지 일을,")
		_line(45,228,249,"생후 28일부터는 아이도 가벼운 일 하나를")
		_line(45,247,249,"도와줘요. 성인이 되면 함께 사냥도 해요.")
		return
	var spouse:Dictionary=kin.PEOPLE[kin.spouse]
	Art.sprite(self,"yeon_portraits",kin.spouse,Rect2(44,96,36,36))
	_line(86,113,202,"%s  ·  하루 두 가지 일"%spouse.name)
	_line(86,129,202,"가족이 일한 날은 F2 일손을 쉬어요.",10,MUTED)
	for i in 2:
		var y:=143+i*47
		if i>=kin.children.size():
			_line(45,y+17,244,["생후 28일부터 물이나 달걀을 날라요.","336일이 지나면 성인으로 자라요."][i],12,MUTED)
			continue
		var kid:Dictionary=kin.children[i]
		var age:int=f.day-kid.born
		var adult:bool=f.party.adult(f,i)
		var active:bool=f.party.member==i
		if age<kin.TODDLER:Art.sprite(self,"yeon_home",1,Rect2(43,y-5,38,38))
		elif age>=kin.APPRENTICE:Art.sprite(self,"neighbors",f.party.HIKERS[i],Rect2(43,y-5,38,38))
		else:Art.sprite(self,"yeon_folk",6+i,Rect2(43,y-5,38,38))
		var stage:String=kin.child_stage(f,i)
		_line(84,y+6,119,"%s · %s · %d일"%[kid.name,stage,age])
		var note:String="%d일 뒤 일손"%(kin.OLDER-age) if age<kin.OLDER else "물·달걀 중 한 가지"
		if adult:
			note="사냥 Lv.%d · %d승"%[f.party.level(i),f.party.xp(i)]
			if active:note+=" · 공격 +%d"%f.party.preview_hit(f)
		_line(84,y+23,118,note,11,MUTED)
		if adult:
			_button(_child(i),"%d  "%(8+i)+("동행 중" if active else "예약 취소" if h.tomorrow==i else "내일 동행" if h.busy(f,i) else "함께 사냥"),active or h.tomorrow==i)
		else:_line(208,y+17,84,"동행까지 %d일"%(f.party.ADULT-age),10,MUTED)
	_line(45,247,247,"성인 일손 2회(쌀 +1회) 또는 사냥 동행",11,RUST)

func _draw()->void:
	if not visible or not is_instance_valid(host):return
	var f=host.state
	var h=f.household
	draw_rect(Rect2(0,0,640,360),Color("#11241eb3"))
	_box(Rect2(18,11,604,338),PAPER,RIM,13)
	_box(Rect2(23,16,594,39),INK,INK,10)
	_line(38,42,140,"아침 일손",18,IVORY)
	_line(136,41,210,"아침 6시부터 차례로 돌봐요.",12,GOLD)
	_line(351,41,164,"소지금 %d원"%f.coins,12,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	_button(CLOSE,"F4  닫기")
	_family(f,h)
	_box(Rect2(314,61,294,199),IVORY,RIM)
	_line(327,79,268,"마을 일손  ·  한 건 %d원  /  하루 최대 %d건"%[h.WAGE,h.LIMIT],12)
	_button(HIRE,"Enter  고용 확정" if confirming else "2  고용 중  ·  해지" if h.hired else "2  일손 부르기",h.hired,true,confirming)
	_button(KEEP,"3  생활비 %d원"%h.reserve)
	_line(327,132,269,"끝낸 일만 매달 28일 밤에 정산해요.",11,MUTED)
	draw_line(Vector2(327,142),Vector2(596,142),RIM)
	var seed:String=f.selected_crop if h.sow=="" else h.sow
	_button(SOW,"0  빈자리 파종  ·  %s   %s"%[f.CROPS[seed].label,"켜짐" if h.sow!="" else "꺼짐"],h.sow!="")
	for i in 4:
		var on:bool=bool(h.tasks & (1<<i))
		_button(_job(i),"%d  %s  %s"%[i+4,h.TASKS[i],"켜짐" if on else "꺼짐"],on)
	_box(Rect2(32,267,576,46),Color("#dde9d1"),RIM)
	_line(44,286,76,"아침 기록",13)
	_line(124,286,470,h.summary(),13)
	var note:String=h.warning()
	if note=="":note=h.seed_hint(f)
	if note=="":note="첫 닭과 텃밭 네 칸만 돌봐요. 가방의 사료와 씨앗, 우물물을 써요."
	_line(124,304,470,note,11,RUST if h.issues else MUTED)
	_line(35,335,571,notice if notice!="" else "숫자 또는 클릭으로 설정    ·    8 / 9  사냥 동행과 해제    ·    F1 → M  집밥",12,RUST if confirming else INK,HORIZONTAL_ALIGNMENT_CENTER)
