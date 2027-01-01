extends Control
## The council ledger only presents the current offer. All eligibility, time,
## votes, money and village changes are settled by the farm after confirmation.
signal closed
const Art=preload("res://scripts/minhwa_art.gd")
const TABS:=["청년회","마을 일손","이장 선거","마을 사업","마을 기록","마을 방향"]
const POLICY_ART:=[["market_life",2],["animals",0],["fishes",5],["mine_props",1]]
const WORK_ART:=[["outings",13],["bapsang",5],["market_life",0],["implements",4]]
const PLAN_ART:=[["market_life",14],["village_life",0],["park",0],["park",6]]
const INK:=Color("183c36")
const PINE:=Color("24594b")
const LEAF:=Color("36806a")
const MUTE:=Color("665e49")
const HONEY:=Color("ffda8f")
const IVORY:=Color("fff9e9")
const SHEET:=Color("f9eecd")
const EDGE:=Color("c9b691")
const RED:=Color("994736")
const CLOSE:=Rect2(548,18,66,24)
const ACTION:=Rect2(435,269,170,30)
const YES:=Rect2(324,221,151,32)
const NO:=Rect2(165,221,147,32)
const PREV:=Rect2(495,96,52,24)
const NEXT:=Rect2(553,96,52,24)
const LOG_PAGE:=5
var tab:=0
var index:=0
var confirming:=false
var receipt:=""
var _farm
var _info:Dictionary={}
var _hover:=Vector2(-1,-1)
var _font:=SystemFont.new()
var _skins:={}
var _clock:=0.0

func _ready()->void:
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events=false
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	_font.allow_system_fallback=true
	set_process(false)

func open_view(farm)->void:
	if farm==null:return
	_farm=farm
	_clock=0.0
	_hover=Vector2(-1,-1)
	_switch(0)
	show()
	set_process(true)

func close_view()->void:
	if not visible:return
	hide()
	set_process(false)
	_farm=null
	_info={}
	confirming=false
	receipt=""
	closed.emit()

func _process(delta:float)->void:
	var last:=floori(_clock*12)
	_clock+=delta
	if last!=floori(_clock*12):queue_redraw()

func _switch(to:int)->void:
	tab=posmod(to,TABS.size())
	index=0
	confirming=false
	receipt=""
	_info=_farm.council.info(_farm)
	queue_redraw()

func _rows()->Array:
	if tab==5:return _info.directions
	return _info.projects if tab==3 else _info.actions

func _offer()->Dictionary:
	if tab==0:return _info.join
	if tab==2:return _info.election
	if tab==4:return {}
	return _rows()[index]

func _pages()->int:
	return maxi(1,ceili(_info.history.size()/float(LOG_PAGE)))

func _select(step:int)->void:
	if tab in [1,3,5]:index=posmod(index+step,_rows().size())
	elif tab==4:index=posmod(index+step,_pages())
	else:return
	receipt=""
	queue_redraw()

func _back()->void:
	if confirming:
		confirming=false
		queue_redraw()
	else:close_view()

func _commit()->void:
	if tab==0 and _info.joined:
		_switch(1)
		return
	if tab==4:
		_select(1)
		return
	var old:=_offer().duplicate(true)
	_info=_farm.council.info(_farm)
	var row:=_offer()
	queue_redraw()
	if not row.reason.is_empty():
		confirming=false
		receipt=row.reason
	elif row!=old:
		confirming=false
		receipt="회관 안건이 바뀌었어요. 내용을 다시 살펴보세요."
	elif not confirming:
		confirming=true
		receipt=""
	else:
		confirming=false
		receipt=_farm.council.act(_farm,row.id)
		_info=_farm.council.info(_farm)

func _tab_box(i:int)->Rect2:
	return Rect2(26+i*99,52,94,30)

func _row_box(i:int)->Rect2:
	return Rect2(234,95+i*52,174,48)

func _input(event:InputEvent)->void:
	if not is_visible_in_tree() or _farm==null:return
	get_viewport().set_input_as_handled()
	if event is InputEventKey:
		if not event.pressed or event.echo:return
		var k:int=event.physical_keycode if event.physical_keycode else event.keycode
		if k in [KEY_F4,KEY_ESCAPE]:_back()
		elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:_commit()
		elif not confirming:
			if k>=KEY_1 and k<=KEY_6:_switch(k-KEY_1)
			elif k>=KEY_KP_1 and k<=KEY_KP_6:_switch(k-KEY_KP_1)
			elif k in [KEY_LEFT,KEY_A] or (k==KEY_TAB and event.shift_pressed):_switch(tab-1)
			elif k in [KEY_RIGHT,KEY_D,KEY_TAB]:_switch(tab+1)
			elif k in [KEY_UP,KEY_W]:_select(-1)
			elif k in [KEY_DOWN,KEY_S]:_select(1)
	elif event is InputEventMouse:
		_hover=get_global_transform_with_canvas().affine_inverse()*event.position
		queue_redraw()
		if not event is InputEventMouseButton or not event.pressed or event.double_click:return
		if event.button_index==MOUSE_BUTTON_RIGHT:
			_back()
		elif confirming:
			if event.button_index!=MOUSE_BUTTON_LEFT:return
			if YES.has_point(_hover):_commit()
			elif NO.has_point(_hover):_back()
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_select(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if CLOSE.has_point(_hover):
				close_view()
				return
			for i in TABS.size():
				if _tab_box(i).has_point(_hover):
					_switch(i)
					return
			if tab==4:
				if PREV.has_point(_hover):_select(-1)
				if NEXT.has_point(_hover):_select(1)
			elif ACTION.has_point(_hover):_commit()
			elif tab in [1,3,5]:
				for i in _rows().size():
					if _row_box(i).has_point(_hover):_select(i-index)

func _box(rect:Rect2,fill:Color,edge:Color,radius:=5)->void:
	var key:=[fill,edge,radius]
	if not _skins.has(key):
		var s:=StyleBoxFlat.new()
		s.bg_color=fill
		s.border_color=edge
		s.set_corner_radius_all(radius)
		s.set_border_width_all(1)
		_skins[key]=s
	draw_style_box(_skins[key],rect)

func _line(s:String,x:float,y:float,w:float,px:int,col:Color=INK,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	while px>10 and _font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
	draw_string(_font,Vector2(x,y),s,align,w,px,col)

func _wrap(s:String,x:int,y:int,w:int,px:int,col:Color,spacing:int,lines:int)->void:
	var rest:=s.strip_edges()
	for i in lines:
		var n:=rest.length()
		if i+1<lines:
			while n>1 and _font.get_string_size(rest.left(n),HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:n-=1
			if n<rest.length() and rest[n]!=" ":
				var gap:=rest.left(n).rfind(" ")
				if gap>n*0.67:n=gap
		_line(rest.left(n),x,y+i*spacing,w,px,col)
		rest=rest.substr(n).strip_edges()
		if rest=="":break

func _button(box:Rect2,label:String,live:=true,quiet:=false)->void:
	var color:=IVORY if quiet else PINE
	if not live:color=Color("e4d9c1")
	elif box.has_point(_hover):color=HONEY if quiet else LEAF
	_box(box,color,EDGE if quiet or not live else INK)
	_line(label,box.position.x+4,box.get_center().y+4,box.size.x-8,12,(INK if quiet else IVORY) if live else MUTE,HORIZONTAL_ALIGNMENT_CENTER)

func _won(value:int)->String:
	var digits:=str(value)
	var i:=digits.length()-3
	while i>0:
		digits=digits.insert(i,",")
		i-=3
	return digits+"원"

func _village()->void:
	var season:=maxi(0,["봄","여름","가을","겨울"].find(_info.season))
	_box(Rect2(26,91,197,214),INK,INK,7)
	var field:=Rect2(29,94,191,112)
	Art.sprite(self,"season_places",season,field,Color.WHITE,false)
	Art.sprite(self,"civic",0,Rect2(67,111,117,82))
	Art.sprite(self,"neighbors",1,Rect2(162,150+sin(_clock*1.8),38,54))
	Art.sprite(self,"neighbors",13,Rect2(45,153+sin(_clock*2.4),35,50))
	for i in 12:
		var p:=Vector2(32+fposmod(i*53+_clock*4+sin(_clock+i)*7,180),99+fposmod(i*31+_clock*(7+i%3*3),100))
		var tone:Color=[Color("ffcecb"),Color("fff6aa"),Color("ffa333"),Color("fffdf8")][season]
		draw_rect(Rect2(p,Vector2(1.8,1.8)),Color(tone,0.82))
	_box(Rect2(33,99,68,21),RED if _info.chief else INK,HONEY,4)
	_line(_info.role,36,114,62,12,IVORY,HORIZONTAL_ALIGNMENT_CENTER)
	_line("내 소지금",39,227,62,12,IVORY)
	_line(_won(_info.money),101,227,107,13,IVORY,HORIZONTAL_ALIGNMENT_RIGHT)
	_line("마을 기금",39,248,62,12,HONEY)
	_line(_won(_info.funds),101,248,107,14,HONEY,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(38,258,171,1),Color("497062"))
	_line(_info.term,35,279,179,12,IVORY,HORIZONTAL_ALIGNMENT_CENTER)
	_line("회관 업무   09:00 ~ 18:00",35,296,179,11,Color("c4ddc2"),HORIZONTAL_ALIGNMENT_CENTER)

func _overview(row:Dictionary)->void:
	_line("연임 준비" if _info.chief else "이장 출마 준비",241,112,188,16)
	_line("가입 후 84일부터 출마 가능",435,112,167,12,PINE,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in _info.stats.size():
		var stat:Dictionary=_info.stats[i]
		var ready:bool=stat.value>=stat.need
		var y:int=137+26*i
		_line(stat.title,241,y,65,12)
		draw_rect(Rect2(308,y-9,125,8),Color("ddcfae"))
		draw_rect(Rect2(308,y-9,125*clampf(float(stat.value)/maxi(1,stat.need),0,1),8),LEAF if ready else Color("d59346"))
		var amount:String=_won(stat.value) if i==0 else str(stat.value)
		var need:String=_won(stat.need) if i==0 else str(stat.need)
		_line(amount+" / "+need,439,y,137,12,PINE if ready else MUTE,HORIZONTAL_ALIGNMENT_RIGHT)
		draw_circle(Vector2(594,y-5),6,LEAF if ready else EDGE)
		if ready:draw_polyline(PackedVector2Array([Vector2(591,y-5),Vector2(593,y-3),Vector2(597,y-7)]),IVORY,1.4)
	_line(_info.goal,241,244,364,13,PINE)
	_line(row.reason if row.reason!="" else row.cost,241,287,183,12,MUTE)
	_button(ACTION,"Enter   일손 찾기" if _info.joined else "Enter   "+row.title,_info.joined or row.reason=="")

func _choices(row:Dictionary)->void:
	for i in _rows().size():
		var item:Dictionary=_rows()[i]
		var box:=_row_box(i)
		var selected:=i==index
		var y:float=box.position.y
		_box(box,PINE if selected else (HONEY if box.has_point(_hover) else IVORY),INK if selected else EDGE,6)
		var icon:Array=POLICY_ART[i] if tab==5 else (PLAN_ART[i] if tab==3 else WORK_ART[i])
		Art.sprite(self,icon[0],icon[1],Rect2(241,y+6,37,35))
		_line(item.title,285,y+20,117,13,IVORY if selected else INK)
		var label:String=("사업 %d단계"%item.level if item.level else "미착수") if tab==3 else item.cost
		if tab==5:
			label="현재 추진 중" if item.selected else item.project
		_line(label,285,y+37,116,11,HONEY if selected else MUTE)
	_box(Rect2(416,95,197,204),IVORY,EDGE)
	_line(row.title,427,119,174,15)
	_wrap(row.desc,427,141,174,12,INK,16,3)
	var benefit:String=_info.request if tab==3 else "주 1회   ·   누적 %d회"%_info.service
	var note:String=row.cost
	if tab==5:
		benefit=row.project
		note=row.end+"까지" if _info.chief else "임기 중 한 분야 선택"
	elif tab==3:
		for i in _info.directions.size():
			var choice:Dictionary=_info.directions[i]
			if choice.selected and _farm.council.PRIORITIES[i]==index:
				benefit="주력 산업 연계 · 기금 20% 절약"
	_line(benefit,427,197,175,12,RED)
	draw_rect(Rect2(427,206,175,1),EDGE)
	_line(note,427,223,175,12,PINE)
	_wrap(row.reason if row.reason!="" else row.get("preview","지금 시작할 수 있어요."),427,242,174,11,MUTE,15,2)
	_button(ACTION,"Enter   "+("방향 결정" if tab==5 else ("사업 결정" if tab==3 else "일손 보태기")),row.reason=="")

func _election(row:Dictionary)->void:
	var votes:int=clampi(_info.votes,0,31)
	_line("예상 지지표",241,116,161,16)
	_line("%d / 31표"%votes,396,116,204,19,PINE if votes>=16 else RED,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 31:
		var p:=Vector2(245+22*(i%16)+11*floori(i/16.0),128+18*floori(i/16.0))
		_box(Rect2(p,Vector2(15,14)),LEAF if i<votes else Color("e4d7b9"),PINE if i<votes else EDGE,3)
		if i<votes:draw_circle(p+Vector2(7.5,7),2.5,IVORY)
	_line("이웃과 사흘 인사하면 인맥이 늘어요. 봉사도 골고루 해 봐요.",241,181,360,12,MUTE)
	_line(row.desc,241,207,366,13)
	var hint:="지금 투표하면 결과가 마을 기록에 남아요." if votes>=16 else "과반에 못 미쳐요. 내년 겨울에 다시 출마할 수 있어요."
	_wrap(row.reason if row.reason!="" else hint,241,230,364,13,RED if row.reason!="" or votes<16 else PINE,17,2)
	_line(row.cost,241,288,185,12,MUTE)
	_button(ACTION,"Enter   "+row.title,row.reason=="")

func _history()->void:
	_line("마을 회의록",241,114,157,16)
	_line("%d / %d"%[index+1,_pages()],394,113,90,12,MUTE,HORIZONTAL_ALIGNMENT_RIGHT)
	_button(PREV,"이전",_pages()>1,true)
	_button(NEXT,"다음",_pages()>1,true)
	if _info.history.is_empty():
		Art.sprite(self,"village_life",6,Rect2(364,127,112,95))
		_line("청년회에 가입하면 활동이 기록돼요.",240,257,370,13,MUTE,HORIZONTAL_ALIGNMENT_CENTER)
	for i in LOG_PAGE:
		var j:=index*LOG_PAGE+i
		if j>=_info.history.size():break
		var y:=127+35*i
		draw_rect(Rect2(240,y,365,1),EDGE)
		draw_circle(Vector2(248,y+17),3,RED if j==0 else PINE)
		_wrap(_info.history[j],259,y+14,346,12,INK,15,2)

func _dialog(row:Dictionary)->void:
	draw_rect(Rect2(0,0,640,360),Color("0d211fd4"))
	_box(Rect2(147,90,346,179),IVORY,HONEY,9)
	_line(row.title,164,119,311,17)
	_wrap(row.desc,165,143,309,13,INK,18,2)
	_box(Rect2(164,177,312,30),SHEET,EDGE)
	_line("회의 30분 · 임기 만료 전 변경은 112일 후 가능" if tab==5 else row.cost,171,197,298,13,RED,HORIZONTAL_ALIGNMENT_CENTER)
	_button(NO,"Esc   취소",true,true)
	_button(YES,"Enter   확정")

func _draw()->void:
	if not visible or _farm==null:return
	draw_rect(Rect2(0,0,640,360),Color("112924b8"))
	_box(Rect2(16,14,612,337),Color("0e29259c"),Color("0e29259c"),12)
	_box(Rect2(13,10,614,337),PINE,INK,11)
	_box(Rect2(19,47,602,263),SHEET,EDGE,7)
	_line("솔내마을 회관",30,36,185,18,IVORY)
	var now:int=_farm.minute_of_day
	_line("%d년 차  ·  %s %d일   %02d:%02d"%[_info.year,_info.season,_info.day,now/60,now%60],231,35,280,14,HONEY,HORIZONTAL_ALIGNMENT_RIGHT)
	_button(CLOSE,"Esc 닫기",true,true)
	for i in TABS.size():
		var b:=_tab_box(i)
		var selected:=tab==i
		_box(b,PINE if selected else (HONEY if b.has_point(_hover) else IVORY),INK if selected else EDGE)
		_line("%d   %s"%[i+1,TABS[i]],b.position.x+3,72,b.size.x-6,13,IVORY if selected else PINE,HORIZONTAL_ALIGNMENT_CENTER)
	var row:=_offer()
	_village()
	match tab:
		0:_overview(row)
		1,3,5:_choices(row)
		2:_election(row)
		4:_history()
	if receipt!="":_wrap(receipt,29,324,582,12,HONEY,15,2)
	else:
		var nav:=" ↑↓ 고르기    ·   " if tab in [1,3,5] else ""
		_line("← →  메뉴    ·   "+nav+("↑↓ 쪽 넘기기" if tab==4 else "Enter  자세히 보기")+"    ·    Esc  나가기",27,334,585,12,IVORY,HORIZONTAL_ALIGNMENT_CENTER)
	if confirming:_dialog(row)
