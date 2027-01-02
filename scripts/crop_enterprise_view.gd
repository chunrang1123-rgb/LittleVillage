extends Control
## Display and input only. All quotes, including the confirmation step,
## are calculated by the same business that debits the farm.
signal closed
const Tech=preload("res://scripts/crop_enterprise.gd")
const Panorama=preload("res://scripts/crop_enterprise_art.gd")
const INK:=Color("193e38")
const FOREST:=Color("12312f")
const LEAF:=Color("267052")
const GOLD:=Color("ffdb81")
const PAPER:=Color("fff6de")
const OAT:=Color("f1e3c4")
const EDGE:=Color("d4bf94")
const QUIET:=Color("655c4c")
const RUST:=Color("994126")
const EXIT:=Rect2(560,9,69,26)
const PREV:=Rect2(90,310,30,28)
const NEXT:=Rect2(299,310,30,28)
const ACTION:=Rect2(358,309,187,30)
const BAG:=Rect2(358,309,91,30)
const SHIP:=Rect2(454,309,91,30)
const BUILD:=Rect2(465,9,88,26)
const AUTO:=Rect2(357,9,101,26)
const ACCEPT:=Rect2(330,205,130,31)
const CANCEL:=Rect2(180,205,130,31)
var _task:=preload("res://scripts/crop_enterprise_task.gd").new()
var _hands=_task.hands
var _intent:=""
var _practice:=0
var _points:=0
var _listen:=true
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
var _confirm:=""
var _quote:=[]
var _notice:=""
var _notice_time:=0.0

func _ready()->void:
	add_child(_task)
	_task.completed.connect(_worked)
	_task.cancelled.connect(_abort)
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
	_listen=get_parent().listening if "listening" in get_parent() else true
	_clock=0
	_work=0
	_notice=""
	_notice_time=0
	_hover=Vector2(-20,-20)
	_confirm=""
	_quote=[]
	_intent=""
	_task.stop()
	_pick=""
	_refresh()
	show()
	set_process(true)
	return true

func close_view()->void:
	if _farm==null:return
	_farm=null
	_intent=""
	_task.stop()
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
	_notice_time=3.7
	queue_redraw()

func _cycle(step:int)->void:
	if _row.planted:return
	if _choices.size()<2:return
	_pick=_choices[posmod(_choices.find(_pick)+step,_choices.size())]
	_notice_time=0
	_refresh()

func _stamp()->Array:
	return [_farm.enterprise.touch,_farm.minute_of_day,_farm.day,_farm.coins,_farm.vitals.stamina,_row.tier,_row.crop,_row.cost,_row.energy,
		_row.sale,_row.cycles,_row.planted,_row.ready,_row.care,_row.next_price,_row.auto]

func _offer(kind:String)->void:
	if _confirm!="" or _task.visible:return
	var before:=_stamp()
	_refresh()
	if before!=_stamp():
		_notify("밭이나 시세가 달라졌어요. 다시 확인해 주세요.")
		return
	_notice_time=0
	if _row.tier==0 and kind=="act":
		_practice=0
		_points=0
		_begin("practice")
		return
	if kind=="auto":
		_notify(_farm.enterprise.toggle(_farm))
		_refresh()
		return
	if kind=="upgrade":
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
	_quote=_stamp()
	if kind=="act" and _row.planted:
		_begin(kind)
		return
	_confirm=kind
	queue_redraw()

func _accept()->void:
	if _confirm=="":return
	var kind:=_confirm
	_confirm=""
	_refresh()
	if _quote!=_stamp():
		_notify("거래 조건이 바뀌었어요. 다시 확인해 주세요.")
	elif kind=="upgrade":_commit(kind)
	else:_begin(kind)

func _begin(kind:String)->void:
	_intent=kind
	var mode:String=["sow","water","harvest"][_practice] if kind=="practice" else "harvest" if _row.ready else "water" if _row.planted else "sow"
	_task.start(_farm,_pick,mode,_listen,kind=="practice",_row.tier)
	queue_redraw()

func _worked(points:int)->void:
	if _farm==null:return
	var kind:=_intent
	_intent=""
	if kind=="practice":
		_points+=points*(2 if _practice==1 else 1)
		_practice+=1
		if _practice<3:_begin("practice")
		else:_notify("연습을 마쳤어요.  "+Tech.GRADES[Tech.quality(_points)]+" "+_row.label+"  ·  연습은 비용과 보상이 없어요.")
		return
	_refresh()
	if _quote!=_stamp():
		_notify("밭이나 시세가 달라져 작업을 취소했어요.")
		return
	_commit(kind,points)

func _abort()->void:
	_intent=""
	_quote=[]
	_notify("농장은 그대로예요.")

func _commit(kind:String,points:=0)->void:
	var enterprise=_farm.enterprise
	var before:=_stamp()
	_art.activity="build" if kind=="upgrade" else "harvest" if _row.ready else "water" if _row.planted else "sow"
	_art.produce=Color(_farm.CROPS[_row.crop].color)
	var answer:String=enterprise.upgrade(_farm) if kind=="upgrade" else enterprise.act(_farm,_pick,kind=="ship",points)
	_refresh()
	if _stamp()!=before:_work=1
	_notify(answer)

func _back()->void:
	if _confirm!="":
		_confirm=""
		_abort()
	else:close_view()

func _key(key:int)->void:
	if key==KEY_ESCAPE:
		_back()
		return
	if _confirm!="":
		if key in [KEY_ENTER,KEY_KP_ENTER]:_accept()
		return
	match key:
		KEY_LEFT,KEY_A:_cycle(-1)
		KEY_RIGHT,KEY_D:_cycle(1)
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
	if PREV.has_point(p):_cycle(-1)
	elif NEXT.has_point(p):_cycle(1)
	elif _row.ready and SHIP.has_point(p):_offer("ship")
	elif BAG.has_point(p) or (not _row.ready and ACTION.has_point(p)):_offer("act")
	elif BUILD.has_point(p) and _row.tier<Tech.LAST:_offer("upgrade")
	elif AUTO.has_point(p) and _row.tier>=5:_offer("auto")

func _input(event:InputEvent)->void:
	if not is_visible_in_tree() or _farm==null or _task.visible:return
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

# One continuous view of the crop with a single low action card.
# Budget, time and fees are disclosed only when they require a decision.
func _draw()->void:
	if _farm==null or _row.is_empty() or _task.visible:return
	var s:=_row
	var growth:=1.0 if s.tier==0 else 0. if not s.planted else clampf(.12+.88*(1.0-float(s.remaining)/maxi(1,s.days)),.12,1)
	_art.paint(self,_farm,Vector2.ZERO,s.tier,s.crop,growth,_clock,_work,s.auto,640./352.)
	if s.tier<2:
		# Continue the earth path underneath the control so plants stay unobscured.
		draw_rect(Rect2(0,298,640,62),Color("dbb374") if _farm._season_index()!=3 else Color("dae1d8"))
		for i in 120:
			var x:=(i*117)%638
			draw_rect(Rect2(x,299+i*31%60,3+i%6,2),Color("8656394d") if i%2 else Color("f7e4b179"))
		for x in [5,25,51,579,605,630]:
			for j in 5:
				var y:=339+j*3
				draw_line(Vector2(x,y),Vector2(x+j*4-9,y-8+x%5),Color("657b3b") if j%2 else Color("9aab45"),3)
			draw_circle(Vector2(x+2,338),3,Color("fff2be"))
	var name_label:String=s.name if s.tier>0 else "산자락 분양지"
	_box(Rect2(11,9,151,26),INK,INK,6)
	_text(name_label+"   ·   "+["봄","여름","가을","겨울"][_farm._season_index()]+" "+str(_farm.season_day())+"일",13,26,147,12,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
	if s.tier<Tech.LAST:_button(BUILD,"U  땅 사기" if s.tier==0 else "U  시설 확장")
	if s.tier>=5:_button(AUTO,"R  자동 수확 "+("켬" if s.auto else "끔"),s.auto)
	_button(EXIT,"Esc  닫기")
	_box(Rect2(80,299,476,50),PAPER,EDGE,10)
	if not s.planted:
		_button(PREV,"<")
		_button(NEXT,">")
	_text(s.label+("  "+str(s.size)+"포기" if s.tier else ""),120,321,179,15,INK,HORIZONTAL_ALIGNMENT_CENTER)
	var line:String="연습용 밭" if s.tier==0 else "수확 가능" if s.ready else "수확까지 %d일"%s.remaining if s.planted else "재배 %d일"%s.days
	if s.planted and _farm.enterprise.touch>0:line+="   ·   정성 "+("●" if _farm.enterprise.touch<27 else "●●" if _farm.enterprise.touch<49 else "●●●")
	_text(line,121,338,177,11,LEAF,HORIZONTAL_ALIGNMENT_CENTER)
	draw_rect(Rect2(341,310,1,28),EDGE)
	if s.ready:
		_button(BAG,"Space  담기",true,s.reason!="")
		_button(SHIP,"F  출하",false,s.reason!="")
	else:
		_button(ACTION,"Space   "+s.action,true,s.reason!="" and s.tier>0)
	if _notice_time>0:
		var w:=clampf(_font.get_string_size(_notice,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+32,116,598)
		_box(Rect2((640-w)*.5,45,w,29),FOREST,INK,7)
		_text(_notice,20,64,600,12,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	if _confirm!="":_dialog()

func _reserve_tip()->String:
	if _confirm!="upgrade" or _row.tier>=Tech.LAST:return ""
	if _farm.coins-_row.next_price>=Tech.SIZE[_row.tier+1]*400:return ""
	return "땅값 외에 파종비도 남겨 두세요." if _row.tier==0 else "공사 뒤에 쓸 파종비를 남겨 두세요."

func _dialog()->void:
	draw_rect(Rect2(0,0,640,360),Color("0b2022a5"))
	_box(Rect2(157,86,326,168),PAPER,GOLD,10)
	var s:=_row
	var title:String
	var desc:String
	var price:String
	if _confirm=="upgrade":
		title=s.next_name+"  "+("매입" if s.tier==0 else "증설")
		desc=Tech.FEATURES[s.tier+1]
		if s.tier+1>=2:desc+="  ·  품질 상승 확률 %d%%"%Tech.GRADE_CHANCE[s.tier+1]
		price=_num(s.next_price)+"원"
	elif _confirm=="ship":
		title=s.label+"  산지 출하"
		desc="수확 후 등급에 따라 정산해요."
		price="오늘 시세  한 개 "+_num(s.unit)+"원   ·   납품률 "+str(Tech.SHIP_PERCENT[s.tier])+"%"
	else:
		title="%s %d포기 심기"%[s.label,s.size]
		if s.tier>=2:title+="   ·   품질 상승 확률 %d%%"%Tech.GRADE_CHANCE[s.tier]
		desc="씨앗 %s원   ·   운영비 %s원"%[_num(s.seed_cost),_num(s.running_cost)]
		if s.heating>0:desc+="  (난방 포함)"
		price=_num(s.cost)+"원"
		if s.tier==Tech.LAST:
			price+="   ·   생육등 하루 "+_num(Tech.LAMP_DAY)+"원 별도"
	_text(title,169,115,302,17,INK,HORIZONTAL_ALIGNMENT_CENTER)
	_text(desc,169,135,302,11,QUIET,HORIZONTAL_ALIGNMENT_CENTER)
	_text(price,169,160,302,15,LEAF,HORIZONTAL_ALIGNMENT_CENTER)
	var warn:=_reserve_tip()
	if warn!="":_text(warn,165,183,310,11,RUST,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var detail:String="보유 "+_num(_farm.coins)+"원"
		if _confirm!="upgrade":detail+="   ·   기력 %d   ·   %d분"%[s.energy,s.minutes]
		_text(detail,165,183,310,11,QUIET,HORIZONTAL_ALIGNMENT_CENTER)
	_button(CANCEL,"Esc    취소")
	_button(ACCEPT,"Enter    확정",true)
