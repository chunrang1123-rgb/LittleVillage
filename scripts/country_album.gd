extends Control
## Read-only, local milestones reconstructed from the farm on every visit.
## Credits are generated from the running engine, including export templates.
const Art=preload("res://scripts/minhwa_art.gd")
const INK:=Color("#173c35")
const LEAF:=Color("#236449")
const GOLD:=Color("#ffda88")
const PAPER:=Color("#f2e8d0")
const LIGHT:=Color("#fffaec")
const EDGE:=Color("#d8c9aa")
const TABS:=["1   게임과 엔진","2   저작권 고지","3   라이선스 원문"]
const CLOSE:=Rect2(538,24,70,28)
const SWITCH:=Rect2(396,24,134,28)
const ART:=[["market_life",8],["supplies",4],["implements",3],["fishes",4],["mine_props",1],["interiors",6],["orchard",0],["interiors",3],["spirits",0],["market_life",1],["room_public",1],["orchard",1]]
var host
var title_button:Button
var reader:=TextEdit.new()
var credits:=false
var page:=0
var selected:=0
var rows:Array=[]
var _previous:Control
var _paused_here:=false
var _font:=SystemFont.new()

func _init()->void:
	hide()
	process_mode=Node.PROCESS_MODE_ALWAYS
	mouse_filter=Control.MOUSE_FILTER_STOP
	size=Vector2(640,360)
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	_font.allow_system_fallback=true

func setup(world)->void:
	host=world
	title_button=Button.new()
	title_button.text="제작 정보  [/]"
	title_button.position=Vector2(525,52)
	title_button.size=Vector2(90,27)
	title_button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	title_button.add_theme_font_size_override("font_size",12)
	for state in ["normal","hover","pressed","focus"]:
		var style:=_style(Color.TRANSPARENT if state=="focus" else (Color("#163933ed") if state=="normal" else LEAF))
		style.set_border_width_all(1)
		style.border_color=GOLD if state!="normal" else Color("#abc9a3")
		title_button.add_theme_stylebox_override(state,style)
		title_button.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",LIGHT)
	title_button.pressed.connect(open_album)
	host.title_screen.add_child(title_button)
	reader.position=Vector2(38,99)
	reader.size=Vector2(564,203)
	reader.editable=false
	reader.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	reader.context_menu_enabled=false
	reader.add_theme_font_override("font",_font)
	reader.add_theme_font_size_override("font_size",13)
	reader.add_theme_color_override("font_readonly_color",INK)
	reader.add_theme_color_override("selection_color",Color("#e8b44999"))
	var pad:=_style(LIGHT)
	pad.set_content_margin_all(9)
	reader.add_theme_stylebox_override("read_only",pad)
	reader.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	add_child(reader)
	reader.hide()

func _stamp(title:String,detail:String,value:int,goal:=1)->Dictionary:
	return {"title":title,"detail":detail,"value":value,"goal":goal}

func stamps(f)->Array:
	var plots:=0
	for n in f.garden.levels:plots+=int(n>0)
	return [
		_stamp("흙 묻은 손","텃밭을 돌보거나 마을 밭일을 도와 농업 숙련을 쌓아요.",f.career.xp("farm")),
		_stamp("모이 한 줌","닭과 가축을 돌보거나 목장 일을 도와 축산 숙련을 쌓아요.",f.career.xp("ranch")),
		_stamp("산길 한 바퀴","나무와 숲을 가꾸거나 산일을 도와 임업 숙련을 쌓아요.",f.career.xp("forest")),
		_stamp("물가의 기록","물고기 세 종류를 낚아 어류 도감에 기록해요.",f.fishing.discovered().size(),3),
		_stamp("광맥을 따라","광물을 캐거나 광산 일을 도와 채광 숙련 5점을 모아요.",f.career.xp("mine"),5),
		_stamp("제철 밥상","요리 수첩에 직접 발견한 요리 두 가지를 남겨요.",f.kitchen.discovered().size(),2),
		_stamp("꽃길과 찻마루","마침표 키로 대문과 돌길, 과수원 꽃밭, 찻마루 세 곳을 모두 꾸며요.",plots,3),
		_stamp("솥밥 냄새","집 앞에서 V를 눌러 부엌채 한옥까지 집을 넓혀요.",f.improvements.home(f),4),
		_stamp("두 번째 봄","두 번째 봄부터 만날 수 있는 사방신을 한 마리 맞이해요.",f.guardians.pet_count()),
		_stamp("동네 사장님","마을에서 일을 배운 뒤 일터 두 곳을 인수해요.",f.coop.owned(),2),
		_stamp("다 함께 솔내","청년회에서 신뢰를 쌓고 이장이 되어 마을 사업을 세 단계 키워요.",f.council.total(),3),
		_stamp("열 번째 봄","이 농장에서 열 번째 해를 맞아요.",1+(f.day-1)/f.DAYS_PER_YEAR,10)]

func license_page(index:int)->String:
	if index==0:
		return "LittleVillage   ·   v%s\n강원 산골에 정착해 농장과 마을을 함께 가꾸는 게임입니다.\n\nGodot Engine   ·   %s\nhttps://godotengine.org/license/\n\n%s"%[ProjectSettings.get_setting("application/config/version"),Engine.get_version_info().string,Engine.get_license_text()]
	var lines:=PackedStringArray()
	if index==1:
		for entry in Engine.get_copyright_info():
			lines.append(entry.name)
			for part in entry.parts:
				lines.append("License  ·  "+part.license)
				lines.append_array(part.copyright)
				lines.append_array(part.files)
				lines.append("")
	else:
		var info:=Engine.get_license_info()
		for key in info:
			lines.append(key)
			lines.append(info[key])
			lines.append("")
	return "\n".join(lines)

func _allowed()->bool:
	if not is_instance_valid(host) or host.unfocused or host.farm_camera.active or host.pc_options.visible:return false
	if host.title_screen.visible:return not host.outing.visible
	return not host._modal_open()

func open_album()->void:
	if visible or not _allowed():return
	_previous=get_viewport().gui_get_focus_owner()
	if is_instance_valid(_previous):_previous.release_focus()
	host.move_velocity=Vector2.ZERO
	host.walking=false
	_paused_here=not get_tree().paused
	if _paused_here:get_tree().paused=true
	selected=0
	rows=[] if host.title_screen.visible else stamps(host.state)
	show()
	_display(0 if rows.is_empty() else -1)

func close_album()->void:
	if not visible:return
	hide()
	reader.hide()
	reader.text=""
	if _paused_here:get_tree().paused=false
	_paused_here=false
	if is_instance_valid(_previous) and _previous.is_visible_in_tree():_previous.grab_focus()
	_previous=null

func _exit_tree()->void:
	if _paused_here:get_tree().paused=false

func _display(index:int)->void:
	credits=index>=0
	reader.visible=credits
	if credits:
		page=index
		reader.text=license_page(page)
		reader.deselect()
		reader.set_caret_line(0)
		reader.scroll_vertical=0
		reader.grab_focus()
	queue_redraw()

func _tab(i:int)->Rect2:return Rect2(38+i*190,63,184,29)
func _card(i:int)->Rect2:return Rect2(38+190*(i%3),65+49*(i/3),184,44)

func _input(e:InputEvent)->void:
	if not is_instance_valid(host) or host.farm_camera.active or host.unfocused:return
	var k:int=0
	if e is InputEventKey and e.pressed and not e.echo:k=e.physical_keycode if e.physical_keycode else e.keycode
	if not visible:
		if k==KEY_SLASH and _allowed():
			get_viewport().set_input_as_handled()
			open_album()
		return
	if k in [KEY_ESCAPE,KEY_SLASH]:
		close_album()
	elif k==KEY_TAB:
		if rows.is_empty():_display(posmod(page+(-1 if e.shift_pressed else 1),3))
		else:_display(-1 if credits else page)
	elif credits and k in [KEY_1,KEY_2,KEY_3]:_display(k-KEY_1)
	elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		if CLOSE.has_point(e.position):close_album()
		elif not rows.is_empty() and SWITCH.has_point(e.position):_display(-1 if credits else page)
		elif credits:
			if reader.get_rect().has_point(e.position):return
			for i in 3:
				if _tab(i).has_point(e.position):_display(i)
		else:
			for i in rows.size():
				if _card(i).has_point(e.position):selected=i
	elif credits:return # TextEdit handles scrolling, keyboard selection and copying.
	elif k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
		selected=posmod(selected+int({KEY_LEFT:-1,KEY_RIGHT:1,KEY_UP:-3,KEY_DOWN:3}[k]),rows.size())
	get_viewport().set_input_as_handled()
	queue_redraw()

func _style(tint:Color)->StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=tint
	s.set_corner_radius_all(6)
	return s

func _line(x:int,y:int,w:int,t:String,n:=12,c:=INK,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	draw_string(_font,Vector2(x,y),t,align,w,n,c)

func _button(rect:Rect2,t:String,on:bool)->void:
	draw_style_box(_style(LEAF if on else LIGHT),rect)
	_line(int(rect.position.x),int(rect.position.y)+19,int(rect.size.x),t,12,GOLD if on else INK,HORIZONTAL_ALIGNMENT_CENTER)

func _draw()->void:
	draw_rect(Rect2(0,0,640,360),Color("#0d2327b8"))
	draw_style_box(_style(PAPER),Rect2(22,13,596,334))
	draw_style_box(_style(INK),Rect2(28,18,584,40))
	_line(42,44,190,"제작 정보" if credits else "솔내 성장 수첩",17,LIGHT)
	_button(CLOSE,"Esc  닫기",false)
	if not rows.is_empty():_button(SWITCH,"Tab   성장 수첩" if credits else "Tab   제작 정보",true)
	if credits:
		for i in 3:_button(_tab(i),TABS[i],page==i)
		_line(42,329,560,"1 ~ 3  항목 전환      휠  스크롤      드래그로 글을 선택한 뒤 Ctrl + C로 복사해요.",11)
		return
	var done:=0
	for i in rows.size():
		var row:Dictionary=rows[i]
		var active:bool=row.value>=row.goal
		if active:done+=1
		var r:=_card(i)
		draw_style_box(_style(INK if selected==i else EDGE),r.grow(1))
		draw_style_box(_style(LEAF if selected==i else LIGHT),r)
		var x:=int(r.position.x)
		var y:=int(r.position.y)
		var ink:Color=LIGHT if selected==i else INK
		Art.sprite(self,ART[i][0],ART[i][1],Rect2(x+6,y+5,33,33),Color.WHITE if active else Color(1,1,1,0.55))
		_line(x+43,y+18,135,row.title,12,ink)
		if active:_line(x+43,y+35,134,"도장 완료",10,GOLD if selected==i else LEAF)
		else:
			var progress:float=float(row.value)/row.goal
			draw_rect(Rect2(x+43,y+29,75,4),EDGE)
			draw_rect(Rect2(x+43,y+29,75*progress,4),Color("#e6ac46"))
			_line(x+121,y+34,55,"%d / %d"%[row.value,row.goal],10,ink,HORIZONTAL_ALIGNMENT_RIGHT)
	_line(228,43,152,"모은 도장    %d / %d"%[done,rows.size()],13,GOLD)
	draw_style_box(_style(LIGHT),Rect2(38,267,564,38))
	_line(50,291,538,rows[selected].detail,13)
	_line(42,330,563,"방향키 또는 클릭으로 선택    ·    지금 농장의 성장 기록에 따라 도장이 표시돼요.",11)
