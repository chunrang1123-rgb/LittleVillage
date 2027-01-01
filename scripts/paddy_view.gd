extends Control
signal closed
const Art=preload("res://scripts/paddy_art.gd")
const Logic=preload("res://scripts/paddy.gd")
const Ding=preload("res://scripts/neighborhood_sound.gd")
const INK:=Color("233732")
const PAPER:=Color("fff3d6")
const PINE:=Color("21604e")
const WHEAT:=Color("ffdc91")
const JADE:=Color("a3ebc2")
const SEASONS:=["봄","여름","가을","겨울"]
const WEATHER:={"Clear":"맑음","Wind":"바람","Rain":"비","Snow":"눈"}
const ZONE:=Rect2(434,42,195,190)
const BUTTON:=Rect2(430,256,195,53)
const Jobs=preload("res://scripts/rice_jobs.gd")
var jobs:=Jobs.new()
var marsh:=preload("res://scripts/marsh_view.gd").new()
const HINTS:=[
	"봄 1~24일   논갈이 후 볍씨 뿌리고 논에 물 대어 써레질",
	"봄 9~28일   못자리 만든 지 나흘이 지나면 모내기",
	"모내기 나흘 뒤 피 뽑기  ·  이삭이 패면 이틀 뒤 먹노린재 찾기",
	"여름   중간물떼기 → 이삭이 팰 때 깊은 물 → 얕은 물",
	"가을   수확 닷새 전 물 빼기  ·  벼 베기 → 탈곡",
	"겨울   볏짚을 갈아 넣으면 내년 논에 거름이 돼요."
]
var _art:=Art.new()
var _font:=SystemFont.new()
var _f
var _p
var _clock:=0.0
var _audio:=false
var _voice:=AudioStreamPlayer.new()
var choice:=0
var rows:=0
var work:=false
var note:=""
var _hint_left:=0.0
var _help:=false
var _confirm:=""
var _pulse:=0.0

func _ready()->void:
	hide()
	set_process(false)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	texture_filter=TEXTURE_FILTER_NEAREST
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	_voice.volume_db=-14
	add_child(_voice)
	add_child(marsh)

func open_view(farm,sound_on:=true)->void:
	jobs.stop()
	_f=farm
	_p=farm.paddy
	_audio=sound_on and DisplayServer.get_name()!="headless"
	choice=_p.variety
	_confirm=""
	_hide_notes()
	_clock=0
	_pulse=0
	_help=false
	work=false
	rows=0
	show()
	set_process(true)
	queue_redraw()

func _hide_notes()->void:
	note=""
	_hint_left=0

func close_view()->void:
	if not visible:return
	hide()
	set_process(false)
	jobs.stop()
	if marsh.visible:marsh.close_view()
	_voice.stop()
	work=false
	_confirm=""
	closed.emit()

func _process(dt:float)->void:
	if marsh.visible:return
	_clock+=dt
	if jobs.busy():jobs.tick(self,dt)
	_pulse=maxf(0,_pulse-dt)
	_hint_left=maxf(0,_hint_left-dt)
	if _hint_left<=0:note=""
	queue_redraw()

func _ding(rate:float)->void:
	if _audio:
		if not _voice.stream:_voice.stream=Ding.sound("bell")
		_voice.pitch_scale=rate
		_voice.play()

func _say(line:String)->void:
	note=line
	_hint_left=4.2

func _cancel()->void:
	if jobs.busy():jobs.stop()
	elif _help:_help=false
	elif work or _confirm!="":
		work=false
		rows=0
		_confirm=""
		_hide_notes()
	else:close_view()

func _act()->void:
	if _confirm!="":
		_say(_p.expand(_f) if _confirm=="expand" else _p.eat(_f))
		_confirm=""
		return
	var why:String=_p.why(_f,choice)
	if why!="":
		_say(why)
		return
	if _p.job() in [Logic.TILL,Logic.LEVEL,Logic.SEED,Logic.THRESH]:
		jobs.start(self,_p.job())
		return
	if _p.stage in [Logic.TRAY,Logic.PLANTED] and not work:
		work=true
		rows=0
		_hide_notes()
		return
	if work and rows<4:return
	_say(_p.perform(_f,choice))
	_pulse=1.7
	work=false
	rows=0
	_ding(1.2)

func _stroke(direction:int)->void:
	if not work:return
	if direction!=(1 if rows%2==0 else -1):
		_say("고랑 끝에서 방향을 돌려요. 표시된 화살표를 눌러 주세요.")
		return
	rows+=1
	_hide_notes()
	_ding(.68+rows*.15)
	if rows==4:_act()

func _ask(kind:String)->void:
	if work:return
	_hide_notes()
	if _confirm==kind:_act()
	elif kind=="expand":
		if (_p.stage==Logic.FALLOW and _p.tilled) or _p.tier==3 or _p.cuts<_p.tier or _p.yr(_f)<=_p.tier or _p.stage in [Logic.TRAY,Logic.PLANTED] or _f.coins<Logic.EXPAND[_p.tier]:
			_say(_p.expand(_f))
			return
		_confirm=kind
	elif _p.rice+_p.premium==0:_say("곳간에 쌀이 없어요.")
	else:_confirm=kind

func _select(i:int)->void:
	if _p.depth_option(_f):
		_say(_p.change(_f,i))
		_ding(.65+i*.23)
	elif _p.stage==Logic.FALLOW and i<2:
		choice=i
		_hide_notes()
		_ding(1+i*.2)

func _press(k:int)->void:
	if k==KEY_ESCAPE:_cancel()
	elif k==KEY_F6:close_view()
	elif jobs.busy():jobs.press(self,k)
	elif k==KEY_H:_help=not _help
	elif _help:_help=false
	elif work:
		if k in [KEY_RIGHT,KEY_D,KEY_LEFT,KEY_A]:_stroke(1 if k in [KEY_RIGHT,KEY_D] else -1)
	elif _confirm=="" and k==KEY_M:marsh.open_view(_f,_audio)
	elif _confirm=="" and (k==KEY_C or (_p.depth_option(_f) and k in [KEY_E,KEY_SPACE,KEY_ENTER,KEY_KP_ENTER])):
		if _p.problem(_f)>0 and (_p.care&_p.problem(_f))==0:jobs.start(self,Jobs.MENU)
		elif _p.depth_option(_f):_say(_p.alert(_f)+"   ·   수문만 확인해 주세요.")
		else:_say("모가 뿌리내린 뒤에 풀과 벌레를 살펴봐요.")
	elif k in [KEY_E,KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:_act()
	elif k==KEY_X:_ask("expand")
	elif k==KEY_B:_ask("bowl")
	elif _confirm=="": 
		if k in [KEY_1,KEY_2,KEY_3]:_select(k-KEY_1)
		elif k in [KEY_KP_1,KEY_KP_2,KEY_KP_3]:_select(k-KEY_KP_1)
		elif k in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
			var dir:=1 if k in [KEY_RIGHT,KEY_D] else -1
			_select(posmod(_p.gate+dir,3) if _p.depth_option(_f) else 1-choice)

func _hit(pos:Vector2)->void:
	if pos.y<34 and pos.x>=528:_cancel()
	elif jobs.busy():jobs.click(self,pos)
	elif _help:_help=false
	elif pos.y>320:
		if pos.x<138:_help=true
		elif pos.x<300:_ask("bowl")
		elif pos.x<471:_ask("expand")
		else:_press(KEY_M)
	elif work and pos.y>=248:
		if pos.x<428:_stroke(-1 if pos.x<215 else 1)
	elif BUTTON.has_point(pos):_press(KEY_SPACE)
	elif _confirm=="" and pos.y>247 and pos.x<427:
		_select(clampi(floori((pos.x-12)/(136 if _p.depth_option(_f) else 202)),0,2))

func _input(event:InputEvent)->void:
	if not is_visible_in_tree() or marsh.visible:return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		var k:int=event.physical_keycode if event.physical_keycode else event.keycode
		if event.pressed and not event.echo:_press(k)
		elif not event.pressed and k in [KEY_SPACE,KEY_ENTER,KEY_E]:jobs.held=false
	elif event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if not event.pressed:jobs.held=false
		elif event.button_index==MOUSE_BUTTON_RIGHT:_cancel()
		elif event.button_index==MOUSE_BUTTON_LEFT:_hit(get_global_transform_with_canvas().affine_inverse()*event.position)
	queue_redraw()

func box(x:int,y:int,w:int,h:int,color:Color)->void:
	draw_rect(Rect2(x,y,w,h),color)

func line(text:String,x:int,y:int,w:int,sz:int,color:Color,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	draw_string(_font,Vector2(x,y),text,align,w,sz,color)

func mid(text:String,x:int,y:int,w:int,sz:int,color:Color)->void:
	line(text,x,y,w,sz,color,HORIZONTAL_ALIGNMENT_CENTER)

func _panel()->void:
	box(437,45,195,190,Color(.14,.14,.16,.4))
	draw_rect(ZONE,INK)
	draw_rect(ZONE.grow(-4),Color("818458"),false,1)
	var title:String=Logic.PLAN[_p.phase(_f)]
	if _p.stage in [Logic.FALLOW,Logic.TRAY] or _p.bundled:title=Logic.JOBS[_p.job()]
	if _p.stage==Logic.FALLOW and _p.date(_f)>24:title="쉬는 논"
	if _p.stage==Logic.STUBBLE:title="벼를 벤 논"
	if _p.stage==Logic.MULCHED:title="월동 중"
	line("다랑논  %d단"%_p.tier,448,65,90,13,WHEAT)
	line("수확 %d회"%_p.cuts,524,65,91,11,PAPER,HORIZONTAL_ALIGNMENT_RIGHT)
	box(447,74,169,1,Color("6e8263"))
	line(Logic.TYPES[choice]+"  ·  "+title,448,94,168,14,JADE)
	var left:=""
	var right:=""
	match _p.stage:
		Logic.FALLOW:
			left="새벽쌀    이른 수확"
			right="달빛찰    두 포 더 수확 / 단"
		Logic.TRAY:
			left="못자리  %d일째"%(_p.date(_f)-_p.sow+1)
			right="벼가 뿌리내릴 때까지 기다려요."
		Logic.PLANTED:
			left="수위  "+Logic.GATES[_p.actual(_f.weather_name()=="Rain")]+"    목표  "+_p.gates_for(_f)
			right="물 관리 %d%%  ·  종합 %d점"%[_p.quality(),_p.score_today(_f)] if _p.total else "내일 아침부터 물 관리 기록"
		_:
			left=("이웃이 거둔 쌀" if _p.recovered else "이번 수확")+"   %d포"%_p.previous
			right="역대 최고   %d포"%_p.best
	line(left,448,115,169,11,PAPER)
	line(right,448,133,169,11,PAPER)
	if _p.stage==Logic.PLANTED:
		box(449,141,164,4,Color("5b695c"))
		box(449,141,int(1.64*_p.score_today(_f)),4,WHEAT)
		box(567,139,2,8,PAPER)
	else:box(447,145,169,1,Color("6e8263"))
	line("곳간     쌀 %d  ·  특등미 %d포"%[_p.rice,_p.premium],448,166,169,12,WHEAT)
	line("마트 납품  %d원"%_p.proceeds(),448,185,169,12,PAPER)
	if _p.depth_option(_f):
		line(_p.alert(_f),448,205,169,12,JADE)
		line("종합 72점부터 특등미",448,221,169,10,PAPER)
		return
	line("동쪽 마을 마트에서 P",448,205,169,11,JADE)
	line("내년 거름 +2포 / 단" if _p.stage==Logic.MULCHED else "겨울 거름 사용 중" if _p.fertile else "쌀 225원   ·   특등미 310원",448,221,169,10,PAPER)

func _options()->void:
	var items:=[]
	var idx:=-1
	var caption:=""
	var charge:=""
	if work:
		items=["←   왼쪽 고랑","오른쪽 고랑   →"]
		idx=1-rows%2
		caption="고랑을 따라  %d / 4"%rows
		charge="방향키 또는 클릭"
	elif _confirm!="":
		items=["논을 넓힐까요?  %d원"%Logic.EXPAND[_p.tier] if _confirm=="expand" else "쌀 한 포로 솥밥을 지을까요?"]
		caption="Space  확인"
		charge="Esc  취소"
	else:
		if _p.stage==Logic.FALLOW:
			items=["1   새벽쌀    %d원"%(180*_p.tier),"2   달빛찰    %d원"%(300*_p.tier)]
			idx=choice
		elif _p.depth_option(_f):
			items=["1  물 빼기","2  얕게","3  깊게"]
			idx=_p.gate
		else:items=["모가 자라는 중" if _p.stage==1 else "이삭이 고개를 숙였어요." if _p.stage==2 else "볏짚이 내년의 거름이 됩니다."]
		caption="Space  "+Logic.JOBS[_p.job()]
		charge=_p.why(_f,choice)
		if charge=="":charge="기력 %d 소모"%_p.cost(_f,Logic.EFFORT[_p.job()])
		if _p.depth_option(_f):
			caption="C  논 돌보기"
			charge=_p.alert(_f)
	var w:int=406/items.size()
	for i in items.size():
		box(13+w*i,250,w-6,27,PINE if i==idx else Color("ead6ad"))
		mid(items[i],13+w*i,268,w-6,13,PAPER if i==idx else INK)
	var pressure:bool=_p.problem(_f)>0 and not (_p.problem(_f)&_p.care)
	draw_rect(BUTTON,Color("9c452f") if pressure and _confirm=="" else PINE if _p.why(_f,choice)=="" or _confirm!="" else Color("4e635e"))
	mid(caption,432,278,191,14,WHEAT)
	mid(charge,432,297,191,11,PAPER)
	var info:String=_p.explain(_f,choice)
	if work:info="오른쪽부터 한 줄씩 번갈아 끝까지 움직여요."
	line(note if note!="" else info,15,300,405,12,Color("914632") if note!="" else PINE)
	box(0,319,640,41,INK)
	var exp:String="X   개간   %d원"%Logic.EXPAND[_p.tier] if _p.tier<3 else "개간 완료"
	mid("H   농사 달력",0,344,138,13,WHEAT)
	mid("B   솥밥 짓기",138,344,162,13,PAPER)
	mid(exp,303,344,168,13,PAPER)
	mid("M   논둑 탐험",477,344,152,13,JADE)

func _draw()->void:
	box(0,0,640,360,INK)
	_art.draw(self,_f,_clock,rows,work)
	box(0,0,640,33,INK)
	line("솔내 다랑논",15,23,105,16,WHEAT)
	var season:String=SEASONS[_f._season_index()]
	mid("%d년  %s %d일   ·   %s"%[_p.yr(_f),season,_f.season_day(),WEATHER[_f.weather_name()]],119,22,191,13,PAPER)
	mid("기력 %d    ·    %d원"%[_f.vitals.stamina,_f.coins],303,22,219,13,JADE)
	mid("Esc  나가기",531,22,102,12,PAPER)
	if jobs.busy():
		jobs.draw(self)
		return
	box(0,240,640,79,PAPER)
	_panel()
	_options()
	if _pulse>0:
		for i in 17:
			var r:=1.7-_pulse
			box(roundi(78+i*17+sin(i+r*3)*12),roundi(215-90*r+18*sin(i+r*3)),4,3,Color(1,.84,.34,_pulse*.5))
	if _help:
		box(0,0,640,360,Color(.02,.09,.09,.6))
		box(68,44,504,270,INK)
		draw_rect(Rect2(73,49,494,260),WHEAT,false,1.0)
		mid("논 한 해 달력",75,80,490,19,WHEAT)
		for i in HINTS.size():line(HINTS[i],91,103+23*i,467,12,PAPER)
		line("1 물 빼기   ·   2 얕게   ·   3 깊게   /   비가 오면 열린 물길은 한 칸 더",100,250,445,12,WHEAT)
		mid("C  논 돌보기    ·    M  논둑 산책    ·    H  달력 접기",75,289,490,12,JADE)


func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and jobs:jobs.held=false
