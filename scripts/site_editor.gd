extends CanvasLayer
## The footprint is just a preview. Only a confirmed move changes the save.
class Board extends Control:
	var editor
	func _draw()->void:editor.paint(self)

const DARK:=Color("153e3bf7")
const MILK:=Color("fff4cf")
const MINT:=Color("a1f4ce")
const GOLD:=Color("ffce78")
const CORAL:=Color("ffad94")
const OK:=Rect2(511,263,115,28)
const BACK:=Rect2(511,294,115,20)
const NEXT:=Rect2(599,16,27,20)
const PREV:=Rect2(511,16,27,20)
var board:=Board.new()
var host
var active:=false
var keys:Array=[]
var index:=0
var first:=0
var id:=""
var target:=Vector2.ZERO
var prev_zoom:=Vector2.ONE
var prev_offset:=Vector2.ZERO
var prev_right:=0
const Wings=preload("res://scripts/home_wings.gd")
const Villa=preload("res://scripts/villa.gd")
const Sun=preload("res://scripts/seasonal_light.gd")
var preview:Texture2D
var history:Array=[]
var note:=""
var dragging:=false

func setup(world)->void:
	host=world
	layer=93
	board.editor=self
	board.size=Vector2(640,360)
	board.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(board)
	hide()

func _open()->void:
	keys=host.state.site_plan.ids(host.state)
	if keys.is_empty():return
	active=true
	history.clear()
	prev_zoom=host.camera.zoom
	prev_offset=host.camera.offset
	prev_right=host.camera.limit_right
	host.camera.limit_right=prev_right+264
	preview=null
	var f=host.state
	if f.interior.finish>0:
		preview=ImageTexture.create_from_image(Villa.bake(f.interior.finish,f._season_index(),Sun.darkness(f.day,f.minute_of_day)>0.22))
	host.walking=false
	host.move_velocity=Vector2.ZERO
	host.hud_clock.get_parent().hide()
	host.camera.offset=Vector2.ZERO
	host.camera.zoom=Vector2.ONE*0.62
	show()
	_select(0)

func _close()->void:
	active=false
	dragging=false
	hide()
	host.camera.offset=prev_offset
	host.camera.limit_right=prev_right
	preview=null
	host.camera.zoom=prev_zoom
	host.camera.position=host._camera_focus(host.player,prev_zoom.x)
	host.camera.force_update_scroll()
	host.hud_clock.get_parent().show()
	host._update_hud()
	host.queue_redraw()

func _frame()->void:
	var cam:Camera2D=host.camera
	if host.state.site_plan.YARD.has_point(target):
		cam.position=Vector2(309,163)
	else:
		cam.position=Vector2(clampf(target.x+98,252,1230),clampf(target.y-49,25,512))
	cam.force_update_scroll()
	host.queue_redraw()

func _here()->Vector2:
	return host.state.site_plan.at(host.state,id)

func _select(which:int)->void:
	index=posmod(which,keys.size())
	id=keys[index]
	first=clampi(index-4,0,maxi(0,keys.size()-10))
	target=_here()
	note=""
	dragging=false
	_frame()
	board.queue_redraw()

func _commit(undo:=false)->void:
	var current:=_here()
	if target==current:return
	var issue:String=host.state.site_plan.move(host.state,id,target)
	if not issue.is_empty():
		note=issue
		return
	if undo:history.pop_back()
	else:history.append([id,current])
	host._refresh_land()
	host.pin_name=""
	host.player=host._open_spot(host.player)
	host.pet_at=host._open_spot(host.pet_at)
	host.queue_redraw()
	note="직전 배치를 되돌렸어요." if undo else "옮겼어요. U로 되돌릴 수 있어요."
	_frame()

func _undo()->void:
	if history.is_empty():
		note="이번에 옮긴 시설이 없어요."
		return
	var last:Array=history.back()
	_select(keys.find(last[0]))
	target=last[1]
	_commit(true)

func _step(d:Vector2)->void:
	target=(target+d).clamp(Vector2(-237,-132),Vector2(1436,616))
	note=""
	var p:Vector2=host.get_global_transform_with_canvas()*target
	if not Rect2(28,65,443,230).has_point(p):
		host.camera.position=target+Vector2(95,-22)
		host.camera.force_update_scroll()
		host.queue_redraw()

func _zone(which:int)->void:
	target=[Vector2(222,111),Vector2(1040,69),Vector2(248,516)][which]
	note=""
	_frame()

func _cancel()->void:
	if _here()!=target:_select(index)
	else:_close()

func _click(p:Vector2)->void:
	if Rect2(304,9,193,30).has_point(p):_zone(clampi(floori((p.x-304)/64),0,2))
	elif Rect2(523,325,111,27).has_point(p):_cancel()
	elif NEXT.has_point(p):_select(index+1)
	elif PREV.has_point(p):_select(index-1)
	elif OK.has_point(p):_commit()
	elif BACK.has_point(p):_undo()
	elif p.x>=505:
		if p.y>=41 and p.y<251:_select(first+floori((p.y-41)/21))
	elif p.y>42 and p.y<299:
		var f=host.state
		var pt:Vector2=(host.get_global_transform_with_canvas().affine_inverse()*p).round()
		if _here()==target:
			for k in keys:
				if f.site_plan.rect(f,k,f.site_plan.at(f,k)).has_point(pt):
					if k!=id:
						_select(keys.find(k))
						return
					break
		target=pt
		dragging=true
		note=""

func _input(event:InputEvent)->void:
	var k:=0
	if event is InputEventKey and event.pressed:
		k=event.physical_keycode if event.physical_keycode else event.keycode
	if not active:
		if k not in [KEY_INSERT,KEY_BACKSLASH] or event.echo or host.unfocused:return
		if not host.state.frontier or host._modal_open() or host.field_view.mode>=0:return
		_open()
		get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if event is InputEventMouseButton:
		dragging=false
		if not event.pressed:return
		match event.button_index:
			MOUSE_BUTTON_LEFT:_click(event.position)
			MOUSE_BUTTON_RIGHT:_select(index)
			MOUSE_BUTTON_WHEEL_UP:_select(index-1)
			MOUSE_BUTTON_WHEEL_DOWN:_select(index+1)
	elif event is InputEventMouseMotion:
		if not dragging:return
		if event.position.x<501 and event.position.y>42 and event.position.y<299:
			target=(host.get_global_transform_with_canvas().affine_inverse()*event.position).round()
	elif k!=0:
		if event.echo and k not in [KEY_RIGHT,KEY_LEFT,KEY_UP,KEY_DOWN]:return
		var amount:=1 if event.shift_pressed else (36 if event.ctrl_pressed else 12)
		match k:
			KEY_INSERT,KEY_BACKSLASH:_close()
			KEY_ESCAPE:_cancel()
			KEY_TAB,KEY_E:_select(index+(-1 if event.shift_pressed else 1))
			KEY_Q:_select(index-1)
			KEY_1,KEY_2,KEY_3:_zone(k-KEY_1)
			KEY_U:_undo()
			KEY_RIGHT:_step(Vector2.RIGHT*amount)
			KEY_LEFT:_step(Vector2.LEFT*amount)
			KEY_UP:_step(Vector2.UP*amount)
			KEY_DOWN:_step(Vector2.DOWN*amount)
			KEY_ENTER,KEY_KP_ENTER:_commit()
			KEY_R:
				target=host.state.site_plan.default_at(host.state,id)
				note=""
				_frame()
			KEY_SPACE:
				var p:Vector2=host.state.site_plan.suggest(host.state,id)
				if p.is_finite():
					target=p
					note=""
					_frame()
				else:note="빈자리를 먼저 마련해 주세요."
	else:return
	board.queue_redraw()

func _box(c:Control,r:Rect2,color:Color,corner:=5)->void:
	var bg:=StyleBoxFlat.new()
	bg.bg_color=color
	bg.set_corner_radius_all(corner)
	c.draw_style_box(bg,r)

func _line(c:Control,x:int,y:int,s:String,color:=MILK,sz:=11)->void:
	c.draw_string(host.world_font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,color)

func paint(c:Control)->void:
	if not active:return
	var f=host.state
	var plan=f.site_plan
	var tf:Transform2D=host.get_global_transform_with_canvas()
	var spot:Rect2=tf*plan.rect(f,id,target)
	var issue:String=plan.check(f,id,target)
	var color:=MINT if issue=="" else CORAL
	var current:=_here()
	var name_text:String=plan.label(id)
	if target!=current:
		if id=="home":
			var next:Rect2=host._home_bounds()
			next.position+=target-current
			var box:Rect2=tf*next
			if preview:c.draw_texture_rect(preview,box,false,Color(1,1,1,0.84))
			else:Wings.facade(c,Wings.level(f),box)
		c.draw_dashed_line(tf*current,tf*target,MILK,1.4,4,true)
		c.draw_rect(tf*plan.rect(f,id,current),GOLD,false,1.5)
	c.draw_rect(spot,Color(color,0.18))
	c.draw_rect(spot.grow(1),DARK,false,3.0)
	c.draw_rect(spot,color,false,1.6)
	c.draw_circle(tf*target,4.0,DARK)
	c.draw_circle(tf*target,2.5,color)
	for p in [spot.position,spot.end,Vector2(spot.position.x,spot.end.y),Vector2(spot.end.x,spot.position.y)]:
		c.draw_rect(Rect2(p-Vector2(2,2),Vector2(4,4)),color)
	_box(c,Rect2(9,9,290,30),DARK)
	_line(c,20,29,"농장 재배치",GOLD,14)
	_line(c,104,28,"·   "+name_text,MILK,12)
	_line(c,227,28,"비용  0원",MINT)
	_box(c,Rect2(304,9,193,30),DARK)
	_line(c,316,29,"1  마당      2  동쪽 터      3  남쪽 터",MILK,11)
	_box(c,Rect2(504,9,130,311),DARK,8)
	for button in [NEXT,PREV]:_box(c,button,Color("37635a"))
	_line(c,520,31,"‹",MILK,16)
	_line(c,609,31,"›",MILK,16)
	_line(c,549,31,"%02d / %02d"%[index+1,keys.size()],GOLD,11)
	for i in mini(10,keys.size()-first):
		var j:=first+i
		var y:=i*21+41
		if j==index:_box(c,Rect2(511,y,115,20),MINT,4)
		_line(c,518,y+14,plan.label(keys[j]),DARK if j==index else MILK)
		if plan.placed.has(keys[j]):c.draw_circle(Vector2(617,y+10),2.3,DARK if j==index else GOLD)
	_box(c,OK,color if issue=="" and target!=current else Color("396157"))
	_line(c,526,282,"Enter   설치하기",DARK if issue=="" and target!=current else MILK,12)
	_line(c,527,308,"U   되돌리기  %d"%history.size(),GOLD)
	_box(c,Rect2(9,297,488,24),DARK)
	_line(c,19,314,issue if issue!="" else (note if note!="" else ("빈 곳을 클릭하거나 방향키로 자리를 골라요." if current==target else "여기에 놓을 수 있어요.  Enter로 확정하세요.")),color,12)
	_box(c,Rect2(9,325,625,27),DARK)
	_line(c,20,343,"Q E  시설 선택     방향키  이동     Shift  미세 조정     Space  추천     R  기본 위치",MILK,11)
	_box(c,Rect2(523,328,106,21),Color("37635a"))
	_line(c,545,343,"Esc   취소" if target!=current else "Esc   닫기",MILK,11)
