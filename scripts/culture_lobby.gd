extends Control
## The culture street uses the same walking and collision rules as village
## shops. Only the owner of this control can start a timed leisure activity.
signal closed
signal play
const Art=preload("res://scripts/minhwa_art.gd")
const District=preload("res://scripts/district.gd")
const Chime=preload("res://scripts/neighborhood_sound.gd")
const INK:=Color("23384a")
const CREAM:=Color("fff6df")
const GOLD:=Color("ffda84")
const ACTION:=Rect2(450,320,175,32)
const CLOSE:=Rect2(532,4,94,26)
# Narrow upper floors keep the central cabinet. In wider halls reception
# trades places with the exhibit on the corresponding side.
const COUNTERS:={1:200,2:420,3:320,11:320,21:428,22:320,29:236,31:216,32:320,39:320,
	41:444,51:208,52:320,61:436,62:196,63:420,71:224,72:320}
var counter:=Vector2(320,144)
const START:=Vector2(320,282)
const MOVE:=[KEY_A,KEY_S,KEY_W,KEY_D,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]
var site:=-1
var foot:=START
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
var activity:=0
var _plan:=Hall.new()
const Leisure=preload("res://scripts/leisure.gd")
const Cue=preload("res://scripts/npc_cue.gd")
const LOW:=[1,1,1,-1,-1,1,1,1]
const HIGH:=[3,1,2,2,1,2,3,2]
const ACTIVITIES:=["달항아리 빚기","풍물 장단 배우기","영화 보기","노래 부르기","두더지 잡기","이야기 읽기","탁구 치기","배드민턴 치기","볼링 치기","당구 치기","보드게임 하기"]
# Key = venue x 10 + storey (the basement is -1). Colours are wall, floor,
# runner. The inset changes the walkable width and the position of the stairs.
const ROOMS:={
	1:["도예 공방",10,"e9c593","bd8155","aa4935",1,"빚은 그릇 밑에 도장을 꾹 눌러 보세요."],
	2:["수채화 교실",46,"b2d8d5","ebbc83","4e908d",12,"산은 멀어질수록 옅게 칠하는 거예요."],
	3:["옥상 온실",74,"abd6de","b3ac72","427b62",8,"잎 뒤에 숨은 꽃봉오리를 찾아보세요."],
	11:["풍물 무대",4,"762434","b97842","992c3c",3,"장구를 칠 때 어깨부터 가볍게 풀어 줘요."],
	21:["매표소",18,"323559","615377","a83545",6,"첫 장면에 숨은 도토리를 찾아보세요."],
	22:["영사실",82,"2e4d63","5a7181","305671",10,"스크린에 비가 오면 영사기부터 살폈죠."],
	29:["지하 합주실",55,"60424d","916657","553c68",2,"이 베이스 줄은 오늘 새로 갈았어요."],
	31:["노래방 로비",28,"54305e","665189","81356f",13,"한 소절만 불러도 금세 흥이 나죠."],
	32:["음반 감상실",82,"a27177","c79566","713b4c",7,"아버지의 첫 월급으로 산 전축이래요."],
	39:["지하 전자공방",68,"223d53","406078","305465",11,"스위치를 바꾸면 불빛이 따라 움직여요."],
	41:["게임 홀",6,"234557","335161","12636f",4,"왼손도 써야 두더지를 빨리 잡아요."],
	51:["대출 데스크",22,"b1bc88","c6915c","416957",5,"읽던 자리에 은행잎 한 장을 끼워 뒀어요."],
	52:["마을 기록실",68,"deb979","ab714d","644439",15,"오래된 사진에 우리 집도 나올까요?"],
	61:["탁구장",12,"92bbad","c79761","2c6b5b",2,"어깨 힘을 빼야 공이 잘 넘어가요."],
	62:["배드민턴장",8,"afd6cf","458b77","286657",13,"라켓을 높이 들고 셔틀콕을 보세요."],
	63:["볼링장",30,"354766","c8945f","3b4964",4,"공을 놓는 순간까지 시선은 핀에 둬요."],
	71:["당구장",42,"556652","8c5540","366454",11,"지금은 각도를 보는 중이에요."],
	72:["보드게임방",60,"edbe88","d6a66a","994f38",9,"말 한 칸 차이로 승부가 갈리기도 해요."]
}
# Extra rooms have a changing exhibit, scoped to this visit.
const EXHIBITS:={
	2:["그림에 물감 칠하기",["물안개 낀 아침산에 옅은 쪽빛을 더했다.","산등성이에 연분홍 노을이 번졌다.","숲에 짙은 녹색이 스며들었다."]],
	3:["화분에 물 주기",["물방울이 맺힌 봉선화가 피었다.","채송화가 해를 향해 고개를 들었다.","나비가 노란 금잔화에 앉았다."]],
	22:["필름 돌리기",["달빛이 계곡을 비추는 첫 장면이다.","산마루에 해가 뜨고 새가 날아오른다.","노을이 골짜기 끝까지 내려온다."]],
	29:["건반 소리 내기",["첫 음에 맞춰 장구채가 덩실거린다.","두 번째 음에 합주실이 울린다.","맑은 높은 음이 천천히 흩어진다."]],
	32:["음반 고르기",["낡은 음반에 적힌 제목은 ‘계곡의 봄’이다.","재킷 속에서 ‘가을 소풍’ 악보가 나왔다.","‘첫눈 오는 날’에 어울리는 잔잔한 선율이다."]],
	39:["회로 시험하기",["파란 불이 켜졌다. 전원 연결 성공!","두 번째 회로의 분홍 불도 들어왔다.","모든 전구가 켜졌다. 수리 끝!"]],
	52:["사진첩 넘기기",["옛 장터에서 감자 한 자루를 나르는 할아버지.","눈이 내리는 날, 첫 마을버스를 기다리는 사람들.","낡은 학교 운동장에서 열린 가을 운동회."]]
}
class Hall:
	extends "res://scripts/room_plan.gd"
	var inset:int
	var guests:=false

	func configure(i:int)->void:
		site=i
		ready=false
		shapes.clear()
		furniture.clear()

	# Geometry comes from the floor assignment in _enter().
	func desk_rect()->Rect2:
		return Rect2(left,99,right-left,34)

	func free_at(p:Vector2)->bool:
		return p.x>=inset+16 and p.x<=624-inset and super.free_at(p)

	func to_stairs(start:Vector2,target:Vector2)->Array[Vector2]:
		# The parent shortcut is for the central desk only. Cross the central
		# aisle first when leaving it for either staircase.
		if absf(start.x-320)<20 and start.y>=140:
			var path:Array[Vector2]=[Vector2(320,202),Vector2(target.x,202),target]
			return path
		return super.route(start,target)

var level:=1
var room:=1
var _clock:=0.0
var _exhibit:={}
var _destination:=0
var _focus_lost:=false
var _announcement:=""
var _timer:=0.0

func _ready()->void:
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	add_child(_chime)
	_chime.volume_db=-15

func _ring(pitch:=1.0)->void:
	if not _listen: return
	_chime.stream=Chime.sound("bell")
	_chime.pitch_scale=pitch
	_chime.play()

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


func _reset()->void:
	_keys.clear()
	_route.clear()
	_moving=false
	queue_redraw()

func _approach()->void:
	if foot.distance_to(counter)<16:
		foot=counter
		_arrive()
	else:
		_route=_plan.route(foot,counter)

func open_view(farm,i:int,sound_on:=true)->void:
	if farm==null or i<0 or i>=HIGH.size(): return
	_exhibit.clear()
	_clock=0.0
	_farm=farm
	site=i
	_listen=sound_on
	_phase=0.0
	_hover=Vector2(-1,-1)
	labels=false
	show()
	_ring()
	_enter(1)

func close_view()->void:
	if not visible: return
	_chime.stop()
	_reset()
	hide()
	_farm=null
	closed.emit()

func _tint()->Color:
	if site<6: return Color(Leisure.COLORS[site])
	return Color(["226657","275465","3a4267","416054","814633"][activity-6])

func _floor_name(n:int)->String:
	return "지하 1층" if n<0 else "%d층"%n

func _neighbor(step:int)->int:
	var next:=level+step
	if next==0: next=step
	return next if next>=LOW[site] and next<=HIGH[site] else 0

func _stair(step:int)->Vector2:
	return Vector2(320+step*roundf((262-int(ROOMS[room][1]))/4.0)*4,152)

func _enter(n:int,from_side:=0)->void:
	level=n
	room=site*10+n
	activity=site if site<6 else (5 if site==6 else 8)+n
	_destination=0
	_announcement=""
	_timer=0.0
	_reset()
	_plan.configure(site)
	var h:Hall=_plan
	h.inset=ROOMS[room][1]
	counter=Vector2(COUNTERS[room],144)
	h.guest=counter-Vector2(0,20)
	h.left=int(counter.x)-68
	h.right=int(counter.x)+68
	h.guests=_farm.minute_of_day>=480 and _farm.minute_of_day<1080
	foot=START if from_side==0 else _stair(from_side)
	_facing=foot.direction_to(counter) if from_side==0 else Vector2.DOWN
	# Identical anchors drive visual depth, physical blocking and navigation.
	for side in [-1,1]:
		var pos:=int(_stair(side).x)
		if _neighbor(side):
			h.shapes.append(Rect2(pos-43,74,86,59))
		else:
			h._add(_wall_prop(side),pos,121,74)
		var wing:int=320+side*(134-h.inset/2)
		if (counter.x-320)*side>0:wing=int(counter.x)-side*111
		h._add(_side_prop(side),wing,145 if room in [11,22,29,39] else 124,74)
		var front:int=320+side*(200-h.inset)
		if site>=6:
			match room:
				61,71:h._add(120 if room==61 else 123,front,276,132)
				62:h._add(121 if side<0 else 104,front,270,125)
				63:h._add(122,front,289,122)
				72:h._add(124,front+side*19,275,89)
		elif room in [11,21]:
			h._add(104,front-side*21,264,93)
			h._add(104,front+side*61,264,72)
		elif room in [31,41,39]:
			h._add(103 if room==31 else 102,front+side*35,274,80)
		elif room in [3,51,52]:
			h._add(7 if room==3 else 2,front+side*64,276,88)
			h._add(1,front-side*46,282,46)
		else:
			h._add(_front_prop(side),front+side*21,275 if side<0 else 292,81)
	if h.guests:
		var clock:=int(_farm.minute_of_day>=840)
		var seat:=1 if (room+clock+_farm.day)%2==0 else -1
		var aisle:int=112+16*posmod(room+clock,3)
		var row:=78+posmod(room,4)*11
		if room in [61,63,71,72]:row=72
		h._add(110,320-seat*row,230+posmod(room,3)*6,35)
		# Keep company out of the clerk's sightline.
		if absf(320+seat*aisle-counter.x)<45:aisle=53
		h._add(111,320+seat*aisle,177+posmod(room,3)*4,33)
	h.furniture.sort_custom(func(a,b):return a[2]<b[2])
	queue_redraw()

func _wall_prop(side:int)->int:
	if site>=6: return 2 if room==72 else 1
	if room in [2,3,51,52,1]: return 3 if side<0 else 1
	return 103 if room!=41 else 102

func _side_prop(side:int)->int:
	match room:
		61:return 125 if side<0 else 120
		62:return 125
		63:return 126
		71:return 127 if side<0 else 103
		72:return 2 if side<0 else 124
		1:return 101 if side<0 else 4
		2,22,52:return 106
		3:return 7
		11,29:return 100 if side<0 or room==11 else 108
		21:return 106 if side<0 else 109
		31,39:return 107
		32:return 105
		41:return 102
		_:return 2

func _front_prop(side:int)->int:
	match room:
		1:return 4 if side<0 else 101
		2:return 6 if side<0 else 8
		22:return 109 if side<0 else 104
		29:return 103 if side<0 else 100
		_:return 5 if side<0 else 8

func _nearest()->int:
	for side in [-1,1]:
		if _neighbor(side) and foot.distance_to(_stair(side))<53: return side
	return 0

func _go(side:int)->void:
	if not side or not _neighbor(side): return
	if foot.distance_to(_stair(side))<53:
		_enter(_neighbor(side),-side)
		_ring(0.9)
	else:
		_destination=side
		_route=_plan.to_stairs(foot,_stair(side))

func _talk()->void:
	if site<6 and level!=1: _enter(1)
	_destination=0
	_approach()

func _accept()->void:
	var step:=_nearest()
	if step:
		_go(step)
		return
	_destination=0
	_approach()

func _arrive()->void:
	if not visible: return
	_reset()
	if _destination:
		_go(_destination)
	elif level!=1 and site<6:
		var num:=int(_exhibit.get(room,-1))+1
		_exhibit[room]=num%3
		_announcement=EXHIBITS[room][1][num%3]
		_timer=4.5
		_ring([0.86,1.09,1.29][num%3])
	else:
		_chime.stop()
		hide()
		_farm=null
		play.emit()

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_focus_lost=true
		_keys.clear()
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN:
		_focus_lost=false

func _input(e:InputEvent)->void:
	if not is_visible_in_tree(): return
	if e is InputEventKey and e.pressed and not e.echo:
		var key:int=e.physical_keycode if e.physical_keycode else e.keycode
		if key in [KEY_Q,KEY_R]:
			get_viewport().set_input_as_handled()
			_go(-1 if key==KEY_Q else 1)
			return
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*e.position
		for side in [-1,1]:
			if _neighbor(side) and Rect2(_stair(side)-Vector2(46,109),Vector2(92,110)).has_point(p):
				get_viewport().set_input_as_handled()
				if not e.double_click: _go(side)
				return
		if Rect2(counter.x-69,38,138,101).has_point(p):
			get_viewport().set_input_as_handled()
			if not e.double_click:
				_destination=0
				_approach()
			return
	get_viewport().set_input_as_handled()
	if e is InputEventKey:
		var key:int=e.physical_keycode if e.physical_keycode else e.keycode
		if key in MOVE: _keys[key]=e.pressed
		if not e.pressed or e.echo: return
		match key:
			KEY_ESCAPE:close_view()
			KEY_T:_talk()
			KEY_V:labels=not labels
			KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_E:_accept()
	elif e is InputEventMouse:
		_hover=get_global_transform_with_canvas().affine_inverse()*e.position
		if e is InputEventMouseButton and e.pressed and not e.double_click and e.button_index==MOUSE_BUTTON_LEFT:
			if CLOSE.has_point(_hover):close_view()
			elif ACTION.has_point(_hover):_accept()
			elif Rect2(6,317,104,40).has_point(_hover):labels=not labels
	queue_redraw()

func _down(a:int,b:int)->int:
	return int(_keys.get(a,false) or _keys.get(b,false))

func _process(delta:float)->void:
	if not visible or _focus_lost: return
	var tick:=int(_clock*5)
	_clock+=delta
	_timer=maxf(0,_timer-delta)
	if tick!=int(_clock*5): queue_redraw()
	var dir:=Vector2(_down(KEY_D,KEY_RIGHT)-_down(KEY_A,KEY_LEFT),_down(KEY_S,KEY_DOWN)-_down(KEY_W,KEY_UP)).normalized()
	var start:=foot
	if dir!=Vector2.ZERO:
		_route.clear()
		_destination=0
		var amount:=150.0*minf(delta,0.08)
		while amount>0.0:
			var step:=dir*minf(amount,3.0)
			if _plan.free_at(foot+Vector2(step.x,0)): foot.x+=step.x
			if _plan.free_at(foot+Vector2(0,step.y)): foot.y+=step.y
			amount-=3.0
		if dir.y>0 and foot.y>=303 and absf(foot.x-320)<30:
			close_view()
			return
	elif not _route.is_empty():
		foot=foot.move_toward(_route[0],minf(delta,0.1)*180)
		if foot.is_equal_approx(_route[0]):
			_route.pop_front()
			if _route.is_empty():
				_arrive()
				return
	var moved:=start!=foot
	if moved or moved!=_moving or (dir!=Vector2.ZERO and dir!=_facing):
		_moving=moved
		_facing=dir if dir!=Vector2.ZERO else (foot-start).normalized() if moved else _facing
		if moved: _phase+=foot.distance_to(start)*0.113
		queue_redraw()



func _frame(x:int,y:int,w:int,h:int,tone:Color)->void:
	draw_rect(Rect2(x-2,y-2,w+4,h+4),Color("332533"))
	draw_rect(Rect2(x,y,w,h),tone)
	draw_rect(Rect2(x+1,y,w-2,2),tone.lightened(0.29))
	draw_rect(Rect2(x+1,y+h-3,w-2,3),tone.darkened(0.29))

func _stairs(side:int)->void:
	var x:=int(_stair(side).x)
	_frame(x-37,47,74,81,Color("795140"))
	draw_rect(Rect2(x-32,51,64,73),Color("342d38"))
	for j in 7:
		var width:=24+(j if side>0 else 6-j)
		var col:=Color("eabe7d").darkened(0.08*(6-j if side>0 else j))
		draw_rect(Rect2(x-width,77+j*7,width*2,6),col)
		draw_rect(Rect2(x-width,78+j*7,width*2,2),col.lightened(0.48))
	for d in [-1,1]:
		_frame(x+32*d-3,86,6,46,Color("975538"))
		draw_rect(Rect2(x+32*d-4,83,8,5),GOLD)
	_panel(Rect2(x-38,51,76,20),INK)
	line(("Q  " if side<0 else "R  ")+_floor_name(_neighbor(side)),x-37,66,74,12,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	if side==_nearest() or labels:
		_panel(Rect2(x-39,75,78,19),Color("244045"))
		line("E  계단",x-38,89,76,12,CREAM,HORIZONTAL_ALIGNMENT_CENTER)

func _base()->void:
	var row:Array=ROOMS[room]
	var gap:int=row[1]
	var wall:=Color(row[2])
	var floor_tone:=Color(row[3])
	var rug:=Color(row[4])
	var width:=640-gap*2
	var dark:=INK.darkened(0.52)
	draw_rect(Rect2(0,0,640,360),dark)
	draw_rect(Rect2(gap,34,width,274),wall)
	# Staggered pine planks, floor tiles and a dark lip beneath the back wall.
	var tiles:=room in [3,21,22,31,39,41]
	var cell:=30 if tiles else 76
	var height:=24 if tiles else 16
	draw_rect(Rect2(gap,95,width,213),floor_tone.darkened(0.25))
	for j in range(0,212,height):
		for i in range(0,width+cell,cell):
			var px:=i if tiles or (j/height)%2==0 else i-cell/2
			var dest:=Rect2(maxi(px,0)+gap,95+j,mini(px+cell,width)-maxi(0,px)-1,mini(height,212-j)-1)
			if dest.size.x<1:continue
			var col:=floor_tone.lightened(0.025*((j/height+i/cell*3)%5))
			draw_rect(dest,col)
			draw_rect(Rect2(dest.position,Vector2(dest.size.x,1)),col.lightened(0.13))
			if not tiles and dest.size.x>42:
				draw_rect(Rect2(dest.position+Vector2(10+((i+j)%20),6),Vector2(13,1)),floor_tone.darkened(0.08))
	for j in range(gap+3,634-gap,24):
		draw_rect(Rect2(j,38,2,52),wall.darkened(0.1))
	for j in [36,87]:
		draw_rect(Rect2(gap,j,width,7),wall.darkened(0.46))
		draw_rect(Rect2(gap,j+1,width,1),GOLD)
	draw_rect(Rect2(gap,94,width,9),Color("25183949"))
	var rw:=192 if room in [11,21] else 124
	draw_rect(Rect2(319-rw/2,130,rw+2,179),dark)
	draw_rect(Rect2(320-rw/2,130,rw,178),rug)
	for dx in [-1,1]:
		draw_rect(Rect2(319+dx*(rw/2-5),130,2,178),GOLD)
		for j in range(145,299,18):
			var dot:=Vector2(320+dx*(rw/2-13),j)
			draw_rect(Rect2(dot-Vector2(3,1),Vector2(6,2)),rug.lightened(0.36))
			draw_rect(Rect2(dot-Vector2(1,3),Vector2(2,6)),rug.lightened(0.36))
		var px:int=320+dx*(315-gap)
		draw_rect(Rect2(px-4,36,8,272),wall.darkened(0.54))
		draw_rect(Rect2(px-2,40,4,263),wall.darkened(0.24))
		if _neighbor(dx): _stairs(dx)
		else: _window(px-53*dx,48)
		if room in [11,21] and not _neighbor(dx):
			# Twin scalloped wings and a velvet valance above the stage.
			for j in 6:
				var x:int=320+dx*(177+j*14)
				var col:=Color("c23e40").darkened(0.11*(j%3))
				draw_rect(Rect2(x-7,38,14,39+j*4),col)
				draw_rect(Rect2(x-6,77+j*4,12,3),GOLD)
		if room==62:
			var tx:int=320+dx*176
			draw_rect(Rect2(tx-102,120,204,156),CREAM,false,2)
			draw_rect(Rect2(tx-97,132,194,132),CREAM,false,2)
			draw_rect(Rect2(tx-97,197,194,2),CREAM)
			draw_rect(Rect2(tx-1,132,2,132),CREAM)
		if room in [31,39,41]:
			for j in range(12):
				var tx:int=320+dx*(77+(j%4)*24)
				var col:=Color(["46d8ca","f17d90","deacfc","f9b679"][(j+int(_clock*2))%4])
				draw_rect(Rect2(tx-10,225+(j/4)*19,20,15),col.darkened(0.32))
	_frame(gap+2,305,278-gap,6,wall.darkened(0.45))
	_frame(360,305,278-gap,6,wall.darkened(0.45))
	for dx in [-1,1]:
		_frame(316+39*dx,284,8,27,Color("aa643d"))
		draw_rect(Rect2(316+39*dx,283,8,4),GOLD)
	for j in 3:
		draw_rect(Rect2(307+j*4,301+j*3,26-j*8,3),GOLD)

func _window(x:int,y:int)->void:
	if room in [1,2,3,51,52,61,62,72]:
		Art.sprite(self,"desks",3,Rect2(x-38,y,76,46),Color.WHITE if _farm.minute_of_day<1080 else Color("aba0c2"))
	else:
		for i in 6:
			draw_rect(Rect2(x-33+i*12,y+7,5,5),GOLD if i%2==int(_clock*2)%2 else Color("d67b74"))

func _picture(x:int,y:int,w:int,h:int,n:int)->void:
	var sky:=Color(["24365d","6eafbf","eb9273","82af85"][n])
	_frame(x,y,w,h,Color("5f3935"))
	draw_rect(Rect2(x+3,y+3,w-6,h-6),sky)
	draw_circle(Vector2(x+w*0.65,y+14),7,GOLD)
	if n==0:
		for i in 9: draw_rect(Rect2(x+6+i*7,y+5+(i*7)%13,2,2),CREAM)
	for i in range(4,w-5,3):
		var rise:=int(absf(sin(i*0.09))*14)+6
		draw_rect(Rect2(x+i,y+h-rise-4,3,rise),sky.darkened(0.4))
		draw_rect(Rect2(x+i,y+h-10+(i/3)%3,3,6-(i/3)%3),sky.darkened(0.65))
	draw_rect(Rect2(x+w/2,y+h-9,11,2),GOLD)
	if n==1:
		for j in [0,4]: draw_rect(Rect2(x+17+j,y+11,4,2),INK)
		draw_rect(Rect2(x+20,y+13,2,2),INK)

func _prop(o:Array)->void:
	var id:int=o[0]
	var x:int=o[1]
	var y:int=o[2]
	var w:int=o[3]
	var choice:=int(_exhibit.get(room,-1))
	var beat:=int(_clock*4)
	draw_rect(Rect2(x-w*0.41,y-5,w*0.82,8),Color("30182342"))
	var area:=Rect2(x-w/2,y-w*0.83,w,w*0.83)
	match id:
		1:Art.sprite(self,"desks",1,area)
		2:Art.sprite(self,"interiors",13,area)
		3:Art.sprite(self,"homely",8,area)
		4:Art.sprite(self,"interiors",5,area)
		5:Art.sprite(self,"homely",2,area)
		6:Art.sprite(self,"interiors",12,area)
		7:
			Art.sprite(self,"desks",14,area)
			if choice>=0:
				for i in 5:
					var p:=Vector2(x-22+i*11,y-29-(i%2)*18)
					draw_circle(p,4,Color(["ef7183","e69fd5","ffcb4f"][choice]))
					draw_circle(p,1.5,CREAM)
		8:Art.sprite(self,"homely",10,area)
		100:
			for i in [-1,1]:
				draw_line(Vector2(x+i*29,y),Vector2(x-i*19,y-41),Color("543337"),6)
			_frame(x-30,y-43,60,28,Color("ab3333"))
			for i in range(-29,26,13):
				draw_line(Vector2(x+i,y-43),Vector2(x+i+6,y-15),CREAM,2)
				draw_line(Vector2(x+i+6,y-15),Vector2(x+i+12,y-43),GOLD,2)
			for i in [-1,1]:
				_frame(x+30*i-4,y-47,8,36,Color("ebc782"))
				draw_line(Vector2(x+8*i,y-46),Vector2(x+i*26,y-60),GOLD,3)
		101:
			_frame(x-28,y-11,56,11,Color("9a4c30"))
			_frame(x-32,y-18,64,8,Color("e4af72"))
			for i in range(-18,19,2):
				var a:=int(sqrt(370-i*i))
				draw_rect(Rect2(x-a,y-37+i,2*a,2),Color("b2d2c8"))
				draw_rect(Rect2(x-a,y-37+i,1.62*a,2),Color("ecf5df"))
			draw_rect(Rect2(x-10,y-57,20,6),Color("e5f0de"))
			draw_rect(Rect2(x-9,y-57,18,2),Color("745651"))
			draw_rect(Rect2(x-18,y-39,36,3),Color("6caca4"))
		102:
			var tone:=Color("c03f65" if x<320 else "0b9a99")
			_frame(x-27,y-71,54,71,tone.darkened(0.28))
			_frame(x-23,y-58,46,30,Color("19263e"))
			for a in 4:
				for b in 2:
					draw_rect(Rect2(x-19+a*10,y-54+b*6,8,4),GOLD if (beat+a)%4==1 else Color("6bd8c9"))
			draw_rect(Rect2(x-18+(beat%7)*4,y-35,12,3),CREAM)
			_frame(x-32,y-24,64,8,tone)
			draw_circle(Vector2(x-18,y-28),4,GOLD)
			for j in [8,15]: draw_rect(Rect2(x+j,y-27,5,4),CREAM)
			draw_rect(Rect2(x-17,y-67,34,4),GOLD)
			draw_rect(Rect2(x-6,y-12,12,4),INK)
		103:
			_frame(x-20,y-61,40,60,Color("2a2436"))
			for j in [18,45]:
				var center:=Vector2(x,y-j)
				draw_circle(center,13,Color("66567c"))
				draw_circle(center,10,Color("141a28"))
				draw_circle(center,4+beat%2,Color("e88882"))
		104:
			for j in 3:
				var a:=x-w/2+j*w/3
				_frame(a,y-39,w/3-3,26,Color("a93443"))
				_frame(a,y-16,w/3-3,13,Color("d8564d"))
				draw_rect(Rect2(a-2,y-23,5,20),Color("543345"))
		105:
			_frame(x-35,y-55,70,54,Color("874038"))
			draw_circle(Vector2(x,y-28),21,INK)
			draw_circle(Vector2(x,y-28),8,Color(["e9984e","a7dd92","cc6c94","88cedd"][choice+1]))
			draw_line(Vector2(x+25,y-47),Vector2(x+11,y-36),CREAM,3)
		106:
			_frame(x-29,y-15,58,14,Color("784f49"))
			_picture(x-38,y-62,76,50,0 if choice<0 else (choice+1 if room==2 else choice))
		107:
			_frame(x-36,y-55,72,54,Color("192439"))
			for i in 8:
				var ht:=8+(i*13+beat*3)%33
				var col:=Color(["5bdfcc","f08ba9","ffd561"][i%3])
				if room==39:
					ht=28
					if i>2+choice*3: col=col.darkened(0.77)
				draw_rect(Rect2(x-30+i*8,y-9-ht,6,ht),col)
		108:
			_frame(x-38,y-35,76,33,INK)
			for i in 12:
				draw_rect(Rect2(x-35+i*6,y-30,5,23),GOLD if i==choice*3 else CREAM)
				if i%3!=1: draw_rect(Rect2(x-32+i*6,y-30,3,13),INK)
		109:
			_frame(x-29,y-52,58,51,Color("a0313f"))
			_frame(x-26,y-49,52,32,Color("5b3340"))
			for i in 19:
				draw_circle(Vector2(x-21+(i*9)%43,y-22-(i*13)%17),4,GOLD if i%3 else CREAM)
			for i in range(-21,24,10): draw_rect(Rect2(x+i,y-15,4,13),CREAM)
		120,121,122,123,124,125,126,127:_sport(id,x,y,w,beat)
		110,111:
			var who:int=[9,2,13,8,14,7,1,2][site] if id==110 else [12,6,4,5,2,1,14,5][site]
			Art.sprite(self,"neighbors",who,Rect2(x-20,y-49+(beat/6+id)%2,40,49),Color.WHITE,true,x>320)
			if foot.distance_to(Vector2(x,y))<72 or labels: Cue.draw(self,Vector2(x,y-60),"...")

func _sport(id:int,x:int,y:int,w:int,beat:int)->void:
	var a:=x-w/2
	var b:=x+w/2
	match id:
		120,123:
			var table:=Color("237ea2" if id==120 else "14765b")
			for side in [-1,1]: _frame(x+side*(w/2-12)-4,y-24,8,23,Color("75503c"))
			_frame(a,y-59,w,46,Color("75382d" if id==123 else "343849"))
			_frame(a+3,y-57,w-6,39,table)
			if id==120:
				draw_rect(Rect2(a+5,y-54,w-10,31),CREAM,false,1.5)
				draw_rect(Rect2(a+4,y-39,w-8,2),CREAM)
				draw_rect(Rect2(x-2,y-65,4,46),INK)
				draw_rect(Rect2(x+1,y-65,2,46),CREAM)
				draw_line(Vector2(a+7,y-26),Vector2(a+17,y-34),GOLD,4)
				draw_circle(Vector2(a+16,y-37),7,Color("d74643"))
				draw_circle(Vector2(x+18,y-31),3,CREAM)
			else:
				for p in [a+5,x,b-5]:
					for j in [y-56,y-21]: draw_circle(Vector2(p,j),4,INK.darkened(0.56))
				for j in 4:
					draw_circle(Vector2(x+23-(j%2)*7,y-33-(j/2)*7),4,Color(["c32f3f","ffdf68","388fcb","e57720"][j]))
				draw_circle(Vector2(a+31,y-43),4,CREAM)
				draw_line(Vector2(a+8,y-8),Vector2(x+34,y-28),GOLD,3)
		121:
			for i in range(a,b,7): draw_line(Vector2(i,y-45),Vector2(i,y-20),INK,1)
			for j in range(y-44,y-18,5):draw_rect(Rect2(a,j,w,1),INK)
			for edge in [a,b]: _frame(edge-2,y-47,4,47,Color("22436c"))
			draw_rect(Rect2(a,y-45,w,3),CREAM)
			draw_circle(Vector2(a+42,y-54-absf(sin(beat*0.3))*10),4,CREAM)
		122:
			_frame(a,y-63,w,62,Color("704738"))
			for i in range(a+8,b-14,9):
				draw_rect(Rect2(i,y-60,8,56),Color("d7a069").lightened((i%3)*0.04))
			for j in range(6):
				var xx:=x+17*(j%3)-17+(j/3)*6
				var yy:=y-47+(j/3)*13
				draw_rect(Rect2(xx-3,yy-15,6,16),CREAM)
				draw_rect(Rect2(xx-5,yy-8,10,7),CREAM)
				draw_rect(Rect2(xx-3,yy-11,6,3),Color("d04135"))
			draw_circle(Vector2(x-33,y-14),10,Color("473568"))
			for j in 2:draw_circle(Vector2(x-35+j*5,y-18),1.5,CREAM)
		124:
			_frame(a,y-51,w,50,Color("995833"))
			_frame(a+7,y-49,w-14,39,Color("edbf7f"))
			for i in 6:
				var xx:=a+10+i*(w-22)/5
				draw_rect(Rect2(xx,y-45,1,30),Color("694931"))
				draw_rect(Rect2(a+10,y-45+i*6,w-19,1),Color("694931"))
			for i in 8:
				draw_circle(Vector2(a+10+(i*7%6)*(w-22)/5,y-45+6*(i*5%5+i/2)),3,INK if i%2 else CREAM)
		125,127:
			_frame(a+4,y-65,w-8,63,Color("784539"))
			for i in 4:
				var xx:=a+14+i*15
				draw_rect(Rect2(xx-1,y-59,3,53),GOLD)
				if id==125:
					draw_circle(Vector2(xx,y-49),7,Color("cf4e43" if i%2 else "508a86"))
					draw_circle(Vector2(xx,y-49),5,Color("f9e7bc"))
				else:draw_rect(Rect2(xx-1,y-15,3,10),INK)
			draw_rect(Rect2(a+6,y-19,w-12,6),Color("ad7950"))
		126:
			_frame(a,y-45,w,44,Color("775449"))
			for i in 6:
				var p:=Vector2(x-21+i%3*21,y-35+i/3*19)
				draw_circle(p,9,Color(["3a2e44","c04352","378293"][(i+i/3)%3]))
				draw_circle(p-Vector2(2,3),2,CREAM)

func _host()->void:
	draw_set_transform(Vector2(counter.x-320,0))
	var tint:=_tint()
	var row:Array=ROOMS[room]
	_frame(257,42,126,83,tint.darkened(0.33))
	for i in range(10):
		draw_rect(Rect2(264+i*12,45,4,4),GOLD if i%2==int(_clock*2)%2 else tint.lightened(0.42))
	if room in [21,22,2,52]: _picture(276,52,88,50,maxi(0,int(_exhibit.get(room,0))))
	else:
		for side in [-1,1]:
			var x:int=320+side*43
			draw_rect(Rect2(x-2,50,4,16),GOLD)
			_frame(x-8,64,16,23,Color("d4523f" if site<3 else "cd7b8f"))
			draw_rect(Rect2(x-4,66,8,18),GOLD)
	Art.sprite(self,"neighbors",row[5],Rect2(295,61,50,58),Color.WHITE,true,counter.x>320)
	_frame(260,108,120,23,tint)
	_frame(255,103,130,7,Color("db9e62"))
	line(row[0],263,126,114,13,CREAM,HORIZONTAL_ALIGNMENT_CENTER)
	Cue.draw(self,Vector2(320,48+int(_clock*2)%2),"!" if level==1 or site>=6 else "?")
	draw_set_transform(Vector2.ZERO)

func _draw()->void:
	if not visible or _farm==null: return
	_base()
	_host()
	var placed:=false
	var comment:=""
	for obj in _plan.furniture:
		if not placed and foot.y<obj[2]:
			_plan._person(self,foot,_facing,_moving,_phase)
			placed=true
		_prop(obj)
		if obj[0]>=110 and foot.distance_to(Vector2(obj[1],obj[2]))<72: comment=ROOMS[room][6]
	if not placed: _plan._person(self,foot,_facing,_moving,_phase)
	var tint:=_tint()
	draw_rect(Rect2(0,0,640,34),tint)
	draw_rect(Rect2(0,33,640,2),GOLD)
	var title:String=District.VENUES[site] if site<District.VENUES.size() else ["솔내 체육센터","동네 놀이방"][site-6]
	line(title,13,23,139,16,CREAM)
	line(_floor_name(level)+"  ·  "+ROOMS[room][0],155,22,156,14,GOLD)
	var t:int=_farm.minute_of_day
	line("T  "+ACTIVITIES[activity]+"     %02d:%02d"%[(t/60)%24,t%60],310,22,209,13,CREAM,HORIZONTAL_ALIGNMENT_RIGHT)
	_button(CLOSE,"Esc  나가기",tint.darkened(0.27),CREAM,12)
	var step:=_nearest()
	var action:String=ACTIVITIES[activity] if level==1 or site>=6 else EXHIBITS[room][0]
	if step: action=_floor_name(_neighbor(step))+" 가기"
	var hint:String="가운데 전시물을 살펴보세요."
	if site>=6: hint="T  여기서 바로 시작   ·   Q / R  층 이동"
	elif level==1: hint=Leisure.TITLES[site]
	if comment!="": hint=comment
	if _timer>0: hint=_announcement
	if step: hint=ROOMS[site*10+_neighbor(step)][0]+"으로 이어지는 계단이에요."
	if not _route.is_empty(): hint="걸어가는 중  ·  방향키로 멈추기"
	if labels:
		var help:="방향키 이동   ·   T 체험"
		if _neighbor(-1): help+="   ·   Q 아래층"
		if _neighbor(1): help+="   ·   R 위층"
		hint=help
	line("V  안내 닫기" if labels else "V  조작 안내",13,341,97,13,GOLD)
	line(hint,110,341,328,13,CREAM,HORIZONTAL_ALIGNMENT_CENTER)
	_button(ACTION,"E  "+action,GOLD,INK)
