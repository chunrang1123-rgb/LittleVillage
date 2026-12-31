extends Control
## Scene-only action minigame. The farm remains paused and applies exactly one
## successful or missed attempt after the returned outcome, never on entry.
signal resolved(outcome:int)
signal cancelled
enum Stage {READY,WAIT,BITE,REEL,RESULT}
const Minhwa = preload("res://scripts/minhwa_art.gd")
const Stream = preload("res://scripts/stream_fishing.gd")
const Rod = preload("res://scripts/fishing_rod.gd")
const CAST_TIME:=0.68
const RELEASE_TIME:=0.14
const LIFT_TIME:=0.68
const INK:=Color("#19322f")
const CREAM:=Color("#f9eacb")
const GOLD:=Color("#ffcf86")
const MINT:=Color("#9de1c8")
const BLUE:=Color("#385b50")
const SPEED:=Rect2(443,12,86,28)
const EXIT:=Rect2(535,12,92,28)
const ACTION:=Rect2(338,293,289,36)
const SCENE:=Rect2(0,44,640,190)
var stage:=Stage.READY
var active:=false
var paused:=false
var slow:=false
var held:=false
var elapsed:=0.0
var animation:=0.0
var wait_time:=2.4
var hook_time:=1.25
var support:=0
var tension:=0.0
var distance:=1.0
var fight_time:=0.0
var outcome:=0
var result_text:=""
var _species:=""
var _rod:=Rod.new()
var _last_end:=Vector2.ZERO
var _hook_dip:=0.0
var _last_pitch:=0.0
var _last_flex:=0.0
var _prior:Control
var _heading:Label
var _state:Label
var _tip:Label
var _button:Label
var _speed:Label
var _exit:Label
var _pull:Label
var _range:Label
var _pet:Label
var _season:="Spring"
var _weather:="Clear"

func _ready()->void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	focus_mode=Control.FOCUS_ALL
	var font:=SystemFont.new()
	font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	font.allow_system_fallback=true
	var th:=Theme.new()
	th.default_font=font
	theme=th
	_heading=_label(Rect2(14,8,205,35),"산골 계곡",20,CREAM)
	_state=_label(Rect2(218,11,222,30),"",13,MINT)
	_speed=_label(SPEED,"속도 [S]",12,CREAM,true)
	_exit=_label(EXIT,"닫기 [Esc]",12,CREAM,true)
	_tip=_label(Rect2(13,240,614,28),"",14,CREAM)
	_pet=_label(Rect2(13,269,614,19),"",11,MINT)
	_pull=_label(Rect2(13,293,302,16),"",11,CREAM)
	_range=_label(Rect2(13,323,302,17),"",11,MINT)
	_button=_label(ACTION,"",16,INK,true)
	_label(Rect2(338,331,289,18),"Space / 마우스 왼쪽 버튼",11,CREAM,true)
	close_cast()

func _label(r:Rect2,caption:String,px:int,ink:Color,center:=false)->Label:
	var l:=Label.new()
	l.position=r.position
	l.size=r.size
	l.text=caption
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",ink)
	l.clip_text=true
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l

func open_cast(farm,location:String="산골 계곡")->void:
	if active: return
	_prior=get_viewport().gui_get_focus_owner()
	_heading.text=location
	_species=farm.fishing.preview_catch(farm)
	_season=farm.season_name()
	_weather=farm.weather_name()
	support=clampi(int(farm.guardians.fishing_chance()),0,30) if farm.get("guardians")!=null else 0
	wait_time=1.6+float(posmod(farm.day*17+farm.fishing.remaining(farm.day)*7,16))*0.1
	hook_time=1.25+support*0.027+0.1*float(farm.career.bonus("water"))
	stage=Stage.READY
	active=true
	paused=false
	held=false
	elapsed=0
	animation=0
	_rod.crank=0
	tension=0
	distance=1
	fight_time=0
	outcome=0
	result_text=""
	show()
	set_process(true)
	grab_focus()
	_refresh()

func close_cast()->void:
	active=false
	held=false
	paused=false
	set_process(false)
	if has_focus(): release_focus()
	hide()
	if is_instance_valid(_prior) and _prior.is_visible_in_tree() and _prior.focus_mode!=Control.FOCUS_NONE:
		_prior.grab_focus()
	_prior=null

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and active:
		paused=true
		held=false
		_refresh()

func _input(event:InputEvent)->void:
	if not active or not visible or not (event is InputEventKey or event is InputEventMouseButton): return
	get_viewport().set_input_as_handled()
	if event is InputEventKey:
		var key:int=event.physical_keycode if event.physical_keycode!=0 else event.keycode
		if key in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER] and not event.pressed:
			held=false
			return
		if not event.pressed or event.echo: return
		if key==KEY_ESCAPE: _escape()
		elif key==KEY_S:
			slow=not slow
			_refresh()
		elif key in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]: _press()
	elif event.button_index==MOUSE_BUTTON_LEFT:
		if not event.pressed:
			held=false
			return
		var at:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		if SPEED.has_point(at):
			slow=not slow
			_refresh()
		elif EXIT.has_point(at): _escape()
		elif ACTION.has_point(at) or SCENE.has_point(at): _press()

func _press()->void:
	if paused:
		paused=false
		_refresh()
		return
	match stage:
		Stage.READY:
			_last_end=_tackle()
			stage=Stage.WAIT
			elapsed=0
		Stage.WAIT:
			_finish(-1,"너무 빨리 낚싯대를 당겼어요.")
		Stage.BITE:
			_last_end=_tackle()
			_last_flex=_rod.bend
			_hook_dip=10.0*smoothstep(0,0.14,elapsed)
			stage=Stage.REEL
			tension=0.2
			fight_time=0.0
			elapsed=0.0
			held=true
		Stage.REEL: held=true
		Stage.RESULT: _deliver()
	_refresh()

func _escape()->void:
	if stage==Stage.READY:
		close_cast()
		cancelled.emit()
	elif stage==Stage.RESULT:
		_deliver()
	else:
		_finish(-1,"낚싯줄을 걷어 올렸어요.")
	_refresh()

func _finish(value:int,caption:String)->void:
	if stage==Stage.RESULT: return
	_last_end=_tackle()
	_last_pitch=_rod.angle
	_last_flex=_rod.bend
	stage=Stage.RESULT
	held=false
	paused=false
	elapsed=0
	outcome=value
	result_text=caption
	_refresh()

func _deliver()->void:
	if not active or stage!=Stage.RESULT: return
	var value:=outcome
	close_cast()
	resolved.emit(value)

func _process(raw:float)->void:
	if not active or paused or not is_finite(raw) or raw<=0: return
	var delta:=minf(raw,0.1)*(0.58 if slow else 1.0)
	animation=fmod(animation+delta,600.0)
	elapsed+=delta
	match stage:
		Stage.WAIT:
			if elapsed>=wait_time:
				elapsed=0
				stage=Stage.BITE
		Stage.BITE:
			if elapsed>=hook_time: _finish(-1,"입질을 놓쳐 물고기가 달아났어요.")
		Stage.REEL:
			fight_time+=delta
			var surge:=sin(fight_time*2.3)>0.4
			if held:
				_rod.crank=fmod(_rod.crank+delta*(8.0 if surge else 12.0),TAU)
				tension+=delta*(0.49 if surge else 0.31)*(1.0-float(support)*0.01)
				distance-=delta*(0.20 if surge else 0.31)
			else:
				tension-=delta*0.61
				distance+=delta*(0.065 if surge else 0.035)
			tension=maxf(0,tension)
			distance=maxf(0,distance)
			if tension>=1.0:
				_finish(-1,"장력이 너무 높아 낚싯줄이 끊어졌어요.")
			elif distance<=0.0:
				_finish(1,"손맛 대성공! 물고기를 물가까지 끌어왔어요.")
			elif distance>=1.22 or fight_time>25:
				_finish(-1,"낚싯줄이 늘어져 물고기가 멀어졌어요.")
		Stage.RESULT:
			if elapsed<LIFT_TIME: _rod.crank=fmod(_rod.crank+delta*9.0,TAU)
			if elapsed>=1.25:
				_deliver()
				return
	_refresh()

func _refresh()->void:
	if not is_instance_valid(_state): return
	_speed.text="느리게 [S]" if slow else "보통 [S]"
	_exit.text="닫기 [Esc]" if stage==Stage.READY else "그만 [Esc]"
	_pet.text="청룡의 물결 도움 · 입질 시간 여유 + 장력 부담 감소" if support>0 else "물고기가 강하게 당길 때 놓아주면 낚싯줄이 느슨해져요."
	_pull.text="장력   %d%%   %s" % [clampi(roundi(tension*100),0,100),"위험" if tension>=0.8 else "안전"]
	_range.text="물고기까지   %.1fm" % (distance*10.0)
	if paused:
		_state.text="잠시 멈춤"
		_tip.text="Space 또는 화면을 누르면 다시 시작합니다."
		_button.text="이어서 낚시"
	else:
		match stage:
			Stage.READY:
				_state.text="낚싯대 준비"
				_tip.text="낚싯대를 던져 입질을 기다리세요."
				_button.text="던지기"
			Stage.WAIT:
				_state.text="찌를 살피세요"
				_tip.text="아직 기다리는 중… 찌가 물속으로 쑥 내려가면 당기세요!"
				_button.text="입질 기다리기"
			Stage.BITE:
				_state.text="입질이다!"
				_tip.text="지금! 찌가 잠겼을 때 재빨리 낚아채세요."
				_range.text="입질 반응 시간   %.1f초" % maxf(0.0,hook_time-elapsed)
				_button.text="당기기!"
			Stage.REEL:
				_state.text="릴 감기"
				_tip.text="누르고 감기 · 장력이 높으면 손 떼기" if tension<0.8 else "위험! 지금 손을 떼면 장력이 떨어져요."
				_button.text="손 떼기 · 장력 완화" if held else "누르고 있기 · 릴 감기"
			Stage.RESULT:
				_state.text="낚시 성공" if outcome==1 else "놓쳤어요"
				_tip.text=result_text
				_button.text="돌아가기"
				_range.text="낚시 종료"
				if outcome==1 and Stream.FISH.has(_species): _range.text=Stream.FISH[_species].label+" · 낚시 성공"
	queue_redraw()

func _box(x:float,y:float,w:float,h:float,tint:Color)->void:
	draw_rect(Rect2(x,y,w,h),tint)

func _rock(x:int,y:int,w:int)->void:
	_box(x,y,w,7,Color("#33484c"))
	_box(x+2,y-5,w-4,10,Color("#647c7b"))
	_box(x+3,y-6,w-8,4,Color("#8caa98"))
	_box(x+w-7,y,5,6,Color("#496767"))

func _pine(x:int,y:int,s:int,tint:Color)->void:
	for k in range(4):
		var width:=s+7*k
		_box(x-width,y-s*2+k*8,width*2,8,tint)
		_box(x-width+4,y-s*2+k*8,width,2,tint.lightened(0.12))
	_box(x-3,y-8,6,16,Color("#705644"))

# Presentation runs on the same paused/slowed clock as the input windows.
# The float and hook always use the free end of the line as their anchor.
func _tackle()->Vector2:
	var t:=animation
	var pitch:=-0.59+sin(t*1.8)*0.006
	var flex:=0.77+sin(t*2.8)*0.014
	var swing:=Vector2(4+sin(t*2.9)*5.5,57+sin(t*1.9))
	var water:=Vector2(480+sin(t*1.8)*6,171+sin(t*3.5)*2)
	var attachment:=water-Vector2(0,15)
	match stage:
		Stage.READY:
			return _rod.shape(pitch,flex)+swing
		Stage.WAIT:
			var pull:=sin(clampf(elapsed/0.23,0,1)*PI)
			var snap:=sin(clampf((elapsed-0.15)/0.36,0,1)*PI)
			var cast:=clampf((elapsed-RELEASE_TIME)/(CAST_TIME-RELEASE_TIME),0,1)
			_rod.shape(pitch-0.046*pull+0.078*snap+0.026*cast,flex+0.13*cast+0.12*snap)
			# The tackle starts at the resting hook, then follows a ballistic arc.
			var launch:=_last_end-Vector2(21,14)*smoothstep(0,RELEASE_TIME,elapsed)
			return launch.lerp(attachment,cast)-Vector2(0,4*cast*(1-cast)*61)
		Stage.BITE:
			var bite:=smoothstep(0,0.14,elapsed)
			_rod.shape(pitch+0.026,flex+0.13+bite*(0.31+sin(t*18)*0.046))
			return attachment+Vector2(sin(t*20)*4,10+sin(t*12))*bite
		Stage.REEL:
			var surge:=maxf(0,sin(fight_time*2.3))
			var load:=clampf(tension,0,1)
			var d:=clampf(distance,0,1.22)
			var set_hook:=smoothstep(0,0.22,fight_time)
			var fish_at:=Vector2(332+148*d+sin(t*4)*9,187-25*d+sin(t*7)*3)
			_rod.shape(pitch+0.026-0.052*set_hook,lerpf(_last_flex,flex+0.44+0.61*load+surge*0.13,set_hook))
			return _last_end.lerp(fish_at,set_hook)
		Stage.RESULT:
			var lift:=smoothstep(0,LIFT_TIME,elapsed)
			var tip:=_rod.shape(lerpf(_last_pitch,pitch,lift),lerpf(_last_flex,flex,lift))
			var target:=tip+swing+Vector2(14*sin(lift*PI),8 if outcome==1 else 0)
			return _last_end.lerp(target,lift)
	return attachment

func _draw_tackle()->void:
	var end:=_tackle()
	var airborne:=stage==Stage.WAIT and elapsed<CAST_TIME
	var sag:=6.0*(1.0-clampf(tension,0,1))
	if airborne:
		var flight:=clampf((elapsed-RELEASE_TIME)/(CAST_TIME-RELEASE_TIME),0,1)
		sag=sin(PI*flight)*12+6*flight
	if stage==Stage.READY or stage==Stage.RESULT: sag=0
	_rod.draw_rig(self,end,sag)
	if stage==Stage.READY or (airborne and elapsed<RELEASE_TIME):
		_rod.hook(self,end)
	elif stage==Stage.RESULT:
		if outcome==1:
			_landed_fish(end)
		else:
			_rod.hook(self,end)
	else:
		var splash:=(stage==Stage.WAIT and elapsed<CAST_TIME+0.33) or stage==Stage.BITE
		splash=splash or (stage==Stage.REEL and sin(fight_time*2.3)>0.4)
		var dip:=10.0*smoothstep(0,0.14,elapsed) if stage==Stage.BITE else 0.0
		if stage==Stage.REEL: dip=_hook_dip*(1.0-smoothstep(0,0.22,fight_time))
		var bob:=end+Vector2(0,15-dip)
		if stage==Stage.REEL:
			_fish(bob+Vector2(10,6+sin(animation*5.0)*3),Color("#a4c9bb"),false)
		_rod.float_and_wake(self,bob,animation,not airborne,dip,splash)

func _draw()->void:
	if not active: return
	_box(0,0,640,360,INK)
	var winter:=_season=="Winter"
	var autumn:=_season=="Autumn"
	var bank:=Color("#c7d8d0") if winter else (Color("#ad985f") if autumn else Color("#77975c"))
	var ridge:=Color("#7faba9") if winter else Color("#698e85")
	var tint := Color("#d3e0e7") if winter else (Color("#f2dfbb") if autumn else Color.WHITE)
	var illustrated := Minhwa.fishing_background(self,SCENE,tint,_heading.text)
	if illustrated:
		# A small amount of moving translucent brushwork keeps the painted
		# surface alive without obscuring the bobber or line.
		for i in range(23):
			var x := fmod(float(posmod(i*197,654))+animation*(4+i%4),654.0)-12
			var y := 132.0+posmod(i*17,88)
			var fade := 0.13+0.11*sin(animation*2.4+i)
			draw_line(Vector2(x,y),Vector2(x+7+posmod(i*9,25),y+0.6),Color(0.91,0.97,0.86,fade),0.65,true)
	else:
		_box(0,44,640,83,Color("#a2c5c0"))
		# Layered Korean mountain ridges and conifers along the opposite bank.
		for y in range(44,108,3):
			_box(0,y,640,3,Color("#a2c5c0").lerp(Color("#cbdab3"),float(y-44)/64.0))
		for i in range(11):
			var x:=i*65-20
			var peak:=67-posmod(i*17,21)
			for j in range(14):
				_box(x-j*3,peak+j*3,20+j*6,3,ridge.darkened(0.12 if i%2 else 0))
		_box(0,105,640,23,bank.darkened(0.38))
		for i in range(22):
			var x:=i*31+7
			_pine(x,114,12+posmod(i*11,9),Color("#3a6255") if i%3 else Color("#4f7861"))
		_box(0,121,640,13,bank)
		for y in range(134,223,3):
			_box(0,y,640,3,Color("#32758b").lerp(Color("#173c55"),float(y-134)/89.0))
		# Animated ripples, tiny light fragments and river stones.
		for i in range(100):
			var x:=fmod(float(posmod(i*197,650))+animation*(8+i%4),650.0)-20
			var y:=138+posmod(i*17,82)
			_box(floorf(x),y,8+posmod(i*9,23),1,Color("#86bdc2") if i%5==0 else Color("#377f92"))
		for i in range(18):
			_rock(i*40-7,130+posmod(i*11,8),22+posmod(i*17,12))
		_box(0,223,640,11,bank.darkened(0.35))
		for i in range(17):
			_rock(i*42-8,225+posmod(i*11,9),29)
	_draw_tackle()
	if _weather=="Rain":
		for i in range(48):
			var p:=Vector2(posmod(i*93,640),45+fmod(i*27+animation*120,180))
			draw_line(p,p+Vector2(-3,7),Color("#aed4d488"),1,false)
	# Footer and meters stay clear of scenic view and action button.
	_box(0,0,640,44,INK)
	_box(0,234,640,126,INK)
	_box(0,234,640,2,Color("#a78f66"))
	for r in [SPEED,EXIT]:
		draw_rect(r,BLUE)
		draw_rect(r,Color("#88a290"),false,1)
	var button_tint:=GOLD if stage==Stage.BITE else (Color("#efa67d") if tension>=0.8 else MINT)
	if stage==Stage.WAIT: button_tint=Color("#a4b8a6")
	draw_rect(ACTION.grow(1),Color("#bda982"))
	draw_rect(ACTION,button_tint)
	draw_rect(Rect2(ACTION.position,Vector2(ACTION.size.x,2)),button_tint.lightened(0.28))
	_box(13,310,302,9,Color("#294250"))
	_box(254,310,61,9,Color("#a35e4e"))
	var bar:=Color("#e88972") if tension>=0.8 else GOLD
	_box(13,310,302*clampf(tension,0,1),9,bar)
	_box(254,310,2,9,CREAM)
	_box(13,341,302,8,Color("#294250"))
	var ratio:=clampf(1.0-elapsed/maxf(0.1,hook_time),0,1) if stage==Stage.BITE else 1.0-clampf(distance,0,1)
	_box(13,341,302*ratio,8,GOLD if stage==Stage.BITE else MINT)

func _landed_fish(mouth:Vector2)->void:
	# FISH has the same six-species order as the field guide atlas.
	var index:=Stream.FISH.keys().find(_species)
	var source:=Minhwa.source_box("fishes",index)
	if not source.has_area():
		_fish(mouth+Vector2(10,0),Color("#d7e5bc"),true)
		return
	var lift:=smoothstep(0,LIFT_TIME,elapsed)
	var length:=54.0
	var height:=length*source.size.y/source.size.x
	draw_set_transform(mouth,0.10+lift*(0.93+0.08*sin(elapsed*11)))
	Minhwa.sprite(self,"fishes",index,Rect2(-1,-height*0.59,length,height),Color.WHITE,false)
	draw_set_transform(Vector2.ZERO)
	draw_line(mouth+Vector2(-7,-6),mouth+Vector2(-7,-12),CREAM,1)
	draw_line(mouth+Vector2(-10,-9),mouth+Vector2(-4,-9),CREAM,1)

func _fish(at:Vector2,tint:Color,bright:bool)->void:
	var size := Vector2(49,38) if bright else Vector2(39,21)
	var dest := Rect2(at-size*0.5,size)
	if Minhwa.sprite(self,"fishes",7 if bright else 6,dest,Color.WHITE if bright else Color(0.80,0.94,0.91,0.88)):
		if bright:
			draw_line(at+Vector2(-13,-20),at+Vector2(-13,-25),CREAM,1,true)
			draw_line(at+Vector2(-16,-22.5),at+Vector2(-10,-22.5),CREAM,1,true)
		return
	var x:=floorf(at.x)
	var y:=floorf(at.y)
	_box(x-9,y-4,15,8,tint.darkened(0.4))
	_box(x-7,y-5,11,8,tint)
	_box(x+3,y-3,6,6,tint.darkened(0.4))
	_box(x-6,y-4,12,3,tint.lightened(0.35))
	_box(x+9,y-6,6,4,tint)
	_box(x+9,y+1,6,4,tint)
	_box(x-10,y-2,3,4,tint)
	_box(x-6,y-3,2,2,Color("#233c4a"))
	_box(x-1,y-7,5,3,tint.darkened(0.25))
	if bright:
		draw_line(Vector2(x-9,y-12),Vector2(x-9,y-17),CREAM,1,false)
		draw_line(Vector2(x-12,y-14),Vector2(x-6,y-14),CREAM,1,false)
