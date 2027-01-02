extends Control
## Walkable shop and school foyers. No mandatory jobs, no new persistent flags.
signal closed
const Art=preload("res://scripts/minhwa_art.gd")
const Actor=preload("res://scripts/rural_actor.gd")
const Names=preload("res://scripts/shopping_street.gd")
const Lane=preload("res://scripts/side_street.gd")
const Chime=preload("res://scripts/neighborhood_sound.gd")
const Plan=preload("res://scripts/room_plan.gd")
const Interior=preload("res://scripts/side_decor.gd")
const INK:=Color("342b29")
const WHITE:=Color("fff4d8")
const GOLD:=Color("ffe295")
const DESK:=[Vector2(228,180),Vector2(460,184),Vector2(372,188),Vector2(152,204),Vector2(472,216),Vector2(432,184),Vector2(220,180),Vector2(300,172),Vector2(168,196)]
const ACTION:=Rect2(453,318,175,33)
const EXIT:=Rect2(521,5,107,25)
const PRICE:=[120,0,75,165,180,0,0,0,0]
const MINUTES:=[15,0,10,25,25,0,0,0,0]
const ENERGY:=[24,0,14,34,36,0,0,0,0]
const TALK:=[
	"소스가 소매에 묻을까 봐 종이로 한 번 더 싸 드려요.",
	"내려올 때 발끝이 안 닿게, 신발 앞에 손가락 하나만큼 남겨 봐요.",
	"빵이 막 나왔어요. 반 갈라 보면 김이 모락모락 나요.",
	"어릴 적 경양식 생각나시죠? 수프 위에 후추는 직접 갈아 드세요.",
	"동네 방앗간에서 볶아 온 들깨예요. 식기 전에 얼른 드세요.",
	"왼쪽 벽에 걸린 건 같은 자리를 네 계절 내내 찍은 사진이에요.",
	"점심 방송을 녹음해 뒀어요. 끝에 학교 종도 들릴 거예요.",
	"장 보러 가서 배운 셈은 이상하게 안 잊어버리더라고요.",
	"한 음씩 천천히 짚어 보세요. 음표가 틀려도 소리는 예쁘잖아요."
]
const CAMERA:=[
	"눈 녹은 운동장에 찍힌 발자국. 주인공은 등교 첫날의 나였다.",
	"장마가 걷힌 저녁, 계곡에 발 담근 우리 반 운동화 스물두 켤레.",
	"샛노란 은행잎 사이로 할머니 가게의 빨간 차양이 보인다.",
	"첫 버스를 기다리며 만든 손바닥만 한 눈사람이 의자를 지킨다."
]
const RADIO:=[
	"오늘 첫 곡은 매일 새벽 빵을 굽는 우리 엄마께 바칩니다.",
	"체육관 앞 파란 우산 찾아가세요. 손잡이에 작은 별이 달렸어요.",
	"이번 주말 우리 밴드가 시장에서 연주합니다. 떨려도 끝까지 해 볼게요."
]
const NOTES:=[0,2,1,3,4]
const NOTES_TEXT:=["도","레","미","솔","라"]
var site:=0
var station:Vector2
var player:=Vector2(320,280)
var plan:=Plan.new()
var phase:=0
var answer:=0
var result:=""
var _farm
var _font:=SystemFont.new()
var _keys:={}
var _route:Array[Vector2]=[]
var _clock:=0.0
var _facing:=Vector2.UP
var _walking:=false
var _talk:=0.0
var _audio:=false
var _chime:=AudioStreamPlayer.new()
var _step:=0
var _flash:=-1
var _fade:=0.0
var _shoe:=0
var _bread:=""
var _tone:=INK

func _ready()->void:
	hide()
	set_process(false)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	add_child(_chime)
	_chime.volume_db=-15

func open_view(f,i:int,audio:bool)->void:
	_farm=f
	site=i
	_tone=Color(Interior.TONES[i])
	_audio=audio and DisplayServer.get_name()!="headless"
	station=DESK[site]
	player=Vector2(320,280)
	plan=Plan.new()
	Interior.place(self)
	_clock=0
	_facing=Vector2.UP
	_bread=["쑥 단팥빵","옥수수빵","밤식빵","찐 감자빵"][f._season_index()]
	_reset()
	show()
	set_process(true)
	queue_redraw()
	_ring(1.4)

func _reset()->void:
	_route.clear()
	_keys.clear()
	_walking=false
	phase=0
	result=""
	_talk=0.0
	_step=0
	_fade=0

func close_view()->void:
	if not visible:return
	_reset()
	hide()
	set_process(false)
	_chime.stop()
	_farm=null
	closed.emit()

func _ring(pitch:float)->void:
	if not _audio:return
	if not _chime.stream:_chime.stream=Chime.sound("bell")
	_chime.pitch_scale=pitch
	_chime.play()

func _near()->bool:
	return station.distance_to(player)<=39 and player.y>station.y-19

func _act()->void:
	if not _near():
		_route=plan.route(player,station)
		return
	if not Lane.open(_farm,site):
		close_view()
		return
	_reset()
	phase=1
	answer=(_farm.day+1)%3
	if site==5:
		result=CAMERA[_farm._season_index()]
		phase=2
	if site==6:
		result=RADIO[(_farm.day-1)%3]
		phase=2
		_ring(1.2)

func _meal()->void:
	if not Lane.open(_farm,site) or _farm.minute_of_day+MINUTES[site]>Lane.END[site]*60:
		result="마감이 가까워 오늘 주문은 끝났어요."
	elif _farm.coins<PRICE[site]:result="지갑이 가벼워요. 구경만 하고 가도 괜찮아요."
	elif _farm.vitals.stamina>=_farm.vitals.max_stamina:result="아직 든든해요. 배가 고플 때 다시 들러요."
	else:
		var before:int=_farm.vitals.stamina
		_farm.coins-=PRICE[site]
		_farm.tick(MINUTES[site]/_farm.GAME_MINUTES_PER_SECOND)
		_farm.vitals.recover(ENERGY[site],0,0)
		result="잘 먹었습니다!   기력 +%d   ·   %d원 남음"%[_farm.vitals.stamina-before,_farm.coins]
		_ring(1.28)
	phase=2

func _choose(k:int)->void:
	if phase!=1:return
	if PRICE[site]>0:
		if k in [KEY_E,KEY_ENTER,KEY_SPACE]:_meal()
		return
	var i:=k-KEY_1
	if i<0:return
	if site==8 and i<5:
		_flash=i
		_fade=.45
		_ring(pow(2.0,[-5,-3,-1,2,4][i]/12.0))
		if i==NOTES[_step]:
			_step+=1
			if _step==NOTES.size():
				result="건반 위에 남은 여운을 따라 옆방에서 반주가 들려와요."
				phase=2
		else:_step=int(i==NOTES[0])
	elif site==7 and i<3:
		if i!=answer:
			_fade=1.6
		else:
			result="맞았어요! 거스름돈을 세어 보고 주머니에 쏙 넣었어요."
			phase=2
			_ring(1.1)
	elif site==1 and i<3:
		_shoe=i
		result=["흙길에는 골이 깊은 밑창이 어울리네요.","쿠션이 폭신해요. 운동장 한 바퀴 돌아 볼까요?","물 빠짐이 좋은 신발이에요. 여름에 계곡 갈 때 딱이네요."][i]
		phase=2

func _input(e:InputEvent)->void:
	if not is_visible_in_tree():return
	get_viewport().set_input_as_handled()
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*e.position
		if EXIT.has_point(p):
			if phase:_reset()
			else:close_view()
		elif phase==2:_reset()
		elif phase==1:
			if PRICE[site]>0:
				if Rect2(232,212,176,29).has_point(p):_choose(KEY_E)
			elif Rect2(140,207,360,35).has_point(p):_choose(KEY_1+int((p.x-140)/(72 if site==8 else 120)))
		elif ACTION.has_point(p) or Rect2(station-Vector2(75,132),Vector2(150,142)).has_point(p):_act()
		elif p.y>=312:_talk=5.0
		elif Rect2(280,290,80,21).has_point(p):close_view()
		else:
			var target:=p.snapped(Vector2(4,4))
			if plan.free_at(target):_route=plan.route(player,target)
		return
	if not e is InputEventKey:return
	var k:int=e.physical_keycode if e.physical_keycode else e.keycode
	if not e.pressed:
		_keys.erase(k)
		return
	if e.echo:return
	if k==KEY_ESCAPE:
		if phase:_reset()
		else:close_view()
	elif phase==2:
		if k in [KEY_E,KEY_ENTER,KEY_SPACE]:
			if Lane.open(_farm,site):_reset()
			else:close_view()
	elif phase==1:_choose(k)
	elif k==KEY_T:_talk=5.0
	elif k in [KEY_ENTER,KEY_SPACE,KEY_E]:_act()
	else:
		_keys[k]=true
		_route.clear()

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_keys.clear()
		_route.clear()

func _held(a:int,b:int)->int:
	return int(_keys.has(a) or _keys.has(b))

func _process(dt:float)->void:
	if not visible:return
	_clock+=dt
	_fade=maxf(0,_fade-dt)
	_talk=maxf(0,_talk-dt)
	if phase==0:_walk(dt)
	queue_redraw()

func _walk(dt:float)->void:
	var old:=player
	var move:=minf(.12,dt)*145
	var dir:=Vector2(_held(KEY_RIGHT,KEY_D)-_held(KEY_LEFT,KEY_A),_held(KEY_DOWN,KEY_S)-_held(KEY_UP,KEY_W)).normalized()
	if dir!=Vector2.ZERO:
		while move>0:
			var step:=dir*minf(move,3)
			if plan.free_at(player+Vector2(step.x,0)):player.x+=step.x
			if plan.free_at(player+Vector2(0,step.y)):player.y+=step.y
			move-=3
		if dir.y>0 and player.y>=300 and absf(player.x-320)<36:
			close_view()
			return
	else:
		while move>0 and not _route.is_empty():
			var d:=player.distance_to(_route[0])
			player=player.move_toward(_route[0],move)
			move-=d
			if move>=0:_route.pop_front()
	_walking=old.distance_to(player)>.01
	if _walking:_facing=(player-old).normalized()
	elif _near():_facing=Vector2.UP

func text(s:String,x:int,y:int,w:int,h:int,c:Color,align:=HORIZONTAL_ALIGNMENT_CENTER)->void:
	while h>9 and _font.get_string_size(s,align,-1,h).x>w:h-=1
	draw_string(_font,Vector2(x,y),s,align,w,h,c)

func button(r:Rect2,s:String,bg:Color,fg:Color)->void:
	var style:=StyleBoxFlat.new()
	style.bg_color=bg
	style.set_corner_radius_all(5)
	draw_style_box(style,r)
	text(s,r.position.x+2,r.get_center().y+5,r.size.x-4,13,fg)

func actor()->void:
	draw_set_transform(player.round(),0,Vector2(1.45,1.45))
	Actor.draw_actor(self,Vector2.ZERO,_facing,_walking,_clock*12,false,false,_farm.wardrobe.look() if _farm!=null and "wardrobe" in _farm else {})
	draw_set_transform(Vector2.ZERO)

func _draw()->void:
	if not visible or not _farm:return
	Interior.draw(self)
	var title:String=_bread if site==2 else Lane.ACT[site]
	text(Names.NAMES[site],14,24,178,16,WHITE,HORIZONTAL_ALIGNMENT_LEFT)
	text("%02d:%02d      %s      %d원"%[_farm.minute_of_day/60,_farm.minute_of_day%60,Lane.short_hours(_farm,site),_farm.coins],190,22,322,13,GOLD)
	button(EXIT,"Esc   나가기" if not phase else "Esc   돌아가기",_tone,WHITE)
	text("방향키 · 클릭   이동       T   "+Interior.HOST[site]+"와 이야기",14,331,428,12,WHITE,HORIZONTAL_ALIGNMENT_LEFT)
	text(TALK[site] if _talk>0 else Interior.AIR[site],14,350,428,12,GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	button(ACTION,"E   "+(title if _near() else Interior.HOST[site]+"에게 가기"),GOLD,INK)
	if not phase:return
	draw_rect(Rect2(0,34,640,276),Color("18121680"))
	button(Rect2(98,115,444,141),"",INK,WHITE)
	button(Rect2(102,119,436,133),"",WHITE,INK)
	text(title,112,148,416,17,_tone)
	if phase==2:
		text(result,118,188,404,14,INK)
		button(Rect2(232,212,176,29),"E   돌아가기",_tone,WHITE)
	elif PRICE[site]>0:
		text("%d원   ·   %d분    기력 +%d   (현재 %d / %d)"%[PRICE[site],MINUTES[site],ENERGY[site],_farm.vitals.stamina,_farm.vitals.max_stamina],120,185,400,14,INK)
		button(Rect2(232,212,176,29),"E   주문하기",_tone,WHITE)
	elif site==8:
		text("도    미    레    솔    라       ·       %d / 5"%_step,120,182,400,15,INK)
		for i in 5:button(Rect2(140+72*i,207,69,35),str(i+1)+" "+NOTES_TEXT[i],GOLD if i==_flash and _fade>0 else _tone,INK if i==_flash and _fade>0 else WHITE)
	else:
		var price:int=100+20*(_farm.day%3)
		var question:="감자 한 봉지 %d원, 두 봉지를 사고 500원을 내면?"%price
		text(("다시 세어 보세요!" if _fade>0 else question) if site==7 else "어떤 신발을 신어 볼까요?",120,184,400,14,INK)
		for i in 3:
			var s:String=str(500-price*2+20*(i-answer))+"원" if site==7 else ["등산화","운동화","물놀이 신발"][i]
			button(Rect2(140+120*i,207,115,35),str(i+1)+"  "+s,_tone,WHITE)
