extends Control
## The lobby is a playable top-down room. Only the desk switches to a close-up.
signal closed
const Art=preload("res://scripts/minhwa_art.gd")
const District=preload("res://scripts/district.gd")
const Food=preload("res://scripts/eateries.gd")
const Actor=preload("res://scripts/rural_actor.gd")
const Chime=preload("res://scripts/neighborhood_sound.gd")
const Moments=preload("res://scripts/room_moments.gd")
const Plan=preload("res://scripts/room_plan.gd")
const Floors=preload("res://scripts/upper_rooms.gd")
const TINT:=["355777","973c35","2c664a","a9402b","1f4b80","12685d","965030","604364","a04228","85502e","91352a","29604d","507230","83502d","206e76","385c60","a65836"]
const INK:=Color("23384a")
const CREAM:=Color("fff6df")
const GOLD:=Color("ffda84")
const ACTION:=Rect2(450,320,175,32)
const CLOSE:=Rect2(532,4,94,26)
const BACK:=Rect2(230,320,190,32)
const START:=Vector2(320,282)
const MOVE:=[KEY_A,KEY_S,KEY_W,KEY_D,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]
var site:=-1
var foot:=START
var mode:="walk"
var labels:=false
var _farm
var _font:=SystemFont.new()
var _chime:=AudioStreamPlayer.new()
var _listen:=false
var _facing:=Vector2.UP
var _moving:=false
var _phase:=0.0
var _keys:={}
var _route:Array[Vector2]=[]
var _hover:=Vector2(-1,-1)
var _pick:=0
var _card:={}
var _result:={}
var _saved:=""
var _floors:=Floors.new()
var _plan:Plan=_floors
var _room_target:=""
var _note:=[]
const Chat=preload("res://scripts/village_chat.gd")
const COUNTER_FACES:=["officer","mail","farmer","officer","officer","nurse","cook","barista","cook","cook","cook","barista","seeds","smith","food","teacher","teacher"]
var room_time:=0.0
var said_at:=0.0
var reply:=0
var host_chat:=false

func _ready()->void:
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	add_child(_chime)
	_chime.volume_db=-15

func open_view(farm,i:int,sound_on:=true)->void:
	if i<0 or i>=17: return
	_farm=farm
	site=i
	_floors.late_shift=(farm.minute_of_day>=840) != (farm.day%2==0)
	_plan.configure(site)
	foot=START
	_facing=foot.direction_to(_plan.service_point())
	_phase=0.0
	_listen=sound_on
	labels=false
	_hover=Vector2(-1,-1)
	_change("walk")
	show()
	_ring()

func close_view()->void:
	_chime.stop()
	if not visible: return
	if _farm.jobs.active(): _farm.jobs.cancel()
	_keys.clear()
	_route.clear()
	hide()
	closed.emit()

func _ring(pitch:=1.0)->void:
	if not _listen: return
	_chime.stream=Chime.sound("bell")
	_chime.pitch_scale=pitch
	_chime.play()

func _change(next:String)->void:
	said_at=room_time
	reply=0
	host_chat=false
	mode=next
	_room_target=""
	_keys.clear()
	_route.clear()
	_moving=false
	if next=="card":
		_card=_farm.jobs.card()
		_pick=0
	queue_redraw()

func _down(a:int,b:int)->int:
	return int(_keys.get(a,false) or _keys.get(b,false))

func _process(delta:float)->void:
	if not visible:return
	room_time+=delta
	set_meta("room_time",room_time)
	if mode in ["walk","chat","visit","look","offer"]:queue_redraw()
	if mode!="walk": return
	var dir:=Vector2(_down(KEY_D,KEY_RIGHT)-_down(KEY_A,KEY_LEFT),_down(KEY_S,KEY_DOWN)-_down(KEY_W,KEY_UP)).normalized()
	var start:=foot
	if dir!=Vector2.ZERO:
		_room_target=""
		_route.clear()
		var amount:=150.0*minf(delta,0.08)
		while amount>0.0:
			var step:=dir*minf(amount,3.0)
			if _plan.free_at(foot+Vector2(step.x,0)): foot.x+=step.x
			if _plan.free_at(foot+Vector2(0,step.y)): foot.y+=step.y
			amount-=3.0
		if not _upstairs() and dir.y>0 and foot.y>=303 and absf(foot.x-320)<30:
			close_view()
			return
	elif not _route.is_empty():
		# Preserve walking speed through short bends in an offset aisle.
		var remaining:=minf(delta,0.1)*180
		while remaining>0 and not _route.is_empty():
			var distance:=foot.distance_to(_route[0])
			foot=foot.move_toward(_route[0],remaining)
			remaining-=distance
			if foot.is_equal_approx(_route[0]):_route.pop_front()
		if _route.is_empty():
			if _room_target=="":
				_facing=Vector2.UP
				_change("offer")
			else: _arrive(_room_target)
			return
	var moved:=start!=foot
	if moved or moved!=_moving or (dir!=Vector2.ZERO and dir!=_facing):
		_moving=moved
		_facing=dir if dir!=Vector2.ZERO else (foot-start).normalized() if moved else _facing
		if moved: _phase+=foot.distance_to(start)*0.113
		queue_redraw()

func _upstairs()->bool:
	return _floors.storey>1

func _arrive(where:String)->void:
	_room_target=""
	if where=="up" or where=="down":
		var current:int=_floors.storey
		_floors.move_to(current+(1 if where=="up" else -1))
		var tile:=Floors.EAST if where=="down" and _floors.storey==2 else Floors.WEST
		foot=tile-Vector2(0,48)
		_facing=Vector2.UP
		_change("walk")
		_ring(1.3 if where=="up" else 0.9)
	elif where=="visitor":
		_talk()
	elif _floors.storey==1:
		foot=_plan.service_point()
		_facing=Vector2.UP
		_change("offer")
	else:
		_note=_floors.visit(_farm,where)
		_facing=Vector2.UP
		_change("visit")
		host_chat=where=="talk"
		_ring(1.16)

func _approach()->void:
	_walk_over("")

func _walk_over(where:String)->void:
	if where=="" and _upstairs(): where=_floors.nearest(foot,INF)
	var target:Vector2=_plan.service_point() if where=="" else _floors.places[where]
	if foot.distance_to(target)<16 or (where!="" and where==_floors.nearest(foot)):
		_arrive(where)
	else:
		_room_target=where
		_route=_plan.route(foot,target)

func _leave()->void:
	if mode in ["chat","visit","look"]: _change("walk")
	elif mode=="walk" and _upstairs(): _arrive("down")
	elif mode=="cancel": _change(_saved)
	elif mode in ["card","result"]:
		_saved=mode
		_change("cancel")
	else: close_view()

func can_work()->bool:
	return _farm.jobs.offer(_farm,site).enabled

# Clicking the question bubble approaches its current owner. Prefer a nearby
# side of the visitor, never teleport through a table or across the counter.
func _visit_guest()->void:
	if _plan!=_floors or _upstairs() or _plan.guest.distance_to(foot)<77:
		_talk()
		return
	var choices:Array[Vector2]=[]
	for delta in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
		var stop:Vector2=(_plan.guest+delta*42).snapped(Vector2(4,4))
		if _plan.free_at(stop): choices.append(stop)
	choices.sort_custom(func(a,b):return foot.distance_squared_to(a)<foot.distance_squared_to(b))
	for stop in choices:
		var path:=_plan.route(foot,stop)
		if path.is_empty():continue
		_room_target="visitor"
		_route=path
		return

func _talk()->void:
	if _plan.guest.distance_to(foot)>=77: return
	if _upstairs():
		_arrive("talk")
		return
	_plan.talked=true
	_facing=foot.direction_to(_plan.guest)
	_ring(1.3)
	_change("chat")

func _accept()->void:
	match mode:
		"walk": _walk_over(_floors.nearest(foot))
		"offer":
			if _farm.jobs.begin(_farm,site): _change("card")
			else: _change("walk")
		"card":
			_result=_farm.jobs.answer(_farm,_pick)
			_change("finished" if _result.done else "result")
			if _result.correct: _ring(1.5 if _result.done else 1.1)
		"result": _change("card")
		"finished","chat","visit","look": _change("walk")
		"cancel": _change(_saved)

func _moment()->Array:
	if _plan!=_floors or not _route.is_empty():return []
	return Moments.nearby(site,_floors.storey,foot)

func _look()->void:
	var found:=_moment()
	if found.is_empty():return
	_note=found
	_change("look")
	_ring(1.13)

func _ask()->void:
	if mode!="chat" or _plan!=_floors or reply>=2:return
	reply+=1
	said_at=room_time
	queue_redraw()

func _choice(n:int)->Rect2:
	return Rect2(20+202*n,267,196,40)

func _input(e:InputEvent)->void:
	if not is_visible_in_tree(): return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		var key:int=e.physical_keycode if e.physical_keycode else e.keycode
		if key in MOVE: _keys[key]=e.pressed
		if not e.pressed or e.echo: return
		if mode=="chat" and key in [KEY_1,KEY_KP_1]: _ask()
		elif key==KEY_ESCAPE: _leave()
		elif key==KEY_R and mode=="walk": _look()
		elif key==KEY_T and mode=="walk": _talk()
		elif key==KEY_T and mode in ["chat","visit","look"]: _change("walk")
		elif key==KEY_V and mode=="walk":
			labels=not labels
			queue_redraw()
		elif key==KEY_Y and mode=="cancel": close_view()
		elif key==KEY_N and mode=="cancel": _change(_saved)
		elif key==KEY_BACKSPACE and mode=="offer": _change("walk")
		elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E] or (key==KEY_Y and mode=="offer"): _accept()
		elif mode=="card":
			if key in [KEY_LEFT,KEY_UP,KEY_A,KEY_W]: _pick=posmod(_pick-1,3)
			elif key in [KEY_RIGHT,KEY_DOWN,KEY_D,KEY_S]: _pick=posmod(_pick+1,3)
			elif key in [KEY_1,KEY_2,KEY_3,KEY_KP_1,KEY_KP_2,KEY_KP_3]:
				_pick=key-KEY_1 if key<=KEY_3 else key-KEY_KP_1
				_accept()
			queue_redraw()
	elif e is InputEventMouse:
		get_viewport().set_input_as_handled()
		_hover=get_global_transform_with_canvas().affine_inverse()*e.position
		if mode=="card":
			for n in 3:
				if _choice(n).has_point(_hover): _pick=n
		queue_redraw()
		if not e is InputEventMouseButton or not e.pressed or e.double_click or e.button_index!=MOUSE_BUTTON_LEFT: return
		if CLOSE.has_point(_hover): _leave()
		elif ACTION.has_point(_hover): _accept()
		elif mode=="chat" and BACK.has_point(_hover):_ask()
		elif mode=="walk" and Rect2(116,317,315,40).has_point(_hover): _look()
		elif mode=="walk" and _floors.clicked(_hover)!="": _walk_over(_floors.clicked(_hover))
		elif mode=="walk" and Rect2(_plan.guest-Vector2(25,74),Vector2(50,83)).has_point(_hover): _visit_guest()
		elif mode=="walk" and not _upstairs() and _plan.service_hit(_hover): _approach()
		elif mode=="walk" and Rect2(6,317,210,40).has_point(_hover): labels=not labels
		elif mode=="card" and _choice(_pick).has_point(_hover): _accept()
		elif mode=="offer" and BACK.has_point(_hover): _change("walk")
		elif mode=="cancel" and BACK.has_point(_hover): close_view()

func _panel(r:Rect2,tone:Color,corner:=5)->void:
	var style:=StyleBoxFlat.new()
	style.bg_color=tone
	style.set_corner_radius_all(corner)
	draw_style_box(style,r)

func line(value:String,x:int,y:int,width:int,size:int,tone:Color,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	while size>9 and _font.get_string_size(value,align,-1,size).x>width: size-=1
	draw_string(_font,Vector2(x,y),value,align,width,size,tone)

func _button(r:Rect2,label:String,tone:Color,ink:Color,size:=13)->void:
	_panel(r,tone.lightened(0.12) if r.has_point(_hover) else tone)
	line(label,int(r.position.x+5),int(r.get_center().y)+5,int(r.size.x-10),size,ink,HORIZONTAL_ALIGNMENT_CENTER)

func _name()->String:
	if site<6: return District.OFFICES[site]
	if site<12: return Food.PLACES[site-6].title
	if site<15: return ["동네 마트","철물점","편의점"][site-12]
	return District.SCHOOLS[site-15]

func _draw()->void:
	if _farm==null or not visible: return
	var upstairs:=_upstairs()
	var color:Color=Floors.TONES[_floors.index()] if upstairs else Color(TINT[site])
	var o:Dictionary=_farm.jobs.offer(_farm,site)
	draw_rect(Rect2(0,0,640,360),INK.darkened(0.32))
	if mode in ["walk","chat","visit","look","offer"]: _plan.draw(self,foot,_facing,_moving,_phase,labels and mode=="walk",color)
	else: _dialogue(color,o)
	draw_rect(Rect2(0,0,640,34),color)
	draw_rect(Rect2(0,33,640,2),GOLD)
	line(_name()+("  %d층"%_floors.storey if site in [0,5] else ""),16,23,114,17,Color.WHITE)
	line(Floors.NAMES[_floors.index()] if upstairs else o.title,135,22,128,13,GOLD)
	var t:int=_farm.minute_of_day
	line("%02d:%02d     기력 %d     %d원"%[(t/60)%24,t%60,_farm.vitals.stamina,_farm.coins],270,22,247,13,CREAM,HORIZONTAL_ALIGNMENT_RIGHT)
	_button(CLOSE,"Esc  "+("닫기" if mode in ["chat","visit","look"] else "아래층" if upstairs else "계속" if mode=="cancel" else "중단" if mode in ["card","result"] else "나가기"),color.darkened(0.25),CREAM,12)
	if mode=="walk":
		line("V  안내 끄기" if labels else "V  실내 안내",14,340,91,13,GOLD)
		var near:=_moment()
		var tip:=_plan.hint(foot) if _route.is_empty() else "걸어가는 중  ·  방향키로 멈추기"
		if near:tip="R  "+near[2]+("     T  말 걸기" if foot.distance_to(_plan.guest)<77 else "")
		line(tip,119,340,320,13,CREAM if not near else GOLD)
		_button(ACTION,"E   "+_floors.action(_floors.nearest(foot)),GOLD,INK)
	elif mode=="offer":
		var statement:String="한 시간만 도와주실래요? 부탁이 세 가지 있어요." if o.enabled else o.reason
		statement+="\n품삯 %d원    기력 −%d    %s +%d"%[o.wage,o.cost,o.skill,o.xp]
		Chat.panel(self,COUNTER_FACES[site],o.title+"   ·   "+o.hours,statement,room_time,false,"warm",210,room_time-said_at)
		line("오늘 남은 일자리  %d곳"%o.remaining,18,341,204,13,CREAM)
		_button(BACK,"Backspace  실내로",Color("3c525e"),CREAM)
		_button(ACTION,"Enter  일 시작하기" if o.enabled else "Enter  둘러보기",GOLD,INK)
	elif mode=="look":
		var y:=42 if _note[1]>=216 else 207
		_panel(Rect2(34,y+3,572,97),Color("192739bf"),7)
		_panel(Rect2(34,y,572,97),CREAM,7)
		draw_rect(Rect2(46,y+11,4,17),color)
		line(_note[3],58,y+25,530,16,color)
		line(_note[4],52,y+53,540,14,INK)
		line(_note[5],52,y+79,540,14,INK)
		_button(ACTION,"Enter   돌아가기",GOLD,INK)
	elif mode=="visit" and host_chat:
		Chat.panel(self,["village","nurse","grandma"][_floors.index()],_note[0],_note[1]+"  "+_note[2],room_time,false,"warm",210,room_time-said_at)
		_button(ACTION,"Enter   돌아가기",GOLD,INK)
	elif mode=="visit":
		_panel(Rect2(24,199,592,108),CREAM,7)
		Art.sprite(self,"neighbors",Floors.LOCALS[_floors.index()][0],Rect2(36,205,71,94))
		line(_note[0],118,224,481,16,color)
		line(_note[1],118,255,481,14,INK)
		line(_note[2],118,282,481,14,INK)
		_button(ACTION,"Enter   돌아가기",GOLD,INK)
	elif mode=="chat":
		var who:Array=Plan.GUESTS[site]
		var line_text:String=who[2]+"  "+who[3] if reply==0 else Chat.INSIDE[site][reply-1]
		Chat.panel(self,Chat.GUEST[site],who[1],line_text,room_time,reply==1,["warm","think","happy"][reply],214,room_time-said_at,true)
		if reply<2:_button(BACK,"1   대답 듣기" if reply==1 else "1   한마디 더",Color("436e63"),CREAM)
		_button(ACTION,"Enter   돌아가기",GOLD,INK)

func _dialogue(color:Color,o:Dictionary)->void:
	var bg:String=["room_public","room_food","room_life"][floori(site/6.0)]
	Art.sprite(self,bg,site%6,Rect2(0,35,640,280),Color.WHITE,false)
	# Keep the speaker on the same side as the counter in the walkable room.
	var focus:=roundi(lerpf(_plan.clerk_position().x,320,.22))
	_plan.portrait(self,focus,174,99)
	draw_rect(Rect2(0,175,640,3),Color("72492d"))
	draw_rect(Rect2(0,178,640,3),Color("ffca86"))
	_panel(Rect2(12,188,616,125),CREAM,8)
	var tip:=""
	var act:=""
	match mode:
		"card":
			_heading(_card.speaker,color)
			for n in 3:
				draw_circle(Vector2(540+n*28,209),10,color if n<_card.round else Color("dbd7c3"))
				line(str(n+1),530+28*n,214,20,13,Color.WHITE if n<_card.round else INK,HORIZONTAL_ALIGNMENT_CENTER)
				_button(_choice(n),"%d   %s"%[n+1,_card.choices[n]],color if n==_pick else Color("e8e3d0"),Color.WHITE if n==_pick else INK,14)
			line(_card.prompt,28,250,585,17,INK)
			tip="1 ~ 3  선택    ·    방향키로 골라 Enter를 눌러도 돼요."
			act="Enter  답하기"
		"result","finished":
			var paid:bool=mode=="finished" and _result.correct
			_heading("근무 완료  ·  수고했어요!" if paid else "접수 종료" if _result.done else "잘했어요!" if _result.correct else "한 번 더 생각해 볼까요?",color if _result.correct else Color("9c4933"))
			line(_result.text,28,251,584,17,INK)
			if paid:
				line("+%d원      %s +%d      기력 −%d      1시간 경과"%[_result.wage,_result.skill,_result.xp,_result.cost],28,292,580,16,color)
				tip="오늘 더 일할 수 있는 곳이 %d곳 남았어요."%o.remaining if o.remaining else "오늘 일은 여기까지예요. 내일 또 만나요."
			else:
				line(_card.speaker+"   ·   "+_card.choices[_pick],28,292,570,14,color)
				tip="다음 부탁을 들어볼까요?" if _result.correct else "다시 골라도 품삯이 줄지 않아요."
			act="Enter  실내로" if _result.done else "Enter  다음 부탁" if _result.correct else "Enter  다시 선택"
		"cancel":
			_heading("일을 그만두고 나갈까요?",color)
			line("마치지 않은 일은 저장되지 않아요. 다음에 처음부터 다시 도울 수 있어요.",28,251,580,16,INK)
			line("시간과 기력은 그대로예요. 품삯은 세 가지 부탁을 마치면 받습니다.",28,290,580,14,color)
			_button(BACK,"Y  그만두기",Color("974638"),Color.WHITE)
			act="N  이어서 일하기"
	line(tip,18,341,204 if mode=="offer" else 420,13,CREAM)
	_button(ACTION,act,GOLD,INK)

func _heading(s:String,tone:Color)->void:
	line(s,28,216,487,17,tone)
	draw_rect(Rect2(28,226,582,1),Color("dbccb2"))
