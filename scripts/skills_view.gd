extends Control
## O opens the player's field notebook. All gains and costs live in GameState.
signal closed
signal changed(note: String)

const Art = preload("res://scripts/minhwa_art.gd")
const INK := Color("#342e21")
const MUTED := Color("#69593f")
const PAPER := Color("#f4e8ce")
const CREAM := Color("#fff8e7")
const RIM := Color("#c9b691")
const PINE := Color("#203f36")
const JADE := Color("#2f6951")
const MINT := Color("#d4e9d0")
const GOLD := Color("#ffda86")
const OCHRE := Color("#9b5129")
const CLOSE := Rect2(525,22,77,27)
const USE := Rect2(427,255,161,32)
const MEMORY_HINTS := {
	"farm":"봄 아침 · 만식과 첫 이랑",
	"ranch":"장날 오전 · 태경과 사료 포대",
	"forest":"한낮 정자 · 순덕과 새참",
	"explore":"아침 7시 48분 · 현우의 첫 편지"
}
# Profession emblem, teacher portrait and a serving of the signature dish.
const ILLUSTRATIONS := {
	"farm":["market_life",8,"village_life",13,9],
	"ranch":["supplies",4,"neighbors",11,10],
	"forest":["implements",3,"neighbors",15,8],
	"explore":["implements",13,"village_life",12,12]
}

const LEDGER:=Rect2(253,22,93,27)
var _practice_page:=false
var _pending:=-1
var _practice_notice:=""
const FLIP:=Rect2(355,22,158,27)
var career_page:=false
var focus_class:=0
var selected := 0
var _farm
var _rows: Array[Dictionary]=[]
var _notice := ""
var _font := SystemFont.new()
var _skins := {}
var _hover := Vector2(-1,-1)

func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events=false
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	_font.allow_system_fallback=true

func open_view(farm) -> void:
	_farm=farm
	career_page=false
	_practice_page=false
	_pending=-1
	_practice_notice=""
	focus_class=0
	_rows=_farm.life.rows(farm)
	if _rows.is_empty(): return
	selected=0
	for i in range(_rows.size()):
		if _rows[i].active: selected=i
	_notice=""
	_hover=Vector2(-1,-1)
	show()
	queue_redraw()

func close_view() -> void:
	if not visible: return
	hide()
	_farm=null
	_rows.clear()
	closed.emit()

func _select(index: int) -> void:
	if index<0 or index>=_rows.size(): return
	selected=index
	_notice=""
	queue_redraw()

func _activate() -> void:
	# Free reversible toggle. A stale view must never activate a locked skill.
	var before: String=_farm.life.active
	var id: String=_rows[selected].id
	_rows=_farm.life.rows(_farm)
	if not _rows[selected].unlocked:
		_notice="일손을 익히거나 추천 음식을 맛보세요. 이웃 곁에서 Q로 배울 수도 있어요."
	elif _rows[selected].id==id:
		_notice=_farm.activate_skill(id)
		_rows=_farm.life.rows(_farm)
		if _farm.life.active!=before: changed.emit(_notice)
	queue_redraw()

func _row_box(i: int) -> Rect2:
	return Rect2(34,68+i*58,205,53)

func _press(key: int) -> void:
	if key==KEY_T or key==KEY_TAB:
		_pending=-1
		_practice_notice=""
		if key==KEY_T:
			_practice_page=not _practice_page
			career_page=true
		else:
			_practice_page=false
			career_page=not career_page
		queue_redraw()
		return
	if career_page:
		if _practice_page:
			if key in [KEY_Q,KEY_E]:
				_pick_slot(int(key==KEY_E))
				return
			if key in [KEY_ENTER,KEY_KP_ENTER] and _pending>=0:
				_confirm_slot()
				return
			if key==KEY_ESCAPE and _pending>=0:
				_pending=-1
				_practice_notice=""
				queue_redraw()
				return
			_pending=-1
			_practice_notice=""
		match key:
			KEY_O,KEY_ESCAPE: close_view()
			KEY_DOWN,KEY_S: focus_class=posmod(focus_class+1,6)
			KEY_UP,KEY_W: focus_class=posmod(focus_class-1,6)
			_:
				if key>=KEY_1 and key<=KEY_6: focus_class=key-KEY_1
				elif key>=KEY_KP_1 and key<=KEY_KP_6: focus_class=key-KEY_KP_1
		queue_redraw()
		return
	match key:
		KEY_O,KEY_ESCAPE: close_view()
		KEY_UP,KEY_W: _select(posmod(selected-1,_rows.size()))
		KEY_DOWN,KEY_S: _select(posmod(selected+1,_rows.size()))
		KEY_ENTER,KEY_KP_ENTER: _activate()
		_:
			if key>=KEY_1 and key<=KEY_4: _select(key-KEY_1)
			elif key>=KEY_KP_1 and key<=KEY_KP_4: _select(key-KEY_KP_1)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.echo:
			_press(event.physical_keycode if event.physical_keycode else event.keycode)
	elif event is InputEventMouseMotion:
		_hover=get_global_transform_with_canvas().affine_inverse()*event.position
		queue_redraw()
	elif event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if not event.pressed or event.double_click: return
		var p: Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		if LEDGER.has_point(p) and event.button_index==MOUSE_BUTTON_LEFT:
			_press(KEY_T)
			return
		if FLIP.has_point(p) and event.button_index==MOUSE_BUTTON_LEFT:
			_press(KEY_TAB)
			return
		if career_page:
			if event.button_index==MOUSE_BUTTON_LEFT:
				if CLOSE.has_point(p):
					close_view()
					return
				if _practice_page:
					for slot in 2:
						if _slot_box(slot).has_point(p):
							if slot==_pending:_confirm_slot()
							else:_pick_slot(slot)
							return
				for i in 6:
					if _track(i).has_point(p): _press(KEY_1+i)
			elif event.button_index==MOUSE_BUTTON_WHEEL_UP: _press(KEY_UP)
			elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN: _press(KEY_DOWN)
			queue_redraw()
			return
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: _select(maxi(0,selected-1))
			MOUSE_BUTTON_WHEEL_DOWN: _select(mini(_rows.size()-1,selected+1))
			MOUSE_BUTTON_LEFT:
				if CLOSE.has_point(p): close_view()
				elif USE.has_point(p): _activate()
				else:
					for i in range(_rows.size()):
						if _row_box(i).has_point(p):
							_select(i)
							break

func _box(rect: Rect2, fill: Color, edge: Color, radius:=6) -> void:
	var key:=[fill,edge,radius]
	if not _skins.has(key):
		var style:=StyleBoxFlat.new()
		style.bg_color=fill
		style.border_color=edge
		style.set_corner_radius_all(radius)
		style.set_border_width_all(1)
		_skins[key]=style
	draw_style_box(_skins[key],rect)

func _text(s: String,x: float,y: float,w: float,px: int,tint: Color=INK,align:=HORIZONTAL_ALIGNMENT_LEFT) -> void:
	while px>10 and _font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w: px-=1
	draw_string(_font,Vector2(x,y),s,align,w,px,tint)

func _row(i: int) -> void:
	var row: Dictionary=_rows[i]
	var image: Array=ILLUSTRATIONS[row.id]
	var b:=_row_box(i)
	var y:=b.position.y
	var on:=i==selected
	var hover:=b.has_point(_hover)
	var ink:=CREAM if on else INK
	_box(b,PINE if on else (MINT if hover else CREAM),JADE if on or hover else RIM)
	_text(str(i+1),38,y+31,17,11,GOLD if on else MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	_box(Rect2(58,y+7,39,39),PAPER if on else Color("#f3e6c8"),RIM,18)
	Art.sprite(self,image[0],image[1],Rect2(62,y+11,31,31))
	_text(row.title,106,y+21,82,13,ink)
	_text(str(row.value),205,y+21,20,14,GOLD if on else OCHRE,HORIZONTAL_ALIGNMENT_RIGHT)
	if row.active:
		_box(Rect2(170,y+7,37,17),GOLD if on else JADE,PINE,5)
		_text("사용 중",170,y+19,37,10,PINE if on else CREAM,HORIZONTAL_ALIGNMENT_CENTER)
	for j in range(10):
		var tint: Color = (GOLD if on else JADE) if j<row.value else (Color("#597165") if on else Color("#ded1b5"))
		draw_rect(Rect2(106+12*j,y+32,10,7),tint)

func _bonus(y: float, sheet: String, frame: int, label: String, name_: String, earned: bool) -> void:
	_box(Rect2(268,y,320,32),Color("#e5edd8") if earned else Color("#f4e9d0"),RIM)
	if sheet.is_empty():
		_box(Rect2(278,y+6,27,20),JADE if earned else PINE,PINE,4)
		_text("T",278,y+20,27,12,CREAM,HORIZONTAL_ALIGNMENT_CENTER)
		_text(name_,313,y+20,201,12,PINE)
	else:
		Art.sprite(self,sheet,frame,Rect2(275,y+1,33,30))
		_text(label,313,y+20,55,11,MUTED)
		_text(name_,374,y+21,138,13,PINE)
	_text("완료  +1" if earned else "첫 회  +1",516,y+20,61,11,JADE if earned else OCHRE,HORIZONTAL_ALIGNMENT_RIGHT)

func _detail(row: Dictionary) -> void:
	var image: Array=ILLUSTRATIONS[row.id]
	_box(Rect2(250,68,354,227),CREAM,RIM,8)
	_text(row.skill,268,91,154,17,PINE)
	_text(row.effect,398,90,189,12,JADE,HORIZONTAL_ALIGNMENT_RIGHT)
	_text(row.detail,268,112,180,12,MUTED)
	_text("일손 4회마다 +1  (최대 +2)",422,112,166,11,MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	_bonus(122,image[2],image[3],"곁에서 Q",row.teacher,row.lesson)
	_bonus(158,"bapsang",image[4],"맛보기",row.food,row.tasted)
	_bonus(194,"",0,"",MEMORY_HINTS[row.id],row.get("memory",false))
	_text("능력 2, 4, 7단계에 기력 절약 효과가 커져요.",268,244,320,11,MUTED)
	_text(row.requirement,268,276,150,12,JADE if row.unlocked else MUTED)
	var active: bool=row.active
	var fill:=Color("#e7ddc6")
	if row.unlocked:
		fill=(OCHRE if active else JADE).lightened(0.12 if USE.has_point(_hover) else 0.0)
	_box(USE,fill,PINE if row.unlocked else RIM)
	var button:="사용 해제" if active else ("기술 사용" if _farm.life.active.is_empty() else "이 기술로 변경")
	_text(button if row.unlocked else "아직 배우는 중",USE.position.x,276,USE.size.x,13,CREAM if row.unlocked else MUTED,HORIZONTAL_ALIGNMENT_CENTER)

func _draw() -> void:
	if not visible or _farm==null or _rows.is_empty(): return
	draw_rect(Rect2(0,0,640,360),Color("#101e20ad"))
	_box(Rect2(18,12,604,336),PAPER,RIM,12)
	_box(Rect2(23,17,594,38),PINE,JADE,8)
	draw_rect(Rect2(36,26,3,19),GOLD)
	_text("솜씨 전수" if _practice_page else ("성장 수첩" if career_page else "생활 기술"),49,42,112,17,CREAM)
	_box(LEDGER,GOLD if _practice_page or LEDGER.has_point(_hover) else MINT,RIM)
	_text("T   성장 수첩" if _practice_page else "T   솜씨 전수",253,41,93,12,PINE,HORIZONTAL_ALIGNMENT_CENTER)
	_text("Lv. %d"%_farm.career.level(),165,42,82,15,GOLD)
	_box(FLIP,GOLD if not career_page else MINT,RIM)
	_text("Tab    생활 기술" if career_page else "Tab    성장 · 전문 분야",355,41,158,12,PINE,HORIZONTAL_ALIGNMENT_CENTER)
	_box(CLOSE,GOLD if CLOSE.has_point(_hover) else CREAM,RIM)
	_text("닫기  O",CLOSE.position.x,40,CLOSE.size.x,12,PINE,HORIZONTAL_ALIGNMENT_CENTER)
	if career_page:
		_growth()
		return
	for i in range(_rows.size()): _row(i)
	_detail(_rows[selected])
	draw_line(Vector2(34,306),Vector2(604,306),RIM,1.0)
	var line:="↑↓ 또는 1~4   선택      ·      Enter   사용 / 해제      ·      O 또는 Esc   닫기"
	_text(line if _notice.is_empty() else _notice,34,330,570,12,MUTED if _notice.is_empty() else JADE,HORIZONTAL_ALIGNMENT_CENTER)

func _track(i:int)->Rect2:
	return Rect2(34,67+39*i,238,36)

func _growth()->void:
	var c=_farm.career
	var v=_farm.vitals
	for i in 6:
		var box:=_track(i)
		var pos:float=box.position.y
		var chosen:=focus_class==i
		var id:String=c.IDS[i]
		_box(box,PINE if chosen else CREAM,JADE if chosen else RIM)
		Art.sprite(self,c.ART[i][0],c.ART[i][1],Rect2(41,pos+4,30,28))
		var mastered:bool=c.xp(id)==c.MASTERY
		_text("%d  %s"%[i+1,c.TITLES[i]],78,pos+17,69,12,CREAM if chosen else PINE)
		if id in c.practice.tracks:
			_text("전수",146,pos+17,28,10,GOLD if chosen else JADE)
		_text(("달인 " if mastered else "%d단계   "%c.rank(id))+"%d/200"%c.xp(id),177,pos+17,84,11,GOLD if chosen else OCHRE,HORIZONTAL_ALIGNMENT_RIGHT)
		draw_rect(Rect2(77,pos+24,183,5),Color("#53736a") if chosen else RIM)
		draw_rect(Rect2(77,pos+24,183.0*c.xp(id)/c.MASTERY,5),GOLD if chosen else JADE)
	if _practice_page:
		_practice_detail()
		return
	var total:int=c.total()
	_box(Rect2(283,67,321,84),CREAM,RIM)
	_text("Lv. %d"%c.level(),297,91,92,17,PINE)
	_text("최고 레벨" if total==1200 else "다음 레벨까지  경험 %d"%(20-total%20),365,91,225,12,OCHRE,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(298,102,291,6),RIM)
	draw_rect(Rect2(298,102,291*(1.0 if total==1200 else (total%20)/20.0),6),JADE)
	for i in 3:
		_text(["체력","기력","마나"][i]+"  %d"%[v.max_health,v.max_stamina,v.max_mana][i],298+98*i,134,94,13,[Color("#ab4638"),JADE,Color("#446ca5")][i])
	var id:String=c.IDS[focus_class]
	var extra:int=c.bonus(id)
	var mastered:bool=c.xp(id)==c.MASTERY
	_box(Rect2(283,158,321,139),CREAM,RIM)
	_text(c.MASTERS[focus_class] if mastered else c.SKILLS[focus_class],297,182,156,16,PINE)
	_text("오늘  +%d / 2"%c.today(id,_farm.day),455,181,133,12,OCHRE,HORIZONTAL_ALIGNMENT_RIGHT)
	_text(c.JOBS[focus_class],297,207,292,12,MUTED)
	var effects:=["작물 수확량","축산물 생산량","벌목 시 목재","광맥당 광물","전투 공격력"]
	var effect:="입질 여유 +%.1f초   ·   잠수 산소 +%d초"%[extra*0.1,extra*2]
	if focus_class<5: effect=effects[focus_class]+"   +%d"%extra
	_box(Rect2(296,219,295,31),MINT,JADE)
	_text(effect,300,239,287,13,PINE,HORIZONTAL_ALIGNMENT_CENTER)
	_text("오늘 전체 숙련 %d/3 남음  ·  효과 60 / 120 / 200"%c.daily_left(_farm.day),297,276,294,11,MUTED)
	_text("↑↓ 또는 1~6   분야 선택     ·     매일 한 분야당 최대 2씩, 100일이면 달인",34,329,572,12,MUTED,HORIZONTAL_ALIGNMENT_CENTER)


func _slot_box(slot:int)->Rect2:
	return Rect2(294,194+slot*48,299,43)

func _pick_slot(slot:int)->void:
	var c=_farm.career
	var id:String=c.IDS[focus_class]
	_practice_notice=c.practice.reason(_farm,id,slot)
	_pending=slot if _practice_notice.is_empty() else -1
	queue_redraw()

func _confirm_slot()->void:
	var c=_farm.career
	var slot:=_pending
	_pending=-1
	var id:String=c.IDS[focus_class]
	if c.practice.choose(_farm,id,slot):
		_practice_notice="%s 전수 완료   ·   %s   ·   다음 변경은 28일 뒤"%[c.TITLES[focus_class],c.practice.EFFECTS[focus_class]]
		changed.emit(_practice_notice)
	else:
		_practice_notice=c.practice.reason(_farm,id,slot)
	queue_redraw()

func _practice_detail()->void:
	var c=_farm.career
	var book=c.practice
	var earned:Dictionary=book.balance(_farm)
	var id:String=c.IDS[focus_class]
	_box(Rect2(283,67,321,74),CREAM,RIM)
	_text("남은 도장  %d"%earned.left,295,88,133,14,PINE)
	_text("일손 %d  ·  도전 %d  ·  운동 %d"%[earned.work,earned.days,earned.games],427,88,165,11,OCHRE,HORIZONTAL_ALIGNMENT_RIGHT)
	_text("일손·알바 1회마다 하나, 수확 도전은 하루 첫 성공에 하나",295,110,297,11,MUTED)
	_text("운동 2점마다 하나, 겨울엔 종목별 첫 60점에 하나",295,129,297,11,MUTED)
	_box(Rect2(283,147,321,150),CREAM,RIM)
	_text(c.SKILLS[focus_class],295,168,120,14,PINE)
	_text(book.EFFECTS[focus_class],406,168,185,12,JADE,HORIZONTAL_ALIGNMENT_RIGHT)
	_text("두 칸에 서로 다른 분야 선택   ·   바꿀 때 도장 8개",295,186,297,11,MUTED)
	for slot in 2:
		var current:String=book.tracks[slot]
		var name_:String=c.TITLES[c.IDS.find(current)] if current!="" else "빈칸"
		var label:String="%s    %s"%[["Q","E"][slot],name_]
		var box:=_slot_box(slot)
		var y:=box.position.y
		var pending:=_pending==slot
		var block:String=book.reason(_farm,id,slot)
		var can:=block.is_empty()
		_box(box,GOLD if pending else (MINT if can or box.has_point(_hover) else PAPER),JADE if can else RIM)
		_text(label,305,y+18,90,12,PINE)
		_text("도장 %d개   ·   숙련 %d 필요"%[book.price(slot),book.XP[slot]],405,y+18,178,11,MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
		var action:String="여기에 %s 전수받기"%c.TITLES[focus_class] if can else block
		if pending:action="Enter 또는 한 번 더 눌러 확정"
		_text(action,305,y+35,275,11,JADE if can else OCHRE)
	var tip:="↑↓ 또는 1~6  분야 선택    ·    Q / E  칸 선택    ·    28일간 유지"
	if _pending>=0:
		var old_id:String=book.tracks[_pending]
		var replaced:String=c.TITLES[c.IDS.find(old_id)]+" 대신 " if old_id!="" else ""
		tip="%s%s 선택  ·  도장 %d개 사용  ·  28일간 변경 불가  ·  Esc 취소"%[replaced,c.TITLES[focus_class],book.price(_pending)]
	elif _practice_notice!="":tip=_practice_notice
	_text(tip,34,329,572,12,PINE,HORIZONTAL_ALIGNMENT_CENTER)
