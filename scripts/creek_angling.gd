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
const SLOT:=[Rect2(13,293,148,36),Rect2(167,293,148,36)]
const SLOT_THREE:=[Rect2(13,293,96,36),Rect2(116,293,96,36),Rect2(219,293,96,36)]
const RANGE_M:={"float":10.0,"pole":5.4,"gyeonji":13.0,"sea_float":22.0,"surf":35.0,"boat_jig":26.0,"rock_float":18.0,"lure":22.0}
const TWITCH:=0.42
const CAST_HINT:={
	"float":"찌가 쑥 잠기면 낚아채고, 줄이 팽팽할 때 손을 떼세요.",
	"pole":"긴 대 끝의 찌가 올라오면 챕니다. 대를 들었다 낮추며 끌어오세요.",
	"gyeonji":"물살에 줄을 흘려 보내세요. 입질이 오면 짧게 여러 번 감아 올려요.",
	"sea_float":"파도를 타는 구멍찌가 잠기면 챕니다. 파도가 잦아들 때 감으세요.",
	"boat_jig":"뱃전 바로 아래로 내립니다. 대를 들었다 내리며 깊은 물에서 끌어올려요.",
	"rock_float":"연둣빛 찌를 조류에 흘려요. 물고기가 물면 장력을 중간에 맞추세요.",
	"lure":"던진 뒤 짧게 두 번 당겨 보세요. 작은 물고기처럼 루어가 헤엄쳐요.",
	"surf":"꾹 눌렀다가 금빛 칸에서 놓으면 멀리 날아갑니다. 초릿대를 보세요."
}
const WAIT_HINT:={
	"float":"아직 기다리는 중… 찌가 물속으로 쑥 내려가면 당기세요!",
	"pole":"가느다란 찌 끝을 보세요. 수면 위로 쑥 올라올 때까지 기다려요.",
	"gyeonji":"설장에서 줄이 풀리고 있어요. 미끼가 여울을 타고 흐르도록 기다려요.",
	"sea_float":"주황색 구멍찌가 물결에 흔들려요. 푹 잠길 때까지 기다리세요.",
	"boat_jig":"바닥을 더듬고 있어요. 초릿대가 크게 떨리면 당기세요.",
	"rock_float":"찌가 갯바위를 따라 흘러요. 찌가 잠길 때까지 기다리세요.",
	"lure":"루어가 수면에 닿을 때까지 잠시 기다리세요.",
	"surf":"봉돌이 바닥에 닿았어요. 초릿대가 크게 떨릴 때까지 기다려요."
}
var site_id:="creek"
var rig_id:="float"
var _choices:Array=[]
var _farm
var _base_wait:=0.0
var _base_hook:=0.0
var _charging:=false
var _cast_power:=0.0
var _lift:=0.0
var _winding:=0.0
var _lure_jerks:=0
var _twitch_left:=0.0
var _surge:=false
var _slots:Array[Label]=[]
var _controls:Label
var _gear:Label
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
var _water_hint:=""
var _rod:=Rod.new()
var school:=preload("res://scripts/shoal_view.gd").new()
var settled_index:=-1
const Scale=preload("res://scripts/fish_lengths.gd")
const Chime=preload("res://scripts/neighborhood_sound.gd")
var ticket:=false
var timed_out:=false
var length_mm:=0
var side:=0
var dart:=0.0
var kick:=0.0
var counter:=0.0
var refusal:=""
var click_sound:=AudioStreamPlayer.new()
var audio:=false

func _sound(speed:float)->void:
	if not audio or DisplayServer.get_name()=="headless":return
	click_sound.stream=Chime.sound("bell")
	click_sound.pitch_scale=speed
	click_sound.play()

func _brace(dir:int)->void:
	if dir==side and dart>0 and counter<=0:
		counter=0.48
		tension=maxf(.04,tension-.14)
		distance=maxf(.005,distance-.072)
		dart=0
		_sound(1.42)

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
	add_child(click_sound)
	click_sound.volume_db=-17
	_heading=_label(Rect2(14,8,205,35),"산골 계곡",20,CREAM)
	_state=_label(Rect2(218,11,222,30),"",13,MINT)
	_speed=_label(SPEED,"속도 [S]",12,CREAM,true)
	_exit=_label(EXIT,"닫기 [Esc]",12,CREAM,true)
	_tip=_label(Rect2(13,240,614,28),"",14,CREAM)
	_pet=_label(Rect2(13,269,614,19),"",11,MINT)
	_pull=_label(Rect2(13,293,302,16),"",11,CREAM)
	_range=_label(Rect2(13,323,302,17),"",11,MINT)
	_button=_label(ACTION,"",16,INK,true)
	_gear=_label(Rect2(13,331,302,18),"",11,GOLD,true)
	_controls=_label(Rect2(338,331,289,18),"Space / 마우스 왼쪽 버튼",11,CREAM,true)
	for r in SLOT_THREE:
		_slots.append(_label(r,"",13,CREAM,true))
	add_child(school)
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

func open_cast(farm,location:String="산골 계곡",site:String="creek",official:=false,with_sound:=false)->void:
	if active: return
	_prior=get_viewport().gui_get_focus_owner()
	_heading.text=location
	_farm=farm
	site_id=site
	ticket=official and Scale.FEES.has(site)
	refusal=""
	timed_out=false
	audio=with_sound
	counter=0
	dart=0
	kick=0
	side=0
	_choices=Stream.rigs(site_id)
	_season=farm.season_name()
	_weather=farm.weather_name()
	support=clampi(int(farm.guardians.fishing_chance()),0,30) if farm.get("guardians")!=null else 0
	_base_wait=1.6+float(posmod(farm.day*17+farm.fishing.remaining(farm.day)*7,16))*0.1
	_rod.grade=farm.fishing.rod_grade
	_rod.coated=farm.fishing.use_bait and farm.fishing.bait>0
	_base_hook=1.25+support*0.027+0.1*float(farm.career.bonus("water"))
	_base_hook+=0.12*(_rod.grade-1)+(0.08 if _rod.coated else 0.0)
	stage=Stage.READY
	active=true
	paused=false
	held=false
	elapsed=0
	animation=0
	settled_index=-1
	school.renew()
	_select_rig(0)
	_lift=0
	_winding=0
	_lure_jerks=0
	_twitch_left=0.0
	_surge=false
	tension=0
	distance=1
	fight_time=0
	outcome=0
	result_text=""
	show()
	set_process(true)
	grab_focus()
	_refresh()

func rig_slots()->Array:
	return SLOT_THREE if _choices.size()==3 else SLOT

func _select_rig(slot:int)->void:
	if stage!=Stage.READY or paused or _choices.is_empty(): return
	rig_id=_choices[posmod(slot,_choices.size())]
	if school.visible:school.rebuild()
	_rod.rig_id=rig_id
	_rod.crank=0.0
	_charging=false
	_cast_power=0.0
	_species=_farm.fishing.preview_catch(_farm,site_id,rig_id,ticket)
	length_mm=_farm.fishing.length_for(_farm,site_id,_species,ticket)
	var nearby:Array[String]=_farm.fishing._active_pool(_farm,site_id)
	var favored:=PackedStringArray()
	var common:=PackedStringArray()
	for fish in nearby:
		common.append(Stream.FISH[fish].label)
		if fish in Stream.PREFERRED.get(rig_id,[]): favored.append(Stream.FISH[fish].label)
	_water_hint="잘 무는 어종   "+" · ".join(favored) if not favored.is_empty() else "지금 만날 어종   "+" · ".join(common)
	var bait_tag:="기본 미끼"
	if rig_id=="lure": bait_tag="기본 루어"
	if _rod.coated:
		bait_tag=("고급 코팅 %d회" if rig_id=="lure" else "고급 미끼 %d개") % _farm.fishing.bait
	_gear.text="%s 낚싯대    ·    %s" % [Stream.ROD_NAMES[_rod.grade-1],bait_tag]
	wait_time=_base_wait
	hook_time=_base_hook
	match rig_id:
		"pole":
			wait_time+=0.75
			hook_time+=0.42
		"gyeonji":
			wait_time=maxf(1.5,_base_wait*0.84)
			hook_time-=0.12
		"sea_float":
			wait_time+=0.35
			hook_time+=0.12
		"surf":
			wait_time+=0.55
			hook_time-=0.15
		"boat_jig":
			wait_time+=0.68
			hook_time+=0.14
		"rock_float":
			wait_time+=0.90
			hook_time-=0.10
		"lure":
			wait_time=6.0
			hook_time-=0.08
	if ticket:
		if rig_id!="lure":wait_time=maxf(1.15,wait_time*.48)
		hook_time+=.55
	for i in _choices.size():
		_slots[i].position=rig_slots()[i].position
		_slots[i].size=rig_slots()[i].size
		_slots[i].add_theme_font_size_override("font_size",12 if _choices.size()==3 else 13)
		_slots[i].text=Stream.RIG_NAMES[_choices[i]]
		_slots[i].add_theme_color_override("font_color",INK if _choices[i]==rig_id else CREAM)
	_refresh()

func close_cast()->void:
	active=false
	_farm=null
	_charging=false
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
		school.lost_focus()
		held=false
		if _charging:
			_charging=false
			stage=Stage.READY
			_cast_power=0
		_refresh()

func _input(event:InputEvent)->void:
	if active and visible and school.visible and event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
		if stage==Stage.READY and not paused:
			var mouse:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
			if mouse.y>=34 and mouse.y<294:school.point(mouse)
		return
	if not active or not visible or not (event is InputEventKey or event is InputEventMouseButton): return
	get_viewport().set_input_as_handled()
	if event is InputEventKey:
		var key:int=event.physical_keycode if event.physical_keycode!=0 else event.keycode
		if key==KEY_V and event.pressed and not event.echo:
			school.change()
			return
		if school.visible:
			if not event.echo and school.steer(key,event.pressed):return
			if key==KEY_X and event.pressed and not event.echo and not paused and stage in [Stage.WAIT,Stage.BITE]:
				_finish(-1,"줄을 걷었어요. 다음 물고기를 노려 보세요.")
				return
		if key in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER] and not event.pressed:
			_release_input()
			return
		if not event.pressed or event.echo: return
		if key==KEY_ESCAPE: _escape()
		elif stage==Stage.REEL and key in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D] and not paused:
			_brace(-1 if key in [KEY_LEFT,KEY_A] else 1)
		elif key in [KEY_LEFT,KEY_RIGHT,KEY_TAB]:
			_select_rig(_choices.find(rig_id)+(-1 if key==KEY_LEFT or (key==KEY_TAB and event.shift_pressed) else 1))
		elif key==KEY_S:
			slow=not slow
			_refresh()
		elif key in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]: _press()
	elif event.button_index==MOUSE_BUTTON_LEFT:
		if school.visible:
			school.mouse(get_global_transform_with_canvas().affine_inverse()*event.position,event.pressed)
			return
		if not event.pressed:
			_release_input()
			return
		var at:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		if SPEED.has_point(at) and ticket and site_id=="fishery" and stage==Stage.READY:
			school.change()
		elif SPEED.has_point(at):
			slow=not slow
			_refresh()
		elif EXIT.has_point(at): _escape()
		elif ACTION.has_point(at) or SCENE.has_point(at): _press()
		elif stage==Stage.READY:
			for i in _choices.size():
				if rig_slots()[i].has_point(at): _select_rig(i)

func _release_input()->void:
	held=false
	if _charging:
		_last_end=_tackle()
		_charging=false
		elapsed=0.0
		_refresh()

func _press()->void:
	if paused:
		paused=false
		_refresh()
		return
	match stage:
		Stage.READY:
			if ticket and _farm.fishing.logbook.spot=="":
				if not _farm.fishing.logbook.buy(_farm,site_id):
					refusal="입장료 또는 기력이 부족해요. Esc로 돌아갈 수 있어요."
					_refresh()
					return
			_last_end=_tackle()
			stage=Stage.WAIT
			if school.visible:school.launch()
			_charging=rig_id=="surf"
			elapsed=0
		Stage.WAIT:
			if rig_id=="lure":
				if elapsed>=CAST_TIME and _twitch_left<=0 and _lure_jerks<2:
					_lure_jerks+=1
					_twitch_left=TWITCH
			elif not _charging and not school.visible: _finish(-1,"너무 빨리 낚싯대를 당겼어요.")
		Stage.BITE:
			_last_end=_tackle()
			_last_flex=_rod.bend
			_hook_dip=_dip()
			stage=Stage.REEL
			_sound(1.66)
			kick=.31
			tension=0.2
			_winding=0.23 if rig_id=="gyeonji" else 0.0
			fight_time=0.0
			elapsed=0.0
			held=true
		Stage.REEL:
			if rig_id=="gyeonji" and not held and _winding<=0: _winding=0.23
			held=true
		Stage.RESULT: _deliver()
	_refresh()

func _escape()->void:
	if ticket:timed_out=true
	if stage==Stage.READY or _charging:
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
	if value==1:_sound(1.2)
	held=false
	paused=false
	elapsed=0
	outcome=value
	result_text=caption
	_refresh()

func _deliver()->void:
	if not active or stage!=Stage.RESULT: return
	var value:=outcome
	settled_index=school.target if school.visible and value==1 else -1
	close_cast()
	resolved.emit(value)

func _fight(dt:float)->void:
	fight_time+=dt
	_surge=sin(fight_time*2.3)>0.4
	var pull:=0.20 if _surge else 0.31
	var stress:=0.49 if _surge else 0.31
	var relax:=0.61
	var slip:=0.065 if _surge else 0.035
	match rig_id:
		"pole":
			# The angler can only bring in line while raising the fixed pole.
			_lift=clampf(_lift+dt*(0.67 if held else -1.08),0,1)
			pull=0.39 if _lift<1 else 0.0
			stress=0.43+0.15*_lift
			relax=0.84
			slip=0.045
		"gyeonji":
			# One brisk turn is strongest just after each press.
			pull=0.43 if _winding>0 else 0.15
			stress=0.34 if _winding>0 else 0.53
			slip=0.10
			_winding=maxf(0.0,_winding-dt)
		"sea_float":
			_surge=sin(fight_time*2.65)>0.2
			stress=0.72 if _surge else 0.26
			pull=0.12 if _surge else 0.35
			relax=0.86 if _surge else 0.53
		"surf":
			# A well-timed throw clears the near-shore rocks.
			stress=0.48 if _cast_power<0.8 else 0.32
			pull=0.21 if _cast_power<0.8 else 0.29
			slip=0.055
		"boat_jig":
			# Lift with the rod, then reel in the slack on the downstroke.
			_lift=clampf(_lift+dt*(1.10 if held else -1.47),0,1)
			pull=0.31 if _lift<1 else 0.04
			stress=0.58
			relax=0.72
			slip=-0.23 if _lift>0.0 else 0.11
			if not held and _lift>0: _rod.crank=fmod(_rod.crank+dt*11.0,TAU)
		"rock_float":
			# Dragging against the current is slower than keeping line taut.
			var steady:=tension>=0.27 and tension<=0.67
			pull=0.44 if steady else 0.12
			stress=0.42 if steady else 0.54
			slip=0.015 if steady else 0.09
		"lure":
			stress=0.61 if _surge else 0.34
			pull=0.24 if _surge else 0.38
			slip=0.095
	# Independent short lateral break. A successful counter is optional.
	var mass:=clampf(length_mm/1100.0,.05,1.35)
	var period:=2.24-.41*mass
	var interval:=fposmod(fight_time+.82,period)
	if fight_time>.25 and interval<dt:
		side=-1 if (int((fight_time+.82)/period)+length_mm)%2 else 1
		dart=.94
		kick=.24
	dart=maxf(0,dart-dt)
	counter=maxf(0,counter-dt)
	kick=maxf(0,kick-dt)
	if dart>0:
		stress*=1.04+mass*.22
		slip+=.023*mass
		pull*=.94
	if ticket:pull*=1.23
	if school.visible and school.target==7:
		pull*=.77
		stress*=1.23
		slip+=.022
	if held:
		_rod.crank=fmod(_rod.crank+dt*pull*39.0,TAU)
		tension+=dt*stress*(1.0-float(support)*0.01)
		distance-=dt*pull
	else:
		tension-=dt*relax
		distance+=dt*slip

func _process(raw:float)->void:
	if not active or paused or not is_finite(raw) or raw<=0: return
	var delta:=minf(raw,0.1)*(0.58 if slow else 1.0)
	if ticket and _farm.fishing.logbook.spot!="":
		var log_=_farm.fishing.logbook
		log_.seconds=maxf(0.0,log_.seconds-raw)
		if log_.seconds<=0 and not timed_out:
			timed_out=true
			if stage==Stage.READY or _charging:
				close_cast()
				cancelled.emit()
				return
			if stage!=Stage.RESULT:_finish(-1,"시간 종료! 이번 출조를 마쳐요.")
	animation=fmod(animation+delta,600.0)
	if school.visible:school.tick(delta)
	elapsed+=delta
	match stage:
		Stage.WAIT:
			if school.visible:school.wait_for_bite(delta)
			elif rig_id=="lure":
				if _twitch_left>0:
					_twitch_left=maxf(0.0,_twitch_left-delta)
					_rod.crank=fmod(_rod.crank+delta*10.5,TAU)
				if _lure_jerks==2:
					if _twitch_left<=0:
						elapsed=0
						stage=Stage.BITE
				elif elapsed>=wait_time: _finish(-1,"루어가 움직이지 않아 물고기가 돌아갔어요.")
			elif _charging:
				_cast_power=clampf(1.0-absf(elapsed-0.67)/0.67,0.0,1.0)
				if elapsed>=1.2: _release_input()
			elif elapsed>=wait_time:
				elapsed=0
				stage=Stage.BITE
			elif rig_id=="gyeonji": _rod.crank=fposmod(_rod.crank-6.0*delta,TAU)
		Stage.BITE:
			if elapsed>=hook_time: _finish(-1,"입질을 놓쳐 물고기가 달아났어요.")
		Stage.REEL:
			_fight(delta)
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
			if elapsed>=(1.25 if not ticket else 1.45):
				_deliver()
				return
	_refresh()

func _refresh()->void:
	if not active or _farm==null or not is_instance_valid(_state): return
	if school.visible:
		school.queue_redraw()
		return
	_speed.text="느리게 [S]" if slow else "보통 [S]"
	if ticket and site_id=="fishery" and stage==Stage.READY:_speed.text="어군 보기 [V]"
	_exit.text="닫기 [Esc]" if stage==Stage.READY or _charging else "그만 [Esc]"
	var choosing:=stage==Stage.READY and not paused
	for i in _slots.size(): _slots[i].visible=choosing and i<_choices.size()
	_gear.visible=choosing
	_pull.visible=not choosing
	_range.visible=not choosing
	_controls.text="Space / 마우스 왼쪽 버튼"
	_pet.text="청룡의 물결 도움 · 입질 시간 여유 + 장력 부담 감소" if support>0 else "물고기가 강하게 당길 때 놓아주면 낚싯줄이 느슨해져요."
	_pull.text="장력   %d%%   %s" % [clampi(roundi(tension*100),0,100),"위험" if tension>=0.8 else "안전"]
	_range.text="물고기까지   %.1fm" % (distance*_metres())
	if paused:
		_state.text="잠시 멈춤"
		_tip.text="Space 또는 화면을 누르면 다시 시작합니다."
		_button.text="이어서 낚시"
	else:
		match stage:
			Stage.READY:
				_state.text=Stream.RIG_NAMES[rig_id]
				_tip.text=CAST_HINT[rig_id]
				_pet.text="←  →   /   Tab   /   클릭으로 채비 선택       |       "+_water_hint
				_button.text="던지기"
				if rig_id=="surf": _button.text="꾹 눌러 던지기"
				elif rig_id=="boat_jig": _button.text="미끼 내리기"
				elif rig_id in ["gyeonji","rock_float"]: _button.text="줄 흘리기"
			Stage.WAIT:
				_state.text="%s   ·   기다리기" % Stream.RIG_NAMES[rig_id]
				_tip.text=WAIT_HINT[rig_id]
				_button.text="입질 기다리기"
				_range.text="채비 거리   %.1fm" % _metres()
				if _charging:
					_state.text="원투낚시   ·   힘 모으기"
					_tip.text="지금 놓으세요! 먼바다로 날아갑니다." if _cast_power>=0.8 else "아래 금빛 칸에 맞춰 손을 떼세요."
					_pull.text="던지는 힘   %d%%" % roundi(_cast_power*100)
					_button.text="손 떼기 · 던지기"
				elif rig_id=="surf" and _cast_power>=0.8:
					_pet.text="멀리 던졌어요! 여밭을 넘어 줄에 걸리는 힘이 줄었어요."
				elif rig_id=="lure":
					_state.text="루어낚시    ·    유인 중"
					_pull.text="당기기    %d / 2" % _lure_jerks
					_range.text="남은 시간    %.1f초" % maxf(0,wait_time-elapsed)
					if elapsed>=CAST_TIME:
						_tip.text="짧게 누른 뒤 잠시 멈춰요. 루어가 멎을 때 한 번 더!" if _lure_jerks<2 else "물고기가 다가와요. 입질을 기다리세요!"
						_button.text="잠시 기다리기" if _twitch_left>0 else "짧게 당기기"
			Stage.BITE:
				_state.text="입질이다!"
				_tip.text="지금! 찌가 잠겼을 때 재빨리 낚아채세요."
				if rig_id=="pole": _tip.text="찌가 올라왔어요! 대를 들어 올리세요."
				elif rig_id=="gyeonji": _tip.text="줄이 팽팽해졌어요! 얼른 줄을 감으세요."
				elif rig_id in ["surf","boat_jig"]: _tip.text="초릿대가 떨려요! 낚싯대를 들어 올리세요."
				elif rig_id=="lure": _tip.text="루어를 물었어요! 지금 낚아채세요."
				_range.text="입질 반응 시간   %.1f초" % maxf(0.0,hook_time-elapsed)
				_button.text="당기기!"
			Stage.REEL:
				_state.text=Stream.RIG_NAMES[rig_id]
				_tip.text="누르고 감기 · 장력이 높으면 손 떼기"
				_button.text="손 떼기 · 장력 완화" if held else "누르고 있기 · 릴 감기"
				match rig_id:
					"pole":
						_tip.text="대가 다 들렸어요. 손을 뗐다 다시 누르세요!" if _lift>0.8 else "누르면 대가 올라가요. 손을 떼 대를 낮춘 뒤 다시 들어 올리세요."
						_button.text="손 떼기 · 대 낮추기" if held else "누르기 · 들어 올리기"
					"gyeonji":
						_tip.text="견짓대를 짧게 여러 번 돌리면 물살을 거슬러 빨리 끌어올 수 있어요."
						_button.text="짧게 반복 · 줄 감기"
					"sea_float":
						_tip.text="높은 파도가 밀려와요. 잠시 손을 떼세요!" if _surge else "파도가 잔잔해요. 이때 릴을 감으세요."
					"boat_jig":
						_tip.text="손을 떼면 대를 낮추며 줄을 감아요." if _lift>0.65 else "낚싯대를 짧게 올렸다 내리며 물고기를 끌어올려요."
						_button.text="손 떼기 · 내려 감기" if held else "누르기 · 대 들기"
					"rock_float":
						_tip.text="연둣빛 구간에서 줄을 감으면 더 빨리 끌어와요."
						_button.text="손 떼기 · 조류 따라가기" if tension>0.67 else "누르기 · 줄 감기"
				if tension>=0.8: _tip.text="위험! 지금 손을 떼면 장력이 떨어져요."
			Stage.RESULT:
				_state.text="낚시 성공" if outcome==1 else "놓쳤어요"
				_tip.text=result_text
				_pet.text="%s    ·    %s" % [_heading.text,Stream.RIG_NAMES[rig_id]]
				_button.text="돌아가기"
				_range.text="낚시 종료"
				if outcome==1 and Stream.FISH.has(_species): _range.text=Stream.FISH[_species].label+" · 낚시 성공"
	if not paused:
		if stage==Stage.REEL and dart>0:
			_pet.text=("←  왼쪽" if side<0 else "→  오른쪽")+"으로 낚싯대 젖히기!    ·    화살표를 누르면 장력이 풀려요."
		if stage==Stage.REEL and counter>0:_pet.text="받아치기 성공!   ·   릴을 감으세요."
		if stage==Stage.RESULT and outcome==1 and length_mm>0:
			var rank:=Scale.rank_name(_species,length_mm)
			_range.text="%s  %.1f cm   ·   %s"%[Stream.FISH[_species].label,length_mm*.1,rank]
			if Scale.release(_species,length_mm):
				_state.text="기록 후 방류"
				_tip.text="게임 보호 기준 %dcm 이하   ·   어린 물고기를 다시 보내 줬어요."%(Scale.SCALE[_species][3]/10)
			elif length_mm>_farm.fishing.logbook.records.get(_species,0):
				_tip.text="내 기록 경신!   %s   %.1f cm    ·    F8 어탁 수첩"%[Stream.FISH[_species].label,length_mm*.1]
		if ticket:
			var log_=_farm.fishing.logbook
			if log_.spot=="":
				_tip.text=refusal if refusal!="" else "첫 투척 시 %d원   ·   36초 연속 낚시   ·   기력 3 / 회"%Scale.FEES[site_id]
				_pet.text="입질이 빨라지고 대물이 잘 물어요.   ·   채비 선택 ← →    Esc 무료 취소"
				_button.text="%d원 내고 시작"%Scale.FEES[site_id]
				if site_id=="fishery":_pet.text="V   물고기를 보며 던지기    ·    ← → 채비 선택    ·    Esc 무료 취소"
			else:
				_controls.text="%.1f초 남음   ·   보관 %d마리   ·   Esc 종료"%[log_.seconds,log_.kept]
				if stage==Stage.READY:_button.text="다시 던지기"
				if stage==Stage.RESULT:_button.text="마감" if timed_out else "다음 채비"
	queue_redraw()

func _metres()->float:
	return float(RANGE_M[rig_id])+(_cast_power*20.0 if rig_id=="surf" else 0.0)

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
func _dip()->float:
	var amount:=10.0
	if rig_id=="sea_float": amount=16.0
	if rig_id=="pole": amount=-13.0
	return amount*smoothstep(0,0.14,elapsed)

func _tackle()->Vector2:
	var t:=animation
	var pitch:=-0.59+sin(t*1.8)*0.006
	var flex:=0.77+sin(t*2.8)*0.014
	var swing:=Vector2(4+sin(t*2.9)*5.5,57+sin(t*1.9))
	var water:=Vector2(480+sin(t*1.8)*6,171+sin(t*3.5)*2)
	var arc:=61.0
	var landing:=332.0
	match rig_id:
		"pole":
			pitch+=0.18
			flex*=0.63
			arc=44.0
			water.x+=10
			landing=437.0
		"gyeonji":
			pitch+=sin(_rod.crank)*0.046
			flex*=0.35
			var drift:=clampf(elapsed/wait_time,0,1) if stage==Stage.WAIT else 1.0
			water.x=270+212*drift
			arc=21.0
			landing=232.0
		"sea_float":
			pitch+=0.061
			water+=Vector2(25+sin(t*1.4)*8,cos(t*2.65)*5)
		"surf":
			pitch+=0.113
			flex*=0.87
			water.x=526+64*_cast_power
			arc=58.0+9*_cast_power
		"boat_jig":
			pitch+=0.09
			flex*=0.76
			water=Vector2(272+sin(t*2)*4,201+sin(t*2.5)*3)
			landing=260.0
			arc=0.0
		"rock_float":
			pitch+=0.09
			water.x=427+107*(clampf(elapsed/wait_time,0,1) if stage==Stage.WAIT else 1.0)
			water.y+=cos(t*2.2)*6
		"lure":
			var twitch:=_twitch_left/TWITCH
			var dart:=sin(PI*twitch)
			pitch+=0.044-0.057*dart
			water.x=537-49.0*(_lure_jerks-smoothstep(0.0,1.0,twitch))
			water.y+=12-12*dart
	var attachment:=water-Vector2(0,15)
	match stage:
		Stage.READY:
			return _rod.shape(pitch,flex)+swing
		Stage.WAIT:
			if _charging: return _rod.shape(pitch-0.03*_cast_power,flex)+swing
			if rig_id=="boat_jig":
				var drop:=smoothstep(0,CAST_TIME,elapsed)
				_rod.shape(pitch+0.07*drop+sin(t*6.5)*0.036*drop,flex+0.14*drop)
				return _last_end.lerp(attachment,drop)
			var pull:=sin(clampf(elapsed/0.23,0,1)*PI)
			var snap:=sin(clampf((elapsed-0.15)/0.36,0,1)*PI)
			var cast:=clampf((elapsed-RELEASE_TIME)/(CAST_TIME-RELEASE_TIME),0,1)
			_rod.shape(pitch-0.046*pull+0.078*snap+0.026*cast,flex+0.13*cast+0.12*snap)
			# The tackle starts at the resting hook, then follows a ballistic arc.
			var launch:=_last_end-Vector2(21,14)*smoothstep(0,RELEASE_TIME,elapsed)
			return launch.lerp(attachment,cast)-Vector2(0,4*cast*(1-cast)*arc)
		Stage.BITE:
			var bite:=smoothstep(0,0.14,elapsed)
			if rig_id in ["surf","gyeonji","boat_jig"]:
				flex+=0.12*sin(t*31)*bite
				pitch+=0.025*sin(t*24)*bite
			_rod.shape(pitch+0.026,flex+0.13+bite*(0.31+sin(t*18)*0.046))
			return attachment+Vector2(sin(t*20)*4,sin(t*12))*bite+Vector2.DOWN*_dip()
		Stage.REEL:
			var surge:=maxf(0,sin(fight_time*2.3))
			var load:=clampf(tension,0,1)
			var d:=clampf(distance,0,1.22)
			var set_hook:=smoothstep(0,0.22,fight_time)
			var fish_at:=Vector2(minf(615,lerpf(landing,water.x,d)+sin(t*4)*9),187-25*d+sin(t*7)*3)
			if rig_id=="pole": pitch+=0.05-0.107*_lift
			if rig_id=="boat_jig":
				pitch+=0.07-0.185*_lift
				fish_at=Vector2(268+sin(t*5)*7,155+31*d)
			if rig_id=="sea_float": fish_at.y+=cos(fight_time*2.65)*6
			var jolt:=sin(t*46)*kick
			if dart>0:fish_at.x+=-side*41*sin((.94-dart)*3.25)
			fish_at.y+=jolt*16
			pitch+=jolt*.12+side*counter*.17
			_rod.shape(pitch+0.026-0.052*set_hook,lerpf(_last_flex,flex+0.44+0.61*load+surge*0.13,set_hook))
			return _last_end.lerp(fish_at,set_hook)
		Stage.RESULT:
			var lift:=smoothstep(0,LIFT_TIME,elapsed)
			var tip:=_rod.shape(lerpf(_last_pitch,pitch,lift),lerpf(_last_flex,flex,lift))
			var target:=tip+swing+Vector2(14*sin(lift*PI),8 if outcome==1 else 0)
			if outcome==1: target.y=minf(target.y,167.0)
			return _last_end.lerp(target,lift)
	return attachment

func _draw_tackle()->void:
	var end:=_tackle()
	var airborne:=stage==Stage.WAIT and elapsed<CAST_TIME
	var sag:=6.0*(1.0-clampf(tension,0,1))
	if airborne:
		var flight:=clampf((elapsed-RELEASE_TIME)/(CAST_TIME-RELEASE_TIME),0,1)
		sag=sin(PI*flight)*12+6*flight
	if stage==Stage.READY or stage==Stage.RESULT or _charging: sag=0
	_rod.draw_rig(self,end,sag)
	if stage==Stage.BITE:
		# A high-contrast cue above the bite also serves rigs without a float.
		var cue:=end-Vector2(0,36+3*sin(animation*10))
		draw_circle(cue,11,INK)
		draw_circle(cue,9,GOLD)
		draw_line(cue-Vector2(0,6),cue+Vector2(0,1),INK,2.6)
		draw_circle(cue+Vector2(0,5),1.6,INK)
	if stage==Stage.READY or _charging or (airborne and elapsed<RELEASE_TIME):
		_rod.hook(self,end)
	elif stage==Stage.RESULT:
		if outcome==1:
			_landed_fish(end)
		else:
			_rod.hook(self,end)
	else:
		var splash:=(stage==Stage.WAIT and elapsed<CAST_TIME+0.33) or stage==Stage.BITE
		splash=splash or (stage==Stage.REEL and _surge)
		var dip:=_dip() if stage==Stage.BITE else 0.0
		if stage==Stage.REEL: dip=_hook_dip*(1.0-smoothstep(0,0.22,fight_time))
		var bob:=end+Vector2(0,15-dip)
		if stage==Stage.REEL:
			_fish(bob+Vector2(10,6+sin(animation*5.0)*3),Color("#a4c9bb"),false)
			if dart>0 or kick>0:
				for j in 14:
					var phase:=fposmod(animation*2.5+j*.29,1)
					var dx:=(-1 if j%2==0 else 1)*(7+j*2)*phase
					draw_rect(Rect2(bob.x+dx,bob.y-(13+j)*4*phase*(1-phase),3,2),Color("d3faf7"))
		_rod.float_and_wake(self,bob,animation,not airborne,dip,splash)

func _draw()->void:
	if not active or school.visible: return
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
	if ticket and _farm.fishing.logbook.spot!="":
		_box(10,46,620,5,INK)
		_box(10,46,620*_farm.fishing.logbook.seconds/Scale.SECONDS,5,GOLD)
	if stage==Stage.REEL and (dart>0 or counter>0):
		var center:=Vector2(320+side*85,93)
		draw_circle(center,19,INK)
		draw_arc(center,18,0,TAU*(dart/.94 if dart>0 else 1.),32,MINT if counter>0 else GOLD,3)
		draw_string(get_theme_default_font(),center-Vector2(18,-6),"✓" if counter>0 else ("←" if side<0 else "→"),HORIZONTAL_ALIGNMENT_CENTER,36,19,CREAM)
	if stage==Stage.RESULT and outcome==1 and length_mm>0:
		_box(391,60,225,55,Color("142b31e8"))
		draw_string(get_theme_default_font(),Vector2(400,81),"%s    %.1f cm"%[Stream.FISH[_species].label,length_mm*.1],HORIZONTAL_ALIGNMENT_CENTER,205,15,GOLD)
		_box(402,102,202,3,CREAM)
		for i in 21:_box(402+i*10,91 if i%5==0 else 96,1,11 if i%5==0 else 6,CREAM)
		_box(402,106,202.0*length_mm/Scale.SCALE[_species][2],4,MINT)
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
	if stage==Stage.READY and not paused:
		for i in _choices.size():
			var active_slot:bool=_choices[i]==rig_id
			var slot:Rect2=rig_slots()[i]
			draw_rect(slot.grow(1),GOLD if active_slot else Color("#88a290"))
			draw_rect(slot,GOLD if active_slot else BLUE)
			if active_slot: draw_rect(Rect2(slot.position,Vector2(slot.size.x,2)),CREAM)
		return
	if stage==Stage.WAIT and rig_id=="lure":
		for i in 2:
			_box(13+153*i,310,149,9,GOLD if i<_lure_jerks else BLUE)
		_box(13,341,302,8,BLUE)
		_box(13,341,302*clampf(1-elapsed/wait_time,0,1),8,MINT)
		return
	if _charging:
		_box(13,310,302,9,BLUE)
		_box(254,310,61,9,GOLD)
		_box(13+_cast_power*300,306,3,17,CREAM)
		return
	_box(13,310,302,9,Color("#294250"))
	if rig_id=="rock_float" and stage==Stage.REEL:
		_box(95,310,121,9,Color("#79b472"))
	_box(254,310,61,9,Color("#a35e4e"))
	var bar:=Color("#e88972") if tension>=0.8 else GOLD
	_box(13,310,302*clampf(tension,0,1),9,bar)
	_box(254,310,2,9,CREAM)
	_box(13,341,302,8,Color("#294250"))
	var ratio:=clampf(1.0-elapsed/maxf(0.1,hook_time),0,1) if stage==Stage.BITE else 1.0-clampf(distance,0,1)
	_box(13,341,302*ratio,8,GOLD if stage==Stage.BITE else MINT)

func _landed_fish(mouth:Vector2)->void:
	var lift:=smoothstep(0,LIFT_TIME,elapsed)
	var source:=Minhwa.catch_box(_species)
	var height:=54.0*source.size.y/source.size.x if source.has_area() else 30.0
	draw_set_transform(mouth,0.10+lift*(0.93+0.08*sin(elapsed*11)))
	var s:=clampf(.77+length_mm/1050.0,.8,1.52)
	var drawn:=Minhwa.catch_sprite(self,_species,Rect2(-1,-height*s*.59,54*s,height*s),Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	if not drawn: _fish(mouth+Vector2(10,0),Color("#d7e5bc"),true)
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
