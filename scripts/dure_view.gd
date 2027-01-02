extends Control
## One visit to the spring. Progress always lives on the farm, never in this view.
const INK:=Color("193e39")
const PINE:=Color("25624f")
const PAPER:=Color("f4e7c8")
const WHITE:=Color("fff9e9")
const GOLD:=Color("ffda88")
const LEAF:=Color("c8e5bc")
const RIM:=Color("cab28c")
const BROWN:=Color("70553b")
const RED:=Color("ab4528")
const Art=preload("res://scripts/dure_art.gd")
const Portrait=preload("res://scripts/folk_portrait.gd")
const Chat=preload("res://scripts/village_chat.gd")
const Sun=preload("res://scripts/seasonal_light.gd")
const PREVIEW:=Rect2(374,20,144,25)
const CLOSE:=Rect2(524,20,84,25)
const ACTION:=Rect2(451,274,150,31)
const CANCEL:=Rect2(357,274,86,31)
const PREV:=Rect2(39,274,33,31)
const NEXT:=Rect2(303,274,33,31)
const GUIDE:="마을에서 M → J로 샘물마당 걷기  ·  도착 후 End"
var preview:=false
var _elapsed:=0.0
var _reduced:=false
var host:Node
var town:=false
var selected:=0
var slot:=0
var notice:=""
var _offer:={}
var _clock:=0.0
var _hover:=Vector2(-1,-1)
var _font:=SystemFont.new()

func setup(world:Node)->void:
	host=world
	size=Vector2(640,360)
	mouse_filter=Control.MOUSE_FILTER_STOP
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	_font.allow_system_fallback=true
	hide()

func open_board(at_square:=false)->void:
	preview=false
	_reduced="gentle" in host and host.gentle
	_elapsed=0.0
	town=at_square
	_hover=Vector2(-1,-1)
	_clock=0.0
	var f=host.state
	var start:int=f.dure.pending()
	if start<0:
		for i in 4:
			var row:Dictionary=f.dure.info(f,i,town)
			if row.action in ["wait","done"]:continue
			if start<0:start=i
			if _available(row)>=0:
				start=i
				break
	_select(maxi(0,start))
	show()
	queue_redraw()

func _available(row:Dictionary)->int:
	for i in row.options.size():
		if row.options[i].count>0:return i
	return -1

func _info()->Dictionary:
	var f=host.state
	return f.dure.info(f,selected,town)

func _select(i:int)->void:
	_clock=0.0
	selected=posmod(i,4)
	slot=maxi(0,_available(_info()))
	notice=""
	_offer.clear()
	queue_redraw()

func _process(delta:float)->void:
	if not visible or _reduced:return
	_elapsed+=delta
	if _elapsed<0.08:return
	_clock+=_elapsed
	_elapsed=0.0
	queue_redraw()

func _step(change:int)->void:
	var row:=_info()
	if row.options.is_empty() or row.action in ["done","claim"] or (row.action=="wait" and row.gift!=""):return
	slot=posmod(slot+change,row.options.size())
	notice=""

func _item(row:Dictionary)->Dictionary:
	if slot<0 or slot>=row.options.size():return {}
	return row.options[slot]

func _accept()->void:
	var f=host.state
	var row:=_info()
	var item:=_item(row)
	var id:String=item.get("id","")
	# Changing location or spending out of another panel invalidates a quote.
	if town!=host.dure_at_square():
		_offer.clear()
		notice="자리가 달라졌어요. 창을 닫고 다시 열어 주세요."
		return
	if not _offer.is_empty():
		var shown:=_offer
		_offer={}
		if shown.owner!=f.dure or shown.day!=f.day or shown.item!=item or shown.row!=row or shown.which!=selected:
			notice="물품이나 상황이 바뀌었어요. 다시 골라 주세요."
			return
		notice=f.dure.act(f,selected,id,town)
		slot=maxi(0,_available(_info()))
	elif row.action=="claim" and not town:
		notice=f.dure.act(f,selected,"",false)
		slot=maxi(0,_available(_info()))
	elif row.action=="give" and town and row.reason=="":
		if item.get("count",0)<1:
			notice="가방에 있는 물건을 골라 주세요."
			return
		preview=false
		notice=""
		_offer={"owner":f.dure,"day":f.day,"which":selected,"item":item.duplicate(true),"row":row.duplicate(true)}
	else:notice=row.reason if row.reason!="" else GUIDE

func _tab(i:int)->Rect2:
	return Rect2(24+148*i,53,148,111)

func _click(p:Vector2)->int:
	if CLOSE.has_point(p):return KEY_ESCAPE
	if ACTION.has_point(p):return KEY_ENTER
	if not _offer.is_empty():return KEY_ESCAPE if CANCEL.has_point(p) else 0
	if PREVIEW.has_point(p):return KEY_TAB
	if PREV.has_point(p):return KEY_UP
	if NEXT.has_point(p):return KEY_DOWN
	for i in 4:
		if _tab(i).has_point(p):return KEY_1+i
	return 0

func handle(event:InputEvent)->void:
	if not visible:return
	var k:=0
	if event is InputEventMouseMotion:
		_hover=get_global_transform_with_canvas().affine_inverse()*event.position
		queue_redraw()
		return
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:k=_click(get_global_transform_with_canvas().affine_inverse()*event.position)
			MOUSE_BUTTON_RIGHT:k=KEY_ESCAPE
			MOUSE_BUTTON_WHEEL_UP:k=KEY_UP
			MOUSE_BUTTON_WHEEL_DOWN:k=KEY_DOWN
	elif event is InputEventKey and event.pressed and not event.echo:
		k=event.physical_keycode if event.physical_keycode else event.keycode
	else:return
	if k in [KEY_END,KEY_ESCAPE]:
		if _offer.is_empty():hide()
		else:_offer.clear()
	elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:_accept()
	elif not _offer.is_empty():return
	elif k in [KEY_RIGHT,KEY_D]:_select(selected+1)
	elif k in [KEY_LEFT,KEY_A]:_select(selected-1)
	elif k in [KEY_UP,KEY_W]:_step(-1)
	elif k in [KEY_DOWN,KEY_S]:_step(1)
	elif k>=KEY_1 and k<=KEY_4:_select(k-KEY_1)
	elif k==KEY_TAB:preview=not preview
	queue_redraw()

func _panel(r:Rect2,bg:Color,edge:Color,radius:=6)->void:
	var s:=StyleBoxFlat.new()
	s.bg_color=bg
	s.border_color=edge
	s.set_corner_radius_all(radius)
	s.set_border_width_all(1)
	draw_style_box(s,r)

func _text(x:int,y:int,w:int,label:String,size_px:=12,col:=INK,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	while size_px>9 and _font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x>w:size_px-=1
	draw_string(_font,Vector2(x,y),label,align,w,size_px,col)

func _button(r:Rect2,label:String,bg:=PINE,fg:=WHITE,enabled:=true,px:=12)->void:
	_panel(r,bg.lightened(0.12) if enabled and r.has_point(_hover) else bg,bg)
	_text(int(r.position.x)+2,int(r.get_center().y)+roundi(px*0.37),int(r.size.x)-4,label,px,fg,HORIZONTAL_ALIGNMENT_CENTER)

func _landscape(season:int,night:bool)->void:
	# The four tabs share a miniature mountain horizon and tiled courtyard.
	var sky:=Color("36536a") if night else Color(["c5e5e9","acdedf","f6dbb2","d4e6ef"][season])
	draw_rect(Rect2(24,53,592,80),sky)
	draw_circle(Vector2(323,69),9,Color("ffedb4"))
	if night:draw_circle(Vector2(327,65),8,sky)
	for h in 19:
		var x:=28+posmod(71*h,580)
		var y:=55+posmod(h*83,20)
		if night:draw_rect(Rect2(x,y,2,2),Color("ffefc7"))
		elif h%5==0:
			draw_rect(Rect2(x,y+5,29,3),Color("fff7e2"))
			draw_rect(Rect2(x+5,y+2,12,3),Color("fff7e2"))
	var ridge:=Color(["90b9ac","79b6a7","c8aa84","94b2bd"][season])
	var hill:=Color(["709d7d","5a9370","b47848","7796a2"][season])
	if night:
		ridge=Color("304d62")
		hill=Color("283f48")
	for i in 148:
		var h:=roundi(14+12*absf(sin(i*.078-1.2))+6*cos(i*.3))
		draw_rect(Rect2(24+4*i,108-h,4,h),ridge)
		var mid:=roundi(12+6*sin(i*.11)+4*cos(i*.28))
		draw_rect(Rect2(24+4*i,109-mid,4,mid),hill)
	var grass:=Color("436356") if night else Color(["a8bb71","88af61","cf9b5f","ddebee"][season])
	draw_rect(Rect2(24,108,592,25),grass)
	for i in 65:
		var sx:=27+posmod(i*43,583)
		var sy:=109+posmod(i*47,20)
		draw_rect(Rect2(sx,sy,3,2),grass.lightened(0.25) if i%3 else grass.darkened(0.18))
	for i in 4:
		var r:=_tab(i)
		var level:int=host.state.dure.level(i)
		var center:=int(r.get_center().x)
		var actual:=3 if preview else level
		Art.icon(self,Vector2(center,126),i,actual,season,_clock,night)
		var focus:=i==selected
		var tab:=Rect2(r.position.x,133,148,31)
		var hover:bool=_offer.is_empty() and r.has_point(_hover)
		draw_rect(tab,PINE if focus else LEAF if hover else Color("e2d5b5"))
		var col:=WHITE if focus else INK
		var row:Dictionary=host.state.dure.info(host.state,i,town)
		_text(center-72,149,144,"%d   %s"%[i+1,row.title],12,col,HORIZONTAL_ALIGNMENT_CENTER)
		for j in 3:
			draw_rect(Rect2(center-25+j*18,155,14,3),(GOLD if focus else PINE) if j<level else Color("678d78") if focus else RIM)
		if focus:
			draw_colored_polygon(PackedVector2Array([Vector2(center-6,133),Vector2(center,127),Vector2(center+6,133)]),PINE)
		if host.state.dure.pending()==i:
			_panel(Rect2(center+39,58,27,18),GOLD,BROWN,4)
			_text(center+39,71,27,"답례",10,INK,HORIZONTAL_ALIGNMENT_CENTER)

func _story(row:Dictionary)->void:
	_panel(Rect2(24,170,592,70),WHITE,RIM)
	_panel(Rect2(31,175,58,60),Color("f2d9a6"),Color("ecd09a"))
	Portrait.paint(self,row.face,Rect2(32,175,56,60),_clock,_clock<1.65 and not _reduced,false,"happy" if row.memory!="" else "warm")
	_text(101,190,106,row.who,14,PINE)
	_text(213,189,143,row.phase,12,BROWN)
	var final:bool=host.state.dure.level(selected)==3
	_text(360,189,241,("완성  ·  " if final else "완성하면  ")+row.bonus,12,PINE if final else BROWN,HORIZONTAL_ALIGNMENT_RIGHT)
	var lines:=Chat.fold_text(_font,row.story,13,499)
	for j in mini(2,lines.size()):
		_text(101,211+j*18,499,lines[j],13,INK)

func _bottom(row:Dictionary)->void:
	var item:=_item(row)
	var confirming:=not _offer.is_empty()
	var reason:String=row.reason
	if confirming:
		_panel(Rect2(24,246,592,67),Color("ffefc1"),Color("d39753"))
		_text(40,266,555,"정말 보탤까요?     ·     "+row.title,13,RED)
		_text(40,295,300,"%s  1개     보유 %d → %d"%[_offer.item.label,_offer.item.count,_offer.item.count-1],14,INK)
		_button(CANCEL,"Esc  취소",RIM,INK)
		_button(ACTION,"Enter  보태기",RED)
		return
	_panel(Rect2(24,246,592,67),WHITE,RIM)
	var msg:=notice
	if msg=="" and row.action!="visit":msg=reason
	if msg=="":
		match row.action:
			"give":msg="하루에 한 번, 한 가지를 골라 보태세요."
			"claim":msg="이웃이 고맙다며 답례를 보냈어요."
			"visit":msg="이 중 한 가지만 준비해 보세요. 언제든 편한 날 들러도 좋아요."
			"wait":msg="내일 농장에서 답례를 받아 보세요."
			"done":msg="계절이 바뀌면 다시 만나요."
	_text(39,266,561,msg,12,BROWN if notice=="" else PINE)
	var can_give:bool=town and row.action=="give" and item.get("count",0)>0 and reason==""
	var can_claim:bool=not town and row.action=="claim"
	if row.action in ["claim","wait"] and row.gift!="":
		_text(39,295,393,("보탠 물품  "+row.memory+"     →     " if row.memory!="" else "")+"답례  "+row.gift,14,PINE)
	elif item.is_empty() or row.action=="done":
		_text(39,295,391,"지난 나눔   "+row.memory if row.memory!="" else row.title,13,PINE)
	else:
		_button(PREV,"◀",Color("e4d5b5"),INK)
		_button(NEXT,"▶",Color("e4d5b5"),INK)
		_text(80,295,216,"%s   ·   보유 %d"%[item.label,item.count],14,PINE if item.count>0 else RED,HORIZONTAL_ALIGNMENT_CENTER)
		_text(345,294,82,"%d / %d"%[slot+1,row.options.size()],12,BROWN,HORIZONTAL_ALIGNMENT_CENTER)
	if can_give:_button(ACTION,"Enter   1개 보태기")
	elif can_claim:_button(ACTION,"Enter   답례 받기")
	else:
		var note:String={"give":"물품 부족","visit":"마당에서 나눔","done":"이번 철 마침","claim":"농장에서 수령","wait":"답례 기다리기"}.get(row.action,"준비 중")
		_button(ACTION,note,Color("e9dfc9"),BROWN,false)

func _draw()->void:
	if not visible or not is_instance_valid(host):return
	var f=host.state
	var season:int=f._season_index()
	var night:=Sun.darkness(f.day,f.minute_of_day)>0.22
	draw_rect(Rect2(0,0,640,360),Color("122d28af"))
	_panel(Rect2(16,9,608,342),PAPER,RIM,11)
	_panel(Rect2(20,13,600,40),INK,INK)
	_text(32,39,135,"샘물마당 두레",17,WHITE)
	_text(174,37,193,"%s %d일    ·    %s"%[["봄","여름","가을","겨울"][season],f.season_day(),"마을에서 나눔" if town else "농장에서 보기"],12,GOLD)
	_button(PREVIEW,"Tab   지금 모습" if preview else "Tab   완성 미리 보기",GOLD if preview else LEAF,INK,_offer.is_empty())
	_button(CLOSE,"Esc  닫기" if _offer.is_empty() else "Esc  취소",PAPER,INK)
	_landscape(season,night)
	var row:=_info()
	_story(row)
	_bottom(row)
	var hint:="← →  또는  1~4   시설     ·     ↑ ↓  또는  휠   물품"
	if preview:hint="완성 모습 미리 보기    ·    막대는 지금까지 보탠 횟수예요."
	elif not _offer.is_empty():hint="확인 전에는 가방에서 빠지지 않아요."
	elif not town:hint="← → 시설   ↑ ↓ 물품     |     "+GUIDE
	_text(22,336,596,hint,12,INK,HORIZONTAL_ALIGNMENT_CENTER)
