extends Control
## Positions, camera and cues are local to this visit. Each interaction uses
## the same species/member ID as the housing panel and existing save file.
signal left
signal manage(id: String)
const State = preload("res://scripts/game_state.gd")
const Art = preload("res://scripts/minhwa_art.gd")
const Tools = preload("res://scripts/work_tools.gd")
const Belt = preload("res://scripts/toolbelt.gd")
const Actor = preload("res://scripts/rural_actor.gd")
const Sun = preload("res://scripts/seasonal_light.gd")
const ICON := {7:0,12:1,13:2,14:3,15:4,17:6,32:8,33:9}
const COW := [Vector2(94,242),Vector2(546,242),Vector2(180,187),Vector2(460,187),Vector2(235,155),Vector2(405,155)]
const COOP := [Vector2(227,256),Vector2(391,231),Vector2(475,288),Vector2(110,219),Vector2(535,218),Vector2(309,209),Vector2(115,297),Vector2(398,293)]
const PASTURE := [Vector2(206,257),Vector2(411,217),Vector2(498,281),Vector2(109,212),Vector2(297,158),Vector2(514,158),Vector2(84,293),Vector2(386,288)]
const ENTRIES := {"cow":COW,"coop":COOP,"grazing":PASTURE}
const IVORY := Color("#fff6dc")
const GOLD := Color("#ffdd8e")
const PINE := Color("#173934ee")
const REACH := 55.0
var farm: State
var house_id := ""
var avatar := Vector2.ZERO
var facing := Vector2.UP
var phase := 0.0
var age := 0.0
var walking := false
var running := false
var occupants: Array = []
var destination := Vector2.INF
var chosen := -1
var notice := ""
var notice_left := 0.0
var cared := -1
var care_implement := ""
var gentle := false
var snow_trail := preload("res://scripts/boot_trail.gd").new()
var panel := StyleBoxFlat.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_STOP
	panel.bg_color = PINE
	panel.border_color = Color("#f1d394b6")
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(7)
	hide()

func enter(state: State,id: String,reduced_motion := false) -> bool:
	if not ENTRIES.has(id) or not state.housing_built(id): return false
	farm = state
	house_id = id
	gentle = reduced_motion
	avatar = Vector2(320,292)
	age = 0.0
	phase = 0.0
	walking = false
	facing = Vector2.UP
	destination = Vector2.INF
	chosen = -1
	notice_left = 0.0
	cared = -1
	care_implement = ""
	occupants.clear()
	snow_trail.clear()
	for target in State.Housing.SPECS[id].targets:
		for index in range(farm.animal_count(target)):
			occupants.append(Vector2i(target,index))
	show()
	queue_redraw()
	return true

func leave(to_panel := false) -> void:
	if not visible: return
	hide()
	destination = Vector2.INF
	chosen = -1
	walking = false
	if to_panel: manage.emit(house_id)
	else: left.emit()

func _limit(pos: Vector2) -> Vector2:
	var y := clampf(pos.y,157.0 if house_id=="cow" else (202.0 if house_id=="coop" else 147.0),306.0)
	var half := minf(275.0,36.0+(y-144.0)*1.62) if house_id=="cow" else 272.0
	var edge := 320.0-half
	if house_id=="grazing" and y<183.0: edge = maxf(edge,221.0-(y-147.0)*4.9)
	return Vector2(clampf(pos.x,edge,320.0+half),y)

func _foot(i: int) -> Vector2:
	var p: Vector2 = ENTRIES[house_id][i]
	if house_id!="cow" and not gentle:
		p += Vector2(9.0*sin(age*0.71+i*3.2),3.2*sin(age*1.13+i*4.1))
	return p

func _size(i: int) -> float:
	if house_id=="cow": return [107.0,107.0,67.0,67.0,41.0,41.0][i]
	return (45.0 if house_id=="coop" else 67.0) * clampf(_foot(i).y/250.0,0.70,1.18)

func approach(i: int) -> Vector2:
	var p := _foot(i)
	var side := 1.0 if p.x<320.0 else -1.0
	if house_id=="cow": return _limit(p+Vector2(side*_size(i)*0.74,11.0))
	return _limit(p+Vector2(side*_size(i)*0.32,12.0))

func nearest() -> int:
	var best := -1
	var shortest := REACH
	for i in range(occupants.size()):
		var d := avatar.distance_to(approach(i))
		if d < shortest:
			shortest = d
			best = i
	return best

func _member(i: int) -> Dictionary:
	var ref: Vector2i = occupants[i]
	return farm.animal_members(ref.x)[ref.y]

func _care(i: int) -> void:
	cared = -1
	care_implement = ""
	if i<0 or i>=occupants.size() or avatar.distance_to(approach(i))>REACH:
		notice = "가축에게 한 걸음 더 다가가세요."
	else:
		var ref: Vector2i = occupants[i]
		var before: int = _member(i).state
		care_implement = Tools.care_tool(ref.x,before)
		notice = farm.housing_care(ref.x,ref.y)
		if _member(i).state != before: cared = i
		var delta := _foot(i)-avatar
		if delta.length()>1.0: facing = delta.normalized()
	notice_left = 2.4
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if not event.pressed or event.echo: return
		match event.physical_keycode if event.physical_keycode!=0 else event.keycode:
			KEY_ESCAPE: leave()
			KEY_V: leave(true)
			KEY_E, KEY_SPACE:
				destination = Vector2.INF
				chosen = -1
				_care(nearest())
			KEY_Z: farm.rider.toggle_run()
	elif event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return
		var p := get_local_mouse_position()
		if p.y < 39 and p.x>=469:
			leave(p.x<547)
			return
		chosen = -1
		destination = _limit(p)
		for i in range(occupants.size()-1,-1,-1):
			var h := _size(i)
			if Rect2(_foot(i)-Vector2(h*0.59,h),Vector2(h*1.18,h+4)).has_point(p):
				chosen = i
				destination = approach(i)
				break

func advance(delta: float) -> void:
	if not visible: return
	age += delta
	notice_left = maxf(0.0,notice_left-delta)
	var direction := Vector2(
		int(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-int(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		int(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-int(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	running = farm.rider.running or Input.is_physical_key_pressed(KEY_SHIFT)
	var speed := (204.0 if running else 127.0)*delta
	var old := avatar
	if direction.length_squared()>0.0:
		destination = Vector2.INF
		chosen = -1
		avatar = _limit(old+direction.normalized()*speed)
	elif destination.is_finite():
		avatar = _limit(old.move_toward(destination,speed))
		if avatar.distance_to(destination)<1.0 or avatar==old:
			destination = Vector2.INF
			if chosen>=0: _care(chosen)
			chosen = -1
	snow_trail.advance(farm.day,house_id=="grazing" and farm.season_name()=="Winter",old,avatar,false,delta)
	walking = avatar.distance_to(old)>0.01
	if walking:
		facing = (avatar-old).normalized()
		phase += avatar.distance_to(old)*0.19
	queue_redraw()

func _animal(i: int,selected: int) -> void:
	var p := _foot(i)
	var h := _size(i)
	var ref: Vector2i = occupants[i]
	var bounce := 0.0 if gentle else sin(age*2.1+i)*h*0.009
	if i==cared and notice_left>1.75 and not gentle: bounce += 4*sin((2.4-notice_left)*PI/0.65)
	draw_set_transform(p-Vector2(0,h*0.072),0.0,Vector2(1,0.16))
	draw_circle(Vector2.ZERO,h*0.39,Color("#251e256e"))
	draw_set_transform(Vector2.ZERO)
	var flip := p.x<320
	if house_id!="cow" and selected==i: flip = p.x<avatar.x
	Art.sprite(self,"animals",ICON[ref.x],Rect2(p.x-h*0.6,p.y-h-bounce,h*1.2,h),Color.WHITE,true,flip)
	var mark := p-Vector2(0,h+9+bounce)
	if i==cared and notice_left>1.0:
		var heart := mark-Vector2(0,0 if gentle else (2.4-notice_left)*7.0)
		for row in range(4):
			var width := 7-row*2
			draw_rect(Rect2(heart.x-width,heart.y+row*2,width*2,2),Color("#e3524c"))
		for x in [-5,1]: draw_rect(Rect2(heart+Vector2(x,-2),Vector2(4,2)),Color("#e3524c"))
	elif i==selected or _member(i).state==2:
		draw_circle(mark,7,Color("#153c35"))
		draw_circle(mark,6,GOLD if i==selected else IVORY)
		_line("E" if i==selected else "!",mark.x-7,mark.y+3.5,14,10,PINE)

func _farmer() -> void:
	var scale_factor := clampf(0.82+(avatar.y-151.0)*0.009,0.8,2.18) if house_id=="cow" else 1.18+(avatar.y-145)*0.0036
	draw_set_transform(avatar.round(),0,Vector2.ONE*scale_factor)
	Actor.draw_actor(self,Vector2.ZERO,facing,walking,phase,false,running,farm.wardrobe.look() if farm!=null and "wardrobe" in farm else {})
	draw_set_transform(Vector2.ZERO)

func _line(t: String,x: float,y: float,w: float,pixels: int,col: Color) -> void:
	var f := get_theme_default_font()
	while pixels>9 and f.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x>w: pixels -= 1
	draw_string(f,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_CENTER,w,pixels,col)

func _draw() -> void:
	if not visible or farm==null: return
	var dim := Sun.darkness(farm.day,farm.minute_of_day)
	var night := Color("#cfba9d") if house_id=="cow" else Color("#8390b6")
	var season := farm.season_name()
	var bg := "ranch_"+house_id
	if house_id=="grazing" and season!="Spring": bg = "grazing_"+season.to_lower()
	var rainy := farm.weather_name()=="Rain" and house_id!="cow"
	Art.backdrop(self,bg,Rect2(0,0,640,360),Color("#cddced" if rainy else "#ffffff").lerp(night,dim))
	snow_trail.draw_underfoot(self)
	var selected := nearest()
	if house_id!="cow" and not gentle:
		var snow := farm.weather_name()=="Snow"
		var n := 110 if rainy or snow else (23 if house_id=="grazing" else 0)
		for k in range(n):
			var speed := 167 if rainy else (33 if snow else 13)
			var mote := Vector2(fposmod(87*k-age*11+sin(k+age)*7,640),fposmod(k*79+age*speed,318))
			if rainy:
				draw_line(mote,mote+Vector2(-1.5,6),Color("#e0f4ff97"))
			elif snow:
				draw_circle(mote,1.25,Color("#fffaf4d9"))
			elif season=="Spring" or season=="Autumn":
				draw_rect(Rect2(mote,Vector2(3,2)),Color("#ffcee2d5" if season=="Spring" else "#c44120d8"))
			elif season=="Summer" and dim>0.25:
				draw_circle(Vector2(mote.x,207+sin(age+k)*43),1.5,Color(1,0.95,0.5,absf(sin(k+age))))
	for i in range(occupants.size()):
		if _foot(i).y<=avatar.y: _animal(i,selected)
	_farmer()
	for i in range(occupants.size()):
		if _foot(i).y>avatar.y: _animal(i,selected)
	draw_style_box(panel,Rect2(10,9,198,27))
	draw_style_box(panel,Rect2(470,9,160,27))
	_line("%s   %d/%d마리  ·  %s" % [State.Housing.SPECS[house_id].label,occupants.size(),farm.housing_capacity(house_id),Sun.format_time(farm.minute_of_day)],13,27,192,13,IVORY)
	_line("V 관리",471,27,73,12,GOLD)
	_line("Esc 나가기",545,27,84,12,IVORY)
	draw_style_box(panel,Rect2(10,315,620,36))
	var hint := "방향키로 걷거나 가축을 클릭해 보세요." if occupants.size()>0 else "아직 비어 있어요. V로 가축을 들여오세요."
	var implement := care_implement if notice_left>0 else ""
	if selected>=0:
		var ref: Vector2i = occupants[selected]
		var m := _member(selected)
		if notice_left<=0: implement = Tools.care_tool(ref.x,m.state)
		var action := "E 먹이 주기" if m.state==0 else ("E %s 받기" % State.HOUSING_PRODUCTS[ref.x] if m.state==2 else "%s 준비 중 · %d초" % [State.HOUSING_PRODUCTS[ref.x],ceili(State.production_real_seconds(m.timer))])
		hint = "%s %d  ·  %s" % [State.Housing.NAMES[ref.x],ref.y+1,action]
	if implement not in ["","hand"]:
		draw_style_box(panel,Rect2(218,9,242,27))
		Art.sprite(self,"implements",Belt.art_index(implement),Rect2(232,11,24,22))
		_line("자동 도구  ·  "+Belt.name_for(implement),257,27,189,12,GOLD)
	_line(notice if notice_left>0 else hint,21,337,435,13,GOLD if notice_left>0 or selected>=0 else IVORY)
	_line("사료 %d개   ·   기력 %d" % [farm.item_count("feed"),farm.vitals.stamina],465,337,154,12,IVORY)
