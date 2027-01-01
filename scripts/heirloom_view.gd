extends Control
## Shared farm view. All costs and date checks happen in Heirloom.
const H=preload("res://scripts/heirloom.gd")
const Art=preload("res://scripts/minhwa_art.gd")
const SKY=preload("res://scripts/paddy_art.gd")
const PAPER:=Color("fff0cc")
const TEAL:=Color("173a37")
const RUST:=Color("9a3e27")
const JADE:=Color("4c7150")
const GOLD:=Color("ffcf77")
const LIGHT:=Color("fff8e4")
const JARS:=[Color("a7653d"),Color("583531"),Color("ab3726"),Color("cf7231")]
var landscape:=SKY.new()
var f
var h
var font:=SystemFont.new()
var clock:=0.0
var pick:=0
var note:=""
var confirm:=0
var pulse:=0.0
var sound:=AudioStreamPlayer.new()
var enabled:=true
const Ding=preload("res://scripts/neighborhood_sound.gd")

func _ready()->void:
	hide()
	set_process(false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	texture_filter=TEXTURE_FILTER_NEAREST
	font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	sound.volume_db=-18
	add_child(sound)

func open_view(farm,music:bool)->void:
	f=farm
	h=f.heirloom
	enabled=music and DisplayServer.get_name()!="headless"
	clock=0
	pulse=0
	pick=0
	for i in 6:
		if h.ready(f,i):pick=i;break
	confirm=0
	note=""
	show()
	set_process(true)
	queue_redraw()

func _process(dt:float)->void:
	clock+=minf(dt,.125)
	pulse=maxf(0,pulse-dt)
	queue_redraw()

func _do(k:int)->void:
	if k==KEY_ESCAPE or k==KEY_F10:
		if confirm!=0:
			confirm=0
			note=""
			return
		hide()
		set_process(false)
		f=null
		h=null
		return
	if k in [KEY_LEFT,KEY_RIGHT,KEY_TAB] or k>=KEY_1 and k<=KEY_6:
		pick=k-KEY_1 if k>=KEY_1 and k<=KEY_6 else posmod(pick+(-1 if k==KEY_LEFT else 1),6)
		confirm=0
		note=""
		return
	var can_sell:bool=k==KEY_P and h.pantry[pick]>0
	var early:bool=k in [KEY_ENTER,KEY_SPACE] and h.quote(f,pick)>0 and h.age(f,pick)<H.PEAK[pick]
	var code:=2 if can_sell else 1 if early else 0
	if code and confirm!=code:
		confirm=code
		note="P를 한 번 더 눌러 이 품목을 전량 출하해요. Esc 취소" if code==2 else "더 두면 값이 올라요. 지금 거두려면 Space를 한 번 더 누르세요."
		return
	confirm=0
	match k:
		KEY_C:note=h.tend(f,pick)
		KEY_P:note=h.ship(f,pick)
		KEY_B:note=h.meal(f,pick)
		KEY_ENTER,KEY_SPACE:note=h.act(f,pick)
		_:return
	pulse=.64
	if enabled:
		sound.stream=Ding.sound("bell")
		sound.pitch_scale=1+pick*.06
		sound.play()

func _input(event:InputEvent)->void:
	if not is_visible_in_tree():return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.echo:_do(event.physical_keycode if event.physical_keycode else event.keycode)
	elif event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if not event.pressed:return
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		if event.button_index==MOUSE_BUTTON_RIGHT or p.y<31 and p.x>552:_do(KEY_ESCAPE)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if p.y>=194 and p.y<=224:_do(KEY_1+clampi(int((p.x-8)/104),0,5))
			elif p.y>=278 and p.y<316 and p.x>=409:_do(KEY_SPACE)
			elif p.y>=320:_do(KEY_C if p.x<215 else KEY_B if p.x<410 else KEY_P)
			elif p.y>76 and p.y<194:_do(KEY_1+clampi(int((p.x-8)/104),0,5))

func txt(s:String,x:float,y:float,w:float,size:int,col:Color,mid:=false)->void:
	var px:=size
	while px>10 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
	draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER if mid else HORIZONTAL_ALIGNMENT_LEFT,w,px,col)

func b(x:float,y:float,w:float,height:float,col:Color)->void:draw_rect(Rect2(round(x),round(y),round(w),round(height)),col)

func plant(x:int,y:int,i:int)->void:
	var grow:=clampf(h.age(f,i)/float(H.PEAK[i]),.0,1)
	var l:=7+roundi(grow*16)
	var bend:=roundi(sin(clock*1.8+x)*2)
	b(x,y-l,2,l,Color("385331"))
	var p:=Vector2(x+bend,y-l)
	for k in 5:
		var theta:=PI*(1.0+k*.25)
		var dir:=Vector2(cos(theta),sin(theta))
		var green:=Color("487337") if k%2==0 else Color("79a643")
		for j in range(1,6):
			var a:=p+dir*(j*(1.2+grow))
			var w:=2 if j in [1,5] else 4
			b(a.x-w*.5,a.y-w*.5,w,w+1,green)
	if grow>.45:
		for j in 5:b(p.x+cos(j*1.4)*3,p.y-6+sin(j*1.4)*2,3,3,Color("fc543b") if j%2 else Color("b32d27"))

func pot(i:int,x:int)->void:
	var y:int=187
	var filled:bool=h.active(i)
	var clay:=Color("754734") if filled else Color("726254")
	for k in 26:
		var r:=roundi(24+9*sin(k*.132))
		for part in [[-r,r*2,Color("39282b")],[-r+2,r*2-7,clay.darkened(.27)],[-r+4,r+8,clay],[-r+7,4,clay.lightened(.26)]]:
			b(x+part[0],y-54+k*2,part[1],2,part[2])
	for k in [0,3,29]:
		b(x-31,y-46+k,62,2,Color("482f29"))
		b(x-20,y-45+k,26,1,Color("af7957"))
	b(x-20,y-58,40,7,Color("2d2125"))
	if filled:
		b(x-30,y-60,60,5,Color("382329"))
		b(x-27,y-63,54,4,Color("87583b"))
		b(x-20,y-66,40,3,Color("9c704b"))
		b(x-6,y-70,12,5,Color("473131"))
		if i==2 and not h.split and not h.brine:
			for j in 2:
				b(x-18+j*21,72,2,13,Color("ccad63"))
				b(x-27+j*21,84,20,25,Color("8c5726"))
				b(x-26+j*21,84,17,22,Color("ce944a"))
				for n in 8:b(x-25+j*21+(n*7)%14,85+n*9%18,2,2,Color("af6b34"))
				b(x-18+j*21,84,2,24,GOLD)
				b(x-27+j*21,96,21,2,GOLD)
	else:b(x-17,y-56,34,3,Color("3d3030"))
	b(x-18,y-38,36,22,Color("442f22"))
	b(x-17,y-37,34,20,PAPER)
	txt(h.label(i),x-17,y-23,34,11,RUST,true)
	if filled:
		for n in 3:
			var q:=fposmod(clock*.56+n*.33,1.0)
			b(x+sin(q*4+n)*13,y-70-q*22,3,3,Color(1,.9,.61,1.0-q))

func scenery()->void:
	var s:int=f._season_index()
	landscape.c=self
	landscape.s=s
	landscape.t=clock
	landscape.breeze=1.4
	landscape.snow=f.weather_name()=="Snow"
	landscape.rain=f.weather_name()=="Rain"
	landscape.landscape()
	for i in 3:Art.sprite(self,"courtyard",8 if i==0 else [9,10,11,12][s],Rect2(90+i*46,41+i*8,93,106))
	for i in 2:
		var x:=8+i*104
		for j in 3:
			b(x,137+j*18,103,19,Color("6d4129"))
			b(x,137+j*18,103,11,Color("a0663e") if s!=3 else Color("edeedc"))
			for k in 9:b(x+(k*33+j*12)%95,138+j*18+k%6,6,2,Color("72452470"))
		if h.active(i) and s!=3:
			for j in 3:
				for k in 3:plant(x+20+31*k+2*(j%2),140+j*18,i)
		elif i==1:
			for j in 9:b(x+(j*39)%92,140+j*5,6,2,Color("efb95d"))
	for x in [16,102]:b(x,89,4,91,Color("573722"))
	for k in 11:
		b(8-k*.4,79+k*2,106,3,Color("344d59" if k%3 else "476c77"))
		b(16+8*k,96,6,6,Color("213e41"))
	for x in [219,620]:b(x,64,9,122,Color("693928"))
	b(212,65,422,9,Color("693928"))
	b(215,63,418,4,Color("d79e5c"))
	for j in 40:
		var y:=roundi(57.0-10*pow(absf(j-19.5)/20.0,4))
		b(207+j*11,y,11,9,Color("2e3847"))
		b(208+j*11,y,8,5,Color("516173"))
		b(209+j*11,y,7,1,Color("9dadaa"))
		if s==3:b(207+j*11,y-2,12,3,LIGHT)
	for j in 10:
		b(216+j*42,181,41,15,Color("635b51"))
		b(216+j*42,181,39,9,Color("bbaf92"))
	for i in range(2,6):pot(i,60+i*104)
	for j in 6:
		if h.ready(f,j):
			var x:int=60+j*104
			var y:int=106+roundi(sin(clock*3)*2)
			if j<2:y=70
			b(x-15,y-10,30,15,RUST)
			txt("완료",x-15,y+2,30,10,LIGHT,true)

func _draw()->void:
	if not visible or f==null:return
	b(0,0,640,360,TEAL)
	scenery()
	b(0,0,640,33,TEAL)
	txt("산자락 삼밭과 장독대",13,22,207,17,PAPER)
	txt("%d년 %s %d일    기력 %d    %d원"%[(f.day-1)/112+1,["봄","여름","가을","겨울"][f._season_index()],f.season_day(),f.vitals.stamina,f.coins],233,22,299,13,GOLD,true)
	txt("Esc  닫기",552,22,76,12,LIGHT,true)
	b(0,193,640,34,TEAL)
	for i in 6:
		var x:=8+i*104
		b(x,196,101,27,GOLD if i==pick else JADE)
		txt(str(i+1)+"  "+h.label(i),x,214,101,13,TEAL if i==pick else LIGHT,true)
	b(8,228,621,91,PAPER)
	var i:=pick
	var a:int=h.age(f,i)
	var live:bool=h.active(i)
	var day_target:int=h.target(i)
	var price:int=h.quote(f,i)
	var title:String=h.phase(i)
	if live:title+="   ·   %d년 %d일 경과   "%[a/112,a%112]+("첫 수확까지 %d일"%maxi(0,day_target-a) if i<2 else "다음 단계까지 %d일"%maxi(0,day_target-a))
	if price>0:title=h.phase(i)+"   ·   %d년 %d일 경과   지금 거두면 %d원"%[a/112,a%112,price]
	txt(title,19,247,377,14,TEAL)
	b(20,255,369,5,Color("ceb992"))
	b(20,255,369*minf(1.0,a/float(H.PEAK[i] if price else day_target)),5,JADE)
	var detail:String=H.DORMANT[i]
	if live and price:detail="최고 품질 %d년   ·   돌봄 %d/12   ·   오래 두어도 상하지 않아요."%[H.PEAK[i]/112,h.care[i]]
	elif live and not (i==2 and not h.split):detail="첫 수확 %d년   ·   최고 품질 %d년   ·   한 철 한 번 돌봄 %d/12"%[H.FIRST[i]/112,H.PEAK[i]/112,h.care[i]]
	txt(detail,19,278,374,12,RUST)
	txt(note if note else "← → 또는 1~6으로 고르세요. 해가 바뀌어도 기록이 남아요.",18,304,385,12,RUST if note else TEAL)
	var info:="곳간 %d묶음  ·  %d원"%[h.pantry[i],h.values[i]]
	if not live and i!=3 and not h.pantry[i]:
		info="모종·씨앗  %d원"%H.COST[i] if i<2 else "%s %d/2  ·  %d원"%[H.LABELS[i],f.item_count(H.INGREDIENTS[i]),H.COST[i]]
	txt(info,412,248,203,13,TEAL,true)
	txt("최장 %d년 %d일    누적 %d회"%[h.record[i]/112,h.record[i]%112,h.count[i]],412,270,203,11,RUST,true)
	b(410,278,208,32,JADE.lightened(pulse*.27) if not confirm else RUST)
	txt("Space  "+h.action(f,i),410,299,208,13,LIGHT,true)
	for j in 3:txt(["C  이번 철 돌보기","B  장으로 밥 차리기","P  선택 품목 전량 출하"][j],j*210+4,344,208,13,GOLD if j==2 else PAPER,true)
