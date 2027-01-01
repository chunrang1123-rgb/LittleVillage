extends Control
## One room shown at working size. The live home's plan uses the same painter.
## Moving an object is a preview. Only Place changes its original location.
signal returned(which:int)
const Model=preload("res://scripts/interior.gd")
const Art=preload("res://scripts/interior_art.gd")
const ROOMS:=["안방","아랫방","대청","부엌채","온돌 사랑방","누마루"]
const HOUSE:=Rect2(14,45,360,216)
const FLOOR:=Rect2(32,143,324,100)
const INK:=Color("#163a33")
const FERN:=Color("#336957")
const PALE:=Color("#fff5da")
const GOLD:=Color("#f9cc7c")
const LEAF:=Color("#b8d9bb")
const PAPER:=Color("#f2e6ce")
const DIM:=Color("#685b46")
const CLAY:=Color("#94412b")
const BLANK:=Color.TRANSPARENT
const PLACEMENT:=0
const CATALOG:=1
const REMODEL:=2
const PAGE:=5
var farm
var plan
var room:=0
var mode:=PLACEMENT
var group:=0
var product:=0
var selected:=0
var sample:=0
var moving:=-1
var tile:=Vector2i.ZERO
var palette:=0
var turn:=0
var pending:={}
var notice:=""
var expanded:=false

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter=Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events=false
	hide()

func open_interior(f,which:int)->void:
	farm=f
	plan=f.interior
	plan.enter(f)
	room=clampi(which,0,plan.rooms-1)
	moving=-1
	group=0
	product=0
	expanded=false
	pending={}
	_set_mode(PLACEMENT)
	show()

func close()->void:
	pending={}
	farm=null
	plan=null
	moving=-1
	expanded=false
	hide()

func _set_mode(n:int)->void:
	notice=""
	mode=posmod(n,3)
	selected=0
	sample=mini(plan.tier+1,3)
	queue_redraw()

func _entries()->Array:
	var packed:=[]
	var here:=[]
	for i in plan.items.size():
		if not plan.owned(i):continue
		var item:Dictionary=plan.items[i]
		if item.room==-1:packed.append(i)
		elif item.room==room:here.append(i)
	return here+packed

func _index()->int:
	var rows:=_entries()
	return rows[selected] if selected>=0 and selected<rows.size() else -1

func _product()->String:
	return Model.CATALOG.keys()[group*6+product]

func _switch(which:int)->void:
	if which<0 or which>=plan.rooms:
		notice="아직 짓지 않은 방이에요."
		return
	room=which
	selected=0
	notice=""
	queue_redraw()

func _page(step:int)->void:
	if mode==PLACEMENT:
		var n:=_entries().size()
		if n>0:selected=PAGE*posmod(selected/PAGE+step,ceili(n/float(PAGE)))
	elif mode==CATALOG:
		group=posmod(group+step,Model.GROUPS.size())
		product=0
	else:sample=posmod(sample+step,Model.FINISH.size())

func _start(i:int)->void:
	if not plan.owned(i):return
	var row:Dictionary=plan.items[i]
	_set_mode(PLACEMENT)
	moving=i
	turn=row.rotation
	palette=row.palette
	selected=_entries().find(i)
	tile=Vector2i(row.x,row.y)
	if row.room==-1:
		for y in Model.HEIGHT:
			for x in Model.WIDTH:
				if plan.fits(i,room,x,y,turn,palette):
					tile=Vector2i(x,y)
					return

func _clamp()->void:
	var wh:=Model.size_of(plan.items[moving].kind,turn)
	tile=tile.clamp(Vector2i.ZERO,Vector2i(Model.WIDTH,Model.HEIGHT)-wh)

func _place()->void:
	if not plan.put(moving,room,tile.x,tile.y,turn,palette):
		notice="다른 가구와 겹쳐요. 빈자리를 골라 주세요."
		return
	selected=_entries().find(moving)
	moving=-1
	notice="제자리에 놓았어요. 다시 옮길 때도 무료예요."

func _store()->void:
	var index:=moving if moving>=0 else _index()
	if index<0:return
	if plan.store(index):
		notice="보관함에 넣었어요. 어느 방에나 다시 놓을 수 있어요."
	else:notice="보관 중이에요. Enter로 꺼내세요."
	moving=-1
	selected=_entries().find(index)

func _order()->void:
	if mode==REMODEL and sample<=plan.tier:
		plan.refinish(sample)
		notice="보유한 마감으로 바꿨어요. 휴식 효과는 유지됩니다."
		return
	var q:Dictionary=plan.estimate(farm,sample) if mode==REMODEL else plan.quote(farm,_product())
	if q.reason!="":
		notice=q.reason
		return
	pending=q

func _confirm()->void:
	var old:=pending
	pending={}
	var q:Dictionary=plan.quote(farm,old.kind)
	if old!=q:
		notice="견적이 달라졌어요. 다시 확인하세요."
		return
	var n:int=plan.items.size()
	notice=plan.buy(farm,old.kind)
	if plan.items.size()>n:
		_start(n)
		notice="결제 완료  ·  Esc로 취소하면 보관함에 남아요."

func _carry(k:int)->void:
	match k:
		KEY_ESCAPE:
			moving=-1
			selected=0
			notice="이동을 취소했어요."
		KEY_LEFT,KEY_A:tile.x-=1
		KEY_RIGHT,KEY_D:tile.x+=1
		KEY_UP,KEY_W:tile.y-=1
		KEY_DOWN,KEY_S:tile.y+=1
		KEY_R:turn=posmod(turn+1,4)
		KEY_C:palette=posmod(palette+1,3)
		KEY_SPACE:_store()
		KEY_ENTER,KEY_KP_ENTER:_place()
	if moving>=0:_clamp()

func handle(k:int)->void:
	if not visible:return
	queue_redraw()
	notice=""
	if expanded:
		if k in [KEY_ESCAPE,KEY_F]:expanded=false
		elif k in [KEY_Q,KEY_LEFT]:_switch(posmod(room-1,plan.rooms))
		elif k in [KEY_E,KEY_RIGHT]:_switch(posmod(room+1,plan.rooms))
		return
	if not pending.is_empty():
		if k==KEY_ESCAPE:pending={}
		elif k in [KEY_ENTER,KEY_KP_ENTER]:_confirm()
		return
	if k in [KEY_Q,KEY_E]:
		_switch(posmod(room+(-1 if k==KEY_Q else 1),plan.rooms))
	elif k>=KEY_1 and k<=KEY_6:_switch(k-KEY_1)
	elif moving>=0:_carry(k)
	elif k in [KEY_ESCAPE,KEY_I]:
		close()
		returned.emit(room)
	elif k==KEY_B:
		var first:bool=plan.alternate.is_empty()
		plan.change_layout()
		_set_mode(PLACEMENT)
		notice="A를 남겨 두고 B에서 꾸며 보세요. B 키로 다시 바꿔요." if first else "집 전체를 배치 %s로 바꿨어요. 가구와 비용은 그대로예요."%["A","B"][plan.side]
	elif k==KEY_F:expanded=true
	elif k==KEY_TAB:_set_mode(mode+1)
	elif k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:_page(-1 if k in [KEY_LEFT,KEY_A] else 1)
	elif k in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]:
		var step:=-1 if k in [KEY_UP,KEY_W] else 1
		if mode==PLACEMENT:
			var n:=_entries().size()
			if n>0:selected=posmod(selected+step,n)
		elif mode==CATALOG:product=posmod(product+step,6)
		else:_page(step)
	elif k in [KEY_ENTER,KEY_KP_ENTER]:
		if mode==PLACEMENT:_start(_index())
		else:_order()
	elif k==KEY_SPACE and mode==PLACEMENT:_store()

# Paint rugs first, then furniture ordered by its front edge.
static func _order_at(m,r:int,skip:int)->Array:
	var rows:=[]
	for i in m.items.size():
		if i!=skip and m.items[i].room==r:rows.append(i)
	rows.sort_custom(func(a,b):
		var ar:Dictionary=m.items[a]
		var br:Dictionary=m.items[b]
		if ar.kind=="rug":return br.kind!="rug"
		if br.kind=="rug":return false
		return Model.footprint(ar).end.y<Model.footprint(br).end.y)
	return rows

static func _box_for(floor_box:Rect2,fp:Rect2i)->Rect2:
	var stride:=floor_box.size/Vector2(Model.WIDTH,Model.HEIGHT)
	return Rect2(floor_box.position+stride*Vector2(fp.position),stride*Vector2(fp.size))

static func paint(c,f,r:int,box:Rect2,finish:int,skip:=-1,focused:=-1)->void:
	var area:=Art.room(c,box,finish,r,f._season_index(),f.minute_of_day)
	var m=f.interior
	if skip>=0:
		for y in Model.HEIGHT:
			for x in Model.WIDTH:
				var cell:=_box_for(area,Rect2i(x,y,1,1))
				c.draw_rect(cell.grow(-1),Color("fff2c427"))
				c.draw_rect(cell.grow(-1),Color("fff2c4a3"),false,1)
	for i in _order_at(m,r,skip):
		var row:Dictionary=m.items[i]
		var rect:=_box_for(area,Model.footprint(row))
		Art.item(c,row.kind,rect,row.rotation,row.palette,box.size.x/360.0)
		if i==focused:c.draw_rect(rect.grow(1),Color("ffe28f"),false,1.5)

func _hit(p:Vector2)->int:
	var order:=_order_at(plan,room,-1)
	order.reverse()
	for i in order:
		var row:Dictionary=plan.items[i]
		var box:=_box_for(FLOOR,Model.footprint(row))
		if box.has_point(p):return i
	for i in order:
		var row:Dictionary=plan.items[i]
		if row.kind in ["rug","blanket"]:continue
		var box:=_box_for(FLOOR,Model.footprint(row))
		if box.grow_side(SIDE_TOP,24).has_point(p):return i
	return -1

func _hover_tile(p:Vector2)->void:
	var shape:=Model.size_of(plan.items[moving].kind,turn)
	tile=Vector2i(((p-FLOOR.position)/Vector2(36,25)-Vector2(shape)*0.5).round())
	_clamp()
	notice=""
	queue_redraw()

const SWAP:=Rect2(487,328,131,22)
const PREV:=Rect2(14,10,47,26)
const NEXT:=Rect2(197,10,47,26)
const ZOOM:=Rect2(252,10,58,26)
const EXIT:=Rect2(316,10,58,26)
const LEFT:=Rect2(396,57,37,24)
const RIGHT:=Rect2(581,57,37,24)
const OK:=Rect2(396,296,222,30)
const PICK:=Rect2(396,296,110,30)
const STORE:=Rect2(510,296,108,30)
const ROTATE:=Rect2(396,193,110,28)
const DYE:=Rect2(510,193,108,28)
const PAY:=Rect2(324,211,106,31)
const CANCEL:=Rect2(210,211,106,31)

func _tab(i:int)->Rect2:return Rect2(395+76*i,18,72,30)
func _row(i:int)->Rect2:return Rect2(396,89+39*i,222,36)
func _product_box(i:int)->Rect2:return Rect2(396+113*(i%2),88+58*(i/2),109,54)

func _gui_input(e:InputEvent)->void:
	if not visible:return
	accept_event()
	if e is InputEventMouseMotion:
		if moving>=0 and FLOOR.has_point(e.position):_hover_tile(e.position)
		return
	if not e is InputEventMouseButton or not e.pressed:return
	var p:Vector2=e.position
	queue_redraw()
	if e.button_index==MOUSE_BUTTON_RIGHT:handle(KEY_ESCAPE);return
	if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if moving<0:handle(KEY_UP if e.button_index==MOUSE_BUTTON_WHEEL_UP else KEY_DOWN)
		return
	if e.button_index!=MOUSE_BUTTON_LEFT:return
	if expanded:handle(KEY_ESCAPE);return
	if not pending.is_empty():
		if PAY.has_point(p):handle(KEY_ENTER)
		elif CANCEL.has_point(p):handle(KEY_ESCAPE)
		return
	if PREV.has_point(p):handle(KEY_Q);return
	if NEXT.has_point(p):handle(KEY_E);return
	if ZOOM.has_point(p):handle(KEY_F);return
	if EXIT.has_point(p):handle(KEY_ESCAPE);return
	if moving>=0:
		if FLOOR.has_point(p):
			_hover_tile(p)
			handle(KEY_ENTER)
		elif ROTATE.has_point(p):handle(KEY_R)
		elif DYE.has_point(p):handle(KEY_C)
		elif PICK.has_point(p):handle(KEY_ENTER)
		elif STORE.has_point(p):handle(KEY_SPACE)
		return
	if SWAP.has_point(p):handle(KEY_B);return
	for i in 3:
		if _tab(i).has_point(p):_set_mode(i);return
	if LEFT.has_point(p):handle(KEY_LEFT);return
	if RIGHT.has_point(p):handle(KEY_RIGHT);return
	if mode==PLACEMENT:
		if PICK.has_point(p):handle(KEY_ENTER);return
		if STORE.has_point(p):handle(KEY_SPACE);return
		var start:=int(selected/PAGE)*PAGE
		for i in PAGE:
			if _row(i).has_point(p) and i+start<_entries().size():
				selected=i+start
				_start(_index())
				return
		if HOUSE.has_point(p):_start(_hit(p))
	elif OK.has_point(p):handle(KEY_ENTER)
	elif mode==CATALOG:
		for i in 6:
			if _product_box(i).has_point(p):
				product=i
				notice=""
				return

func _panel(rect:Rect2,fill:Color,rim:=BLANK,radius:=5)->void:
	var style:=StyleBoxFlat.new()
	style.bg_color=fill
	style.set_corner_radius_all(radius)
	if rim!=BLANK:
		style.border_color=rim
		style.set_border_width_all(1)
	draw_style_box(style,rect)

func _text(x:float,y:float,w:float,t:String,px:int,c:Color,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	var font:=get_theme_default_font()
	while px>9 and font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
	draw_string(font,Vector2(x,y),t,align,w,px,c)

func _button(rect:Rect2,t:String,bg:Color=FERN,fg:Color=PALE,px:=12)->void:
	_panel(rect,bg)
	_text(rect.position.x+3,rect.get_center().y+px*0.37,rect.size.x-6,t,px,fg,HORIZONTAL_ALIGNMENT_CENTER)

func _money(amount:int)->String:
	var s:=str(amount)
	var out:=""
	while s.length()>3:
		out=","+s.right(3)+out
		s=s.left(s.length()-3)
	return s+out+"원"

func _bar(t:String)->void:
	_button(LEFT,"<")
	_button(RIGHT,">")
	_text(436,74,142,t,13,INK,HORIZONTAL_ALIGNMENT_CENTER)

func _bag()->void:
	var entries:=_entries()
	var start:=int(selected/PAGE)*PAGE
	_bar("이 방과 보관함   %d / %d"%[1+selected/PAGE,maxi(1,ceili(entries.size()/float(PAGE)))])
	for i in mini(PAGE,entries.size()-start):
		var item:Dictionary=plan.items[entries[start+i]]
		var spec:Array=Model.CATALOG[item.kind]
		var slot:=_row(i)
		var on:=selected==start+i
		_panel(slot,FERN if on else PALE)
		Art.icon(self,item.kind,Rect2(slot.position+Vector2(4,2),Vector2(42,31)),item.palette)
		_text(449,slot.position.y+23,105,spec[0],12,PALE if on else INK)
		_text(560,slot.position.y+23,49,"보관 중" if item.room<0 else ROOMS[item.room],10,GOLD if on else DIM,HORIZONTAL_ALIGNMENT_RIGHT)
	if entries.is_empty():
		_text(402,160,210,"아직 빈방이에요.",15,INK,HORIZONTAL_ALIGNMENT_CENTER)
		_text(402,187,210,"Tab으로 새 가구를 골라 보세요.",12,DIM,HORIZONTAL_ALIGNMENT_CENTER)
		return
	var stored:bool=plan.items[_index()].room==-1
	_button(PICK,"Enter  꺼내기" if stored else "Enter  이동")
	if not stored:_button(STORE,"Space  보관",Color("d9c7aa"),INK)

func _catalog()->void:
	_bar("%s   %d / 5"%[Model.GROUPS[group],group+1])
	for i in 6:
		var id:String=Model.CATALOG.keys()[group*6+i]
		var spec:Array=Model.CATALOG[id]
		var card:=_product_box(i)
		var on:=product==i
		_panel(card,FERN if on else PALE)
		Art.icon(self,id,Rect2(card.position+Vector2(8,3),Vector2(93,29)))
		_text(card.position.x+4,card.position.y+46,101,spec[0],11,PALE if on else INK,HORIZONTAL_ALIGNMENT_CENTER)
	var offer:Dictionary=plan.quote(farm,_product())
	var spec:Array=Model.CATALOG[_product()]
	_text(398,281,103,"%d × %d칸"%[spec[1],spec[2]],12,DIM)
	_text(488,281,128,_money(offer.price),14,CLAY,HORIZONTAL_ALIGNMENT_RIGHT)
	_button(OK,"Enter  주문서 보기" if offer.reason=="" else offer.reason,FERN if offer.reason=="" else Color("dac8af"),INK if offer.reason!="" else PALE)

func _remodel()->void:
	_bar("마감  %d / 4"%(sample+1))
	_panel(Rect2(396,94,222,191),PALE)
	_text(407,120,200,Model.FINISH[sample],18,INK)
	_text(407,142,200,Model.WORKS[sample-1] if sample else "따뜻한 구들방과 한지 창",12,DIM)
	draw_line(Vector2(408,154),Vector2(606,154),Color("d4c3a7"))
	if sample<=plan.tier:
		_text(407,186,200,"시공을 마친 마감이에요.",13,FERN)
		_text(407,211,200,"언제든 무료로 다시 바꿔요.",12,DIM)
		_text(407,258,200,"기존 가구와 배치를 유지해요.",12,INK)
		_button(OK,"현재 마감" if sample==plan.finish else "Enter  이 마감으로 바꾸기")
		return
	var q:Dictionary=plan.estimate(farm,sample)
	_text(407,175,200,"시공비",12,DIM)
	_text(475,175,130,_money(q.price),15,CLAY,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in q.needs.size():
		var id:String=q.needs.keys()[i]
		_text(407,201+i*23,97,Model.MATERIALS[id],12,DIM)
		_text(492,201+i*23,113,"%d / %d개"%[farm.item_count(id),q.needs[id]],12,FERN if farm.item_count(id)>=q.needs[id] else CLAY,HORIZONTAL_ALIGNMENT_RIGHT)
	_text(407,272,200,"보유 / 필요   ·   %s부터 시공"%Model.Wings.NAMES[Model.TIERS[sample-1]-1],11,DIM)
	_button(OK,"Enter  공사 견적 확인" if q.reason=="" else q.reason,FERN if q.reason=="" else Color("dac8af"),PALE if q.reason=="" else INK)

func _preview()->void:
	var item:Dictionary=plan.items[moving]
	var wh:=Model.size_of(item.kind,turn)
	var rect:=_box_for(FLOOR,Rect2i(tile,wh))
	var allowed:bool=plan.fits(moving,room,tile.x,tile.y,turn,palette)
	var color:=Color("b8f4c4") if allowed else Color("ff6852")
	draw_rect(rect,Color(color,0.5))
	Art.item(self,item.kind,rect,turn,palette)
	draw_rect(rect.grow(1),color,false,2)
	_text(396,45,222,"가구 옮기기",16,INK,HORIZONTAL_ALIGNMENT_CENTER)
	_panel(Rect2(396,56,222,127),PALE)
	Art.icon(self,item.kind,Rect2(423,64,167,76),palette)
	_text(397,164,220,"%s    %d × %d칸"%[Model.CATALOG[item.kind][0],wh.x,wh.y],13,INK,HORIZONTAL_ALIGNMENT_CENTER)
	_button(ROTATE,"R  회전")
	_button(DYE,"C  "+Model.COLORS[palette])
	_text(396,249,222,"여기에 놓을 수 있어요." if allowed else "자리 겹침  ·  다른 칸을 골라요.",13,FERN if allowed else CLAY,HORIZONTAL_ALIGNMENT_CENTER)
	_text(396,273,222,"가로 %d칸째    세로 %d칸째"%[tile.x+1,tile.y+1],11,DIM,HORIZONTAL_ALIGNMENT_CENTER)
	_button(PICK,"Enter  놓기",FERN if allowed else Color("ac9680"))
	_button(STORE,"Space  보관",Color("d9c7aa"),INK)

func _confirmation()->void:
	draw_rect(Rect2(0,0,640,360),Color("#011712a8"))
	_panel(Rect2(165,93,310,174),PALE,GOLD,8)
	var remodel:bool=pending.kind=="finish"
	_text(181,125,278,pending.name+(" 공사" if remodel else " 주문"),17,INK,HORIZONTAL_ALIGNMENT_CENTER)
	var parts:=PackedStringArray([_money(pending.price)])
	for id in pending.needs:parts.append("%s %d"%[Model.MATERIALS[id],pending.needs[id]])
	_text(182,155,276,"  ·  ".join(parts),14,CLAY,HORIZONTAL_ALIGNMENT_CENTER)
	_text(181,183,278,"집 전체에 적용합니다. 가구 배치는 그대로예요." if remodel else "가구 한 점을 주문해요. 보관과 이동은 무료예요.",12,DIM,HORIZONTAL_ALIGNMENT_CENTER)
	_button(CANCEL,"Esc  취소",PAPER,INK)
	_button(PAY,"Enter  결제")

func _draw()->void:
	if not visible or farm==null:return
	draw_rect(Rect2(0,0,640,360),INK)
	var style:int=sample if mode==REMODEL else plan.finish
	if expanded:
		paint(self,farm,room,Rect2(20,0,600,360),style)
		return
	_panel(HOUSE.grow(2),Color("b79860"),BLANK,2)
	paint(self,farm,room,HOUSE,style,moving,_index() if mode==PLACEMENT and moving<0 else -1)
	_button(PREV,"Q  <")
	_button(NEXT,">  E")
	_text(64,28,130,"%d   %s   ·   %d칸"%( [room+1,ROOMS[room],plan.rooms] ),14,PALE,HORIZONTAL_ALIGNMENT_CENTER)
	if moving<0:_button(ZOOM,"F  확대")
	_button(EXIT,"Esc",PAPER,INK)
	_panel(Rect2(386,9,242,340),PAPER,BLANK,8)
	if moving<0:
		for i in 3:_button(_tab(i),["배치","새 가구","집수리"][i],INK if i==mode else Color("deceb2"),PALE if i==mode else INK)
		match mode:
			PLACEMENT:_bag()
			CATALOG:_catalog()
			REMODEL:_remodel()
		_text(396,342,88,"Tab  메뉴 전환",10,DIM,HORIZONTAL_ALIGNMENT_CENTER)
		_button(SWAP,"B   배치 "+["A → B","B → A"][plan.side],INK,PALE,11)
	else:_preview()
	_text(15,285,198,Model.FINISH[style]+("  ·  미리 보기" if style!=plan.finish else ""),15,GOLD)
	_text(212,285,161,_money(farm.coins),14,PALE,HORIZONTAL_ALIGNMENT_RIGHT)
	var hints:Array=[
		["방향키로 선택   ·   방 안의 가구를 눌러도 돼요.","Q / E  다른 방   ·   가구는 언제든 꺼내 다시 놓아요."],
		["좌우로 분류   ·   위아래로 가구 선택   ·   Enter 주문","구매한 가구 3종과 6종을 놓으면 휴식 기력 각각 +1"],
		["좌우로 마감 선택   ·   공사한 마감은 무료 교체","마감 한 단계마다 집에서 10분 쉴 때 기력 +1"]]
	var first:String=hints[mode][0]
	var second:String=hints[mode][1]
	if moving>=0:
		first="방향키로 이동  ·  Q / E로 방 변경  ·  Esc 취소"
		second="바닥을 누르면 놓아요. 깔개 위에도 가구를 놓을 수 있어요."
	_text(15,308,358,first,12,PALE)
	_text(15,328,358,notice if notice!="" else second,12,GOLD if notice!="" else LEAF)
	_text(15,348,358,"휴식 보너스  기력 +%d    ·    한 방 9 × 4칸    ·    1~6 방 선택"%plan.comfort(),11,LEAF)
	if not pending.is_empty():_confirmation()
