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

func _input(event:InputEvent)->void:
	if not is_visible_in_tree() or _farm==null: return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if not event.pressed or event.echo: return
		match event.physical_keycode if event.physical_keycode else event.keycode:
			KEY_ESCAPE:
				if confirming: _cancel()
				else: close_view()
			KEY_SPACE: _action()
			KEY_U: _offer()
			KEY_ENTER,KEY_KP_ENTER: _accept()
	elif event is InputEventMouseMotion:
		_hover=get_global_transform_with_canvas().affine_inverse()*event.position
	elif event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if not event.pressed or event.double_click or event.button_index!=MOUSE_BUTTON_LEFT: return
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		if CLOSE.has_point(p):
			if confirming: _cancel()
			else: close_view()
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
	_text(note,49,232,212,12,INK,HORIZONTAL_ALIGNMENT_CENTER)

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
	_text(_row.preview if _row.stage<3 else "설비를 모두 갖췄어요.",282,220,296,11,MUTED)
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
	_text("%d일째   ·   기력 %d   ·   %d원" % [_farm.day,_farm.vitals.stamina,_farm.coins],237,52,256,12,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	_box(CLOSE,IVORY,RIM)
	_text("Esc   취소" if confirming else "Esc   닫기",507,52,84,12,INK,HORIZONTAL_ALIGNMENT_CENTER)
	_scene()
	if confirming: _confirm()
	else: _detail()
	draw_line(Vector2(51,294),Vector2(589,294),RIM)
	var hint:="이틀 일하면 인수할 수 있어요. 일손을 도우면 %s 기술이 늘어요." % _farm.Progress.SKILL_NAMES[_row.field]
	if _row.stage>0: hint=_row.recipe if index==5 else "다른 곳에 다녀와도 작업은 계속돼요. 완성되면 판매하세요."
	elif _row.shifts>=2: hint="여기서 계속 품삯을 받거나, 인수해서 직접 운영할 수 있어요."
	_text(_notice if not _notice.is_empty() else hint,47,319,546,12,GREEN if not _notice.is_empty() else MUTED,HORIZONTAL_ALIGNMENT_CENTER)
