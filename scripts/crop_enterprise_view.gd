extends Control
## Display and input only. All quotes, including the confirmation step,
## are calculated by the same business that debits the farm.
signal closed
const Tech=preload("res://scripts/crop_enterprise.gd")
const Panorama=preload("res://scripts/crop_enterprise_art.gd")
const INK:=Color("193e38")
const FOREST:=Color("12312f")
const LEAF:=Color("267052")
const MINT:=Color("a5e4bc")
const GOLD:=Color("ffdb81")
const PAPER:=Color("fff6de")
const OAT:=Color("f1e3c4")
const EDGE:=Color("d4bf94")
const QUIET:=Color("655c4c")
const RUST:=Color("994126")
const EXIT:=Rect2(544,6,79,24)
const PREV:=Rect2(385,88,30,25)
const NEXT:=Rect2(587,88,30,25)
const ACTION:=Rect2(386,211,231,28)
const BAG:=Rect2(386,211,109,28)
const SHIP:=Rect2(502,211,115,28)
const BUILD:=Rect2(481,267,134,32)
const AUTO:=Rect2(265,89,96,23)
const ACCEPT:=Rect2(332,219,128,31)
const CANCEL:=Rect2(181,219,132,31)
const SHORT:=["텃밭","노지","하우스","유리온실","난방온실","스마트팜","AI 단지"]
const SEASONS:=["봄","여름","가을","겨울"]
var _farm
var _font:=SystemFont.new()
var _art:=Panorama.new()
var _skins:={}
var _hover:=Vector2(-20,-20)
var _clock:=0.0
var _work:=0.0
var _pick:=""
var _row:Dictionary={}
var _choices:Array=[]
var _preview:=-1
var _confirm:=""
var _quote:=[]
var _notice:=""
var _notice_time:=0.0

func _ready()->void:
	hide()
	set_process(false)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events=false
	texture_filter=TEXTURE_FILTER_NEAREST
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	_font.allow_system_fallback=true

func open_view(farm)->bool:
	if farm==null or not "enterprise" in farm:return false
	_farm=farm
	_clock=0
	_work=0
	_notice=""
	_notice_time=0
	_hover=Vector2(-20,-20)
	_confirm=""
	_quote=[]
	_preview=-1
	_pick=""
	_refresh()
	show()
	set_process(true)
	return true

func close_view()->void:
	if _farm==null:return
	_farm=null
	_preview=-1
	_confirm=""
	_quote=[]
	_row={}
	_choices=[]
	hide()
	set_process(false)
	closed.emit()

func _process(delta:float)->void:
	if not is_visible_in_tree() or _farm==null:return
	_clock+=delta
	_work=maxf(0,_work-delta)
	_notice_time=maxf(0,_notice_time-delta)
	queue_redraw()

func _refresh()->void:
	_choices=_farm.enterprise.choices(_farm)
	if _pick not in _choices:_pick=_choices[0] if not _choices.is_empty() else ""
	_row=_farm.enterprise.info(_farm,_pick)
	queue_redraw()

func _notify(text:String)->void:
	_notice=text
	_notice_time=5.5
	queue_redraw()

func _browse(i:int)->void:
	if i<0 or i>=Tech.NAMES.size():return
	_preview=-1 if i==_row.tier else i
	_notice_time=0
	_work=0
	queue_redraw()

func _cycle(step:int)->void:
	if _preview>=0:
		_browse(posmod(_preview+step,Tech.NAMES.size()))
		return
	if _row.planted:
		_notify("심어 둔 작물을 거둔 뒤 다음 작물을 고를 수 있어요.")
		return
	if _choices.size()<2:
		_notify("지금 이 시설에서 기를 수 있는 작물은 한 종류예요.")
		return
	_pick=_choices[posmod(_choices.find(_pick)+step,_choices.size())]
	_notice_time=0
	_refresh()

func _stamp()->Array:
	return [_farm.day,_farm.coins,_farm.vitals.stamina,_row.tier,_row.crop,_row.cost,_row.energy,
		_row.sale,_row.cycles,_row.planted,_row.ready,_row.care,_row.next_price,_row.auto]

func _offer(kind:String)->void:
	if _preview>=0:
		_browse(_row.tier)
		return
	if _confirm!="":return
	if _row.tier==0 and kind=="act":
		_cycle(1)
		return
	var before:=_stamp()
	_refresh()
	if before!=_stamp():
		_notify("밭이나 시세가 달라졌어요. 바뀐 금액을 확인해 주세요.")
		return
	if kind=="auto":
		if _row.tier<5:
			_notify("스마트팜부터 자동 수확을 켤 수 있어요.")
			return
		_notify(_farm.enterprise.toggle(_farm))
		_refresh()
		return
	if kind=="upgrade":
		if _row.tier==Tech.NAMES.size()-1:
			_notify("가장 큰 농장까지 키웠어요.")
			return
		if _row.upgrade_reason!="":
			_notify(_row.upgrade_reason)
			return
	else:
		if kind=="ship" and not _row.ready:
			_notify("수확할 때 바로 출하할 수 있어요.")
			return
		if _row.reason!="":
			_notify(_row.reason)
			return
		if kind=="act" and _row.planted:
			_commit(kind)
			return
	_quote=_stamp()
	_confirm=kind
	queue_redraw()

func _accept()->void:
	if _confirm=="":return
	var kind:=_confirm
	_confirm=""
	_refresh()
	if _quote!=_stamp():
		_notify("거래 조건이 바뀌어 취소했어요. 새 견적을 확인해 주세요.")
		return
	_commit(kind)

func _commit(kind:String)->void:
	var enterprise=_farm.enterprise
	var before:=_stamp()
	_art.activity="build" if kind=="upgrade" else "harvest" if _row.ready else "water" if _row.planted else "sow"
	_art.produce=Color(_farm.CROPS[_row.crop].color)
	var answer:String=enterprise.upgrade(_farm) if kind=="upgrade" else enterprise.act(_farm,_pick,kind=="ship")
	_pick=""
	_refresh()
	if _stamp()!=before:_work=1
	_notify(answer)

func _back()->void:
	if _confirm!="":
		_confirm=""
		_quote=[]
		_notify("취소했어요. 농장은 그대로예요.")
	elif _preview>=0:_browse(_row.tier)
	else:close_view()

func _tab(i:int)->Rect2:
	return Rect2(16+i*87,41,85,33)

func _key(key:int)->void:
	if key==KEY_ESCAPE:
		_back()
		return
	if _confirm!="":
		if key in [KEY_ENTER,KEY_KP_ENTER]:_accept()
		return
	if key>=KEY_1 and key<=KEY_7:
		_browse(key-KEY_1)
		return
	match key:
		KEY_LEFT,KEY_A:_cycle(-1)
		KEY_RIGHT,KEY_D:_cycle(1)
		KEY_TAB:_browse(posmod((_row.tier if _preview<0 else _preview)+1,7))
		KEY_HOME:_browse(_row.tier)
		KEY_SPACE,KEY_ENTER,KEY_KP_ENTER:_offer("act")
		KEY_U:_offer("upgrade")
		KEY_F:_offer("ship")
		KEY_R:_offer("auto")

func _click(p:Vector2)->void:
	if _confirm!="":
		if ACCEPT.has_point(p):_accept()
		elif CANCEL.has_point(p):_back()
		return
	if EXIT.has_point(p):
		close_view()
		return
	for i in Tech.NAMES.size():
		if _tab(i).has_point(p):
			_browse(i)
			return
	if PREV.has_point(p):_cycle(-1)
	elif NEXT.has_point(p):_cycle(1)
	elif ACTION.has_point(p):
		_offer("ship" if _row.ready and SHIP.has_point(p) else "act")
	elif BUILD.has_point(p):_offer("upgrade")
	elif AUTO.has_point(p) and _row.tier>=5 and _preview<0:_offer("auto")

func _input(event:InputEvent)->void:
	if not is_visible_in_tree() or _farm==null:return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.echo:_key(event.physical_keycode if event.physical_keycode else event.keycode)
	elif event is InputEventMouse:
		_hover=get_global_transform_with_canvas().affine_inverse()*event.position
		get_viewport().set_input_as_handled()
		if event is InputEventMouseButton and event.pressed and not event.double_click:
			match event.button_index:
				MOUSE_BUTTON_LEFT:_click(_hover)
				MOUSE_BUTTON_RIGHT:_back()
				MOUSE_BUTTON_WHEEL_UP:if _confirm=="":_cycle(-1)
				MOUSE_BUTTON_WHEEL_DOWN:if _confirm=="":_cycle(1)

func _box(rect:Rect2,fill:Color,edge:Color,radius:=5)->void:
	var key:=[fill,edge,radius]
	if not _skins.has(key):
		var skin:=StyleBoxFlat.new()
		skin.bg_color=fill
		skin.border_color=edge
		skin.set_border_width_all(1)
		skin.set_corner_radius_all(radius)
		_skins[key]=skin
	draw_style_box(_skins[key],rect)

func _text(txt:String,x:int,y:int,w:int,px:int,col:Color,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	while px>9 and _font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
	draw_string(_font,Vector2(x,y),txt,align,w,px,col)

func _button(rect:Rect2,caption:String,highlight:=false,locked:=false)->void:
	var fill:=OAT if locked else LEAF if highlight else INK
	var edge:=EDGE if locked else LEAF if highlight else INK
	if rect.has_point(_hover):
		fill=fill.lightened(.14)
		edge=RUST if locked else GOLD
	_box(rect,fill,edge)
	_text(caption,int(rect.position.x)+3,int(rect.get_center().y)+4,int(rect.size.x)-6,11,QUIET if locked else PAPER,HORIZONTAL_ALIGNMENT_CENTER)

func _num(n:int)->String:
	var out:=str(absi(n))
	var sep:=out.length()-3
	while sep>0:
		out=out.insert(sep,",")
		sep-=3
	return ("-" if n<0 else "")+out

func _year(i:int)->String:
	return "10~12년 차" if i==6 else "%d년 차"%Tech.YEARS[i]

func _draw()->void:
	if _farm==null or _row.is_empty():return
	draw_rect(Rect2(0,0,640,360),FOREST)
	_box(Rect2(8,35,624,285),OAT,EDGE,8)
	_header()
	var tier:int=_preview if _preview>=0 else _row.tier
	var g:=1.0
	if _preview<0 and _row.tier!=0:
		g=0 if not _row.planted else clampf(.12+.88*(1.0-float(_row.remaining)/maxi(1,_row.days)),.12,1)
	_box(Rect2(14,80,356,168),INK,INK,3)
	var id:String=_row.crop
	if _preview>=0:
		var options:=Tech._list(_preview,_farm.day)
		if id not in options:id=options[0]
	_art.paint(self,_farm,Vector2(16,82),tier,id,g,_clock,_work,_row.auto or _preview>=5)
	_box(Rect2(22,89,113,23),INK,INK)
	var status:String="시설 미리보기" if _preview>=0 else "텃밭 예시" if tier==0 else "파종 전" if not _row.planted else "수확 가능" if _row.ready else "수확까지 %d일"%_row.remaining
	_text(status,24,105,109,11,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	if _preview<0 and _row.planted:
		var ratio:=clampf(1.0-float(_row.remaining)/maxi(1,_row.days),0,1)
		draw_rect(Rect2(30,108,97,2),Color("3e6254"))
		draw_rect(Rect2(30,108,97*ratio,2),GOLD)
	if _preview<0 and tier>=5:_button(AUTO,"R  자동 수확 "+("켬" if _row.auto else "끔"),_row.auto)
	_box(Rect2(377,81,247,166),PAPER,EDGE)
	if _preview>=0:_future(tier)
	else:_ledger()
	_progress()
	_footer()
	if _confirm!="":_dialog()

func _header()->void:
	_text("산자락 농장",17,24,103,16,PAPER)
	var date:="%d년 차  %s %d일"%[1+int((_farm.day-1)/_farm.DAYS_PER_YEAR),SEASONS[_farm._season_index()],_farm.season_day()]
	_text(date,127,23,125,12,MINT)
	_text("기력  "+str(_farm.vitals.stamina),260,23,93,12,PAPER,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_circle(Vector2(380,18),6,GOLD)
	draw_circle(Vector2(380,18),3,Color("d39b3d"))
	_text(_num(_farm.coins)+"원",392,23,138,13,GOLD)
	_button(EXIT,"Esc   닫기")
	for i in Tech.NAMES.size():
		var tab:=_tab(i)
		var current:bool=i==_row.tier
		var selecting:bool=i==_preview
		var fill:=LEAF if current else GOLD if selecting else Color("deecce") if i<_row.tier else PAPER
		var ink:=PAPER if current else INK
		_box(tab,fill,RUST if tab.has_point(_hover) or selecting else LEAF if current else EDGE,4)
		_text("%d  %s"%[i+1,SHORT[i]],int(tab.position.x)+1,55,83,11,ink,HORIZONTAL_ALIGNMENT_CENTER)
		_text("지금" if current else "미리보기" if selecting else _year(i),int(tab.position.x)+2,69,81,9,GOLD if current else QUIET,HORIZONTAL_ALIGNMENT_CENTER)

func _ledger()->void:
	var s:=_row
	var can_choose:bool=not s.planted and _choices.size()>1
	_button(PREV,"<",false,not can_choose)
	_button(NEXT,">",false,not can_choose)
	_art.badge(self,s.crop)
	_text(s.label+"   "+str(s.size)+"포기",441,105,143,14,INK,HORIZONTAL_ALIGNMENT_CENTER)
	if s.tier==0:
		_text("작은 텃밭에서 출발해요",389,136,224,13,LEAF)
		_text("집 앞에서 한 포기씩 심고 물을 주세요.",389,158,224,11,INK)
		_text("지금은 작물별 수확 모습을 볼 수 있어요.",389,177,224,11,INK)
		_text("2년 차부터 내 땅에 한꺼번에 심어요.",389,197,224,11,RUST)
		_button(ACTION,"Space   다음 작물 보기",true,_choices.size()<2)
		return
	_text("재배 %d일  ·  돌봄 %d/2  ·  기력 %d  ·  작업 %d분"%[s.days,s.care,s.energy,s.minutes],385,129,232,10,QUIET,HORIZONTAL_ALIGNMENT_CENTER)
	draw_rect(Rect2(386,135,231,1),EDGE)
	_line("파종비와 운영비",_num(s.cost)+"원",151)
	_line(("수확량" if s.ready else "예상 수확")+"  %d개"%s["yield"],"납품 "+_num(s.sale)+"원",169)
	_line("오늘 시세로 본 차익",_num(s.profit)+"원",187,LEAF if s.profit>=0 else RUST)
	var risk:="시세의 %d%%에 납품  ·  수확일 가격 변동 가능"%Tech.SHIP_PERCENT[s.tier]
	if s.ready:risk="바로 출하하면 오늘 시세의 %d%%를 받아요."%Tech.SHIP_PERCENT[s.tier]
	elif s.planted and s.care<2:risk="돌봄을 채우면 최대 %d개까지 수확해요."%s.max_yield
	elif s.heating>0:risk="운영비에 난방비 %s원이 포함돼요."%_num(s.heating)
	_text(risk,386,202,231,10,RUST if s.profit<0 else QUIET,HORIZONTAL_ALIGNMENT_CENTER)
	if s.ready:
		_button(BAG,"Space   가방",true,s.reason!="")
		_button(SHIP,"F   바로 출하",false,s.reason!="")
	else:_button(ACTION,"Space   "+s.action,true,s.reason!="")

func _line(label:String,value:String,y:int,col:=INK)->void:
	_text(label,388,y,109,11,QUIET)
	_text(value,498,y,116,12,col,HORIZONTAL_ALIGNMENT_RIGHT)

func _future(i:int)->void:
	_button(PREV,"<")
	_button(NEXT,">")
	_text(Tech.NAMES[i],417,105,168,14,INK,HORIZONTAL_ALIGNMENT_CENTER)
	_line("시설 도입 시기",_year(i),133)
	_line("재배 규모","%d포기"%Tech.SIZE[i],154)
	_line("기본 도입비",_num(Tech.PRICE[i])+"원",175)
	_line("필요 누적 수확","%d회"%Tech.CUTS[i],196)
	_button(ACTION,"Space   내 농장으로",true)

func _progress()->void:
	_box(Rect2(15,254,609,59),PAPER,EDGE)
	var s:=_row
	if _preview>=0:
		_text(Tech.NAMES[_preview],26,275,160,14,INK)
		_text("둘러보는 중  ·  실제 시설은 바뀌지 않아요",170,275,302,10,RUST)
		_text(Tech.FEATURES[_preview],26,299,442,12,LEAF)
		_button(BUILD,"Esc  돌아가기")
		return
	if s.tier==6:
		_text("AI 대단지    ·    누적 수확 %d회"%s.cycles,26,276,442,13,INK)
		_text(s.advice,26,299,442,12,LEAF)
		_text("최종 시설",490,289,116,14,LEAF,HORIZONTAL_ALIGNMENT_CENTER)
		return
	_text("다음  "+s.next_name,25,275,182,13,INK)
	var cuts:int=Tech.CUTS[s.tier+1]
	if cuts>0:
		var portion:=clampf(float(s.cycles)/cuts,0,1)
		draw_rect(Rect2(200,269,117,5),EDGE)
		draw_rect(Rect2(200,269,117*portion,5),LEAF)
		_text("누적 수확  %d / %d회"%[s.cycles,cuts],322,275,142,11,QUIET,HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		_text("구입 후  %d포기 재배"%Tech.SIZE[1],223,275,241,11,QUIET,HORIZONTAL_ALIGNMENT_RIGHT)
	_text("%d년 차부터  ·  %s원   ·   %s"%[s.next_year,_num(s.next_price),Tech.FEATURES[s.tier+1]],25,298,441,11,INK)
	_button(BUILD,"U   "+("땅 사기" if s.tier==0 else "시설 확장"),true,s.upgrade_reason!="")

func _footer()->void:
	var main:String
	if _notice_time>0:main=_notice
	elif _preview>=0:main="시설을 차례로 살펴보세요.   1 ~ 7 선택   ·   ← → 이동   ·   Esc 돌아가기"
	elif _row.tier==0:main="1 ~ 7  시설 둘러보기    ·    ← →  작물 바꾸기    ·    U  땅 사기"
	elif _row.reason!="":main=_row.reason
	elif _row.planted:main=_row.feature+"     ·     1 ~ 7 시설 미리보기"
	else:main=_row.feature+"     ·     ← → 작물 고르기    ·    1 ~ 7 시설 미리보기"
	_text(main,15,344,610,12,GOLD if _notice_time>0 else PAPER,HORIZONTAL_ALIGNMENT_CENTER)

# A precautionary sowing budget. It is shown on the quote only, never charged.
func _reserve_tip()->String:
	if _confirm!="upgrade" or _row.tier>=Tech.SIZE.size()-1:return ""
	var reserve:int=400*Tech.SIZE[_row.tier+1]
	if _farm.coins-_row.next_price>=reserve:return ""
	return "다음 파종을 위해 약 %s원을 남겨 두면 좋아요."%_num(reserve)

func _dialog()->void:
	draw_rect(Rect2(0,0,640,360),Color("0b2022b8"))
	_box(Rect2(151,75,338,206),PAPER,GOLD,10)
	var s:=_row
	var title:String
	var desc:String
	var price:int
	if _confirm=="upgrade":
		title=s.next_name+"  도입"
		desc=Tech.FEATURES[s.tier+1]
		price=-s.next_price
	elif _confirm=="ship":
		title="%s %d개 바로 출하"%[s.label,s["yield"]]
		desc="가방에 담지 않고 오늘 시세로 모두 팔아요."
		price=s.sale
	else:
		title="%s %d포기 심기"%[s.label,s.size]
		desc="씨앗 %s원  ·  운영비 %s원  ·  기력 %d"%[_num(s.seed_cost),_num(s.running_cost),s.energy]
		price=-s.cost
	_text(title,170,105,300,17,INK,HORIZONTAL_ALIGNMENT_CENTER)
	_text(desc,170,128,300,11,QUIET,HORIZONTAL_ALIGNMENT_CENTER)
	_text(("+" if price>0 else "")+_num(price)+"원",170,156,300,16,LEAF if price>=0 else RUST,HORIZONTAL_ALIGNMENT_CENTER)
	_text("거래 후 잔액  "+_num(_farm.coins+price)+"원",170,178,300,12,INK,HORIZONTAL_ALIGNMENT_CENTER)
	var info:=""
	var warn:=false
	if _confirm=="upgrade":
		info=_reserve_tip()
		warn=info!=""
		if not warn:info="%d포기까지 재배할 수 있어요."%Tech.SIZE[s.tier+1]
	elif _confirm=="act":
		info="%d분 작업   ·   수확까지 %d일"%[s.minutes,s.days]
		if s.heating>0:info+="   ·   난방비 %s원 포함"%_num(s.heating)
	else:
		info="기력 %d   ·   %d분 작업   ·   산지 납품가 %d%%"%[s.energy,s.minutes,Tech.SHIP_PERCENT[s.tier]]
	_text(info,165,202,310,11,RUST if warn else QUIET,HORIZONTAL_ALIGNMENT_CENTER)
	_button(CANCEL,"Esc    취소")
	_button(ACCEPT,"Enter    확정",true)
