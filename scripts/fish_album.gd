extends Control
## All lengths and seasons are sampled from the same simulation as the rod.
## The collection is read-only. A released fish still has a measured length.
signal closed
const Art=preload("res://scripts/minhwa_art.gd")
const Fish=preload("res://scripts/stream_fishing.gd")
const Scale=preload("res://scripts/fish_lengths.gd")
const CREAM:=Color("fff6d9")
const INK:=Color("163745")
const SEA:=Color("126b70")
const GOLD:=Color("ffce67")
const MINT:=Color("96efca")
const CORAL:=Color("ad4537")
const PAPER:=Color("f9ebc9")
const EXIT:=Rect2(537,16,80,27)
const SEASON:={"Spring":"봄","Summer":"여름","Autumn":"가을","Winter":"겨울"}
const SKY:={"Clear":"맑음","Rain":"비","Wind":"바람","Snow":"눈"}
const NAMES:={"creek":"계곡 · 연못 · 솔내강","reservoir":"저수지 · 강 · 낚시터","coast":"방파제","rocks":"갯바위","boat":"배낚시","island":"달숨섬"}
var selected:=0
var _farm
var _log:Scale
var _clock:=0.0
var _font:=SystemFont.new()
var _keys:=Fish.FISH.keys()
var _ready_now:={}
var _observed:=[]
var _longest:=-1

func _ready()->void:
	hide()
	set_process(false)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter=MOUSE_FILTER_STOP
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])

func open_view(f)->void:
	if f==null:return
	_farm=f
	_log=f.fishing.logbook
	_observed=f.fishing.discovered()
	_ready_now.clear()
	_longest=-1
	for i in _keys.size():
		var id:String=_keys[i]
		if id in f.fishing._active_pool(f,Fish.habitat(id)):_ready_now[id]=true
		if id in _log.records and (_longest<0 or _log.records[id]>_log.records[_keys[_longest]]):_longest=i
	selected=maxi(0,_longest)
	_clock=0.0
	show()
	set_process(true)
	queue_redraw()

func close_view()->void:
	if not visible:return
	hide()
	set_process(false)
	_farm=null
	_log=null
	closed.emit()

func _process(dt:float)->void:
	_clock+=dt
	queue_redraw()

func _slot(i:int)->Rect2:
	return Rect2(24+i%5*61,69+(i/5)*48,58,45)

func _input(e:InputEvent)->void:
	if not is_visible_in_tree():return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if not e.pressed:return
		var k:int=e.physical_keycode if e.physical_keycode else e.keycode
		match k:
			KEY_ESCAPE,KEY_F8:
				if not e.echo:close_view()
			KEY_A,KEY_LEFT:selected-=1
			KEY_D,KEY_RIGHT:selected+=1
			KEY_UP,KEY_W:selected-=5
			KEY_DOWN,KEY_S:selected+=5
			KEY_HOME:selected=0
			KEY_END:selected=_keys.size()-1
			KEY_P:if _longest>=0:selected=_longest
			KEY_TAB:
				if _log.records.is_empty():return
				for n in _keys.size():
					selected=posmod(selected+1,_keys.size())
					if _keys[selected] in _log.records:break
	elif e is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if not e.pressed:return
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*e.position
		if e.button_index==MOUSE_BUTTON_RIGHT or EXIT.has_point(p):close_view()
		elif e.button_index==MOUSE_BUTTON_WHEEL_UP:selected-=1
		elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN:selected+=1
		elif e.button_index==MOUSE_BUTTON_LEFT:
			for i in _keys.size():
				if _slot(i).has_point(p):selected=i
	selected=posmod(selected,_keys.size())
	queue_redraw()

func _bar(x:float,y:float,w:float,h:float,tone:Color)->void:
	draw_rect(Rect2(roundf(x),roundf(y),roundf(w),roundf(h)),tone)

func _block(r:Rect2,tone:Color)->void:
	draw_rect(r.grow(-2),tone)
	draw_rect(Rect2(r.position+Vector2(4,0),r.size-Vector2(8,0)),tone)
	draw_rect(Rect2(r.position+Vector2(0,4),r.size-Vector2(0,8)),tone)

func _line(label:String,x:int,y:int,w:int,sz:int,col:Color,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	draw_string(_font,Vector2(x,y),label,align,w,sz,col)

func _fish(id:String,center:Vector2,w:float,h:float,tint:Color)->void:
	var size:=Art.catch_box(id).size
	if size.x<=0 or size.y<=0:return
	size*=minf(w/size.x,h/size.y)
	Art.catch_sprite(self,id,Rect2((center-size*0.5).round(),size.round()),tint)

func _tile(i:int)->void:
	var id:String=_keys[i]
	var r:=_slot(i)
	var on:=selected==i
	var measured:=id in _log.records
	var known:=measured or id in _observed
	var x:=int(r.position.x)
	var y:=int(r.position.y)
	_block(r,INK if on else Color("bba679"))
	_block(r.grow(-1),SEA if on else Color("d0e3cf") if known else Color("f4ebd5"))
	var shade:=Color.WHITE if known or on else Color("789098bb")
	_fish(id,r.get_center()-Vector2(0,7),47,24,shade)
	if id in _ready_now:draw_circle(Vector2(x+6,y+6),2.7,MINT if on else Color("299b77"))
	if measured:
		_bar(x+47,y+4,6,6,INK)
		_bar(x+48,y+4,4,5,GOLD)
	_line(Fish.FISH[id].label,x,y+39,58,10,CREAM if on else INK,HORIZONTAL_ALIGNMENT_CENTER)

func _habitat(id:String)->void:
	var marine:=selected>=10
	_bar(348,82,256,63,Color("2a8aa0") if marine else Color("408e85"))
	for i in 9:
		_bar(348,82+i*7,256,7,Color(.02,.17,.26,i*.048))
	for i in 48:
		var x:=353+fposmod(i*71+_clock*(3+i%7),227)
		_bar(x,85+(i*27)%57,3+i%17,1,Color("ceeeda36"))
	for i in 13:
		var x:=354+i*61%242
		var y:=141-fposmod(i*17+_clock*(7+i%3),54)
		draw_arc(Vector2(x,y),1.5+(i%3)*.7,0,TAU,10,Color("e9fff39c"),1)
	for j in 2:
		for i in 5:
			var x:=353+j*227+i*5
			for k in range(5+i*9%11):
				_bar(x+3*sin(_clock+j+i+k*.22),143-k*2,3,2,Color("124958") if marine else Color("175f50"))
	var y:=113+sin(_clock*2.2)*2
	var x:=476+sin(_clock*.78)*14
	_fish(id,Vector2(x+3,y+4),170,54,Color("153c484c"))
	_fish(id,Vector2(x,y),170,54,Color.WHITE)

func _ruler(id:String)->void:
	var d:Array=Scale.SCALE[id]
	var ceiling:int=ceili(float(d[2])/100)*100
	var best:int=_log.records.get(id,0)
	var measure:=235.0/ceiling
	_bar(358,155,235,7,Color("bfaf87"))
	if d[3]>0:_bar(358,155,d[3]*measure,7,Color("db7259"))
	for i in 21:
		_bar(358+i*11.75,152 if i%5==0 else 156,1,11 if i%5==0 else 6,INK)
	if best>0:
		var x:=358+best*measure
		_bar(x-2,149,5,14,INK)
		_bar(x-1,150,3,12,GOLD)
	_line("0",355,175,22,10,INK)
	_line("%d cm"%(ceiling/10),527,175,70,10,INK,HORIZONTAL_ALIGNMENT_RIGHT)
	var cutoff:="%.1fcm 이하 자동 방류"%(d[3]*.1) if d[3]>0 else "체장 제한 없음"
	_line(cutoff,373,176,167,11,CORAL if d[3]>0 else SEA,HORIZONTAL_ALIGNMENT_CENTER)
	var pb:="개인 기록 없음"
	if best>0:pb="개인 최고  %.1f cm    ·    "%(best*.1)+Scale.rank_name(id,best)
	elif id in _observed:pb="발견한 어종   ·   길이 기록 없음"
	_block(Rect2(349,181,254,23),INK)
	_line(pb,349,197,254,12,GOLD if best>0 else CREAM,HORIZONTAL_ALIGNMENT_CENTER)

func _detail(id:String)->void:
	var record:Dictionary=Fish.FISH[id]
	_block(Rect2(338,52,276,234),Color("fffae6"))
	_line("%02d   "%(selected+1)+record.label,348,74,155,16,INK)
	var state:="지금 출현" if id in _ready_now else "조건 확인"
	_line(state,508,73,93,12,SEA if id in _ready_now else CORAL,HORIZONTAL_ALIGNMENT_RIGHT)
	_habitat(id)
	_ruler(id)
	var home:=Fish.habitat(id)
	var rig:=""
	for key in Fish.rigs(home):
		if id in Fish.PREFERRED.get(key,[]):
			rig=Fish.RIG_NAMES[key]
			break
	if rig=="":rig=Fish.RIG_NAMES[Fish.rigs(home)[0]]
	_line(NAMES[home]+"   /   "+rig,348,220,260,11,INK)
	var seasons:=""
	for s in record.seasons:seasons+=SEASON[s]+" "
	var weather:=PackedStringArray()
	for w in record.weather:weather.append(SKY[w])
	var conditions:=("사계절" if record.seasons.size()==4 else seasons)+"   ·   "+("모든 날씨" if weather.size()==4 else " · ".join(weather))
	_line(conditions,348,238,260,11,INK)
	var hours:=PackedStringArray()
	for span in record.hours:
		hours.append("%02d~%02d시"%[span[0]/60,span[1]/60])
	_line("시간    "+"  /  ".join(hours),348,255,260,11,INK)
	var tip:="매입가 %d원    ·    "%record.price+("희귀 어종" if record.rare else "일반 어종")
	if selected>=17:tip+="    ·   창작 어종"
	if home=="island":tip="창작 어종  ·  7일과 21일"+("   탄소 이상과 고급 미끼" if id=="fish_star" else "")
	_line(tip,348,273,260,11,SEA)

func _draw()->void:
	if not visible or _farm==null:return
	_bar(0,0,640,360,Color("091c28bc"))
	_block(Rect2(12,9,616,342),INK)
	_block(Rect2(16,46,608,270),PAPER)
	_line("솔내 낚시 수첩",27,35,160,18,GOLD)
	_line("측정 %d / 20종     ·     방류 %d마리     ·     이용권 %d장"%[_log.records.size(),_log.freed,_log.tickets],193,34,337,12,CREAM)
	_block(EXIT,Color("305765"))
	_line("Esc   닫기",537,34,80,12,CREAM,HORIZONTAL_ALIGNMENT_CENTER)
	_line("초록 점   출현 조건 충족      /      노란 점   체장 기록",25,62,304,11,SEA)
	for i in _keys.size():_tile(i)
	_detail(_keys[selected])
	_line("유료 낚시   ·   %d초 동안 보관한 최고 기록"%int(Scale.SECONDS),26,278,303,12,INK)
	for i in 3:
		var site:String=["fishery","rocks","boat"][i]
		var name_:String=["낚시터","갯바위","낚싯배"][i]
		var left:=25+i*197
		_block(Rect2(left,289,190,23),Color("346561"))
		_line(name_+"  %d원    ·    최고 %d마리"%[Scale.FEES[site],_log.best.get(site,0)],left,305,190,11,CREAM,HORIZONTAL_ALIGNMENT_CENTER)
	_line("방향키 · 클릭   어종 선택     Tab   측정한 어종     P   가장 긴 물고기",25,335,352,11,CREAM)
	_line("게임 전용 기준   ·   실제 낚시 규정과 다름",370,335,242,11,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
