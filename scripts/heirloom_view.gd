extends Control
## F10 at home and in the hills. The map hands us the character's actual
## position, never a cursor destination. While open, both world clocks pause.
signal closed
signal pin_requested(zone:String,pos:Vector2)
const Vista=preload("res://scripts/long_view_art.gd")
const Ding=preload("res://scripts/neighborhood_sound.gd")
const TEAL:=Color("173a37")
const SEA:=Color("295347")
const JADE:=Color("387257")
const GOLD:=Color("ffcf77")
const PAPER:=Color("fff0cf")
const LIGHT:=Color("fff9e9")
const RUST:=Color("97472d")
const OPTIONS:=[2,4,5]
const TABS:=["장독대","인삼밭","산양삼","곳간"]
var art:=Vista.new()
var clock:=0.0
var pulse:=0.0
var font:=SystemFont.new()
var sound:=AudioStreamPlayer.new()
var enabled:=false
var f
var h
var pots
var land
var zone:="farm"
var pos:=Vector2.ZERO
var tab:=0
var jar:=0
var field:=-1
var item:=0
var choice:=0
var mode:=""
var qty:=1
var confirm:=0
var note:=""
var regions:Array=[]
var hit:Array=[]
var preview:=""
var summary:=""

func _ready()->void:
	hide()
	set_process(false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	texture_filter=TEXTURE_FILTER_NEAREST
	font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	sound.volume_db=-19
	add_child(sound)

func open_view(farm,music:bool,where:String="farm",here:Vector2=Vector2.ZERO)->void:
	if where not in ["farm","backmountain","range"]:return
	f=farm
	h=f.heirloom
	pots=h.onggi
	land=h.land
	zone=where
	pos=here
	enabled=music and DisplayServer.get_name()!="headless"
	clock=0
	pulse=0
	jar=0
	item=0
	for i in pots.slots.size():
		if pots.ready(f,i):jar=i;break
	for i in 6:
		if h.pantry[i]:item=i;break
	_page(0 if where=="farm" else 2)
	show()
	set_process(true)
	queue_redraw()

func close_view()->void:
	if not visible:return
	hide()
	set_process(false)
	f=null
	h=null
	land=null
	pots=null
	closed.emit()

func _process(dt:float)->void:
	clock+=minf(dt,.125)
	pulse=maxf(0,pulse-dt)
	queue_redraw()

func _reset()->void:
	note=""
	confirm=0
	qty=1
	choice=0
	mode=""

func _page(index:int)->void:
	_reset()
	if zone!="farm" and index!=2:
		note="내 농장에 돌아가면 장독대와 인삼밭, 곳간을 쓸 수 있어요."
		return
	tab=index
	field=-1
	regions=[]
	if tab in [1,2]:
		for i in land.fields.size():
			if (land.fields[i].zone=="farm")==(tab==1):regions.append(i)
		if regions.size():
			field=regions[0]
			for i in regions:
				if land.near(i,zone,pos):
					field=i
					if tab==2 or land.quote(f,i,1)>0:break
			if tab==2 and zone!="farm" and not land.near(field,zone,pos):field=-1
		if tab==2 and zone!="farm":preview=land.clearance(zone,pos)
	if tab==0:_jar_summary()

func _jar_summary()->void:
	var ready:=0
	for i in pots.slots.size():
		if pots.ready(f,i):ready+=1
	summary="총 %d독    빈 독 %d    작업 가능 %d"%[pots.slots.size(),pots.empty_count(),ready]

func _move(step:int)->void:
	_reset()
	if tab==0:
		jar=posmod(jar+step,pots.slots.size())
	elif tab==3:item=posmod(item+step,6)
	elif not regions.is_empty():
		var index:int=regions.find(field)
		field=regions[posmod((0 if index<0 and step<0 else index)+step,regions.size())]

func _seek(ready:bool)->void:
	_reset()
	for offset in pots.slots.size():
		var j:int=(jar+1+offset)%pots.slots.size()
		if (pots.ready(f,j) if ready else pots.slots[j].stage==0):
			jar=j
			return
	note="아직 다음 작업을 할 독이 없어요." if ready else "빈 독이 없어요. E로 새 옹기를 주문해 보세요."

func _toggle(action:String)->void:
	var new_mode:="" if action==mode else action
	_reset()
	mode=new_mode
	if mode=="order":qty=mini(6,maxi(1,pots.MAX_COUNT-pots.slots.size()))


func _limit()->int:
	match mode:
		"order":return pots.MAX_COUNT-pots.slots.size()
		"clear":return land.MAX_UNITS-land.capacity
		"green":return land.available()-land.cover_units
	if tab==0:
		return pots.empty_count() if pots.slots[jar].stage==0 else pots.matched(f,jar).size()
	if tab==3:return 1
	if field<0 or mode=="sow":
		return mini(land.MAX_SOW,land.plantable(f)) if tab==1 else land.MAX_FOREST
	return land.fields[field].units

func _change_amount(step:int)->void:
	note=""
	confirm=0
	qty=clampi(qty+step,1,maxi(1,_limit()))

func _pick_option(n:int)->void:
	if tab==0 and mode=="" and pots.slots[jar].stage in [0,2]:
		choice=posmod(n,3)
		confirm=0
		note=""

func _action()->String:
	if mode=="order":return "옹기 주문"
	if mode=="clear":return "밭 개간"
	if mode=="green":return "녹비 심기"
	if tab==0:
		match pots.slots[jar].stage:
			0:return ["메주 쑤기","고추장 담그기","당근주 담그기"][choice]
			1:return "소금물에 담기" if pots.ready(f,jar) else "독 돌보기"
			2:return "장 가르기" if pots.ready(f,jar) else "독 돌보기"
		return "곳간에 들이기" if pots.ready(f,jar) else "독 돌보기"
	if tab==3:return "위탁 출하"
	if tab==2 and zone=="farm":return "위치 표시"
	if field<0 or mode=="sow":return "모종 심기" if tab==1 else "이곳에 파종"
	if tab==2 and not land.near(field,zone,pos):return "위치 표시"
	return "수확하기" if land.quote(f,field,1)>0 else "돌보기"

func _pin()->void:
	if field<0:return
	var row:Dictionary=land.fields[field]
	pin_requested.emit(row.zone,Vector2(row.x,row.y))
	close_view()

func _accept(key:int)->void:
	if tab==2 and zone=="farm":
		if key!=KEY_SPACE:return
		if field>=0:_pin()
		else:note="가을에 농장 북쪽 뒷산이나 깊은 산으로 가서 F10을 누르세요."
		return
	if tab==2 and field>=0 and mode=="" and not land.near(field,zone,pos) and key==KEY_SPACE:
		_pin()
		return
	if key==KEY_D:
		if tab!=0 or mode!="" or pots.slots[jar].k!=3:return
		note=h.family_hint(f,jar)
		if (not h.seed_day and pots.age(f,jar)<336) or (h.seed_day and not h.blend_price(f,jar)):return
	elif key==KEY_B:
		if tab!=3:return
	elif key==KEY_C:
		if mode!="" or (tab!=0 and (tab==3 or field<0)):return
	elif key==KEY_P:
		if tab!=3:return
		key=KEY_SPACE
	var needs_ok:=key==KEY_D
	if key==KEY_SPACE:
		if mode in ["clear","order","green"]:needs_ok=true
		elif tab==3:needs_ok=h.pantry[item]>0
		elif tab==0:needs_ok=qty>1 or (pots.slots[jar].stage>=2 and pots.ready(f,jar))
		else:needs_ok=qty>1 or (field>=0 and mode=="" and land.quote(f,field,1)>0)
	if needs_ok and confirm!=key:
		confirm=key
		if key==KEY_D:note+="  D 확정"
		elif tab==0 and mode=="" and pots.slots[jar].stage==2 and choice!=0:
			note="나머지는 이웃에게 나눠요. Space 확정 · Esc 취소"
		elif tab==0 and mode=="" and pots.slots[jar].stage==3:
			note="선택한 독부터 %d독을 비워요. Space 확정 · Esc 취소"%qty
		else:note="진행할까요?  Space 확정 · Esc 취소"
		return
	confirm=0
	var msg:=""
	var before:int=land.fields.size()
	if mode=="order":
		var old:int=pots.slots.size()
		msg=pots.expand(f,qty)
		if pots.slots.size()>old:_reset()
	elif mode=="clear":
		var old:int=land.capacity
		msg=land.expand(f,qty)
		if land.capacity!=old:_reset();field=-1
	elif mode=="green":
		var old:int=land.cover_units
		msg=land.cover(f,qty)
		if land.cover_units!=old:_reset()
	elif tab==0:
		var prev:int=pots.slots[jar].stage
		if key==KEY_D:msg=h.blend(f,jar)
		elif key==KEY_C or (prev!=0 and not pots.ready(f,jar)):msg=pots.tend(f,jar)
		elif prev==0:msg=pots.fill(f,jar,OPTIONS[choice],qty)
		else:msg=pots.work(f,jar,choice,qty)
		if prev!=pots.slots[jar].stage:_reset()
	elif tab==3:
		msg=h.meal(f,item) if key==KEY_B else h.ship(f,item)
	elif mode=="sow" or field<0:
		msg=land.sow(f,zone,pos,qty)
		if before<land.fields.size():
			_page(tab)
			field=before
	elif key==KEY_C or not land.quote(f,field,1):
		msg=land.tend(f,field,zone,pos)
	else:
		var old:int=land.fields[field].units
		msg=land.collect(f,field,zone,pos,qty)
		if before!=land.fields.size():_page(tab)
		elif old!=land.fields[field].units:qty=1
	if tab==0:_jar_summary()
	note=msg
	pulse=.55
	if enabled:
		sound.stream=Ding.sound("bell")
		sound.pitch_scale=1+tab*.055
		sound.play()

func _do(k:int)->void:
	if k in [KEY_ESCAPE,KEY_F10]:
		if confirm:confirm=0;note=""
		elif mode!="":_reset()
		else:close_view()
		return
	if k>=KEY_1 and k<=KEY_4:_page(k-KEY_1);return
	match k:
		KEY_LEFT,KEY_RIGHT:_move(-1 if k==KEY_LEFT else 1)
		KEY_PAGEUP,KEY_PAGEDOWN:
			if tab==0:
				_reset()
				var pages:int=(pots.slots.size()+9)/10
				jar=mini(pots.slots.size()-1,10*posmod(jar/10+(-1 if k==KEY_PAGEUP else 1),pages)+jar%10)
			else:_move(-10 if k==KEY_PAGEUP else 10)
		KEY_Q,KEY_TAB:_pick_option(choice+1)
		KEY_F:
			if tab==0:_seek(true)
		KEY_N:
			if tab==0:_seek(false)
			elif tab in [1,2] and (tab==1 or zone!="farm"):_toggle("sow")
		KEY_E:
			if tab==0:_toggle("order")
			elif tab==1:_toggle("clear")
		KEY_G:
			if tab==1:_toggle("green")
			elif tab==2 and field>=0 and mode=="":_pin()
		KEY_T:
			if mode=="clear":_change_amount(100-land.capacity-qty)
		KEY_A:_change_amount(1000000)
		KEY_UP,KEY_EQUAL,KEY_KP_ADD:_change_amount(1)
		KEY_DOWN,KEY_MINUS,KEY_KP_SUBTRACT:_change_amount(-1)
		KEY_BRACKETLEFT:_change_amount(-10)
		KEY_BRACKETRIGHT:_change_amount(10)
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:_accept(KEY_SPACE)
		KEY_P,KEY_C,KEY_D,KEY_B:_accept(k)

func _input(event:InputEvent)->void:
	if not is_visible_in_tree():return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.echo:_do(event.physical_keycode if event.physical_keycode else event.keycode)
	elif event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if not event.pressed:return
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		if event.button_index==MOUSE_BUTTON_RIGHT:_do(KEY_ESCAPE)
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_do(KEY_UP if event.button_index==MOUSE_BUTTON_WHEEL_UP else KEY_DOWN)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			for pair in hit:
				if pair[0].has_point(p):
					var code:int=pair[1]
					if code<0:_pick_option(-code-1)
					elif code>=80000 and code<80006:item=code-80000;_reset()
					else:_do(code)
					return
			if tab==3 and Rect2(12,39,618,120).has_point(p):
				item=clampi(int((p.x-12)/103),0,5)
				_reset()
			if tab==0 and Rect2(29,48,580,112).has_point(p):
				var n:=jar/10*10+int((p.y-48)/56)*5+int((p.x-29)/116)
				if n<pots.slots.size():jar=n;_reset()
				elif mode!="order":_toggle("order")

func b(x:float,y:float,w:float,height:float,col:Color)->void:
	draw_rect(Rect2(round(x),round(y),round(w),round(height)),col)

func txt(s:String,x:float,y:float,w:float,px:int,col:Color,mid:=false)->void:
	while px>10 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
	draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER if mid else HORIZONTAL_ALIGNMENT_LEFT,w,px,col)

func btn(x:int,y:int,w:int,label:String,k:int,active:=false,height:=23,px:=12)->void:
	var fill:=GOLD if active else SEA
	if k==KEY_SPACE or k==KEY_D and confirm==KEY_D:fill=RUST if confirm else JADE.lightened(pulse*.23)
	b(x+2,y,w-4,height,fill)
	b(x,y+2,w,height-4,fill)
	b(x+3,y+height-2,w-6,2,Color("00000024"))
	txt(label,x+2,y+height*.5+px*.37,w-4,px,TEAL if active else LIGHT,true)
	hit.append([Rect2(x,y,w,height),k])

func _quantity(unit:String)->void:
	var text:=str(qty)+unit if unit!="평" else str(qty*100)+"평"
	btn(17,278,36,"−10",KEY_BRACKETLEFT)
	btn(56,278,33,"−",KEY_DOWN)
	txt(text,90,295,90,15,TEAL,true)
	btn(181,278,33,"+",KEY_UP)
	btn(217,278,36,"+10",KEY_BRACKETRIGHT)
	btn(256,278,56,"A 전부",KEY_A)

func _details(title:String,detail:String,extra:String="")->void:
	txt(title,18,218,601,15,TEAL)
	txt(detail,18,239,600,12,RUST)
	if extra!="":txt(extra,18,260,600,12,TEAL)

func _choices(names:Array)->void:
	for i in 3:btn(18+i*130,245,126,names[i],-1-i,choice==i,22)
	txt("Q 바꾸기",416,260,100,11,RUST)

func _years(days:int)->String:
	return "%d년 %d일"%[days/112,days%112] if days>=112 else "%d일"%days

func _jars()->void:
	btn(8,166,33,"←",KEY_LEFT)
	btn(44,166,33,"→",KEY_RIGHT)
	btn(82,166,92,"N  빈 독",KEY_N)
	btn(178,166,100,"F  익은 독",KEY_F)
	btn(282,166,103,"E  독 늘리기",KEY_E,mode=="order")
	txt(summary,389,182,240,12,PAPER,true)
	var o:Dictionary=pots.slots[jar]
	if mode=="order":
		_details("옹기집에 주문   ·   %d독 → %d독"%[pots.slots.size(),pots.slots.size()+qty],"한 독 240원   ·   주문액 %d원   ·   올해부터 몇 번이라도 주문할 수 있어요."%pots.price(qty),"빈 독마다 메주, 고추장, 당근주를 따로 담가요. 간장은 메주에서 갈라요.")
		_quantity("독")
	elif o.stage==0:
		var k:int=OPTIONS[choice]
		_details("%d번 빈 독   ·   %s %d독"%[jar+1,["메주", "고추장", "당근주"][choice],qty],"%s %d개 필요  /  보유 %d개     재료비 %d원     기력 %d     ·     %s"%[h.LABELS[k],qty*2,f.item_count(h.INGREDIENTS[k]),h.COST[k]*qty,5*qty,["14일 뒤 물 붓기","한 해 숙성","두 해 숙성"][choice]])
		_choices(["메주 → 장 가르기","고추장","당근주"])
		_quantity("독")
	else:
		var age:int=pots.age(f,jar)
		var left:int=maxi(pots.target(jar)-age,0)
		var detail:="%d번 %s   ·   %s 경과    "%[jar+1,pots.label(jar),_years(age)]
		if left:detail+="다음 작업까지 %d일"%left
		elif o.stage==3:detail+="지금 %d독을 거두면 %d원"%[qty,pots.potentials(f,jar,qty)]
		else:detail+="장 가를 때예요" if o.stage==2 else "소금물에 담글 때예요"
		var text:="누적 돌봄 %d/12   ·   한 철 한 번, 기력 3"%o.care
		var extra:="다음 단계가 되어도 그대로 두면 기다려요."
		if not left:text+="   ·   함께 작업할 수 있는 독 %d개"%pots.matched(f,jar).size()
		if o.stage==3:
			extra="최고 품질 %d년   ·   더 기다려도 상하지 않아요."%(h.PEAK[o.k]/112)
			if o.k==3:extra=h.family_hint(f,jar)
		_details(detail,text,"" if o.stage==2 and not left else extra)
		if not left:
			_quantity("독")
			if o.stage==2:_choices(["된장과 간장","간장만 남기기","된장만 남기기"])
		elif o.k==3 and h.seed_day:txt("씨간장  "+_years(f.day-h.seed_day)+"    덧장 %d회"%h.blends,20,295,274,12,TEAL)
		if o.k==3:btn(320,278,98,"D  덧장" if h.seed_day else "D  씨간장",KEY_D)
		else:btn(320,278,98,"C  독 닦기",KEY_C)

func _plots()->void:
	var farm:=tab==1
	var remote:=not farm and zone=="farm"
	var sowing:=field<0 or mode=="sow"
	btn(8,166,33,"←",KEY_LEFT)
	btn(44,166,33,"→",KEY_RIGHT)
	if farm:
		btn(82,166,88,"N  새로 심기",KEY_N,mode=="sow")
		btn(174,166,85,"E  개간",KEY_E,mode=="clear")
		btn(263,166,86,"G  녹비",KEY_G,mode=="green")
		txt("총 %d평    빈 밭 %d평    녹비 %d평"%[land.capacity*100,land.available()*100,land.cover_units*100],353,182,278,12,PAPER,true)
	else:
		if not remote:btn(82,166,112,"N  이곳에 심기",KEY_N,mode=="sow")
		if field>=0 and mode=="":btn(200,166,123,"G  위치 표시",KEY_G)
		txt("산양삼 %d곳    ·    %s"%[regions.size(),{"farm":"농장에서 기록 열람","backmountain":"마을 뒷산","range":"깊은 산"}[zone]],326,182,302,12,PAPER,true)
	if mode=="clear":
		_details("밭 개간   ·   %d평 → %d평"%[land.capacity*100,(land.capacity+qty)*100],"100평당 1,800원    ·    개간비 %d원    ·    한 번 개간한 땅은 계속 쓸 수 있어요."%land.price(qty),"봄 파종을 준비하세요. 수확 시기를 나누려면 봄마다 조금씩 심어 보세요.")
		_quantity("평")
		if land.capacity<100:btn(318,278,104,"T  만 평까지",KEY_T)
	elif mode=="green":
		_details("흙을 쉬게 하는 녹비   ·   %d평"%[qty*100],"28일 자란 뒤 모종을 심으면 처음부터 돌봄 +1    ·    %d원"%land.cover_price(qty),"호밀 %d평   ·   준비 완료 %d평   ·   다음 밭까지 %d일"%[land.cover_units*100,land.prepared(f)*100,land.cover_days(f)])
		_quantity("평")
	elif sowing:
		if remote:
			_details("산양삼을 찾아서","가을에 뒷산이나 깊은 산으로 가세요. 길에서 벗어나 F10을 누르면 발밑의 흙을 살필 수 있어요.","숲그늘과 물안개, 산바람이 드는 자리를 찾아보세요. 7년 뒤부터 캘 수 있어요.")
			return
		var title:="해가림 밭   ·   봄에 심어 4~6년" if farm else "산양삼   ·   가을에 심어 7~10년"
		var extra:="지금 심을 수 있는 밭 %d평   ·   녹비를 미리 심어 두면 돌봄이 올라요."%(land.plantable(f)*100)
		if not farm:
			title+="    (%d, %d)"%[pos.x,pos.y]
			extra=preview if preview else "%s    ·    이 자리의 출하가 +%d%%"%[land.habitat(zone,pos),land.premium(zone,pos)]
		_details(title,"씨앗·모종 %d원   ·   기력 %d   ·   %s"%[land.seed_price(zone,qty),land.sow_energy(zone,qty),"100평씩 면적을 정해요." if farm else "지금 서 있는 곳에 표식을 남겨요."],extra)
		_quantity("평" if farm else "무리")
	else:
		var row:Dictionary=land.fields[field]
		var k:=0 if farm else 1
		var age:int=land.age(f,field)
		var value:int=land.quote(f,field,qty)
		var title:="%d/%d   %s   ·   %s째    "%[regions.find(field)+1,regions.size(),"%d평"%(row.units*100) if farm else "%d무리"%row.units,_years(age)]
		if not farm:title+=("뒷산" if row.zone=="backmountain" else "깊은 산")+"  (%d, %d)"%[row.x,row.y]
		else:title+="%d년 차 봄 파종"%[(row.start-1)/112+1]
		var details:="지금 %d원    ·    수확 기력 %d"%[value,land.harvest_energy(row.zone,qty)] if value else "첫 수확까지 %d일"%(h.FIRST[k]-age)
		details+="    ·    돌봄 %d/12  (기력 %d)    ·    최고 품질 %d년"%[row.care,land.care_energy(field),h.PEAK[k]/112]
		var pt:=Vector2(row.x,row.y)
		var tip:="수확할 면적만 정하고 나머지는 계속 키울 수 있어요." if farm else "%s    ·    자리 +%d%%    ·    산에서 표식 가까이 가야 캐거나 돌볼 수 있어요."%[land.habitat(row.zone,pt),land.premium(row.zone,pt)]
		if farm and row.get("green",false):tip="녹비로 흙을 살린 밭이에요. 첫 돌봄이 더해졌어요."
		_details(title,details,tip)
		if land.near(field,zone,pos):
			if value:_quantity("평" if farm else "무리")
			btn(320,278,98,"C  돌보기",KEY_C)

func _pantry()->void:
	txt("곳간    ·    한 품목씩 장터에 맡기거나, 꺼내서 밥을 지어요.",16,184,585,14,PAPER)
	for i in 6:btn(12+i*103,201,99,h.NAMES[i]+"  "+str(h.pantry[i]),80000+i,i==item,26)
	txt("%s  %d묶음    ·    위탁 출하가 %d원    ·    누적 %d묶음"%[h.NAMES[item],h.pantry[item],h.values[item],h.count[item]],18,250,592,14,TEAL)
	txt("최장 "+_years(h.record[item])+"    ·    "+("씨간장 "+_years(f.day-h.seed_day)+"    덧장 %d회"%h.blends if h.seed_day else "간장을 3년 묵혀 씨간장으로 남길 수 있어요."),18,269,593,12,RUST)
	if item in [2,3,4]:btn(18,278,235,"B   "+["된장 시래깃국","간장 달걀밥","고추장 산채비빔밥"][item-2],KEY_B)

func _draw()->void:
	if not visible or f==null:return
	hit.clear()
	b(0,0,640,360,TEAL)
	art.paint(self,tab)
	b(0,0,640,32,TEAL)
	b(0,162,640,198,TEAL)
	for i in 4:
		btn(6+80*i,4,77,str(i+1)+"  "+TABS[i],KEY_1+i,tab==i)
	txt("%d년 %s %d일   기력 %d   %d원"%[(f.day-1)/112+1,["봄","여름","가을","겨울"][f._season_index()],f.season_day(),f.vitals.stamina,f.coins],331,21,235,12,PAPER,true)
	btn(571,4,62,"Esc 닫기",KEY_ESCAPE)
	b(7,194,626,119,PAPER)
	if tab==0:_jars()
	elif tab==3:_pantry()
	else:_plots()
	if not (tab==2 and zone=="farm" and field<0):
		btn(429,274,192,("Space  확정" if confirm==KEY_SPACE else "Space  "+_action()),KEY_SPACE,false,32,14)
	var message:=note
	if message=="":message="← →  고르기     ↑ ↓  수량     [  ]  열 단위     A  전부     Esc  뒤로" if tab!=3 else "← →  고르기    ·    P  선택 품목 전량 출하"
	txt(message,15,334,610,13,GOLD,true)
	var footer:="홈  ·  농장 북쪽 산에서도 F10을 눌러 보세요."
	if tab==0:
		footer="마을 옹기집에서 산 빈 독은 비운 뒤 다른 재료를 넣을 수 있어요."
		if pots.slots.size()>10:
			btn(7,89,21,"◀",KEY_PAGEUP)
			btn(611,89,21,"▶",KEY_PAGEDOWN)
			footer="장독대 %d / %d쪽   ·   PgUp PgDn 이동    ·    같은 단계의 독을 순서대로 작업해요."%[jar/10+1,(pots.slots.size()+9)/10]
		if pots.slots[jar].k==3:footer="간장은 C로 돌보고, D로 씨간장을 남기거나 덧장을 해요. 한 번에 한 독씩 이어요."
	elif tab==2:footer="내 삼밭은 농장에서도 기록을 볼 수 있어요. 돌봄과 수확은 현장에서만 가능해요."
	elif tab==1:footer="녹비 밭은 28일 뒤 파종할 수 있어요." if not land.cover_days(f) else "녹비가 자라는 중이에요. %d일 남았어요."%land.cover_days(f)
	txt(footer,12,352,616,11,Color("c1d7bf"),true)
