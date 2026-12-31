extends Control
## Self-contained cultural afternoons. Local playback never advances the farm
## clock. Committing a finished activity is the sole state-changing boundary.
signal closed
const Art=preload("res://scripts/minhwa_art.gd")
const Drums=preload("res://scripts/jangdan.gd")
const VENUES:=["문화센터","공연장","영화관","노래방","오락실","작은도서관"]
const TITLES:=["내 손으로 빚은 달항아리","솔내 풍물패의 초대","달을 주운 다람쥐","고갯길 작은 노래","감자밭 두더지","솔내마을 이야기집"]
const HELP:=[
	"유약부터 테두리까지 세 번 골라 나만의 달항아리를 만들어요.",
	"풍물패의 여섯 박자를 듣고 같은 순서로 장단을 돌려주세요.",
	"달빛 조각을 주운 다람쥐가 어디로 갈지 골라 주세요.",
	"별이 노란 원에 닿을 때 스페이스로 노래의 박자를 맞춰요.",
	"두더지가 얼굴을 내민 구멍의 번호를 누르세요. 모두 열 번이에요.",
	"세 편의 마을 이야기 중 한 편을 골라 마지막 장까지 읽어 보세요."
]
const COLORS:=["825136","914331","2d5064","653872","204c56","5e4b39"]
const CREAM:=Color("fff3d6")
const GOLD:=Color("ffda78")
const INK:=Color("24313b")
const MINT:=Color("a7edd9")
const PINK:=Color("ffa69c")
const EXIT:=Rect2(533,4,95,26)
const PLAY:=Rect2(423,319,200,32)
const COST:=20
const BONUS:=6
const GLASS:=["e8f0e6","9cdbc8","f3b89a"]
const RIMS:=["a57131","36527a","913e39"]
const BEATS:=[[0,1,0,1,1,2],[1,0,0,1,2,0],[0,0,1,2,1,0],[2,0,1,1,0,2]]
const NOTES:=[0,2,4,7,9,7,4,2,4,7,2,0]
const SONG:="바람따라강물따라내집으로"
const INTERVAL:=0.57
const FIRST:=1.42
const MOLE:=[2,0,1,2,1,0,2,1,0,1]
const TURN:=0.94
const TALES:=[
	["장독 위의 겨울",3,5,
	"눈이 무릎까지 쌓인 아침, 할아버지는 마당의 장독 세 개를 털었다. 그런데 그중 하나에는 벌써 손바닥만 한 길이 나 있었다.",
	"길 끝에는 앞발을 모은 토끼가 앉아 있었다. 녀석은 이 집에서 볕이 가장 먼저 드는 곳을 잘 알았다.",
	"다음 날 아침, 장독 위에 작은 방석이 생겼다. 할아버지와 토끼 중 누가 더 일찍 일어났을까?"],
	["나루터의 흰 오리",1,4,
	"해마다 여름이면 흰 오리 한 마리가 나루에 왔다. 할머니가 배를 매는 동안 꼼짝 않고 멀리 산을 보았다.",
	"어느 날 할머니가 물었다. “누구를 기다리니?” 오리는 대답 대신 풀숲을 툭 건드렸다. 작은 부리 여섯 개가 고개를 내밀었다.",
	"할머니는 그날부터 배를 한 뼘 더 멀리 매었다. 여섯 마리가 서툰 발로 물에 뛰어들 자리를 남겨 둔 것이다."],
	["첫차에 실린 봄",0,0,
	"첫차가 고갯마루에 서자 기사님이 작은 상자를 내렸다. 옆면에 풀이 그려진 상자 안에서 무엇인가 바스락거렸다.",
	"“올해도 잘 부탁해요.” 상자를 받아 든 이장님이 고개를 꾸벅 숙였다. 마을 아이들은 내내 그 뒤를 졸졸 따라갔다.",
	"상자가 열린 곳은 목장 옆 풀밭이었다. 상자 속 햇풀 냄새를 맡은 송아지가 종종걸음으로 다가왔다. 뒤늦은 산골의 봄도 함께 뛰어나왔다."]
]
var site:=-1
var mode:="ready"
var elapsed:=0.0
var progress:=0
var points:=0
var pick:=0
var recovery:=0
var _farm
var _started:=0
var _day:=0
var _season:=0
var _round:=0
var _choice:=[0,0,0]
var _book:=-1
var _target:=-1
var _last:=-1
var _hit:={}
var _voice:=AudioStreamPlayer.new()
var _bank:={}
var _font:=SystemFont.new()
var _listen:=false
var _away:=false
var _note:=""
var _flash:=0.0

func _ready()->void:
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter=MOUSE_FILTER_STOP
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	add_child(_voice)
	_voice.volume_db=-10

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_away=true
		if is_instance_valid(_voice): _voice.stop()
	if what==NOTIFICATION_APPLICATION_FOCUS_IN: _away=false

func open_view(farm,i:int,sound_on:=true)->void:
	if farm==null or i<0 or i>=VENUES.size(): return
	_farm=farm
	site=i
	_listen=sound_on
	_round=0
	_reset()
	show()

func close_view()->void:
	if not visible: return
	_voice.stop()
	hide()
	_farm=null
	closed.emit()

func _time_left()->bool:
	return _farm._active_offset()+COST<_farm.ACTIVE_MINUTES

func _reset()->void:
	_day=_farm.day
	_started=_farm.minute_of_day
	_season=_farm._season_index()
	mode="ready" if _time_left() else "late"
	_choice=[0,0,0]
	_hit.clear()
	pick=0
	points=0
	progress=0
	recovery=0
	elapsed=0.0
	_flash=0.0
	_target=-1
	_book=-1
	_last=-1
	_note=""
	queue_redraw()

func _finish()->void:
	if mode!="play": return
	if _farm.day!=_day or _farm.minute_of_day!=_started or not _time_left():
		mode="late"
		queue_redraw()
		return
	mode="done"
	_farm.tick(COST/_farm.GAME_MINUTES_PER_SECOND)
	if _farm.travel.leisure_day!=_farm.day:
		var before:int=_farm.vitals.stamina
		_farm.vitals.recover(BONUS,0,0)
		recovery=_farm.vitals.stamina-before
		_farm.travel.leisure_day=_farm.day
	_play(7)
	queue_redraw()

func _tone()->AudioStreamWAV:
	var wave:=AudioStreamWAV.new()
	wave.format=AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate=22050
	var bytes:=PackedByteArray()
	bytes.resize(24000)
	for i in 12000:
		var t:=float(i)/22050.0
		var p:=TAU*261.626*t
		var sample:=(sin(p)+0.24*sin(p*2.0)+0.14*sin(p*3.0))*minf(1.0,t*110.0)*exp(-6.2*t)
		bytes.encode_s16(i*2,roundi(sample*12500))
	wave.data=bytes
	return wave

func _play(step:int,drum:=false)->void:
	if not _listen or DisplayServer.get_name()=="headless": return
	var id:=step if drum else 3
	if not _bank.has(id): _bank[id]=Drums.make_sample(id) if drum else _tone()
	_voice.stream=_bank[id]
	_voice.pitch_scale=1.0 if drum else pow(2.0,step/12.0)
	_voice.play()

func _feedback(value:String,good:=true)->void:
	_note=value
	_flash=0.45
	if good: points+=1

func _pattern()->Array:
	return BEATS[posmod(_day-1+_round,BEATS.size())]

func _burrow(k:int)->int:
	return (MOLE[k]+_day-1+_round)%3

func _process(delta:float)->void:
	if not visible or _away or mode!="play": return
	elapsed+=minf(0.12,delta)
	_flash=maxf(0,_flash-delta)
	match site:
		1:
			var index:=floori((elapsed-0.35)/0.56)
			if index!=_last and index>=0 and index<6:
				_last=index
				_play(_pattern()[index],true)
		2:
			if _target==-1:
				elapsed=minf(4.0,elapsed)
			elif elapsed>=9.0: _finish()
			var index:=floori(elapsed/0.75)
			if index!=_last:
				_last=index
				_play(NOTES[index%12])
		3:
			var index:=floori((elapsed-FIRST)/INTERVAL)
			if index>=0 and index!=_last and index<12:
				_last=index
				_play(NOTES[index])
			if elapsed>FIRST+11*INTERVAL+0.61: _finish()
		4:
			var index:=floori(elapsed/TURN)
			if index>=10: _finish()
			elif index!=_last:
				_last=index
				_play(2*_burrow(index))
	queue_redraw()

func _choices()->Array:
	match site:
		0:
			return [["백자빛","비취빛","복숭아빛"],["솔가지","매화","단풍"],["금빛","쪽빛","팥빛"]][mini(progress,2)]
		1: return ["북","장구","징"]
		2: return ["봄 숲","여름 계곡","겨울 마을"] if elapsed>=4.0 and _target<0 else []
		4: return ["왼쪽","가운데","오른쪽"]
		5:
			if _book<0: return [TALES[0][0],TALES[1][0],TALES[2][0]]
	return []

func _answer(n:int)->void:
	if mode!="play" or n<0 or n>2 or _choices().is_empty(): return
	pick=n
	match site:
		0:
			_choice[progress]=n
			progress+=1
			_play(3*n+3)
			if progress>=3: _finish()
		1:
			if elapsed<3.71: return
			_play(n,true)
			if n==_pattern()[progress]:
				_feedback("얼쑤!")
				progress+=1
				if progress==6: _finish()
			else: _feedback("한 번 더!",false)
		2:
			_target=[0,1,3][n]
			_play(4+n*2)
		4:
			var k:=floori(elapsed/TURN)
			if k>=10 or _hit.has(k): return
			_hit[k]=n
			if n==_burrow(k):
				_feedback("쏙!")
				_play(10)
			else: _feedback("아깝다!",false)
		5:
			_book=n
			_play(5)
	queue_redraw()

func _main()->void:
	match mode:
		"late": close_view()
		"ready":
			mode="play"
			_play(0)
		"play":
			if site==3:
				var k:=roundi((elapsed-FIRST)/INTERVAL)
				if k>=0 and k<12 and absf(elapsed-FIRST-k*INTERVAL)<=0.21 and not _hit.has(k):
					_hit[k]=true
					_feedback("좋아요!")
				elif not _hit.has(k): _feedback("박자를 들어요",false)
			elif site==5 and _book>=0:
				progress+=1
				_play(2+progress*2)
				if progress==3: _finish()
			elif not _choices().is_empty(): _answer(pick)
		"done": close_view()
	queue_redraw()

func _slot(n:int)->Rect2:
	return Rect2(19+n*202,261,196,40)

func _input(event:InputEvent)->void:
	if not is_visible_in_tree(): return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if not event.pressed or event.echo or _away: return
		var k:int=event.physical_keycode if event.physical_keycode else event.keycode
		if k==KEY_ESCAPE: close_view()
		elif k==KEY_R and mode=="done":
			_round+=1
			_reset()
		elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E]: _main()
		elif mode=="play":
			if k in [KEY_1,KEY_2,KEY_3]: _answer(k-KEY_1)
			elif k in [KEY_KP_1,KEY_KP_2,KEY_KP_3]: _answer(k-KEY_KP_1)
			elif k in [KEY_LEFT,KEY_A]: pick=posmod(pick-1,3)
			elif k in [KEY_RIGHT,KEY_D]: pick=posmod(pick+1,3)
			queue_redraw()
	elif event is InputEventMouse:
		get_viewport().set_input_as_handled()
		if _away: return
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		var click:bool=event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and not event.double_click
		if click and EXIT.has_point(p): close_view()
		elif click and PLAY.has_point(p): _main()
		elif mode=="done" and click and Rect2(272,319,135,32).has_point(p):
			_round+=1
			_reset()
		elif mode=="play":
			for n in _choices().size():
				if _slot(n).has_point(p) or (site==4 and Vector2(126+n*194,181).distance_to(p)<70):
					pick=n
					if click: _answer(n)
					queue_redraw()
					break

func _box(r:Rect2,col:Color,radius:=5)->void:
	var style:=StyleBoxFlat.new()
	style.bg_color=col
	style.set_corner_radius_all(radius)
	draw_style_box(style,r)

func _text(s:String,x:int,y:int,w:int,sz:int,col:Color,align:=HORIZONTAL_ALIGNMENT_CENTER)->void:
	while sz>10 and _font.get_string_size(s,align,-1,sz).x>w: sz-=1
	draw_string(_font,Vector2(x,y),s,align,w,sz,col)

func _button(r:Rect2,s:String,bg:Color,fg:Color)->void:
	_box(r,bg)
	_text(s,int(r.position.x)+5,int(r.get_center().y)+5,int(r.size.x)-10,14,fg)

func _draw()->void:
	if not visible or _farm==null: return
	var tone:=Color(COLORS[site])
	draw_rect(Rect2(0,0,640,360),INK.darkened(0.34))
	_box(Rect2(8,36,624,274),tone.darkened(0.33),8)
	match site:
		0: _paint()
		1: _concert()
		2: _film()
		3: _sing()
		4: _arcade()
		5: _library()
	draw_rect(Rect2(0,0,640,34),tone)
	draw_rect(Rect2(0,33,640,2),GOLD)
	_text(VENUES[site],15,23,106,16,GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	_text(TITLES[site],120,23,399,17,Color.WHITE)
	_button(EXIT,"Esc  나가기",tone.darkened(0.27),CREAM)
	if mode=="ready" or mode=="late":
		_box(Rect2(16,247,608,55),Color("192735f4"))
		_text(HELP[site] if mode=="ready" else "두 시 전에 마치기 어려워요. 내일 다시 만나요.",24,280,592,15,CREAM)
		var fresh:bool=_farm.travel.leisure_day!=_farm.day
		_text("마치면 20분 경과   ·   "+("오늘 첫 여가  기력 +6" if fresh else "오늘은 이미 기력을 채웠어요") if mode=="ready" else "취침 시간에 가까워졌어요.",15,340,400,13,CREAM,HORIZONTAL_ALIGNMENT_LEFT)
		_button(PLAY,"Enter  시작" if mode=="ready" else "Enter  돌아가기",GOLD,INK)
	elif mode=="done":
		var result:String=["달항아리 완성","앙코르 박수가 쏟아졌어요!","끝   ·   달을 주운 다람쥐","노래를 마쳤어요   %d / 12"%points,"두더지 잡기   %d / 10"%points,"마지막 장을 덮었어요."][site]
		_box(Rect2(16,254,608,48),Color("192735f4"))
		_text(result,24,284,592,16,GOLD)
		_text("20분 경과    ·    기력 +%d"%recovery,15,340,245,14,CREAM,HORIZONTAL_ALIGNMENT_LEFT)
		_button(Rect2(272,319,135,32),"R  한 번 더",tone.lightened(0.07),CREAM)
		_button(PLAY,"Enter  돌아가기",GOLD,INK)
	else:
		var options:=_choices()
		for n in options.size():
			var hot:=n==pick
			_button(_slot(n),str(n+1)+"   "+options[n],GOLD if hot else tone.lightened(0.04),INK if hot else CREAM)
		var hints:Array=[["첫째   ·   유약 고르기","둘째   ·   꽃무늬 고르기","셋째   ·   테두리 칠하기"][mini(progress,2)],"장단을 들어 보세요." if elapsed<3.71 else "위의 장단을 1~3으로 따라 쳐요.","다람쥐의 목적지를 정해 주세요." if not options.is_empty() else "단편 상영 중","노란 원에 별이 닿을 때 스페이스","두더지가 보이는 칸을 눌러요.","읽을 이야기를 골라요." if _book<0 else "천천히 읽어도 괜찮아요."]
		_text(hints[site],15,340,390,14,CREAM,HORIZONTAL_ALIGNMENT_LEFT)
		var action:="Enter  선택"
		if site==3: action="Space  박자 맞추기"
		elif site==5 and _book>=0: action="Enter  "+("책 덮기" if progress==2 else "다음 장")
		elif site==2 and options.is_empty(): action="잠시 감상해요"
		elif site==1 and elapsed<3.71: action="듣는 중"
		_button(PLAY,action,GOLD if not action in ["잠시 감상해요","듣는 중"] else tone,INK if not action in ["잠시 감상해요","듣는 중"] else CREAM)

# Stage closeups need the original sprite pixels instead of the reduced map texture.
func _closeup(sheet:String,i:int,bounds:Rect2)->void:
	var source:=Art.source_box(sheet,i)
	var texture_:=Art.texture(sheet)
	if texture_==null or not source.has_area(): return
	var fit_scale:=minf(bounds.size.x/source.size.x,bounds.size.y/source.size.y)
	var sz:=source.size*fit_scale
	draw_texture_rect_region(texture_,Rect2(bounds.get_center().x-sz.x*0.5,bounds.end.y-sz.y,sz.x,sz.y),source)

func _paint()->void:
	Art.sprite(self,"season_places",_season,Rect2(14,42,612,197),Color("ac8f7e"),false)
	for x in [15,139,254,378,493,618]:
		draw_rect(Rect2(x,41,8,188),Color("683c27"))
		draw_rect(Rect2(x,41,2,188),Color("b37744"))
	draw_rect(Rect2(14,201,612,43),Color("81452b"))
	for y in range(204,244,9): draw_rect(Rect2(14,y,612,2),Color("b1683c"))
	Art.sprite(self,"homely",4,Rect2(38,96,125,133))
	Art.sprite(self,"desks",1,Rect2(488,97,113,132))
	var color:=Color(GLASS[pick if progress==0 else _choice[0]])
	var rim:=Color(RIMS[pick if progress==2 else _choice[2]])
	var middle:=Vector2(320,143)
	for i in 3:
		_box(Rect2(235+i*3,223-i*4,170-i*6,6),Color("643a28") if i!=1 else Color("cd9152"))
	draw_circle(middle,76,Color("362737"))
	draw_circle(middle,73,color.darkened(0.22))
	draw_circle(middle-Vector2(5,6),66,color)
	draw_circle(Vector2(288,108),14,Color("ffffff55"))
	_box(Rect2(281,56,78,25),color)
	_box(Rect2(277,54,86,10),rim)
	_box(Rect2(284,212,72,6),rim)
	var motif:=pick if progress==1 else int(_choice[1])
	if progress>=1 or mode!="play":
		Art.sprite(self,"courtyard",[8,9,11][motif],Rect2(271,95,98,96))
		for dx in [-51,51]:
			draw_circle(middle+Vector2(dx,17),4,rim)
			draw_circle(middle+Vector2(dx,-2),3,rim)

func _lights()->void:
	for k in 7:
		var x:=50+k*90
		var glow:=GOLD if k%2==0 else MINT
		draw_line(Vector2(x,42),Vector2(x,64),INK,2)
		draw_circle(Vector2(x,65),10,Color(glow,0.22))
		draw_circle(Vector2(x,65),5,glow)

func _concert()->void:
	Art.sprite(self,"season_places",_season,Rect2(14,41,612,206),Color("898e95"),false)
	draw_rect(Rect2(14,178,612,68),Color("733a25"))
	for y in range(180,245,11): draw_rect(Rect2(14,y,612,2),Color("a96d46"))
	for x in [14,570]:
		for i in range(4):
			_box(Rect2(x+i*14,41,14,146),Color("a23132" if i%2==0 else "762436"))
	_lights()
	var pattern:=_pattern()
	for i in 3:
		var x:int=133+187*i
		var active:bool=elapsed<3.71 and _last>=0 and pattern[_last]==i
		var y:=91-8*int(active)
		Art.sprite(self,"jangteo",[4,7,5][i],Rect2(x-48,y,96,98))
		if i==0:
			var center:=Vector2(x+34,y+70)
			draw_circle(center,24,INK)
			draw_circle(center,22,Color("c56637"))
			draw_circle(center,17,Color("efce92"))
			draw_line(center-Vector2(35,10),center-Vector2(4,4 if active else 25),INK,6)
			draw_line(center-Vector2(35,10),center-Vector2(4,4 if active else 25),GOLD,3)
		if i==2:
			draw_circle(Vector2(x+37,y+73),24,INK)
			draw_circle(Vector2(x+37,y+73),21,GOLD)
			draw_circle(Vector2(x+37,y+73),8,Color("ba7e34"))
		_box(Rect2(x-45,183,90,21),GOLD if active else INK)
		_text(["북","장구","징"][i],x-45,198,90,13,INK if active else CREAM)
	for i in 6:
		var bright:=i==_last and elapsed<3.71
		var col:=GOLD if bright else MINT if i<progress else Color("fff2d5")
		_button(Rect2(102+i*74,211,66,29),["1 둥","2 덕","3 쟁"][pattern[i]],col,INK)
	if _flash>0: _text(_note,225,90,190,16,GOLD)

func _film()->void:
	var scene:=Rect2(17,51,606,188)
	if _target<0:
		draw_texture_rect(Art.texture("moonsea"),scene,false)
	else:
		Art.sprite(self,"season_places",_target,scene,Color.WHITE,false)
	for x in range(21,617,19):
		for y in [40,242]: draw_rect(Rect2(x,y,10,5),Color("d3bb8a"))
	var t:=minf(elapsed,9.0)
	var x:=clampf(530-64*t,100,530)
	var y:=120.0-absf(sin(t*5))*12
	Art.sprite(self,"animals",11,Rect2(x-46,y,92,89))
	var u:=clampf((t-6.0)/2.1,0,1)
	var moon:=Vector2(x-26,y+33).lerp(Vector2(483,100),u)-Vector2(0,sin(PI*u)*54)
	draw_circle(moon,25,Color("ffeb902d"))
	draw_circle(moon,16,GOLD)
	draw_circle(moon,12,CREAM)
	if _target>=0:
		_closeup("spirits",[4,0,0,12][_target],Rect2(425,112+4*sin(t*3),108,95))
	var sub:="파도에 떠밀려 온 건, 길 잃은 달 한 조각이었어요."
	if t>=4.0 and _target<0: sub="달을 어느 숲지기에게 맡길까요?"
	elif _target>=0 and t<6.0: sub=["봄 숲을 순찰하던 아기 백호가","계곡에서 놀던 아기 청룡이","","눈길을 걷던 아기 현무가"][_target]+" 고개를 들었어요."
	elif t>=6.0: sub="작은 손이 놓아준 달은 온 마을의 밤길을 밝혔답니다."
	_box(Rect2(45,207,550,29),Color("1a263be6"))
	_text(sub,49,227,542,15,CREAM)

func _sing()->void:
	Art.sprite(self,"season_places",_season,Rect2(17,42,606,203),Color("69739a"),false)
	_lights()
	_closeup("characters",0,Rect2(46,87,91,122))
	draw_line(Vector2(134,146),Vector2(158,210),Color("233746"),6)
	draw_circle(Vector2(133,143),10,Color("cfd9ed"))
	_box(Rect2(151,97,437,59),Color("201b37bf"))
	for i in 12:
		var x:=161+33*i+10*(i/4)
		var c:=MINT if _hit.has(i) else GOLD if _last==i else CREAM
		_text(SONG[i],x,135-5*int(_last==i),30,22,c)
	draw_rect(Rect2(19,198,602,42),Color("34314f"))
	draw_line(Vector2(28,219),Vector2(610,219),Color("b292c3"),2)
	draw_circle(Vector2(125,219),18,GOLD)
	draw_circle(Vector2(125,219),14,Color("352948"))
	for i in 12:
		var x:=125.0+(FIRST+INTERVAL*i-elapsed)*131.0
		if x<32 or x>609: continue
		draw_circle(Vector2(x,219),9,MINT if _hit.has(i) else CREAM)
		for j in 4:
			var angle:=TAU*j/4
			draw_line(Vector2(x,219),Vector2(x,219)+Vector2.from_angle(angle)*13,GOLD,3)
	if mode=="play": _text((_note if _flash>0 else "고갯길 작은 노래")+"    %d / 12"%points,22,287,596,18,MINT)

func _arcade()->void:
	Art.sprite(self,"season_places",2,Rect2(17,43,606,192),Color("bcc7bb"),false)
	_box(Rect2(17,140,606,106),Color("965434"))
	var k:=mini(9,floori(elapsed/TURN))
	var loc:=_burrow(k)
	for i in 3:
		var x:=126+i*194
		_box(Rect2(x-76,177,152,57),Color("713821"),24)
		_box(Rect2(x-66,179,132,39),Color("3a1d23"),18)
		Art.sprite(self,"jangteo",8,Rect2(x-80,127,45,39))
		if i!=loc: continue
		var y:=128+40*int(_hit.has(k) and _hit[k]==loc)+roundi(10*absf(cos(PI*elapsed/TURN)))
		_box(Rect2(x-43,y,86,209-y),INK,22)
		_box(Rect2(x-39,y+4,78,205-y),Color("a76b49"),20)
		for dx in [-22,22]:
			draw_circle(Vector2(x+dx,y+20),5,INK)
			draw_circle(Vector2(x+dx-1,y+18),2,Color.WHITE)
			_box(Rect2(x+dx-12,195,24,15),Color("dfa374"))
		draw_circle(Vector2(x,y+28),11,Color("f2c6a0"))
		draw_circle(Vector2(x,y+23),7,PINK)
	_box(Rect2(194,52,252,32),INK)
	_text(("%d / 10    ·    %d점"%[k+1,points])+("    "+_note if _flash>0 else ""),200,74,240,16,GOLD)
	draw_rect(Rect2(18,243,602*(1-fposmod(elapsed,TURN)/TURN),4),GOLD)

func _library()->void:
	_box(Rect2(28,54,585,186),Color("321e24"))
	_box(Rect2(33,48,244,186),Color("e9d8aa"))
	_box(Rect2(280,48,328,186),CREAM)
	var idx:=pick if _book<0 else _book
	var row:Array=TALES[idx]
	Art.sprite(self,"season_places",row[1],Rect2(45,62,220,151),Color.WHITE,false)
	if idx==0: Art.sprite(self,"courtyard",4,Rect2(95,121,112,84))
	Art.sprite(self,"animals",row[2],Rect2(158,114,78,75))
	_text(row[0],293,87,298,20,INK)
	draw_rect(Rect2(309,98,270,1),Color("cbb896"))
	var txt:String=row[3+mini(2,progress)]
	draw_multiline_string(_font,Vector2(302,127),txt,HORIZONTAL_ALIGNMENT_LEFT,288,14,4,INK,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE)
	_text("%d / 3"%[mini(3,progress+1)],309,222,268,12,Color("846246"))
