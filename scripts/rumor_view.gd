extends Control
signal closed
const R=preload("res://scripts/rumors.gd")
const FX=preload("res://scripts/neighborhood_sound.gd")
const PAPER:=Color("fff0cf")
const INK:=Color("17383b")
const GOLD:=Color("fcd27a")
const SEAL:=Color("a33e26")
var f
var area:=""
var pos:=Vector2.ZERO
var idx:=0
var page:=0
var step:=0
var left:=0.0
var clock:=0.0
var sound_on:=true
var tone:=AudioStreamPlayer.new()
var font:=SystemFont.new()
var notice:=""

func _ready()->void:
	hide()
	set_process(false)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo"])
	add_child(tone)
	tone.volume_db=-12

func open_view(f,id_:String,p:Vector2,audio:=true)->void:
	self.f=f
	area=id_
	pos=p
	sound_on=audio and DisplayServer.get_name()!="headless"
	idx=f.rumors.nearby(f,area,pos)
	if idx<0:idx=f.rumors.recent
	step=0
	left=0
	page=0
	notice=""
	clock=0
	show()
	set_process(true)
	queue_redraw()

func close_view()->void:
	if not visible:return
	hide()
	set_process(false)
	closed.emit()

func _process(dt:float)->void:
	clock+=dt
	left=maxf(left-dt,0)
	queue_redraw()

func _act(k:int)->void:
	if k==KEY_ESCAPE:
		if page==1:page=0
		else:close_view()
		return
	if page!=1 and k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D,KEY_1,KEY_2,KEY_3]:
		idx=k-KEY_1 if k in [KEY_1,KEY_2,KEY_3] else posmod(idx+(-1 if k in [KEY_LEFT,KEY_A] else 1),3)
		page=0
		notice=""
		return
	if page==2:
		close_view()
		return
	if page==0 and k in [KEY_SPACE,KEY_ENTER,KEY_E]:
		if f.rumors.clues[idx]==7:page=2
		elif f.rumors.ready(f,area,pos,idx):
			page=1
			step=0
			left=0
			notice=""
		else:notice="이야기 속 장소와 시간을 확인해 보세요."
		return
	if page!=1 or left>0:return
	var target:int=[[KEY_SPACE,KEY_SPACE,KEY_SPACE],[KEY_LEFT,KEY_UP,KEY_RIGHT],[KEY_2,KEY_1,KEY_3]][idx][step]
	if k!=target:
		notice="천천히 소리에 귀 기울여 봐요."
		return
	left=.53
	notice=""
	if sound_on:
		tone.stream=FX.sound("bell")
		tone.pitch_scale=[.72,.92,1.18][step]
		tone.play()
	step+=1
	if step==3 and f.rumors.seal(f,area,pos,idx):page=2

func _input(e:InputEvent)->void:
	if not is_visible_in_tree():return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if e.pressed and not e.echo:_act(e.physical_keycode if e.physical_keycode else e.keycode)
	if e is InputEventMouseButton and e.pressed:
		get_viewport().set_input_as_handled()
		if e.button_index==MOUSE_BUTTON_RIGHT or e.position.x>575 and e.position.y<54:_act(KEY_ESCAPE)
		elif e.button_index==MOUSE_BUTTON_LEFT:
			if page==0 and e.position.y>49 and e.position.y<86:_act(KEY_1+clampi(int((e.position.x-34)/191),0,2))
			elif page==1:
				var j:=clampi(int((e.position.x-120)/135),0,2)
				_act([KEY_SPACE,[KEY_LEFT,KEY_UP,KEY_RIGHT][j],KEY_1+j][idx])
			else:_act(KEY_ENTER)

func rect(x:float,y:float,w:float,h:float,c:Color)->void:
	draw_rect(Rect2(roundf(x),roundf(y),w,h),c)
func text(s:String,x:int,y:int,w:int,sz:int,c:Color,align:=HORIZONTAL_ALIGNMENT_CENTER)->void:
	draw_string(font,Vector2(x,y),s,align,w,sz,c)
func scene()->void:
	var sky:Color=[Color("354868"),Color("f49b73"),Color("88cbd6")][idx]
	rect(36,87,568,104,sky)
	for i in 5:rect(36,106+12*i,568,12,Color(1,.89,.66,.04+i*.055))
	draw_circle(Vector2(420,117 if idx!=1 else 150-step*7),19,GOLD)
	for i in 142:
		var y:=160-4*floorf(absf(sin(i*.065+idx)*8+sin(i*.17)*2))
		rect(36+i*4,y,4,191-y,sky.lerp(INK,.49))
		var b:=172-4*floorf(absf(sin(i*.055+.9)*6))
		rect(36+i*4,b,4,191-b,INK.lerp(sky,.23))
	if idx!=0:
		rect(36,161,568,30,Color("306579"))
		for i in 82:rect(48+i*229%522+5*sin(clock+i),163+i*59%27,6+i%18,2,GOLD if i%4==1 else Color("629daa"))
	else:
		for i in 14:
			var x:=53+i*40
			for j in 5:rect(x-4-j*2,142+(i%3)*7+j*5,8+j*4,6,INK)
		rect(36,180,568,11,INK)
	if idx==1:
		for i in 10:
			rect(258+i*2+int(sin(i)*3),166-i*6,56-i*4,7,INK)
			rect(303-i*2,166-i*6,7,6,Color("875347"))
		for i in step:draw_circle(Vector2(280+i*12,109-i*6),5,GOLD)
	else:
		var y:=102 if idx==0 else 113
		for x in [272,362]:rect(x,y+10,9,66,Color("653531"))
		for j in 6:rect(292-j*8,y+j*3,58+j*16,4,INK)
		rect(253,y+15,136,5,Color("366553"))
		var x:=320+roundf(18*left*sin(left*14))
		rect(x-3,y+19,6,12,GOLD)
		rect(x-13,y+27,26,24,Color("6cbac1") if idx==2 else Color("cb8a38"))
		rect(x-19,y+45,38,6,GOLD)
		rect(x-9,y+31,4,11,PAPER)
		if left>0:draw_arc(Vector2(x,y+40),20+30*(.53-left),0,TAU,30,GOLD,2)
	for j in 3:
		var x:=62+fposmod(clock*35+j*84,498)
		var y:=102+8*sin(clock*2+j)
		for d in [-1,1]:draw_line(Vector2(x,y),Vector2(x+d*6,y+3*sin(clock*8+j)),PAPER,2)

func _draw()->void:
	if f==null:return
	rect(0,0,640,360,Color("071719b0"))
	rect(24,13,592,334,PAPER)
	rect(24,13,592,39,INK)
	text("이웃에게 들은 이야기   /   솔내 구전 수첩",44,39,429,16,GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	text("Esc  닫기",514,38,84,12,PAPER)
	for i in 3:
		var x:=36+i*191
		rect(x,58,186,24,SEAL if idx==i else Color("edddbb"))
		text(str(i+1)+"   "+R.TITLES[i]+("   ✓" if f.rumors.clues[i]==7 else ""),x,75,186,12,PAPER if i==idx else INK)
	scene()
	if page==0:
		for n in 2:
			var heard:bool=(int(f.rumors.clues[idx])&(1<<n))!=0
			var line:String=R.WHISPERS[idx][n] if heard else "아직 듣지 못한 이야기   ·   가까이 가서 T로 인사하기"
			if not heard and idx==2 and f.dives.masks[4]&4 and f.rumors.clues[idx]>0:line="잠수 수첩 속 푸른 종에 적힌 분교 이름이 단서와 맞아떨어졌다."
			text(R.NAMES[idx][n],45,214+30*n,156,11,SEAL,HORIZONTAL_ALIGNMENT_LEFT)
			text(line,202,214+30*n,397,11,INK,HORIZONTAL_ALIGNMENT_LEFT)
		var known:bool=f.rumors.knows(f,idx) or f.rumors.clues[idx]==7
		text((R.WHERE[idx]+"   /   "+R.TIMES[idx]) if known else "두 이웃이 들려주는 이야기를 맞춰 보세요.",35,275,570,13,INK)
		var hint:="1~3  이야기 선택    ·    T  이웃과 대화    ·    F7  수첩"
		if f.rumors.clues[idx]==7:hint="Enter  결말 다시 보기"
		elif f.rumors.ready(f,area,pos,idx):hint="무언가가 반짝인다.    Enter  살펴보기"
		elif notice!="":hint=notice
		text(hint,35,321,570,14,SEAL)
	elif page==1:
		text(["산종을 세 번 울려 길을 열어 주세요.","왼쪽에서 위로, 다시 오른쪽으로 빛을 이으세요.","기억 속 종소리는 가운데, 왼쪽, 오른쪽 순이었다."][idx],36,216,568,14,INK)
		for j in 3:
			var order:int=[1,0,2].find(j) if idx==2 else j
			rect(124+j*134,236,124,39,SEAL if step==order else INK if order<step else Color("e6ce9e"))
			text(["Space",["←","↑","→"][j],str(j+1)][idx],124+j*134,262,124,17,PAPER if step>=order else INK)
		text(notice if notice!="" else "붉은 칸을 따라 한 박자씩   ·   %d / 3"%step,40,314,560,13,INK)
	else:
		text(R.GIFTS[idx]+"    ·    이야기의 끝",43,222,554,16,SEAL)
		text(R.ENDINGS[idx],39,258,562,13,INK)
		text("Enter   산책으로 돌아가기",40,321,560,13,INK)
