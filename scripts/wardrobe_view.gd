extends Control
## Local preview never mutates the player. Only Enter / the action button
## can claim, equip or confirm a purchase.
const Clothes=preload("res://scripts/wardrobe.gd")
const Actor=preload("res://scripts/rural_actor.gd")
const INK:=Color("#183b37")
const PINE:=Color("#266450")
const JADE:=Color("#cce1c2")
const GOLD:=Color("#ffd47e")
const PAPER:=Color("#f5e9cb")
const IVORY:=Color("#fff9e9")
const RIM:=Color("#d6bd98")
const MUTED:=Color("#715f49")
const RUST:=Color("#a64229")
const MODE:=Rect2(175,20,154,26)
const CLOSE:=Rect2(536,20,72,26)
const ACTION:=Rect2(460,273,147,31)
const RESET:=Rect2(354,273,98,31)
const TURN:=Rect2(32,230,89,22)
const WALK:=Rect2(125,230,89,22)
const FIGURE:=Rect2(27,94,192,134)
const FACING:=[Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT]
var host:Node
var shop:=false
var slot:=0
var selected:=0
var style:=false
var facing:=0
var walking:=false
var notice:=""
var _phase:=0.0
var _offer:={}
var _hover:=Vector2(-1,-1)
var _font:=SystemFont.new()

func setup(world:Node)->void:
	host=world
	size=Vector2(640,360)
	mouse_filter=Control.MOUSE_FILTER_STOP
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	_font.allow_system_fallback=true
	set_process(false)
	hide()

func open_board(shop_mode:=false)->void:
	shop=shop_mode and Clothes.in_village(host)
	style=false
	facing=0
	walking=false
	_phase=0
	_hover=Vector2(-1,-1)
	_slot(0)
	show()
	set_process(false)
	queue_redraw()

func _process(delta:float)->void:
	if not visible or not walking:
		set_process(false)
		return
	_phase=fposmod(_phase+delta*6,TAU)
	queue_redraw()

func _select(v:int)->void:
	selected=posmod(v,Clothes.ITEMS[slot].size())
	notice=""
	_offer.clear()

func _slot(s:int)->void:
	slot=posmod(s,Clothes.SLOTS.size())
	var w=host.state.wardrobe
	_select(w.shown(slot) if style else w.gear[slot])

func _tab(i:int)->Rect2:
	return Rect2(27+98*i,59,96,29)

func _row(i:int)->Rect2:
	return Rect2(226,94+28*i,387,26)

func _reset()->void:
	var w=host.state.wardrobe
	w.wear(slot,w.gear[slot] if style else 0,style)
	_slot(slot)
	notice="장비의 원래 모습으로 돌아왔어요." if style else "기본 차림으로 돌아왔어요."

func _accept()->void:
	var f=host.state
	var w=f.wardrobe
	var item:Dictionary=Clothes.ITEMS[slot][selected]
	var got:=""
	if not _offer.is_empty():
		var same:bool=_offer.owner==w and _offer.coins==f.coins and _offer.slot==slot and _offer.id==selected and _offer.style==style
		_offer.clear()
		if not same or not shop or not w.buy(host,slot,selected):
			notice="조건이 달라졌어요. 구매하지 않았어요."
			return
		got="구매"
	elif not w.has(slot,selected):
		if w.claim(f,slot,selected):
			got="선물 수령"
		elif item.has("price"):
			if not shop or not Clothes.in_village(host):
				notice="솔내마을에서 ; 키로 옷가게를 열어 보세요."
			elif f.coins<item.price:
				notice="소지금이 부족해요."
			else:
				notice=""
				_offer={"owner":w,"coins":f.coins,"slot":slot,"id":selected,"style":style}
			return
		else:
			notice="선물 받는 법   ·   "+Clothes.hint(f,slot,selected)
			return
	if w.wear(slot,selected,style):
		notice=(got+"   ·   " if got!="" else "")+item.name+"   ·   "+("겉모습만 바꿨어요." if style else "착용했어요.")

func _click(p:Vector2)->int:
	if CLOSE.has_point(p):return KEY_SEMICOLON
	if ACTION.has_point(p):return KEY_ENTER
	if RESET.has_point(p):return KEY_X if _offer.is_empty() else KEY_ESCAPE
	if not _offer.is_empty():return 0
	if MODE.has_point(p):return KEY_TAB
	if TURN.has_point(p) or FIGURE.has_point(p):return KEY_Q
	if WALK.has_point(p):return KEY_R
	for i in 6:
		if _tab(i).has_point(p):return KEY_1+i
		if _row(i).has_point(p):_select(i)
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
		k=event.physical_keycode if event.physical_keycode!=0 else event.keycode
	else:return
	if k==KEY_SEMICOLON or (k==KEY_ESCAPE and _offer.is_empty()):
		_offer.clear()
		hide()
		set_process(false)
	elif k==KEY_ESCAPE:_select(selected)
	elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:_accept()
	elif not _offer.is_empty():return
	elif k in [KEY_LEFT,KEY_A]:_slot(slot-1)
	elif k in [KEY_RIGHT,KEY_D]:_slot(slot+1)
	elif k in [KEY_UP,KEY_W]:_select(selected-1)
	elif k in [KEY_DOWN,KEY_S]:_select(selected+1)
	elif k>=KEY_1 and k<=KEY_6:_slot(k-KEY_1)
	elif k==KEY_TAB:
		style=not style
		_select(selected)
	elif k==KEY_Q:facing=(facing+1)%4
	elif k==KEY_R:
		walking=not walking
		set_process(walking)
	elif k==KEY_X:_reset()
	queue_redraw()

func _won(n:int)->String:
	var t:=str(n)
	for i in range(t.length()-3,0,-3):t=t.insert(i,",")
	return t+"원"

func _panel(r:Rect2,c:Color,b:Color,radius:=6)->void:
	var s:=StyleBoxFlat.new()
	s.set_corner_radius_all(radius)
	s.bg_color=c
	s.border_color=b
	s.set_border_width_all(1)
	draw_style_box(s,r)

func _line(x:int,y:int,w:int,t:String,px:=12,c:=INK,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	while px>9 and _font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
	draw_string(_font,Vector2(x,y),t,align,w,px,c)

func _button(r:Rect2,t:String,c:Color,txt:=IVORY,px:=12)->void:
	_panel(r,c.lightened(0.12) if r.has_point(_hover) else c,c)
	_line(int(r.position.x)+3,int(r.get_center().y)+roundi(px*0.36),int(r.size.x)-6,t,px,txt,HORIZONTAL_ALIGNMENT_CENTER)

# A wooden fitting alcove. All turn and walk previews share the field sprite.
func _preview(w)->void:
	_panel(Rect2(27,94,192,165),Color("#b89568"),MUTED)
	_panel(Rect2(32,98,182,127),Color("#f1dfb7"),MUTED,3)
	for offset in [34,174]:
		draw_rect(Rect2(offset,99,38,110),Color("#e2cb9f"))
		for i in 5:
			draw_rect(Rect2(offset+9*i,99,2,111),Color("#c5996f"))
		for i in 8:
			draw_rect(Rect2(offset,100+15*i,38,2),Color("#c5996f"))
	for i in 3:
		draw_rect(Rect2(33,208+i*5,180,5),[Color("#bd8b59"),Color("#d7a772"),Color("#d0a06b")][i])
		draw_rect(Rect2(33,208+i*5,180,1),Color("#a7754d"))
	draw_rect(Rect2(32,97,182,4),MUTED)
	# Preview can include an unowned piece without granting or saving it.
	var outfit:Dictionary=w.look()
	if selected==0:outfit.erase(Clothes.SLOTS[slot])
	else:outfit[Clothes.SLOTS[slot]]=selected
	draw_set_transform(Vector2(122,214),0,Vector2(2.6,2.6))
	Actor.draw_actor(self,Vector2.ZERO,FACING[facing],walking,_phase,false,false,outfit)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	_button(TURN,"Q  돌려보기",INK)
	_button(WALK,"R  멈추기" if walking else "R  걸어보기",INK)

func _garment(f,w,i:int)->void:
	var r:=_row(i)
	var item:Dictionary=Clothes.ITEMS[slot][i]
	var on:=selected==i
	var ink:=IVORY if on else INK
	var muted:=GOLD if on else MUTED
	_panel(r,PINE if on else (Color("#ffefbc") if r.has_point(_hover) else IVORY),INK if on else RIM)
	var y:=int(r.position.y)+17
	var color:=Color(item.color)
	_panel(Rect2(234,y-12,15,15),color,color.darkened(0.3),4)
	draw_rect(Rect2(237,y-9,9,2),color.lightened(0.36))
	_line(257,y,119,item.name,13,ink)
	var status:=""
	if w.has(slot,i):
		if w.gear[slot]==i and w.shown(slot)==i:status="착용 중"
		elif w.gear[slot]==i:status="장비 효과"
		elif w.shown(slot)==i:status="겉모습"
		else:status="보유"
	elif item.has("price"):status=_won(item.price)
	elif w.earned(f,slot,i):status="선물 도착!"
	else:status=Clothes.hint(f,slot,i)
	_line(378,y,224,status,12,muted,HORIZONTAL_ALIGNMENT_RIGHT)

func _details(f,w)->void:
	_panel(Rect2(27,265,586,48),IVORY,RIM)
	var own:bool=w.has(slot,selected)
	var item:Dictionary=Clothes.ITEMS[slot][selected]
	var action:="겉모습 적용" if style else "장비 착용"
	var explanation:=Clothes.perk(slot,selected)
	var caption:String="현재 장비   "+Clothes.ITEMS[slot][w.gear[slot]].name
	var tint:=PINE
	if style:
		caption="장비 유지   ·   "+Clothes.perk(slot,w.gear[slot])
		explanation="겉모습만 적용   ·   "+item.name
	elif w.vanity[slot]>=0:caption+="   ·   착용하면 겉모습도 바뀌어요"
	if not _offer.is_empty():
		tint=RUST
		action="구매 확정"
		explanation="%s   ·   %s"%[item.name,_won(item.price)]
		caption="구매 후 "+("겉모습만 바꿀까요?" if style else "바로 착용할까요?")
	elif not own:
		if item.has("price"):
			action="구매" if shop else "판매처"
			if not shop or f.coins<item.price:tint=MUTED
		elif w.earned(f,slot,selected):action="선물 받기"
		else:
			action="받는 법"
			tint=MUTED
	_line(37,285,313,explanation,13,INK)
	_line(37,303,313,caption,11,MUTED)
	_button(RESET,"Esc  취소" if not _offer.is_empty() else ("X  외형 해제" if style else "X  기본"),PAPER,INK)
	_button(ACTION,"Enter  "+action,tint,IVORY,13)

func _draw()->void:
	if not visible or not is_instance_valid(host):return
	var f=host.state
	var w=f.wardrobe
	draw_rect(Rect2(0,0,640,360),Color("#142824b0"))
	_panel(Rect2(16,10,608,340),PAPER,RIM,13)
	_panel(Rect2(21,15,598,36),INK,INK,10)
	_line(34,39,134,"솔내 옷가게" if shop else "나의 옷장",17,IVORY)
	_button(MODE,"Tab   겉모습만 바꾸기" if style else "Tab   장비 착용 모드",GOLD if style else JADE,INK)
	_line(337,38,185,"소지금   "+_won(f.coins),13,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	_button(CLOSE,"Esc  닫기",PAPER,INK)
	for i in 6:
		var r:=_tab(i)
		_button(r,"%d   %s"%[i+1,Clothes.LABELS[i]],PINE if i==slot else IVORY,IVORY if i==slot else INK,13)
		if w.earned(f,i,4) or w.earned(f,i,5):
			draw_circle(r.position+Vector2(85,7),4,RUST)
			draw_circle(r.position+Vector2(85,7),2,GOLD)
		_garment(f,w,i)
	_preview(w)
	_details(f,w)
	var tip:="← →  부위    ·    ↑ ↓  미리보기    ·    Tab  장비 / 겉모습    ·    Esc  닫기"
	if notice!="":tip=notice
	elif not _offer.is_empty():tip="소지금을 확인한 뒤 한 번 더 눌러 주세요."
	elif style:tip="겉모습을 바꿔도 장비 효과는 그대로예요.   ·   Tab  장비로 전환"
	_line(28,336,584,tip,12,INK,HORIZONTAL_ALIGNMENT_CENTER)
