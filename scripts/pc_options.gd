extends Control
## Display, audio and comfort settings are local to this PC and never part
## of a farm save. Music and motion use the same switches as the journal.
const PREFS := "user://littlevillage_pc_v1.cfg"
const DEFAULT_OPTIONS := "user://littlevillage_preferences_v1.cfg"
const SIZES := [0, 960, 1280, 1600, 1920]
const ROWS := ["전체 음량","배경음악","화면 모드","창 크기","화면 흔들림","마당 시간"]
const PANEL := Rect2(25,17,590,326)
const CLOSE := Rect2(489,302,104,28)
const SLIDER := Rect2(201,72,123,32)
const INK := Color("#173c35")
const FOREST := Color("#235d4d")
const PAPER := Color("#f2e8d0")
const LIGHT := Color("#fffaec")
const GOLD := Color("#ffd57a")
const MUTED := Color("#695c49")
const EDGE := Color("#d2c3a3")
const TIPS := [
	["마을의 소리", "알림음과 음악을 함께", "조절해요. 막대를 끌거나", "방향키로 바꿔 보세요."],
	["음악 듣기", "마당에서 M을 눌러도", "바꿀 수 있어요. 마을의", "환경음에도 적용돼요."],
	["화면 전환", "Alt + Enter로 창 모드와", "전체 화면을 오갈 수", "있어요."],
	["내 모니터에 맞게", "화면 안에 들어가는", "크기만 골라요. 자동은", "작업 표시줄을 피합니다."],
	["편안한 움직임", "끄면 화면이 흔들리지", "않고 확대와 축소가", "바로 적용돼요."],
	["느긋한 하루", "마당에서만 시간이", "천천히 흘러요. 마을과", "미니게임은 그대로예요."]
]
var host
var title_button: Button
var farm_speed:=1.0
var volume:=100
var window_width:=0
var fullscreen:=false
var selected:=0
var _dragging:=false
var _focus_pause:=false
var _paused_here:=false
var _dirty:=false
var _delay:=0.0
var _error:=""
var _previous:Control
var _music_mode:=Node.PROCESS_MODE_INHERIT
var _initial_db:=0.0
var _initial_mute:=false
var _audio_applied:=false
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
	_initial_db=AudioServer.get_bus_volume_db(0)
	_initial_mute=AudioServer.is_bus_mute(0)
	title_button=Button.new()
	title_button.text="환경 설정  [,]"
	title_button.position=Vector2(525,17)
	title_button.size=Vector2(90,27)
	title_button.tooltip_text="쉼표 키로도 열 수 있어요."
	title_button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	title_button.add_theme_font_size_override("font_size",12)
	for state in ["normal","hover","pressed","focus"]:
		var style:=StyleBoxFlat.new()
		style.set_corner_radius_all(6)
		style.set_border_width_all(1)
		style.border_color=GOLD if state!="normal" else Color("#abc9a3")
		style.bg_color=Color.TRANSPARENT if state=="focus" else (Color("#163933ed") if state=="normal" else FOREST)
		title_button.add_theme_stylebox_override(state,style)
		title_button.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",LIGHT)
	title_button.pressed.connect(open_menu)
	host.title_screen.add_child(title_button)
	set_process(false)

func _interactive()->bool:
	return DisplayServer.get_name()!="headless" and not OS.has_feature("movie") and not OS.get_cmdline_args().has("--write-movie")

func _path()->String:
	if host.options_path!=DEFAULT_OPTIONS:return str(host.options_path)+".pc.cfg"
	return PREFS if _interactive() else ""

func apply_preferences()->void:
	if _interactive():fullscreen=get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]
	var file:=_path()
	var cfg:=ConfigFile.new()
	if file.is_empty() or not FileAccess.file_exists(file) or cfg.load(file)!=OK:return
	var v=cfg.get_value("pc","volume",100)
	var full=cfg.get_value("pc","fullscreen",false)
	var width=cfg.get_value("pc","width",0)
	var slow=cfg.get_value("pc","slow_farm",false)
	if v is int and v>=0 and v<=100:volume=v
	if full is bool:fullscreen=full
	if width is int and width in SIZES:window_width=width
	if slow is bool:farm_speed=0.5 if slow else 1.0
	_apply_audio()
	_apply_window()

func _save()->void:
	_dirty=false
	set_process(false)
	var file:=_path()
	if file.is_empty():return
	var cfg:=ConfigFile.new()
	cfg.set_value("pc","volume",volume)
	cfg.set_value("pc","fullscreen",fullscreen)
	cfg.set_value("pc","width",window_width)
	cfg.set_value("pc","slow_farm",farm_speed==0.5)
	_error="" if cfg.save(file)==OK else "설정을 저장하지 못했어요."
	queue_redraw()

func _changed()->void:
	_dirty=true
	_delay=0.35
	set_process(true)
	queue_redraw()

func _process(delta:float)->void:
	if _dragging:return
	_delay-=delta
	if _dirty and _delay<=0.0:_save()

func _apply_audio()->void:
	_audio_applied=true
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(0.01,volume/100.0)))
	AudioServer.set_bus_mute(0,volume==0)

static func fit_size(available:Vector2i,width:int)->Vector2i:
	# Leave room for the frame and taskbar. Choose whole 16:9 increments.
	var unit:=mini((available.x-20)/16,(available.y-60)/9)
	return Vector2i(16,9)*maxi(1,mini(unit,width/16 if width>0 else 120))

func _usable()->Rect2i:
	if not _interactive():return Rect2i(0,0,1940,1140)
	return DisplayServer.screen_get_usable_rect(get_window().current_screen)

func _widths()->Array:
	var result:=[0]
	var usable:=_usable().size
	for w in SIZES:
		if w>0 and fit_size(usable,w).x==w:result.append(w)
	return result

func _apply_window()->void:
	if not _interactive():return
	var window:=get_window()
	var usable:=_usable()
	if fullscreen:
		window.mode=Window.MODE_FULLSCREEN
		return
	window.mode=Window.MODE_WINDOWED
	if window_width not in _widths():window_width=0
	var target:=fit_size(usable.size,window_width)
	window.size=target
	window.position=usable.position+(usable.size-target)/2

func _pause()->void:
	if not is_inside_tree():return
	if (visible or _focus_pause) and not get_tree().paused:
		get_tree().paused=true
		_paused_here=true
	elif not visible and not _focus_pause and _paused_here:
		get_tree().paused=false
		_paused_here=false

func _set_focus_pause(lost:bool)->void:
	_focus_pause=lost
	if lost:
		_dragging=false
		if _dirty:_save()
	_pause()

func _notification(what:int)->void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_IN]:
		if is_inside_tree() and _interactive():
			_set_focus_pause(what==NOTIFICATION_APPLICATION_FOCUS_OUT)

func _exit_tree()->void:
	if _dirty and is_instance_valid(host):_save()
	if _paused_here:get_tree().paused=false
	if _audio_applied:
		AudioServer.set_bus_volume_db(0,_initial_db)
		AudioServer.set_bus_mute(0,_initial_mute)

func _allowed()->bool:
	if not is_instance_valid(host) or not is_inside_tree() or _focus_pause or host.unfocused:return false
	if "country_album" in host and is_instance_valid(host.country_album) and host.country_album.visible:return false
	if host.title_screen.visible:return not host.outing.visible
	return host.book.visible or not host._modal_open()

func open_menu()->void:
	if visible or not _allowed():return
	_previous=get_viewport().gui_get_focus_owner()
	if is_instance_valid(_previous):_previous.release_focus()
	host.move_velocity=Vector2.ZERO
	host.walking=false
	if is_instance_valid(host.music):
		_music_mode=host.music.process_mode
		host.music.process_mode=Node.PROCESS_MODE_ALWAYS
	selected=0
	_dragging=false
	show()
	_pause()
	queue_redraw()

func close_menu()->void:
	if not visible:return
	if _dirty:_save()
	_dragging=false
	hide()
	if is_instance_valid(host.music):host.music.process_mode=_music_mode
	_pause()
	if is_instance_valid(_previous) and _previous.is_visible_in_tree():_previous.grab_focus()
	_previous=null

func _change(direction:int)->void:
	match selected:
		0:
			volume=clampi(volume+5*direction,0,100)
			_apply_audio()
		1:
			host._toggle_music()
			queue_redraw()
			return
		2:
			fullscreen=not fullscreen
			_apply_window()
		3:
			var choices:=_widths()
			if choices.size()<=1:return
			window_width=choices[posmod(maxi(0,choices.find(window_width))+direction,choices.size())]
			fullscreen=false
			_apply_window()
		4:
			host._toggle_gentle()
			queue_redraw()
			return
		5:farm_speed=0.5 if farm_speed==1.0 else 1.0
	_changed()

func _slide(x:float)->void:
	volume=clampi(roundi((x-SLIDER.position.x)*100.0/SLIDER.size.x),0,100)
	_apply_audio()
	_changed()

func _row(i:int)->Rect2:
	return Rect2(45,72+i*37,333,32)

func _input(e:InputEvent)->void:
	var key:int=0
	if e is InputEventKey and e.pressed:
		key=e.physical_keycode if e.physical_keycode else e.keycode
		if e.echo and key not in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:key=0
	if not visible:
		if key==KEY_COMMA and _allowed():
			get_viewport().set_input_as_handled()
			open_menu()
		elif key==KEY_ENTER and e.alt_pressed:
			# Never turn a display shortcut into a shop purchase.
			get_viewport().set_input_as_handled()
			if not _allowed():return
			fullscreen=not fullscreen
			_apply_window()
			_changed()
		return
	get_viewport().set_input_as_handled()
	if _focus_pause:return
	if e is InputEventKey:
		if key==KEY_ENTER and e.alt_pressed:
			selected=2
			_change(1)
		elif key in [KEY_ESCAPE,KEY_COMMA]:close_menu()
		elif key in [KEY_UP,KEY_DOWN,KEY_TAB]:
			selected=posmod(selected+(-1 if key==KEY_UP or (key==KEY_TAB and e.shift_pressed) else 1),ROWS.size())
		elif key in [KEY_LEFT,KEY_RIGHT,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			if not e.echo or selected==0:_change(-1 if key==KEY_LEFT else 1)
	elif e is InputEventMouseMotion:
		if _dragging:_slide(e.position.x)
		else:
			for i in ROWS.size():
				if _row(i).has_point(e.position):selected=i
	elif e is InputEventMouseButton:
		if not e.pressed:
			if e.button_index==MOUSE_BUTTON_LEFT:_dragging=false
			return
		if e.button_index==MOUSE_BUTTON_RIGHT or (e.button_index==MOUSE_BUTTON_LEFT and CLOSE.has_point(e.position)):
			close_menu()
			return
		for i in ROWS.size():
			if not _row(i).has_point(e.position):continue
			selected=i
			if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				_change(1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
			elif e.button_index==MOUSE_BUTTON_LEFT:
				if selected==0 and SLIDER.grow(6).has_point(e.position):
					_dragging=true
					_slide(e.position.x)
				elif e.position.x>=160:
					_change(-1 if e.position.x<206 else 1)
			break
	queue_redraw()

func _value(i:int)->String:
	match i:
		0:return str(volume)+"%"
		1:return "켜기" if host.music_enabled else "끄기"
		2:return "전체 화면" if fullscreen else "창 모드"
		3:
			if window_width==0:return "자동"
			return "%d × %d"%[window_width,window_width*9/16]
		4:return "끄기" if host.gentle else "켜기"
		5:return "보통" if farm_speed==1.0 else "느긋하게"
	return ""

func _box(r:Rect2,c:Color,radius:int=6)->void:
	var s:=StyleBoxFlat.new()
	s.bg_color=c
	s.set_corner_radius_all(radius)
	draw_style_box(s,r)

func _text(x:int,y:int,w:int,t:String,px:int=13,c:Color=INK,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	draw_string(_font,Vector2(x,y),t,align,w,px,c)

func _draw()->void:
	if not is_instance_valid(host):return
	draw_rect(Rect2(0,0,640,360),Color("#0c2427bd"))
	_box(PANEL.grow(2),INK,13)
	_box(PANEL,PAPER,12)
	_box(Rect2(31,23,578,39),INK,8)
	_text(49,49,175,"환경 설정",18,LIGHT)
	_text(217,47,373,"다른 창을 보고 있을 때는 게임이 잠시 멈춰요.",11,Color("#c7ddc3"),HORIZONTAL_ALIGNMENT_RIGHT)
	for i in ROWS.size():
		var active:=selected==i
		var r:=_row(i)
		var txt:=LIGHT if active else INK
		var y:=int(r.position.y)
		_box(r,FOREST if active else LIGHT)
		_text(58,y+21,107,ROWS[i],13,txt)
		if i==0:
			var level:=volume*SLIDER.size.x/100.0
			_box(Rect2(201,y+14,123,5),INK if active else EDGE,2)
			if level>0:_box(Rect2(201,y+14,level,5),GOLD if active else FOREST,2)
			draw_circle(Vector2(201+level,y+16.5),5.5,LIGHT if active else INK)
			_text(331,y+20,39,_value(i),11,txt,HORIZONTAL_ALIGNMENT_RIGHT)
		else:
			_text(201,y+21,139,_value(i),13,GOLD if active else INK,HORIZONTAL_ALIGNMENT_CENTER)
		for sign_x in [-1,1]:
			var cx:=float(183 if sign_x<0 else 359)
			if i==0 and sign_x>0:continue
			var head:=Vector2(cx,y+16)
			draw_polyline(PackedVector2Array([head+Vector2(-4*sign_x,-5),head+Vector2(1*sign_x,0),head+Vector2(-4*sign_x,5)]),GOLD if active else FOREST,2)
	_box(Rect2(389,72,204,217),LIGHT,8)
	if is_instance_valid(host.title_screen.art):
		var art:Texture2D=host.title_screen.art
		var span:=art.get_size()
		draw_texture_rect_region(art,Rect2(395,78,192,75),Rect2(0,span.y*0.22,span.x,span.x*75.0/192))
	var tip:Array=TIPS[selected]
	_text(404,179,176,tip[0],14,FOREST)
	for n in 3:_text(404,202+n*17,177,tip[1+n],12,MUTED)
	var label:String=["드래그로 세밀하게","M   음악 전환","Alt + Enter","창 크기 변경 시 창 모드","끄면 확대도 즉시 적용","마당 시계  "+("100%" if farm_speed==1.0 else "50%")][selected]
	_box(Rect2(402,253,178,24),Color("#e0ebd6"),5)
	_text(405,269,172,label,11,FOREST,HORIZONTAL_ALIGNMENT_CENTER)
	_text(47,321,435,_error if _error!="" else "↑ ↓  선택      ← →  변경      ·      설정은 이 PC에 저장돼요.",12,MUTED)
	_box(CLOSE,INK)
	_text(489,321,104,"Esc   닫기",13,LIGHT,HORIZONTAL_ALIGNMENT_CENTER)
