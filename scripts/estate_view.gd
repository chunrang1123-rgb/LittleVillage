extends Control
## A visit with one owner. Inputs are gestures; payment and work are committed
## only on the last step by the farm's authoritative cooperative.
signal closed
const Art=preload("res://scripts/minhwa_art.gd")
const INK:=Color("#243e36")
const GREEN:=Color("#245c47")
const CLOVER:=Color("#3f7859")
const MUTED:=Color("#705f46")
const BROWN:=Color("#93532d")
const GOLD:=Color("#ffdb86")
const IVORY:=Color("#fff8e9")
const PAPER:=Color("#f7ebcf")
const RIM:=Color("#cdb890")
const LOCK:=Color("#e6d9bf")
const CLOSE:=Rect2(507,35,84,25)
const ACTION:=Rect2(51,246,289,36)
const UPGRADE:=Rect2(350,246,239,36)
const ACCEPT:=Rect2(286,200,139,32)
const CANCEL:=Rect2(435,200,146,32)
const OWNED:=["우리 밭","우리 목장","우리 산","우리 광산","우리 가게","우리 땅"]
const PORTRAITS:=[["village_life",13],["neighbors",11],["neighbors",15],["neighbors",6],["neighbors",10],["neighbors",1]]
const TOOLS:=[
	[["implements",0],["implements",15],["implements",2],["crops",3]],
	[["implements",1],["implements",11],["implements",10],["implements",5]],
	[["supplies",1],["implements",2],["implements",6],["implements",3]],
	[["supplies",0],["supplies",12],["implements",13],["supplies",13]],
	[["supplies",3],["supplies",1],["supplies",10],["market_life",3]],
	[["implements",10],["implements",0],["implements",10],["market_life",1]]
]
const TIPS:=[
	["단단한 흙부터 잘게 깨 봐.","두 알씩, 너무 깊지 않게.","잎 대신 뿌리 쪽에 물을 줘.","밑동을 잡고 살짝 돌려 봐."],
	["짚은 짧게 썰어 줘.","여물통에 골고루 나눠 줘.","젖은 볏짚부터 걷어 내자.","천천히, 소가 놀라지 않게."],
	["뿌리를 잘 펴서 심어 보렴.","흙이 촉촉해질 만큼만.","마른 가지를 먼저 잘라야 해.","나뭇결을 따라 쪼개 보렴."],
	["갱도를 튼튼하게 받쳐 두자.","초록빛이 도는 줄을 찾아봐.","이음새부터 두드려 봐.","구릿빛이 진한 것만 담아."],
	["모판에 흙부터 고르게 펴자.","모종은 아주 살짝 눌러 줘.","시든 잎부터 떼어 내면 돼.","싱싱한 채소를 맨 앞줄에 놔."],
	["큰 돌은 밭둑에 쌓아 두자.","물이 잘 빠지게 돋워 봐.","물길을 열어 줄래?","잘 익은 것부터 담아 보렴."]
]
const SWITCH:=Rect2(56,213,200,26)
var shop_view:=preload("res://scripts/shop_view.gd").new()
var large:=false
var field_confirm:=""
var _field_quote:=[]
var _pick:=""
const CROP_LEFT:=Rect2(278,81,24,26)
const CROP_RIGHT:=Rect2(403,81,24,26)
var index:=0
var step:=0
var confirming:=false
var _farm
var _row:Dictionary={}
var _hover:=Vector2(-1,-1)
var _notice:=""
var _clock:=0.0
var _pulse:=0.0
var _font:=SystemFont.new()
var _skins:={}

func _ready()->void:
	add_child(shop_view)
	shop_view.closed.connect(_shop_done)
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events=false
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	_font.allow_system_fallback=true

func open_view(farm,slot:int)->void:
	if farm==null or slot<0 or slot>=PORTRAITS.size(): return
	_farm=farm
	index=slot
	large=false
	field_confirm=""
	_pick=""
	_row=farm.coop.rows(farm)[index]
	step=0
	confirming=false
	_clock=0.0
	_pulse=0.0
	_notice=""
	_hover=Vector2(-1,-1)
	show()
	queue_redraw()

func close_view()->void:
	if not visible: return
	hide()
	shop_view.close_view()
	field_confirm=""
	large=false
	confirming=false
	step=0
	_farm=null
	_row={}
	closed.emit()

func _process(delta:float)->void:
	if not is_visible_in_tree() or _farm==null: return
	_clock+=delta
	_pulse=maxf(0,_pulse-delta)
	queue_redraw()

func _refresh()->bool:
	# Refuse a stale confirmation or a changed shift instead of silently buying
	# a different upgrade or selling goods on a click meant to start production.
	var current:Dictionary=_farm.coop.rows(_farm)[index]
	var same:bool=current.stage==_row.stage and current.shifts==_row.shifts and current.batches==_row.batches and current.ready==_row.ready and current.item_id==_row.item_id
	_row=current
	if not same:
		confirming=false
		step=0
		_notice="작업 상황이 달라졌어요. 한 번 더 확인해 주세요."
	queue_redraw()
	return same

func _tasks()->Array:
	return _row.tasks if _row.stage==0 else ["제철 채소 거두기","바구니에 담기"]

func _action()->void:
	if confirming or not _refresh(): return
	if not _row.can_act:
		step=0
		_notice=_row.reason
		return
	if index==4 and _row.stage>0 and not _row.ready:
		shop_view.open_view(_farm)
		return
	_pulse=0.54
	if (_row.stage==0 or _row.id=="land") and step==0:
		step=1
		_notice="%s 완료  ·  한 번 더 눌러 %s" % _tasks()
		return
	_notice=_farm.coop.act(_farm,index)
	step=0
	_row=_farm.coop.rows(_farm)[index]

func _offer()->void:
	if confirming or not _refresh(): return
	if step>0:
		_notice="일손을 마친 뒤 다시 살펴보세요."
		return
	if not _row.can_upgrade:
		_notice=_row.upgrade_reason
		return
	confirming=true
	_notice="Enter로 확정하거나 Esc로 돌아갑니다."

func _accept()->void:
	if not confirming or not _refresh(): return
	confirming=false
	_notice=_farm.coop.upgrade(_farm,index)
	_row=_farm.coop.rows(_farm)[index]
	if _row.stage>0: _pulse=0.54

func _cancel()->void:
	confirming=false
	_notice="취소했어요. 비용은 들지 않았습니다."
	queue_redraw()

func _shop_done()->void:
	if _farm==null or not visible: return
	_row=_farm.coop.rows(_farm)[index]
	_notice="직원에게 판매를 맡겼어요. 창을 닫으면 시간이 흘러요." if shop_view.listed else ""
	queue_redraw()

func _toggle()->void:
	if index!=5 or _row.stage==0 or confirming or step>0 or field_confirm!="": return
	large=not large
	_notice=""
	queue_redraw()

func _cycle_crop(delta:int)->void:
	var field=_farm.coop.field
	if field_confirm!="" or field.planted():return
	var options:Array=field.choices(_farm)
	var j:=maxi(0,options.find(_pick))
	_pick=options[posmod(j+delta,options.size())]
	_notice=""
	queue_redraw()

func _bulk_action(ship:bool,confirm:bool)->void:
	var field=_farm.coop.field
	var info:Dictionary=field.info(_farm,_pick)
	var offer:=[_farm.day,field.start,info.id,info.size,info.cost,info.delivery,info.energy]
	if field_confirm!="":
		if confirm:
			if _field_quote!=offer:
				_notice="밭의 조건이 달라졌어요. 한 번 더 확인해 주세요."
			else:
				_notice=field.act(_farm,field_confirm=="ship",_pick)
				_pick=""
			field_confirm=""
	elif info.reason!="": _notice=info.reason
	elif ship or not field.planted():
		if not ship or info.can_ship:
			field_confirm="ship" if ship else "plant"
			_field_quote=offer
			_notice=""
	else: _notice=field.act(_farm)
	queue_redraw()

func _back()->void:
	if field_confirm!="": field_confirm=""
	elif large: _toggle()
	elif confirming: _cancel()
	else: close_view()
	queue_redraw()

func _input(event:InputEvent)->void:
	if not is_visible_in_tree() or _farm==null or shop_view.visible: return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if not event.pressed or event.echo: return
		var k:int=event.physical_keycode if event.physical_keycode else event.keycode
		if large:
			match k:
				KEY_ESCAPE: _back()
				KEY_TAB: _toggle()
				KEY_LEFT,KEY_A: _cycle_crop(-1)
				KEY_RIGHT,KEY_D: _cycle_crop(1)
				KEY_SPACE: _bulk_action(false,false)
				KEY_F: _bulk_action(true,false)
				KEY_ENTER,KEY_KP_ENTER:
					if field_confirm!="": _bulk_action(false,true)
			return
		match k:
			KEY_TAB: _toggle()
			KEY_ESCAPE: _back()
			KEY_SPACE: _action()
			KEY_U: _offer()
			KEY_ENTER,KEY_KP_ENTER: _accept()
	elif event is InputEventMouseMotion:
		_hover=get_global_transform_with_canvas().affine_inverse()*event.position
	elif event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if not event.pressed or event.double_click or event.button_index!=MOUSE_BUTTON_LEFT: return
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		if CLOSE.has_point(p): _back()
		elif SWITCH.has_point(p): _toggle()
		elif large:
			if field_confirm!="":
				if ACCEPT.has_point(p): _bulk_action(false,true)
				elif CANCEL.has_point(p): _back()
			elif CROP_LEFT.has_point(p): _cycle_crop(-1)
			elif CROP_RIGHT.has_point(p): _cycle_crop(1)
			elif ACTION.has_point(p): _bulk_action(false,false)
			elif UPGRADE.has_point(p): _bulk_action(true,false)
		elif confirming:
			if ACCEPT.has_point(p): _accept()
			elif CANCEL.has_point(p): _cancel()
		elif ACTION.has_point(p): _action()
		elif UPGRADE.has_point(p): _offer()

func _box(rect:Rect2,fill:Color,edge:Color,radius:=6)->void:
	var key:=[fill,edge,radius]
	if not _skins.has(key):
		var style:=StyleBoxFlat.new()
		style.bg_color=fill
		style.border_color=edge
		style.set_corner_radius_all(radius)
		style.set_border_width_all(1)
		_skins[key]=style
	draw_style_box(_skins[key],rect)

func _text(s:String,x:float,y:float,w:float,px:int,tint:Color=INK,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	while px>10 and _font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w: px-=1
	draw_string(_font,Vector2(x,y),s,align,w,px,tint)

func _button(box:Rect2,label:String,fill:Color,live:=true)->void:
	if live and box.has_point(_hover): fill=fill.lightened(0.12)
	_box(box,fill if live else LOCK,INK if live else RIM)
	_text(label,box.position.x+3,box.get_center().y+5,box.size.x-6,13,IVORY if live else MUTED,HORIZONTAL_ALIGNMENT_CENTER)

func _scene()->void:
	_box(Rect2(51,77,208,137),Color("#c6e1d9"),RIM,8)
	draw_circle(Vector2(214,101),15,Color("#ffe7a2"))
	var breeze:=sin(_clock*0.38)*7
	for p in [Vector2(80,96),Vector2(166,91)]:
		p.x+=breeze
		draw_rect(Rect2(p-Vector2(16,0),Vector2(31,3)),IVORY)
		draw_rect(Rect2(p-Vector2(8,3),Vector2(14,4)),IVORY)
	draw_colored_polygon(PackedVector2Array([Vector2(52,136),Vector2(99,107),Vector2(117,117),Vector2(150,106),Vector2(197,131),Vector2(233,114),Vector2(258,130),Vector2(258,175),Vector2(52,175)]),Color("#77a48a"))
	draw_rect(Rect2(52,160,206,46),Color("#9cb66f"))
	_box(Rect2(52,189,206,24),Color("#d8b578"),Color("#d8b578"),5)
	Art.sprite(self,"trade_sites",index+(6 if _row.stage>=2 or (confirming and _row.stage>=1) else 0),Rect2(72,85,161,109))
	var guide:Array=PORTRAITS[index]
	Art.sprite(self,guide[0],guide[1],Rect2(56,139+sin(_clock*3.0),52,70))
	var tool:Array=TOOLS[index][int(_row.shifts%2)*2+step]
	if _row.stage>0: tool=["market_life",1 if step or _row.ready else 3]
	var center:=Vector2(225,184)
	var bounce:=sin(PI*_pulse/0.54)
	draw_circle(center,23,INK)
	draw_circle(center,21,IVORY)
	draw_set_transform(center-Vector2(0,5*bounce),-0.50*bounce+0.045*sin(3*_clock))
	Art.sprite(self,tool[0],tool[1],Rect2(-16,-16,32,32))
	draw_set_transform(Vector2.ZERO)
	if _pulse>0:
		for i in 6:
			var pos:=center+Vector2.RIGHT.rotated(i*PI/3.0)*(23+10*bounce)
			draw_rect(Rect2(pos-Vector2(2,2),Vector2(4,4)),Color(GOLD,_pulse*1.8))
	var note:String="누적 %s %d회" % ["수확" if index==5 else "판매",_row.batches]
	if confirming:
		note=_row.next_title+" 운영 예정"
	elif _row.stage==0:
		note=TIPS[index][int(_row.shifts%2)*2+step] if not _row.worked else "오늘도 고마워. 푹 쉬어!"
	if index==5 and _row.stage>0 and not confirming:
		_button(SWITCH,"Tab   큰밭 · 대량 재배",GREEN,step==0)
	else: _text(note,49,232,212,12,INK,HORIZONTAL_ALIGNMENT_CENTER)

func _detail()->void:
	_box(Rect2(270,77,319,77),IVORY,RIM)
	var two_step:bool=_row.stage==0 or _row.id=="land"
	_text(_row.status,282,99,145,13,GREEN)
	_text(_row.stock,406,99,170,11,MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	if two_step:
		var tasks:=_tasks()
		for i in 2:
			var active:bool=i==step and _row.can_act
			var slot:=Rect2(282+i*151,110,142,32)
			_box(slot,GREEN if active else LOCK,GREEN if active else RIM)
			var label:String="완료" if step>i else str(i+1)
			_text(label+"   "+tasks[i],slot.position.x,131,142,12,IVORY if active else MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_text(_row.recipe,282,127,294,13,INK)
		var ratio:=1.0-float(_row.remaining)/float(_row.duration) if _row.processing else (1.0 if _row.ready else 0.0)
		draw_rect(Rect2(282,139,294,4),LOCK)
		draw_rect(Rect2(282,139,294*ratio,4),CLOVER)
	_box(Rect2(270,161,319,72),Color("#f2e3c3"),RIM)
	var label:String=("인수 후 "+_row.next_title if _row.stage==0 else _row.next_title+" 확장") if _row.stage<3 else "확장 완료"
	_text(label,282,181,170,13,BROWN)
	_text("운영 %d단계" % _row.stage if _row.stage>0 else "견습 %d일" % _row.shifts,441,181,135,11,MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	_text(_row.cost,282,202,296,12,INK)
	var preview:String=_row.preview if _row.stage<3 else "설비를 모두 갖췄어요."
	if _row.stage==0:
		preview="%s부터 · 잔금 %d원 부족"%[_row.opens,maxi(0,_row.price-_farm.coins)] if _farm.coins<_row.price else "%s부터 · 인수 자금 마련 완료"%_row.opens
	elif index in [4,5] and _row.stage<3 and _farm.frontier:
		preview=_row.opens+"부터  ·  "+preview
	_text(preview,282,220,296,11,MUTED)
	var action:String=_tasks()[step] if two_step and _row.can_act else _row.action
	_button(ACTION,"Space    "+action,GREEN,_row.can_act)
	_button(UPGRADE,"U    "+_row.upgrade,BROWN,_row.can_upgrade and step==0)

func _confirm()->void:
	_box(Rect2(270,77,319,162),IVORY,RIM)
	_text(_row.title+" 인수" if _row.stage==0 else _row.next_title+" 확장",282,101,295,16,INK)
	_text(_row.cost,282,125,295,12,MUTED)
	_text("소지금  %d원  →  %d원" % [_farm.coins,_farm.coins-_row.price],282,148,295,14,BROWN)
	_text(_row.preview,282,173,294,12,INK)
	_button(ACCEPT,"Enter   확정",BROWN)
	_button(CANCEL,"Esc   취소",GREEN)
	_text("확정하면 비용과 재료를 사용합니다.",60,268,520,13,MUTED,HORIZONTAL_ALIGNMENT_CENTER)

func _draw()->void:
	if not visible or _farm==null: return
	draw_rect(Rect2(0,0,640,360),Color("#10261f9c"))
	_box(Rect2(35,21,570,318),PAPER,RIM,12)
	_box(Rect2(40,26,560,42),INK,GREEN,9)
	draw_rect(Rect2(53,38,3,18),GOLD)
	_text(_row.title if _row.stage==0 else OWNED[index]+"  ·  "+_row.description,67,54,174,17,IVORY)
	var year:=int((_farm.day-1)/112)+1
	_text("%d년 %s %d일   ·   기력 %d   ·   %s" % [year,["봄","여름","가을","겨울"][_farm._season_index()],_farm.season_day(),_farm.vitals.stamina,shop_view._won(_farm.coins)],237,52,256,12,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	_box(CLOSE,IVORY,RIM)
	_text("Esc  취소" if confirming or field_confirm!="" else ("Esc  이전" if large else "Esc  닫기"),507,52,84,12,INK,HORIZONTAL_ALIGNMENT_CENTER)
	if large:
		_draw_field()
		return
	_scene()
	if confirming: _confirm()
	else: _detail()
	draw_line(Vector2(51,294),Vector2(589,294),RIM)
	var hint:="같은 곳에서 8일 일하면 인수 자격이 생겨요. %s 기술도 늘어요." % _farm.Progress.SKILL_NAMES[_row.field]
	if _row.stage>0: hint=_row.recipe if index==5 else "다른 곳에 다녀와도 작업은 계속돼요. 완성되면 판매하세요."
	elif _row.shifts>=8: hint=_row.upgrade_reason if not _row.can_upgrade else "직접 운영하거나, 계속 품삯을 받고 일할 수 있어요."
	if _row.stage>0 and index==4: hint="판매를 마치면 직원 급여를 제외한 금액을 정산하세요." if _row.ready or _row.processing else "Space로 직원 채용과 가게 진열을 관리하세요."
	if _row.stage>0 and index==5: hint="Space는 매일 수확 · Tab은 7일 단위 큰밭 농사"
	_text(_notice if not _notice.is_empty() else hint,47,319,546,12,GREEN if not _notice.is_empty() else MUTED,HORIZONTAL_ALIGNMENT_CENTER)

func _draw_field()->void:
	var f=_farm.coop.field
	var r:Dictionary=f.info(_farm,_pick)
	var line:String="파종 전" if not f.planted() else ("수확할 때예요" if f.ready(_farm) else "수확까지 %d일"%r.remaining)
	_box(Rect2(51,77,206,131),Color("#cedbb2"),RIM)
	_text("큰밭  ·  "+r.name,62,100,181,15,GREEN)
	# Each strip stands for one planted row at first, and a block of parallel
	# rows after mechanisation. The view grows denser along with the farm.
	var rows:int=[0,3,4,5][r.tier]
	var cols:int=4 if r.size==12 else (6 if r.size==24 else (8 if r.size<=96 else 10))
	var stride:=93.0/rows
	var scale:=minf(25,minf(stride-1,184.0/cols))
	for y in rows:
		_box(Rect2(60,108+stride*y,188,stride-4),Color("#99613c"),Color("#74472e"),5)
		if r.tier>=2:
			draw_line(Vector2(62,106+stride*y),Vector2(246,106+stride*y),Color("#4c8d8e"),2)
		for x in cols:
			var at:=Vector2(62+(x+0.5)*184.0/cols,106+(y+0.5)*stride)
			if f.planted() and f.ready(_farm):
				var rect:=Rect2(at-Vector2.ONE*scale*0.5,Vector2.ONE*scale)
				if r.id=="onion":shop_view.Book.Onion.icon(self,r.id,rect)
				else:Art.sprite(self,"crops",shop_view.Book.CROP_ART.find(r.id),rect)
			else:
				draw_circle(at+Vector2(0,3),4,Color("#67402f"))
				if f.planted():
					var size:float=(2+(7-r.remaining)*0.6)*scale/25
					draw_rect(Rect2(at-Vector2(0,4),Vector2(2,8)),GREEN)
					draw_circle(at+Vector2(-3,-2),size,Color("#619842"))
					draw_circle(at+Vector2(4,-5),size,Color("#a3d752"))
	_button(SWITCH,"Tab   텃밭으로 돌아가기",GREEN,field_confirm=="")
	var title:="%s  %d포기"%[r.label,r.size]
	if field_confirm!="":
		var sale:bool=field_confirm=="ship"
		_box(Rect2(270,77,319,162),IVORY,RIM)
		_text("일괄 납품  ·  기준가의 %d%%"%r.contract if sale else "큰밭 종자와 공동 농기계",282,102,287,15)
		_text("%s %d개 → %s"%[r.label,r["yield"],shop_view._won(r.delivery)] if sale else title+"  ·  "+shop_view._won(r.cost),282,131,290,14,BROWN)
		_text("수확과 동시에 판매합니다." if sale else "종자 %d원 + 농기계 임대 %d원"%[r.seeds,r.rent],282,156,290,12)
		_text("작업 기력 %d"%r.energy,282,181,290,12,MUTED)
		_button(ACCEPT,"Enter   확정",BROWN)
		_button(CANCEL,"Esc   취소",GREEN)
	else:
		_box(Rect2(270,77,319,156),IVORY,RIM)
		if not f.planted() and f.phased(_farm):
			_button(CROP_LEFT,"◀",GREEN)
			_button(CROP_RIGHT,"▶",GREEN)
			_text(title,304,99,97,13,GREEN,HORIZONTAL_ALIGNMENT_CENTER)
			var risk:String=_farm.Rates.TIERS[_farm.Rates.tier(_farm,r.id)]
			line="← → 작물  ·  "+risk
		else:_text(title,282,100,145,15,GREEN)
		_text(line,425,99,150,12,BROWN,HORIZONTAL_ALIGNMENT_RIGHT)
		_text("파종비 %s   ·   재배 7일   ·   작업 기력 %d"%[shop_view._won(r.cost),r.energy],282,124,295,12)
		_text("돌봄 %d/2   ·   예상 수확 %d개   ·   누적 %d번"%[r.care,r["yield"],f.cycles],282,147,295,12)
		for i in 7:
			_box(Rect2(283+i*42,159,38,8),CLOVER if i<7-r.remaining else LOCK,RIM,3)
		_text(f.next_step(_farm),282,193,295,11,GREEN)
		var route:="가방에 담아 내 가게나 마트에서 판매"
		if r.contract:
			route="가방에 담기  /  한꺼번에 기준가의 %d%%로 납품"%r.contract
		_text(route,282,216,295,11,MUTED)
		_button(ACTION,"Space    "+r.action,GREEN,r.reason=="")
		_button(UPGRADE,"F   납품 "+shop_view._won(r.delivery) if r.can_ship else ("수확 후 납품" if r.contract else "농장 확장 후 납품"),BROWN,r.can_ship and r.reason=="")
	var note:String=r.reason if r.reason!="" else "다른 날 두 번 돌보면 수확량이 늘어요. 기계화하면 돌봄도 자동화돼요."
	if r.remaining==0 and r.reason=="":
		note="오늘 마트 매입가 %d원 × %d개  ·  가게에서 직접 팔아도 좋아요."%[_farm.sale_prices()[r.id],r["yield"]]
	elif r.reason=="" and not f.planted():
		note="종자 %d원 + 농기계 %d원  ·  임대료 할인 %d%%"%[r.seeds,r.rent,r.rate]
		if f.phased(_farm):note+="  (농수로 · 전문 기술 · 마을 방침)"
	if _notice!="": note=_notice
	_text(note,49,318,541,12,GREEN,HORIZONTAL_ALIGNMENT_CENTER)
