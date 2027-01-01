extends Control
signal chosen(id: String)
signal adopted
const FriendArt=preload("res://scripts/companion_art.gd")
const Friend=preload("res://scripts/field_companion.gd")
const ADOPT:=Rect2(192,302,256,38)
var choosing_friend:=false
signal changed(message: String)
signal closed
const Art = preload("res://scripts/guardian_art.gd")
const Atlas = preload("res://scripts/minhwa_art.gd")
const Pet = preload("res://scripts/guardian_pet.gd")
const Career = preload("res://scripts/career.gd")
const PRACTICE := {"cheongryong":"water","baekho":"hunt","jujak":"ranch","hyeonmu":"farm"}
const COLORS := [Color("#87d9cb"),Color("#e3e8e4"),Color("#ffac77"),Color("#acc89f")]
var farm
var portraits: Texture2D
var initial := false
var index := 0
var phase := 0.0
var heading: Label
var subline: Label
var status: Label
var info: Array[Label] = []
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	if ResourceLoader.exists("res://assets/minhwa_guardians.webp"): portraits = load("res://assets/minhwa_guardians.webp")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	heading = _label(Vector2(39,20),Vector2(560,29),22,Color("#fff1c5"))
	subline = _label(Vector2(41,54),Vector2(560,28),12,Color("#bacfc4"))
	for i in range(4):
		var l := _label(Vector2(45+i*142,171),Vector2(125,65),12,COLORS[i])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.append(l)
	status = _label(Vector2(42,246),Vector2(556,45),12,Color("#fff3d6"))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hide()
	set_process(false)
func _label(at: Vector2,bounds: Vector2,sz: int,tint: Color) -> Label:
	var l := Label.new()
	l.position = at
	l.size = bounds
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",tint)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l
func open_view(state, focus_index := 0) -> void:
	if not state.guardians.available(state.day): return
	farm = state
	choosing_friend=false
	for item in info:item.show()
	status.show()
	heading.show()
	subline.show()
	initial = farm.guardians.starter.is_empty()
	index = clampi(focus_index,0,3) if initial else maxi(0,Pet.IDS.find(farm.guardians.active))
	heading.text = "두 번째 봄에 찾아온 손님" if initial else "나의 사방신"
	subline.text = "1~4로 아기 사방신을 골라요. 다른 셋도 수호석에서 만날 수 있어요." if initial else "매일 돌보고 함께 일하면 성장해요. 가호를 선택하면 멀리서도 힘을 보태 줘요."
	show()
	set_process(true)
	_refresh()
func _select(i: int) -> void:
	index = posmod(i,4)
	_refresh()
func _refresh() -> void:
	for i in range(4):
		var id: String = Pet.IDS[i]
		var owned: bool = farm.guardians.has_pet(id)
		if initial:
			var skill: String = PRACTICE[id]
			var path_name: String = Career.TITLES[Career.IDS.find(skill)]
			info[i].text = "%d   아기 %s\n%s 가호\n내 %s %d단계" % [i+1,Pet.SPECS[id].name,Pet.SPECS[id].role,path_name,farm.career.rank(skill)]
		else:
			var action := "가호 적용" if farm.guardians.active == id else ("가호 선택" if owned else "수호석 찾기")
			info[i].text = "%s · %s\n%s\n%s" % [Pet.SPECS[id].name,farm.guardians.stage_name(id),Pet.SPECS[id].role,action]
	var id: String = Pet.IDS[index]
	if initial:
		status.text = "%s\n아기 때의 가호  ·  %s" % [Pet.SPECS[id].description,farm.guardians.ability_text(id)]
	elif farm.guardians.has_pet(id):
		status.text = "%s · %s\n%s" % [Pet.SPECS[id].name, "성체" if farm.guardians.next_xp(id)==0 else "경험 %d / %d" % [farm.guardians.xp(id),farm.guardians.next_xp(id)],farm.guardians.ability_text(id)]
	else: status.text = str(farm.guardians.trial_text(id))
	queue_redraw()
func _main() -> void:
	var id: String = Pet.IDS[index]
	if initial:
		hide()
		set_process(false)
		chosen.emit(id)
	elif farm.guardians.activate(id):
		changed.emit("%s의 가호를 받아요." % Pet.SPECS[id].name)
		_refresh()
func _care() -> void:
	if not initial:
		var result: String = farm.guardians.care(farm.day)
		changed.emit(result)
		_refresh()
		status.text = result
func _close() -> void:
	hide()
	set_process(false)
	closed.emit()
func _input(e: InputEvent) -> void:
	if not visible: return
	if choosing_friend:
		get_viewport().set_input_as_handled()
		_adoption_input(e)
		return
	if e is InputEventKey and e.pressed and not e.echo:
		var key: int = e.physical_keycode if e.physical_keycode else e.keycode
		match key:
			KEY_ESCAPE, KEY_P: _close()
			KEY_1, KEY_KP_1: _select(0)
			KEY_2, KEY_KP_2: _select(1)
			KEY_3, KEY_KP_3: _select(2)
			KEY_4, KEY_KP_4: _select(3)
			KEY_LEFT, KEY_A: _select(index-1)
			KEY_RIGHT, KEY_D: _select(index+1)
			KEY_ENTER, KEY_KP_ENTER: _main()
			KEY_U: _care()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var pos: Vector2 = get_global_transform_with_canvas().affine_inverse()*e.position
		for i in range(4):
			if Rect2(40+i*142,84,135,156).has_point(pos): _select(i)
		if Rect2(40,300,250,35).has_point(pos): _main()
		if Rect2(300,300,172,35).has_point(pos): _care()
		if Rect2(482,300,118,35).has_point(pos): _close()
	get_viewport().set_input_as_handled()
func _process(delta: float) -> void:
	phase = fmod(phase+delta*2.0,600.0)
	queue_redraw()
func _draw() -> void:
	if choosing_friend:
		_draw_adoption()
		return
	draw_rect(Rect2(0,0,640,360),Color("#0c2325fa"))
	for i in range(4):
		var card := Rect2(40+i*142,84,135,156)
		draw_rect(card,Color("#304d44") if index==i else Color("#253c3a"))
		draw_rect(card,COLORS[i] if index==i else Color("#5b7768"),false,2 if index==i else 1)
		if farm == null: continue
		var id: String = Pet.IDS[i]
		var owned: bool = farm.guardians.has_pet(id)
		var stage: int = farm.guardians.stage(id) if owned else 0
		var p := Vector2(107+i*142,159)
		draw_circle(p-Vector2(0,17),29,Color(COLORS[i],0.13))
		if Atlas.texture("spirits") == null and portraits != null and stage == 0:
			var source: Rect2 = [Rect2(45,560,410,335),Rect2(452,556,395,335),Rect2(818,535,420,340),Rect2(1230,566,410,335)][i]
			draw_texture_rect_region(portraits,Rect2(45+i*142,89,125,77),source)
		else:
			Art.draw_pet(self,p,id,stage,phase+i,1,1.58)
			if owned:
				var ratio := 1.0 if stage==2 else clampf(float(farm.guardians.xp(id))/maxf(1.0,float(farm.guardians.next_xp(id))),0.0,1.0)
				draw_rect(Rect2(card.position+Vector2(12,80),Vector2(111,3)),Color("#102b29"))
				draw_rect(Rect2(card.position+Vector2(12,80),Vector2(111*ratio,3)),COLORS[i])
		if not owned and not initial: draw_rect(Rect2(p-Vector2(37,43),Vector2(74,48)),Color("#172d3055"))
	var f: Font = heading.get_theme_font("font") if heading else ThemeDB.fallback_font
	var caption := "아기 %s 맞이하기  Enter" % Pet.SPECS[Pet.IDS[index]].name if initial else "가호 선택  Enter"
	for entry in [[Rect2(40,300,250,35),caption],[Rect2(300,300,172,35),"오늘 돌보기  U"],[Rect2(482,300,118,35),"나중에  Esc" if initial else "닫기  Esc"]]:
		if initial and entry[0].position.x == 300: continue
		var box: Rect2 = entry[0]
		draw_rect(box,Color("#426554"))
		draw_rect(box,Color("#d3b87e"),false,1)
		draw_string(f,box.position+Vector2(0,23),entry[1],HORIZONTAL_ALIGNMENT_CENTER,box.size.x,13,Color("#fff2cd"))

func adopt_view(state)->void:
	if not state.companion.kind.is_empty():return
	farm=state
	choosing_friend=true
	phase=0.0
	index=0
	initial=false
	for item in info:item.hide()
	status.hide()
	heading.hide()
	subline.hide()
	show()
	set_process(true)
	queue_redraw()

func _adopt()->void:
	if not farm.companion.adopt(Friend.KINDS[index]):return
	choosing_friend=false
	hide()
	set_process(false)
	adopted.emit()

func _adoption_input(e:InputEvent)->void:
	if e is InputEventKey and e.pressed and not e.echo:
		var key:int=e.physical_keycode if e.physical_keycode else e.keycode
		match key:
			KEY_1,KEY_KP_1:index=0
			KEY_2,KEY_KP_2:index=1
			KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D:index=1-index
			KEY_ENTER,KEY_KP_ENTER:_adopt()
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*e.position
		if ADOPT.has_point(p):_adopt()
		else:
			for i in 2:
				if _adopt_card(i).has_point(p):index=i
	queue_redraw()

func _adopt_card(i:int)->Rect2:
	return Rect2(46+284*i,86,264,195)

func _friend_text(line:String,x:int,y:int,w:int,sz:int,color:Color)->void:
	var face:=heading.get_theme_font("font")
	while sz>10 and face.get_string_size(line,HORIZONTAL_ALIGNMENT_CENTER,-1,sz).x>w:sz-=1
	draw_string(face,Vector2(x,y),line,HORIZONTAL_ALIGNMENT_CENTER,w,sz,color)

func _round_box(rect:Rect2,col:Color,rad:=8)->void:
	var style:=StyleBoxFlat.new()
	style.bg_color=col
	style.set_corner_radius_all(rad)
	draw_style_box(style,rect)

func _draw_adoption()->void:
	var gold:=Color("ffdb87")
	var paper:=Color("fff5d9")
	var dark:=Color("142c2f")
	Atlas.sprite(self,"season_places",farm._season_index(),Rect2(0,0,640,360),Color("acbcb1"),false)
	draw_rect(Rect2(0,0,640,360),Color("102e2de0"))
	_friend_text("함께 마실 나갈 친구를 골라요",18,43,604,23,paper)
	_friend_text("첫해엔 텃밭과 닭장을 돌보며 어떤 일이 내게 맞는지 천천히 알아가요.",18,68,604,13,Color("c5deca"))
	for i in 2:
		var card:=_adopt_card(i)
		var left:=int(card.position.x)
		var hot:=index==i
		_round_box(card, gold if hot else Color("48615d"),12)
		_round_box(card.grow(-3),Color("365b50") if hot else Color("1c3735"),10)
		draw_circle(Vector2(left+132,147),50,Color("f7dcaa") if hot else Color("98aea2"))
		_round_box(Rect2(left+72,185,120,8),Color("203c3645"))
		var y:=100.0+(2*sin(phase*1.8) if hot else 0.0)
		FriendArt.pic(self,Friend.KINDS[i],0,Rect2(left+72,y,120,92),1 if i==0 else -1)
		_round_box(Rect2(left+13,99,31,25),gold if hot else Color("98aea2"))
		_friend_text(str(i+1),left+13,117,31,14,dark)
		_friend_text(Friend.NAMES[i],left+4,220,256,18,gold if hot else paper)
		_friend_text(["풀 냄새를 맡다가도 금방 달려와요.","조금 멀리서 느긋하게 걷는 걸 좋아해요."][i],left+8,245,248,13,paper)
		_friend_text(["잘 뛰는 마당 친구","낮잠을 좋아하는 산책 친구"][i],left+8,266,248,11,Color("bde2ce"))
	_friend_text("←  →  고르기",30,326,148,13,paper)
	_round_box(ADOPT,gold)
	_friend_text(Friend.NAMES[index]+"와 함께 살기   Enter",192,327,256,15,dark)
