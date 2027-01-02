extends Control
## Self-contained, non-destructive crop input. The owner revalidates
## the plot and commits only when completed is emitted.
signal completed(points:int)
signal cancelled
const Backdrop=preload("res://scripts/crop_enterprise_art.gd")
const Bed=preload("res://scripts/crop_enterprise_row.gd")
const Hands=preload("res://scripts/crop_enterprise_hands.gd")
const PARCHMENT:=Color("fff7da")
const DARK:=Color("173831")
const AMBER:=Color("ffdd74")
const HINTS:={
	"sow":"씨앗이 노란 홈을 지날 때  Space  또는 클릭",
	"water":"Space  또는 마우스를 꾹 누르고 초록 칸에서 놓기",
	"harvest":"빛나는 화살표 방향으로 따기   ·   방향키 또는 클릭"
}
const VERBS:={"sow":"씨 뿌리기","water":"물 주기","harvest":"수확"}
const STOP:=Rect2(552,10,77,26)
const SKIP:=Rect2(453,10,92,26)
var hands:=Hands.new()
var _garden:=Backdrop.new()
var _bed:=Bed.new()
var _fx:=preload("res://scripts/outing_sounds.gd").new()
var _font:=SystemFont.new()
var _titles:={}
var _farm
var _id:=""
var _tier:=0
var _trial:=false

func _ready()->void:
	add_child(_fx)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter=TEXTURE_FILTER_NEAREST
	mouse_filter=MOUSE_FILTER_STOP
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	stop()

func start(farm,crop_id:String,mode:String,listen:bool,practice:=false,stage:=0)->void:
	_farm=farm
	_id=crop_id
	_trial=practice
	_tier=stage
	_bed.tier=stage
	_bed.outfit=farm.wardrobe.look() if "wardrobe" in farm else {}
	_fx.set_listening(listen)
	_bed.produce=Color(farm.CROPS[crop_id].color)
	hands.begin(mode,farm.day+posmod(crop_id.hash(),4))
	show()
	set_process(true)
	queue_redraw()

func stop()->void:
	_farm=null
	_fx.set_listening(false)
	hands.stop()
	hide()
	set_process(false)

func _finish(points:int)->void:
	stop()
	completed.emit(points)

func _cancel()->void:
	stop()
	cancelled.emit()

func _process(delta:float)->void:
	if _farm==null or not is_visible_in_tree():return
	hands.advance(delta)
	queue_redraw()
	if hands.done() and hands.feedback<=0:_finish(hands.score)

func _input(event:InputEvent)->void:
	if _farm==null or not is_visible_in_tree():return
	if not (event is InputEventKey or event is InputEventMouse):return
	get_viewport().set_input_as_handled()
	if hands.done():return
	var last:=hands.index
	if event is InputEventKey:
		if event.echo:return
		var k:int=event.physical_keycode if event.physical_keycode else event.keycode
		if k==KEY_ESCAPE and event.pressed:
			_cancel()
			return
		if k==KEY_Q and event.pressed and not _trial:
			_finish(0)
			return
		if k==KEY_SPACE:
			if event.pressed:hands.press("key")
			else:hands.release("key")
		elif event.pressed:
			var dir:=Hands.KEYS.find(k)
			if dir<0:dir=[KEY_A,KEY_W,KEY_D,KEY_S].find(k)
			hands.pick(dir)
	elif event is InputEventMouseButton:
		if event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
			_cancel()
			return
		if event.button_index!=MOUSE_BUTTON_LEFT:return
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		if not event.pressed:hands.release("mouse")
		elif STOP.has_point(p):
			_cancel()
			return
		elif not _trial and SKIP.has_point(p):
			_finish(0)
			return
		elif hands.mode=="harvest":
			for i in 4:
				if p.distance_to(Vector2(230+i*60,296))<=26:
					hands.pick(i)
					break
		else:hands.press("mouse")
	if hands.index!=last:
		_fx.play("hit" if hands.mode=="sow" else "splash" if hands.mode=="water" else "leaves")
		if hands.mark==2:_fx.play("skip")
	queue_redraw()

func _chip(rect:Rect2,caption:String,px:int,ink:=PARCHMENT,shade:=DARK)->void:
	if not _titles.has(shade):
		var skin:=StyleBoxFlat.new()
		skin.bg_color=shade
		skin.set_corner_radius_all(7)
		skin.shadow_color=Color("241e1935")
		skin.shadow_size=2
		skin.shadow_offset=Vector2(0,2)
		_titles[shade]=skin
	draw_style_box(_titles[shade],rect)
	draw_string(_font,Vector2(rect.position.x,rect.get_center().y+px*.36),caption,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,px,ink)

func _draw()->void:
	if _farm==null:return
	var m:=hands.mode
	_garden.paint(self,_farm,Vector2.ZERO,_tier,_id,0 if m=="sow" else .5 if m=="water" else 1,hands.elapsed,0,false,640./352.,true)
	_bed.draw_row(self,hands,_id,hands.elapsed)
	var title:String=("연습  " if _trial else "")+_farm.CROPS[_id].label+"  ·  "+VERBS[m]
	_chip(Rect2(11,10,167,26),title,12)
	if not _trial:_chip(SKIP,"Q   간단 작업",11)
	_chip(STOP,"Esc  취소",11)
	for i in hands.steps():
		var x:float=320+(i-(hands.steps()-1)*.5)*19
		draw_circle(Vector2(x,22),7,DARK)
		draw_circle(Vector2(x,22),4,AMBER if i<hands.index else Color("92b5a1"))
	if hands.feedback>0:
		var x:=hands.hole(hands.previous)
		var y:=122-13*(1-hands.feedback/.46)
		_chip(Rect2(x-30,y,60,25),["아쉽다","좋아","딱 맞아"][hands.mark],12,DARK,AMBER if hands.mark==2 else PARCHMENT)
	_chip(Rect2(161,323 if m=="harvest" else 290,318,29),HINTS[m],12)
