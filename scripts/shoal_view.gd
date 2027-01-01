extends Control
## Overhead sight-fishing trial, sharing the normal cast's ticket and fight.
## No inventory writes here. The selected roster slot is settled by the farm.
const Pond=preload("res://scripts/pond_art.gd")
const Fish=preload("res://scripts/shoal_art.gd")
const Water=preload("res://scripts/stream_fishing.gd")
const Span=preload("res://scripts/fish_lengths.gd")
const DEEP:=Color("102731")
const IVORY:=Color("fff3d6")
const GOLD:=Color("ffce60")
const JADE:=Color("82edd2")
const SALMON:=Color("ff866f")
const BASE:=Vector2(320,316)
const FLIGHT:=0.46
const HOMES:=[Vector2(138,103),Vector2(315,96),Vector2(499,98),Vector2(205,171),Vector2(424,176),Vector2(134,238),Vector2(478,241)]
const MOVE:={KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN}
var a
var roster:Array=[]
var aim:=Vector2(320,125)
var time:=0.0
var target:=-1
var cast_point:=Vector2.ZERO
var origin:=Vector2.ZERO
var course:=0.0
var chosen:=false
var buttons:Dictionary={}
var gold_call:=false
var announced:=false
var cue:=0.0
var wake:=0.0
var airborne:=false

func _ready()->void:
	a=get_parent()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	hide()

func renew()->void:
	target=-1
	buttons.clear()
	chosen=false
	airborne=false
	wake=0
	roster.clear()
	if not a.ticket or a.site_id!="fishery" or a._farm.fishing.logbook.spot!="fishery":
		time=0.0
		aim=Vector2(320,125)
		cue=0
		announced=false
		gold_call=false
		hide()
	if visible:rebuild()

func rebuild()->void:
	roster=a._farm.fishing.shoal(a._farm,a.rig_id)
	queue_redraw()

func change()->void:
	if a.site_id!="fishery" or not a.ticket or a.paused or a.stage!=a.Stage.READY:return
	buttons.clear()
	visible=not visible
	if visible:rebuild()
	a._refresh()

func lost_focus()->void:
	buttons.clear()

func point(p:Vector2)->void:
	aim=p.clamp(Vector2(39,54),Vector2(601,275))

func mouse(at:Vector2,pressed:bool)->void:
	if not pressed:
		a._release_input()
		return
	if a.paused:a._press()
	elif at.y<34:
		if at.x>571:a._escape()
		elif at.x<190:change()
	elif at.y>=313 and a.stage==a.Stage.READY and at.x<143:
		a._select_rig(a._choices.find(a.rig_id)+1)
	else:
		if a.stage==a.Stage.READY:point(at)
		a._press()

func steer(k:int,down:bool)->bool:
	if k not in MOVE:return false
	if not down:
		buttons.erase(k)
		return true
	if a.stage!=a.Stage.READY or a.paused:return false
	buttons[k]=true
	point(aim+MOVE[k]*5.0)
	return true

func where(i:int,after:=0.0)->Vector2:
	var t:=time+after
	if i==7:
		var remaining:float=a._farm.fishing.logbook.seconds
		var v:=clampf((26.0-remaining+after)/14.0,0,1)
		return Vector2(585-530*v,154+44*sin(v*TAU*1.35+.9))
	var theta:=t*(.43+.066*(i%3))+1.83*i
	var u:=theta if i%2==0 else -theta
	return HOMES[i]+Vector2(65*sin(u),27*cos(theta)+7*sin(theta*2.0+i))

func reachable(i:int)->bool:
	if i<0 or i>=roster.size():return false
	if i!=7:return true
	var journal=a._farm.fishing.logbook
	return a._farm.fishing.gold_open() and journal.seconds<=26 and journal.seconds>=12

func span(i:int)->float:
	var spec:Array=Span.SCALE[roster[i].id]
	return 110.0 if i==7 else clampf(22+roster[i].mm*.063,31,78)

func nearest()->int:
	var best:=INF
	var pick:=-1
	for i in roster.size():
		if not reachable(i):continue
		var near:=aim.distance_to(where(i))
		var match_rig:bool=roster[i].id in Water.PREFERRED[a.rig_id]
		var radius:float=23.0+span(i)*.34+float(match_rig)*6.0+(a._rod.grade-1)*3.0
		if near>radius:continue
		var score:=near/span(i)
		if score<best:
			best=score
			pick=i
	return pick

func launch()->void:
	buttons.clear()
	target=-1
	cast_point=aim
	chosen=false
	airborne=true
	a._species=""
	a.length_mm=0

func tick(dt:float)->void:
	time+=dt
	cue=maxf(0,cue-dt)
	wake=maxf(0,wake-dt)
	if a.stage==a.Stage.READY:
		var motion:=Vector2.ZERO
		for k in buttons:motion+=MOVE[k]
		point(aim+motion.normalized()*211*dt)
	gold_call=reachable(7)
	if gold_call and not announced:
		announced=true
		cue=1.75
		a._sound(1.36)
	queue_redraw()

func wait_for_bite(dt:float)->void:
	if a.elapsed<FLIGHT:return
	if airborne:
		airborne=false
		wake=.76
		a._sound(.84)
	if target<0:
		target=nearest()
		if target>=0:
			origin=where(target)
			course=(where(target,.03)-origin).angle()
			a._species=roster[target].id
			a.length_mm=roster[target].mm
			chosen=true
		elif a.elapsed>=1.7:
			a._finish(-1,"물고기가 지나간 자리예요. 앞쪽에 던져 보세요.")
		return
	if a.rig_id=="lure":
		a._twitch_left=maxf(0,a._twitch_left-dt)
		if a._lure_jerks<2 or a._twitch_left>0:
			if a.elapsed>=5.0:a._finish(-1,"루어가 멈추자 물고기가 돌아섰어요.")
			return
	elif a.elapsed<1.42+float(target==7)*.28:return
	a.stage=a.Stage.BITE
	a.elapsed=0
	wake=.58
	a._sound(1.74)

func _label(value:String,x:float,y:float,w:float,px:int,ink:Color=IVORY,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	var font:=get_theme_default_font()
	while px>9 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
	draw_string(font,Vector2(x,y),value,align,w,px,ink)

func _panel(b:Rect2,ink:Color=DEEP)->void:
	draw_rect(b.grow_individual(-3,0,-3,0),ink)
	draw_rect(b.grow_individual(0,-3,0,-3),ink)

func _ring(p:Vector2,r:float,k:Color)->void:
	draw_set_transform(p,0,Vector2(1,.68))
	draw_arc(Vector2.ZERO,r,0,TAU,36,k,1.3)
	draw_set_transform(Vector2.ZERO)

func _ripple(p:Vector2,age:float)->void:
	for i in 3:
		var u:=age-i*.19
		if u>=0 and u<1:_ring(p,5+36*u,Color("e1fff7",.88*(1-u)))

func _aim()->void:
	var selected:=nearest()
	var bright:=GOLD if selected==7 else JADE if selected>=0 else IVORY
	var r:=16+sin(time*5)*1.6
	for j in 4:
		draw_arc(aim,r,j*PI/2+.14,(j+1)*PI/2-.14,12,Color(DEEP,.8),4)
		draw_arc(aim,r,j*PI/2+.14,(j+1)*PI/2-.14,12,bright,2)
		var unit:=Vector2.from_angle(j*PI/2)
		draw_line(aim+unit*12,aim+unit*21,bright,2)
	draw_circle(aim,3.5,DEEP)
	draw_circle(aim,2,bright)
	var x:=clampf(aim.x-33,8,566)
	var y:=aim.y+24 if aim.y<81 else aim.y-43
	if selected>=0:
		_panel(Rect2(x,y,66,17),Color("112935ed"))
		_label("황금빛 대물" if selected==7 else "던지기",x,y+12,66,10,bright,HORIZONTAL_ALIGNMENT_CENTER)

func _draw_roster()->void:
	for i in roster.size():
		if (chosen and i==target) or not reachable(i):continue
		var p:=where(i)
		var dir:=(where(i,.025)-p).angle()
		var body:=span(i)
		Fish.swim(self,roster[i].id,p,dir,body,time+i*2.7,i==7,false)
		if i==7:
			for j in 5:
				var t:=fposmod(time*.75+j*.21,1.0)
				_ring(p+Vector2(42+51*t,sin(j*30)*17-24*t),1+t*3,Color(GOLD,.7-t*.65))

func _hooked()->Vector2:
	var t:float=a.fight_time
	var line:float=clampf(a.distance,.0,1.)
	var end:=Vector2(320,270)
	var p:=end.lerp(cast_point,line)
	var struggle:float=sin(t*4)*17+cos(t*2.1)*13+a.side*minf(a.dart*4,1.0)*49
	p.x=clampf(p.x+struggle*line,53,587)
	p.y=clampf(p.y+sin(4.1*t)*13*line,55,270)
	return p

func _line(to:Vector2)->void:
	var pull:float=clampf(a.tension,0,1) if a.stage==a.Stage.REEL else 0
	var tip:=BASE+Vector2(0,-74).rotated(clampf((to.x-320)*.0021,-.96,.96)-.24)
	if a.stage==a.Stage.WAIT and airborne:
		tip.y+=36*(1-clampf(a.elapsed/FLIGHT,0,1))
	tip.y+=16*pull
	var middle:=BASE.lerp(tip,.62)+Vector2(-16*pull,-3)
	var last:=BASE
	for i in range(1,16):
		var t:=float(i)/15.0
		var now:=BASE.bezier_interpolate(middle,middle,tip,t)
		draw_line(last,now,Color("10212b"),5.0-t*3)
		draw_line(last,now,Color("f4c48c") if i<3 else Color("8eaeb4"),3.0-t*2)
		if i in [3,7,11,15]:draw_circle(now,1.6,GOLD)
		last=now
	if a.rig_id!="pole":
		var reel:=BASE.lerp(middle,.29)+Vector2(7,0)
		draw_circle(reel,6,DEEP)
		draw_circle(reel,4,Color("b9dfdd"))
		draw_line(reel,reel+Vector2.from_angle(a._rod.crank)*6,GOLD,2)
	if a.stage==a.Stage.READY:return
	draw_line(tip,to,Color("13323b99"),2)
	draw_line(tip,to,IVORY if pull<.78 else SALMON,1)

func _present()->void:
	if a.stage==a.Stage.READY:
		_line(aim)
		_aim()
		return
	if a.stage==a.Stage.RESULT:return
	var bob:=cast_point
	var heading:=course
	if airborne:
		var fly:=clampf(a.elapsed/FLIGHT,0,1)
		bob=BASE.lerp(cast_point,fly)+Vector2(0,-43*sin(fly*PI))
	elif chosen:
		var p:=origin
		if a.stage==a.Stage.WAIT:
			var t:=smoothstep(.47,1.38,a.elapsed)
			heading=lerp_angle(course,(cast_point-origin).angle(),t)
			p=p.lerp(cast_point-Vector2.from_angle(heading)*span(target)*.42,t)
		else:
			if a.stage==a.Stage.REEL:
				bob=_hooked()
				heading=(BASE-bob).angle()+sin(time*10)*.38
			else:
				heading=(cast_point-origin).angle()+sin(time*19)*.13
			p=bob-Vector2.from_angle(heading)*span(target)*.45
		Fish.swim(self,roster[target].id,p,heading,span(target),time*1.8,target==7,a.stage==a.Stage.REEL)
		if a.stage==a.Stage.REEL:
			_ripple(bob,fmod(time*1.9,1))
			for j in 6:
				var u:=fposmod(time*2.1+j*.28,1.)
				var fall:=Vector2((20+j*4)*u*(1 if j%2 else -1),-23*sin(u*PI))
				draw_circle(bob+fall,2-u,Color(IVORY,1-u))
	_line(bob)
	if wake>0:_ripple(bob,1-wake/.76)
	if a.stage!=a.Stage.REEL:
		var dip:float=sin(time*24)*4+6 if a.stage==a.Stage.BITE else sin(time*5)*1.2
		var pt:=bob+Vector2(0,dip)
		draw_line(pt-Vector2(0,12),pt+Vector2(0,4),DEEP,2)
		draw_circle(pt,4.5,IVORY)
		draw_circle(pt-Vector2(0,2),3.8,Color("e85536"))
	if a.stage==a.Stage.BITE:
		var x:=clampf(bob.x-38,6,555)
		var y:=bob.y+17 if bob.y<82 else bob.y-47
		_panel(Rect2(x,y,76,23),GOLD)
		_label("지금 채기!",x,y+16,76,13,DEEP,HORIZONTAL_ALIGNMENT_CENTER)
		draw_arc(bob,17,0,TAU*clampf(1-a.elapsed/a.hook_time,0,1),28,GOLD,2)

func _result()->void:
	var success:bool=a.outcome==1
	var accent:=GOLD if success else SALMON
	draw_rect(Rect2(0,34,640,279),Color("081c2c62"))
	_panel(Rect2(164,104,312,125),Color("112731f7"))
	draw_rect(Rect2(171,109,298,1),accent)
	if success:
		var name_:String=Water.FISH[a._species].label
		var rank:=Span.rank_name(a._species,a.length_mm)
		if target==7:rank="황금빛 대물"
		var best:bool=a.length_mm>a._farm.fishing.logbook.records.get(a._species,0)
		_label(rank+("    ·    개인 최고" if best else ""),181,133,276,14,accent,HORIZONTAL_ALIGNMENT_CENTER)
		Fish.swim(self,a._species,Vector2(247,174),-.19,112,time,target==7,true)
		_label(name_,320,165,139,19)
		_label("%.1f cm"%(a.length_mm*.1),320,190,145,22,accent)
		var release:=Span.release(a._species,a.length_mm)
		_label("보호 기준 이하   ·   기록 후 방류" if release else "어탁 수첩에 기록",181,218,276,11,JADE,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_label("놓쳤어요",177,153,286,21,SALMON,HORIZONTAL_ALIGNMENT_CENTER)
		_label(a.result_text,177,184,286,14,IVORY,HORIZONTAL_ALIGNMENT_CENTER)

func _hud()->void:
	var log_=a._farm.fishing.logbook
	var bought:bool=log_.spot!=""
	var left:float=log_.seconds if bought else Span.SECONDS
	draw_rect(Rect2(0,0,640,32),DEEP)
	draw_rect(Rect2(0,31,640*left/Span.SECONDS,2),GOLD)
	_label("산울 낚시터",13,21,94,16)
	_label("V  시점 전환",118,21,72,11,JADE)
	_label("보관  %d마리"%(log_.kept if bought else 0),214,21,83,12)
	_label("최장  %.1f cm"%((log_.top if bought else 0)*.1),313,21,117,12,JADE)
	_label("%04.1f초"%left,466,23,83,18,SALMON if left<8 else GOLD)
	_label("Esc  종료",567,21,65,11,IVORY,HORIZONTAL_ALIGNMENT_CENTER)
	draw_rect(Rect2(0,313,640,47),DEEP)
	draw_rect(Rect2(0,313,640,1),Color("6abaae"))
	_label(Water.RIG_NAMES[a.rig_id],11,334,126,14,JADE)
	_label("Tab  채비 변경" if a.stage==a.Stage.READY else "기력  %d"%a._farm.vitals.stamina,11,350,126,11)
	var msg:=""
	var sub:=""
	var accent:=IVORY
	match a.stage:
		a.Stage.READY:
			msg="마우스나 방향키로 조준    ·    클릭 또는 Space로 던지기"
			sub="첫 투척 280원    ·    36초 동안 자유롭게 낚시    ·    투척마다 기력 3" if not bought else "물고기가 움직일 방향을 보고 한발 앞에 던져 보세요."
			if a.refusal!="":sub=a.refusal
			if gold_call:sub="금빛 물결을 따라가세요. 이번 입장에 한 마리만 나타나요!"
		a.Stage.WAIT:
			msg="찌가 흔들릴 때까지 기다리세요"
			if a.rig_id=="lure":msg="루어를 짧게 두 번 당기세요.    %d / 2"%a._lure_jerks
			sub="X  줄 회수    ·    이번 시도에는 기력이 들어요."
		a.Stage.BITE:
			msg="입질!   지금 클릭하거나 Space를 누르세요"
			sub="X  줄을 걷고 다음 물고기를 노리기"
			accent=GOLD
		a.Stage.REEL:
			msg="감기    ·    누르기" if not a.held else "줄 풀기    ·    손 떼기"
			if a.rig_id=="pole":msg="눌러서 대 올리기" if not a.held else "손 떼서 대 낮추기"
			if a.tension>.78:msg="위험! 손을 떼세요";accent=SALMON
			if a.dart>0:
				var sign_:="←" if a.side<0 else "→"
				msg=sign_+"   방향키로 받아치기!"
				_panel(Rect2(283,265,74,29),Color("102a35ef"))
				_label(sign_,283,287,74,23,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
			elif a.counter>0:msg="받아치기 성공!";accent=JADE
			sub="장력  %d%%"%mini(100,roundi(a.tension*100))
			_label("물가까지",402,332,61,11,JADE)
			_label("%.1f m"%(a.distance*a._metres()),472,332,83,12,IVORY)
			_label("줄 끊김",566,352,62,10,SALMON)
			var bar:=Rect2(224,343,327,7)
			draw_rect(bar,Color("375260"))
			draw_rect(Rect2(224,343,327*clampf(a.tension,0,1),7),SALMON if a.tension>.78 else GOLD if a.tension>.6 else JADE)
			draw_rect(Rect2(478,340,2,13),IVORY)
		a.Stage.RESULT:
			msg="시간 종료" if a.timed_out else "다음 투척 준비"
			sub="클릭 또는 Space로 확인"
	_label(msg,150,333,242 if a.stage==a.Stage.REEL else 470,14,accent)
	_label(sub,150,351,74 if a.stage==a.Stage.REEL else 475,11,JADE)
	if cue>0 and a.stage!=a.Stage.RESULT:
		_panel(Rect2(207,37,226,24),Color("172832ef"))
		_label("황금빛 대물이 들어왔어요!",207,54,226,14,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	if a.paused:
		draw_rect(Rect2(0,0,640,360),Color("0d212ac7"))
		_label("잠시 멈춤   ·   Space로 계속",0,184,640,20,IVORY,HORIZONTAL_ALIGNMENT_CENTER)

func _draw()->void:
	if not visible or not a.active:return
	Pond.paint(self,time,a._season,a._weather)
	_draw_roster()
	_present()
	if a.stage==a.Stage.RESULT:_result()
	_hud()
