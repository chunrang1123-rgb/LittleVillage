extends Control
## North road interiors. One collision grid serves walking and click navigation.
## Hill progress owns all rewards, including the once-a-day check.
signal closed

const Art=preload("res://scripts/minhwa_art.gd")
const Actor=preload("res://scripts/rural_actor.gd")
const Cue=preload("res://scripts/npc_cue.gd")
const Chime=preload("res://scripts/neighborhood_sound.gd")
const Names=preload("res://scripts/hill_art.gd")
const TASK:=["기념 승차권 찍기","메밀 가루 내기","들꽃 엽서 그리기","찻잎 우리기"]
const HOST:=["옛 역장님","방앗간 주인","분교 선생님","차밭지기"]
const TALK:=[
	"기차가 끊긴 뒤로도 여기서 배웅하던 얼굴들이 떠올라요.",
	"맷돌을 천천히 돌려 봐요. 햇메밀에서 단내가 올라오지요?",
	"마지막 졸업생이 그린 저 들판, 올해도 꽃이 한가득이에요.",
	"바람에 자작나무 잎이 사각거릴 때 마시는 차가 참 좋지요."
]
const DESK:=[Vector2(248,184),Vector2(396,208),Vector2(304,192),Vector2(224,204)]
const INK:=Color("342d31")
const WHITE:=Color("fff7dd")
const GOLD:=Color("ffda88")
const COLORS:=[Color("295772"),Color("974433"),Color("70517e"),Color("246054")]
const PALETTE:=[
	[Color("80cceb"),Color("ffa383"),Color("7e88c6")],
	[Color("388772"),Color("4979a6"),Color("b76632")],
	[Color("ffe375"),Color("ff7a91"),Color("fff5f4")]
]
const MOVE:=[KEY_A,KEY_S,KEY_W,KEY_D,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]
const ACTION:=Rect2(452,319,178,33)
const EXIT:=Rect2(524,3,107,26)
const ENTRANCE:=Vector2(320,282)
const TICKET:=[0,2,3]
class Plan:
	extends "res://scripts/room_plan.gd"

	func setup(i:int,desk:Vector2)->void:
		site=i
		ready=false
		shapes.clear()
		furniture.clear()
		shapes.append(Rect2(desk.x-63,84,126,desk.y-104))
		# 0..15 desk props, 16..31 shop furniture, 32..47 cottage items.
		var groups:=[
			[[12,67,134,81],[1,156,126,47],[11,544,129,84],[2,92,202,100],[2,92,272,100],[2,454,196,96],[2,560,196,96],[11,557,282,70],[1,436,281,52]],
			[[46,67,128,87],[47,152,130,79],[37,234,130,65],[15,559,134,86],[15,513,201,67],[36,67,270,59],[46,154,273,91],[15,232,272,70],[39,568,281,75]],
			[[29,68,131,84],[28,169,133,79],[30,568,132,79],[31,98,240,81],[31,202,240,81],[31,488,218,73],[1,590,272,58],[1,402,280,51]],
			[[43,65,123,63],[38,344,129,80],[47,430,129,72],[37,553,152,79],[37,480,240,76],[43,586,279,58],[42,98,243,92],[1,197,274,53],[1,50,282,42]]
		]
		for obj in groups[site]:
			_add(obj[0],obj[1],obj[2],obj[3])
		furniture.append([-1,desk.x,desk.y-44,110])
		furniture.sort_custom(func(a,b):return a[2]<b[2])

	func free_at(p:Vector2)->bool:
		if p.x<22 or p.x>618 or p.y<98 or p.y>303: return false
		for box in shapes:
			if box.has_point(p): return false
		return true

var site:=0
var station:Vector2=DESK[0]
var player:=ENTRANCE
var phase:=0
var note:=""
var _farm
var _plan:=Plan.new()
var _font:=SystemFont.new()
var _chime:=AudioStreamPlayer.new()
var _audio:=true
var _route:Array[Vector2]=[]
var _keys:={}
var _clock:=0.0
var _facing:=Vector2.UP
var _moving:=false
var _talk:=0.0
var _step:=0
var _cursor:=1
var _elapsed:=0.0
var _paint:=[-1,-1,-1]
var _picture:=[0,0,1]
var _warn:=0.0
var _spin:=0.0
var _tone:=COLORS[0]

func _ready()->void:
	hide()
	set_process(false)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	add_child(_chime)
	_chime.volume_db=-15

func open_view(farm,site_id:int,sound_on:=true)->void:
	_farm=farm
	site=clampi(site_id,0,3)
	_audio=sound_on and DisplayServer.get_name()!="headless"
	_tone=COLORS[site]
	station=DESK[site]
	_plan.setup(site,station)
	player=ENTRANCE
	_picture=[0,0,1]
	_talk=0
	_facing=Vector2.UP
	_clock=0
	_reset()
	show()
	set_process(true)
	queue_redraw()

func _reset()->void:
	phase=0
	note=""
	_keys.clear()
	_route.clear()
	_moving=false
	_talk=0

func close_view()->void:
	if not visible: return
	_reset()
	hide()
	set_process(false)
	_chime.stop()
	closed.emit()

func _ring(pitch:float)->void:
	if _audio:
		if not _chime.stream: _chime.stream=Chime.sound("bell")
		_chime.pitch_scale=pitch
		_chime.play()

func _near()->bool:
	return station.distance_to(player)<38 and player.y>=station.y-20

func _act()->void:
	if not _near():
		_route=_plan.route(player,station)
		return
	_reset()
	phase=1
	_step=0
	_spin=0
	_elapsed=0
	_warn=0
	_cursor=1
	_paint=[-1,-1,-1]
	_ring(1.1)

func _finish()->void:
	if phase!=1: return
	phase=2
	note=_farm.hills.finish(_farm,site)
	_ring(1.6)

func _strength()->float:
	return 1.0-absf(fposmod(_elapsed/4.0,2.0)-1.0)

func _play(key:int)->void:
	_warn=0
	match site:
		0:
			if key in [KEY_LEFT,KEY_A]: _cursor=posmod(_cursor-1,4)
			elif key in [KEY_RIGHT,KEY_D]: _cursor=(_cursor+1)%4
			elif key in [KEY_SPACE,KEY_ENTER]:
				if _cursor!=TICKET[_step]:
					_warn=1.3
					return
				_step+=1
				_ring(0.83+_step*0.18)
				if _step==3: _finish()
		1:
			if key not in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]: return
			if (_step%2==0)!=(key in [KEY_A,KEY_LEFT]):
				_warn=0.7
				return
			_step+=1
			_ring(0.65+0.13*(_step%2))
			if _step==8: _finish()
		2:
			if key<KEY_1 or key>KEY_3: return
			_paint[_step]=key-KEY_1
			_step+=1
			_ring(0.9+0.15*_step)
			if _step==3:
				_picture=_paint.duplicate()
				_finish()
		3:
			if key not in [KEY_SPACE,KEY_ENTER]: return
			if _strength()>=0.49 and _strength()<=0.82: _finish()
			else: _warn=1.0

func _click(p:Vector2)->void:
	if EXIT.has_point(p):
		if phase>0: _reset()
		else: close_view()
		return
	if phase==2:
		_reset()
	elif phase==1:
		match site:
			0:
				if Rect2(176,143,288,74).has_point(p):
					_cursor=int((p.x-176)/72)
					_play(KEY_SPACE)
			1:
				if Rect2(138,137,364,90).has_point(p):
					_play(KEY_LEFT if p.x<320 else KEY_RIGHT)
			2:
				if Rect2(176,215,288,39).has_point(p): _play(KEY_1+int((p.x-176)/96))
			3:
				if Rect2(145,105,350,165).has_point(p): _play(KEY_SPACE)
	elif ACTION.has_point(p) or Rect2(station-Vector2(64,130),Vector2(128,152)).has_point(p):
		_act()
	elif Rect2(280,291,80,22).has_point(p): close_view()
	elif p.y>=313: _talk=5.0
	else:
		var target:=p.snapped(Vector2(4,4))
		if _plan.free_at(target): _route=_plan.route(player,target)

func _input(event:InputEvent)->void:
	if not is_visible_in_tree(): return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		_click(get_local_mouse_position())
		get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey: return
	get_viewport().set_input_as_handled()
	var key:int=event.physical_keycode if event.physical_keycode else event.keycode
	if not event.pressed:
		_keys.erase(key)
		return
	if event.echo: return
	if key==KEY_ESCAPE:
		if phase: _reset()
		else: close_view()
	elif phase==2:
		if key in [KEY_ENTER,KEY_SPACE,KEY_E]: _reset()
	elif phase==1: _play(key)
	elif key in MOVE:
		_route.clear()
		_keys[key]=true
	elif key in [KEY_E,KEY_SPACE,KEY_ENTER]: _act()
	elif key==KEY_T: _talk=5.0

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_keys.clear()
		_route.clear()

func _held(a:int,b:int)->int:
	return int(_keys.has(a) or _keys.has(b))

func _process(delta:float)->void:
	if not visible: return
	_clock+=delta
	_talk=maxf(0,_talk-delta)
	_warn=maxf(0,_warn-delta)
	if phase==1: _elapsed+=delta
	_spin=move_toward(_spin,_step,delta*6)
	if phase==0: _walk(delta)
	queue_redraw()

func _walk(delta:float)->void:
	var old:=player
	var budget:=minf(delta,0.12)*145
	var dir:=Vector2(_held(KEY_RIGHT,KEY_D)-_held(KEY_LEFT,KEY_A),_held(KEY_DOWN,KEY_S)-_held(KEY_UP,KEY_W)).normalized()
	if dir!=Vector2.ZERO:
		while budget>0:
			var step:=dir*minf(budget,3)
			if _plan.free_at(player+Vector2(step.x,0)): player.x+=step.x
			if _plan.free_at(player+Vector2(0,step.y)): player.y+=step.y
			budget-=3
		if dir.y>0 and player.y>=300 and absf(player.x-320)<36:
			close_view()
			return
	else:
		while budget>0 and not _route.is_empty():
			var dist:=player.distance_to(_route[0])
			player=player.move_toward(_route[0],budget)
			budget-=dist
			if budget>=0: _route.pop_front()
	_moving=old.distance_to(player)>0.01
	if _moving: _facing=(player-old).normalized()
	elif _near(): _facing=Vector2.UP

func _text(s:String,x:int,y:int,w:int,h:int,c:Color,align:=HORIZONTAL_ALIGNMENT_CENTER)->void:
	while h>9 and _font.get_string_size(s,align,-1,h).x>w: h-=1
	draw_string(_font,Vector2(x,y),s,align,w,h,c)

func _box(r:Rect2,c:Color,b:=4)->void:
	var style:=StyleBoxFlat.new()
	style.set_corner_radius_all(b)
	style.bg_color=c
	draw_style_box(style,r)

func _button(r:Rect2,s:String,bg:Color,fg:Color)->void:
	_box(r,bg)
	_text(s,r.position.x+3,r.get_center().y+5,r.size.x-6,13,fg)

func _rug(x:int,y:int,w:int,h:int)->void:
	var r:=Rect2(x,y,w,h)
	draw_rect(r,_tone)
	draw_rect(r.grow(-3),GOLD,false,1)
	draw_rect(r.grow(-6),WHITE,false,1)
	for a in range(x+8,x+w-4,9):
		draw_rect(Rect2(a,y-3,3,3),WHITE)
		draw_rect(Rect2(a,y+h,3,3),WHITE)

func _floor()->void:
	var wood:=site!=0
	var board:Color=[Color("c4d5cb"),Color("cf9865"),Color("e9c799"),Color("cd9361")][site]
	var wall:Color=[Color("9ec3c6"),Color("efd0a4"),Color("ffead6"),Color("b6c89b")][site]
	draw_rect(Rect2(0,0,640,360),INK)
	draw_rect(Rect2(10,36,620,272),board.darkened(0.15))
	var h:=16 if wood else 22
	var stride:=76 if wood else 31
	for y in range(88,308,h):
		for x in range(10-(38 if wood and (y-88)%(2*h)==0 else 0),630,stride):
			var x1:=maxi(x,10)
			var w:=mini(x+stride,630)-x1-1
			var bias:=posmod(y*31+x*23,11) if wood else (x/31+y/22)%2*8
			draw_rect(Rect2(x1,y,w,mini(308-y,h-1)),board.lightened(bias*0.016))
			if wood and w>25 and y<296:
				draw_rect(Rect2(x1+6,y+3,18,1),Color("ffebbf75"))
				draw_rect(Rect2(x1+12,y+10,12,1),Color("89492b40"))
	draw_rect(Rect2(10,36,620,52),wall)
	for x in range(10,630,15):
		draw_rect(Rect2(x,36,1,48),wall.darkened(0.08))
	for y in [36,78,84]:
		draw_rect(Rect2(10,y,620,4),Color("805030"))
		draw_rect(Rect2(10,y,620,1),GOLD)
	for x in [143,211,590] if site==0 else [203,359,430] if site==1 else [121,237,609] if site==2 else [83,294,469,594]:
		Art.sprite(self,"desks",3,Rect2(x-21,41,42,39))
		draw_colored_polygon(PackedVector2Array([Vector2(x-15,88),Vector2(x+15,88),Vector2(x-14,159),Vector2(x-53,159)]),Color("fff69a40"))
	draw_rect(Rect2(10,88,620,6),Color("48241334"))
	match site:
		0:
			for x in range(16,626,12):
				draw_rect(Rect2(x,221,9,6),GOLD)
			for x in [364,438]:
				draw_rect(Rect2(x,55,56,23),INK)
				_text("옛 승강장" if x==364 else "대합실",x,71,56,10,GOLD)
			draw_circle(Vector2(312,62),17,INK)
			draw_circle(Vector2(312,62),14,WHITE)
			draw_line(Vector2(312,52),Vector2(312,62),INK,2)
			draw_line(Vector2(312,62),Vector2(320,66),INK,2)
		1:
			_rug(30,185,240,92)
			_mill(Vector2(300,61),0.45,0)
			_mill(Vector2(495,61),0.45,2)
		2:
			_rug(35,161,221,88)
			_landscape(366,42,2,_picture)
			_landscape(465,46,1,[1,2,0])
		3:
			_rug(423,173,115,94)
			_rug(27,178,134,88)
			for x in [153,273,519]:
				draw_line(Vector2(x,36),Vector2(x,58),INK,2)
				draw_circle(Vector2(x,64),18,Color("ffeda636"))
				_box(Rect2(x-8,52,16,20),Color("a44432"))
				_box(Rect2(x-6,54,12,16),GOLD)
				draw_rect(Rect2(x-3,72,6,5),INK)
	_rug(280,278,80,33)
	draw_line(Vector2(314,296),Vector2(320,301),WHITE,2)
	draw_line(Vector2(320,301),Vector2(326,296),WHITE,2)
	draw_circle(station+Vector2(0,2),12,Color("fff4b57e"))
	draw_circle(station+Vector2(0,2),10,GOLD,false,2)

func _desk()->void:
	var x:=int(station.x)
	var y:=int(station.y)-44
	var bob:=roundi(sin(_clock*3))
	Art.sprite(self,"neighbors",[5,8,12,9][site],Rect2(x-21,y-66+bob,42,52))
	Cue.draw(self,Vector2(x,y-77+bob),"..." if _farm.hills.done(_farm.day,site) else "!")
	draw_rect(Rect2(x-55,y-24,110,26),INK)
	draw_rect(Rect2(x-53,y-22,106,22),_tone)
	draw_rect(Rect2(x-53,y-22,106,7),Color("f6bb7d"))
	draw_rect(Rect2(x-53,y-15,106,2),Color("875331"))
	_text(["승차권","맷돌","화실","찻상"][site],x-51,y-2,36,11,WHITE)
	match site:
		0:
			for a in [0,3,6]:
				draw_rect(Rect2(x-44+a,y-27-a,18,8),INK)
				draw_rect(Rect2(x-43+a,y-26-a,16,6),GOLD)
			draw_circle(Vector2(x+35,y-28),7,Color("a63833"))
		1: _mill(Vector2(x+32,y-30),0.39,0)
		2:
			for i in 3:
				draw_circle(Vector2(x+22+9*i,y-24),5,INK)
				draw_circle(Vector2(x+22+9*i,y-24),4,PALETTE[2][i])
		3: _cup(Vector2(x+31,y-29),0.4,0.7)

func _actor()->void:
	draw_set_transform(player.round(),0,Vector2(1.45,1.45))
	Actor.draw_actor(self,Vector2.ZERO,_facing,_moving,_clock*12)
	draw_set_transform(Vector2.ZERO)

func _draw()->void:
	if not visible or not _farm: return
	_floor()
	var placed:=false
	for obj in _plan.furniture:
		var x:int=obj[1]
		var y:int=obj[2]
		var w:int=obj[3]
		if not placed and player.y<y-4:
			_actor()
			placed=true
		if obj[0]<0: _desk()
		else:
			if obj[0]!=2: draw_rect(Rect2(x-w*0.4,y-6,w*0.8,6),Color("592a2040"))
			Art.sprite(self,["desks","interiors","homely"][obj[0]/16],obj[0]%16,Rect2(x-w/2,y-w,w,w))
	if not placed: _actor()
	_text(Names.NAMES[site],14,23,185,16,WHITE,HORIZONTAL_ALIGNMENT_LEFT)
	_text("오늘 체험 완료   ·   다시 즐기기" if _farm.hills.done(_farm.day,site) else "오늘의 체험   ·   "+TASK[site],180,21,310,12,GOLD)
	_button(EXIT,"Esc   나가기" if phase==0 else "Esc   돌아가기",_tone,WHITE)
	_text("방향키 · WASD · 클릭   이동       T   "+HOST[site]+"와 대화",14,332,430,12,WHITE,HORIZONTAL_ALIGNMENT_LEFT)
	_text(TALK[site] if _talk>0 else ["막차가 떠난 자리에 작은 기념 매표소가 생겼다.","곡식 자루 틈으로 고소한 메밀 향이 난다.","폐교한 분교의 교실 벽에 그림이 걸려 있다.","창가에서 물 끓는 소리가 들린다."][site],14,350,430,12,GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	_button(ACTION,"E   "+(TASK[site] if _near() else HOST[site]+"에게 가기"),GOLD,INK)
	if phase>0: _activity()

func _landscape(x:int,y:int,k:int,paints:Array)->void:
	var col:=[]
	for i in 3:
		col.append(PALETTE[i][paints[i]] if paints[i]>=0 else [Color("ebe5d4"),Color("bdb7ac"),WHITE][i])
	draw_rect(Rect2(x-4,y-4,k*40+8,k*18+8),INK)
	draw_rect(Rect2(x-2,y-2,k*40+4,k*18+4),WHITE)
	draw_rect(Rect2(x,y,k*40,k*18),col[0])
	draw_circle(Vector2(x+30*k,y+5*k),3*k,GOLD)
	for i in 40:
		var hill:=8+roundi(2*sin(i*0.24)+sin(i*0.56))
		draw_rect(Rect2(x+i*k,y+hill*k,k,(18-hill)*k),col[1])
		draw_rect(Rect2(x+i*k,y+(hill+3)*k,k,(15-hill)*k),Color("102b414a"))
		draw_rect(Rect2(x+i*k,y+(14+int(i%7<2))*k,k,(4-int(i%7<2))*k),Color("6f9f48"))
		if i%3==1:
			var top:=y+(13+i%4)*k
			draw_rect(Rect2(x+i*k+k/2,top,maxi(1,k/3),y+18*k-top),Color("415738"))
			draw_rect(Rect2(x+i*k,top,k,k),col[2])
			if k>2:
				draw_rect(Rect2(x+i*k+1,top-1,k-2,k+2),col[2])
				draw_rect(Rect2(x+i*k-1,top+1,k+2,k-2),col[2])
				draw_rect(Rect2(x+i*k+2,top+2,2,2),Color("da7e24"))

func _mill(p:Vector2,k:float,turn:float)->void:
	draw_set_transform(p,0,Vector2(k,k))
	for y in [10,-6]:
		_box(Rect2(-54,y-9,108,31),INK,14)
		_box(Rect2(-51,y-8,102,26),Color("837d76"),12)
		_box(Rect2(-51,y-15,102,28),Color("c6beb0"),14)
		for i in 8:
			draw_rect(Rect2(i*10-39,y+13,3,3),Color("71675e"))
	draw_circle(Vector2(0,-7),8,INK)
	for i in 6: draw_rect(Rect2(i*4-16,-16+(i%3)*4,4,3),GOLD)
	var knob:=Vector2(cos(turn)*39,-5+sin(turn)*9)
	draw_line(knob,knob-Vector2(0,23),INK,10)
	draw_line(knob,knob-Vector2(0,23),Color("c17d41"),6)
	draw_circle(knob-Vector2(0,23),6,Color("f0b96d"))
	draw_set_transform(Vector2.ZERO)

func _cup(p:Vector2,k:float,strong:float)->void:
	draw_set_transform(p,0,Vector2(k,k))
	_box(Rect2(-55,14,110,11),Color("704a3a"))
	_box(Rect2(-37,-14,74,34),INK,14)
	_box(Rect2(-34,-13,68,30),Color("a7c6af"),12)
	_box(Rect2(-38,-20,76,17),WHITE,8)
	_box(Rect2(-34,-17,68,12),Color("f5e198").lerp(Color("8f451f"),strong),6)
	for i in 3:
		for j in 7:
			draw_rect(Rect2((i-1)*17+roundi(sin(_clock*4+i+j*0.65)*3),-21-j*4,3,5),Color(1,1,1,0.82-j*0.1))
	draw_set_transform(Vector2.ZERO)

func _activity()->void:
	draw_rect(Rect2(0,34,640,326),Color("211b27b9"))
	_box(Rect2(104,52,432,261),INK,12)
	_box(Rect2(107,55,426,255),WHITE,10)
	_box(Rect2(114,62,412,38),_tone,7)
	_text(TASK[site] if phase==1 else ["기념 승차권 완성","햇메밀 가루 완성","교실에 엽서를 걸었어요","차가 알맞게 우러났어요"][site],119,87,402,17,WHITE)
	var guide:=""
	match site:
		0:
			_box(Rect2(154,116,332,117),Color("edd59b"))
			_text("솔바람역   ·   산골 순환선      /      기념 입장권",156,139,328,13,_tone)
			for i in 4:
				var x:=212+i*72
				var punched:=TICKET.has(i) and TICKET.find(i)<_step
				if phase==1 and _cursor==i: _box(Rect2(x-33,148,66,67),_tone)
				_box(Rect2(x-30,151,60,61),WHITE)
				draw_circle(Vector2(x,174),14,INK if punched else Color("c9beac"))
				if not punched:
					draw_circle(Vector2(x,174),11,Color("d05647") if phase==1 and TICKET[_step]==i else WHITE)
				_text(["솔숲","고개","분교","찻집"][i],x-26,205,52,11,INK)
			guide="좌우 이동 후 스페이스로 빨간 칸 찍기   ·   칸 클릭도 가능"
			if _warn>0: guide="지금은 빨간 표시가 있는 칸에 찍어 보세요."
		1:
			_mill(Vector2(320,177),1.2,PI*_spin/2)
			for i in 8:
				_box(Rect2(207+i*29,233,24,9),_tone if i<_step else Color("d5c5a9"))
			for i in 2:
				var hit:=_step%2==i and phase==1
				_button(Rect2(144+i*266,154,86,46),["왼쪽  A","오른쪽  D"][i],_tone if hit else Color("e2cfb1"),WHITE if hit else INK)
			for i in _step*3:
				draw_rect(Rect2(248+int(i*13)%132,217-i%5,4,4),Color("b68a62"))
			guide="왼쪽과 오른쪽을 번갈아 누르세요   ·   방향키 또는 클릭"
			if _warn>0: guide="이번에는 반대쪽으로 돌려 보세요."
		2:
			_landscape(220,115,5,_paint)
			if phase==1:
				for i in 3:
					var x:=180+i*96
					_box(Rect2(x,216,88,35),INK)
					_text(str(i+1),x+3,239,27,15,WHITE)
					_box(Rect2(x+31,221,51,25),PALETTE[_step][i])
				guide=["하늘","산등성이","들꽃"][_step]+"에 어울리는 색을 골라요   ·   1 / 2 / 3 또는 클릭"
		3:
			var strength:=_strength()
			_box(Rect2(171,112,298,86),Color("b7a37c"))
			_cup(Vector2(320,168),1.04,strength)
			_box(Rect2(169,216,302,18),INK)
			draw_rect(Rect2(173,220,294,10),Color("d6b277"))
			draw_rect(Rect2(317,220,97,10),Color("48964d"))
			_box(Rect2(169+294*strength,211,8,28),INK)
			_box(Rect2(171+294*strength,213,4,24),WHITE)
			guide="바늘이 초록 구간에 닿으면 스페이스 또는 찻잔 클릭"
			if _warn>0: guide="조금 이르네요. 더 기다려 봐요." if strength<0.49 else "바늘이 돌아올 때 한 번 더 눌러요."
	if phase==1:
		_text(guide,121,284,398,13,_tone if _warn<=0 else Color("af3021"))
	else:
		_text(note,120,266,400,13,INK)
		_button(Rect2(214,274,212,29),"Enter   ·   방으로 돌아가기",_tone,WHITE)
