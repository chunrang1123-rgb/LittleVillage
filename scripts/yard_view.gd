extends CanvasLayer
## The editor owns no persistent data. Mouse and keyboard share one grid and
## the same quote, including reclaimed stock, upgrade credit and blocked cells.
const Yard=preload("res://scripts/farmyard.gd")
const Art=preload("res://scripts/farmyard_art.gd")
const INK:=Color("153a34")
const PAPER:=Color("f9eccb")
const GOLD:=Color("ffcd76")
const MINT:=Color("9ce7bd")
const ROSE:=Color("ffb092")
const CLOSE:=Rect2(563,8,68,26)
const MODE:=Rect2(463,8,94,26)
const VIEW:=Rect2(0,36,640,247)
class Overlay extends Control:
	var editor
	func _draw()->void:editor.paint(self)
var board:=Overlay.new()
var host
var index:=0
var cursor:=Vector2.ZERO
var anchor:=Vector2.INF
var note:=""
var before:={}
var plan:={}
var _hover:=false

func setup(world)->void:
	host=world
	layer=92
	board.editor=self
	board.size=Vector2(640,360)
	board.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(board)
	hide()

func open_board()->void:
	if visible or not host.state.frontier:return
	var cam:Camera2D=host.camera
	before={"zoom":cam.zoom,"offset":cam.offset,"right":cam.limit_right,"hud":host.hud_clock.get_parent().visible}
	cam.zoom=Vector2.ONE*0.92
	cam.offset=Vector2.ZERO
	cam.limit_right+=90
	host.walking=false
	host.move_velocity=Vector2.ZERO
	host.hud_clock.get_parent().hide()
	anchor=Vector2.INF
	_hover=false
	show()
	_move(host.player.clamp(Vector2(-213,-102),Vector2(1419,594)),true)

func _close()->void:
	hide()
	anchor=Vector2.INF
	var cam:Camera2D=host.camera
	cam.zoom=before.zoom
	cam.offset=before.offset
	cam.limit_right=before.right
	cam.position=host._camera_focus(host.player,cam.zoom.x)
	cam.force_update_scroll()
	host.hud_clock.get_parent().visible=before.hud
	host._update_hud()
	host.queue_redraw()

func _move(p:Vector2,frame:=false)->void:
	var target:=Yard.snap(p)
	if not Yard._in_bounds(target):return
	cursor=target
	var screen:Vector2=host.get_global_transform_with_canvas()*cursor
	if frame or (not _hover and not Rect2(26,57,588,174).has_point(screen)):
		host.camera.position=cursor+Vector2(0,21)
		host.camera.force_update_scroll()
		host.queue_redraw()
	_refresh()

func _choose(i:int)->void:
	index=posmod(i,Yard.IDS.size())
	anchor=Vector2.INF
	_refresh()

func _span()->Array:
	if anchor==Vector2.INF:return [cursor]
	var delta:=cursor-anchor
	var dx:=int(delta.x/Yard.TILE)
	var dy:=int(delta.y/Yard.TILE)
	var result:=[]
	# Fence: closed rectangle. Road: shortest right-angle walk, horizontal first.
	for i in absi(dx)+1:
		var a:=anchor+Vector2(i*signi(dx)*Yard.TILE,0)
		result.append(a)
		if index>=4 and dy!=0:result.append(a+Vector2(0,delta.y))
	for j in range(1,absi(dy)+int(index<4)):
		var b:=anchor+Vector2(delta.x,j*signi(dy)*Yard.TILE)
		result.append(b)
		if index>=4 and dx!=0:result.append(b-Vector2(delta.x,0))
	return result

func _refresh()->void:
	note=""
	plan=host.state.yard.plan(host.state,_span(),Yard.IDS[index])
	plan.defense=host.state.yard.defense(cursor)
	plan.inspection=""
	if anchor==Vector2.INF and plan.reason!="":
		var f=host.state
		for id in f.site_plan.ids(f):
			if id!="coop" and not id.begins_with("plot"):continue
			var at:Vector2=f.site_plan.at(f,id)
			if not f.site_plan.rect(f,id,at).has_point(cursor):continue
			var label:String=f.site_plan.label(id)
			if id.begins_with("plot"):
				var crop:String=f.crop_ids[int(id.substr(4))]
				if crop in f.CROPS:label+="  ·  "+f.CROPS[crop].label
			var guard:String="울타리 방어 %d%%"%f.yard.defense(at)
			if preload("res://scripts/field_plan.gd").safe(at):guard="안전한 마당"
			elif id!="coop" and f.yard.near(at,"scarecrow",96):guard+="   +   허수아비"
			plan.inspection=label+"     |     "+guard
			break
	board.queue_redraw()

func _range()->void:
	if index>=8:return
	anchor=cursor if anchor==Vector2.INF else Vector2.INF
	_refresh()

func _place(remove:=false)->void:
	if remove and anchor!=Vector2.INF:
		_range()
		return
	_refresh()
	if not remove and plan.reason!="":
		note=plan.reason
		return
	var f=host.state
	var id:String="" if remove else Yard.IDS[index]
	var todo:Array=[cursor] if remove else plan.todo
	var cash:int=f.coins
	var issue:String=f.yard.apply_order(f,todo,id)
	if issue!="":
		note=issue
		board.queue_redraw()
		return
	anchor=Vector2.INF
	_refresh()
	note="거뒀어요." if remove else "%s  %d칸  ·  %d원 사용"%[Yard.LABELS[index],todo.size(),cash-f.coins]
	host.queue_redraw()

func handle(event:InputEvent)->void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		var p:Vector2=event.position
		_hover=true
		if VIEW.has_point(p):
			var cell:=Yard.snap(host.get_global_transform_with_canvas().affine_inverse()*p)
			if cell!=cursor and Yard._in_bounds(cell):_move(cell)
		if event is InputEventMouseMotion or not event.pressed:return
		match event.button_index:
			MOUSE_BUTTON_WHEEL_DOWN:_choose(index+1)
			MOUSE_BUTTON_WHEEL_UP:_choose(index-1)
			MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT:
				if CLOSE.has_point(p):_close()
				elif MODE.has_point(p):_range()
				elif p.y>=286 and p.y<331 and p.x>=14 and p.x<626:_choose(int((p.x-14)/51))
				elif VIEW.has_point(p):
					if Yard.snap(host.get_global_transform_with_canvas().affine_inverse()*p)!=cursor:return
					if event.shift_pressed and anchor==Vector2.INF and index<8:_range()
					else:_place(event.button_index==MOUSE_BUTTON_RIGHT)
		return
	if not event is InputEventKey or not event.pressed:return
	_hover=false
	var key:int=event.physical_keycode if event.physical_keycode else event.keycode
	match key:
		KEY_UP,KEY_W:_move(cursor+Vector2.UP*Yard.TILE)
		KEY_DOWN,KEY_S:_move(cursor+Vector2.DOWN*Yard.TILE)
		KEY_LEFT,KEY_A:_move(cursor+Vector2.LEFT*Yard.TILE)
		KEY_RIGHT,KEY_D:_move(cursor+Vector2.RIGHT*Yard.TILE)
	if event.echo:return
	match key:
		KEY_ESCAPE,KEY_APOSTROPHE:
			if anchor!=Vector2.INF:_range()
			else:_close()
		KEY_E:_choose(index+1)
		KEY_Q:_choose(index-1)
		KEY_TAB:_choose(index+4)
		KEY_R:_range()
		KEY_SPACE,KEY_ENTER,KEY_KP_ENTER:_place()
		KEY_DELETE,KEY_BACKSPACE:_place(true)
		KEY_HOME:_move(host.player.clamp(Vector2(-213,-102),Vector2(1419,594)),true)
		KEY_1,KEY_2,KEY_3,KEY_4:_choose(index-index%4+key-KEY_1)

func _box(c,r:Rect2,bg:Color,line:Color)->void:
	var style:=StyleBoxFlat.new()
	style.bg_color=bg
	style.border_color=line
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	c.draw_style_box(style,r)

func _text(c,x:int,y:int,w:int,s:String,color:Color= PAPER,size:=11)->void:
	c.draw_string(host.world_font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER,w,size,color)

func paint(c)->void:
	if not visible or plan.is_empty():return
	var mat:Transform2D=host.get_global_transform_with_canvas()
	var f=host.state
	var tile:=Yard.TILE*float(host.camera.zoom.x)
	var center:=mat*cursor
	var selected:String=Yard.IDS[index]
	if index==10:c.draw_arc(center,tile*4,0,TAU,64,Color(MINT,0.9),1.5)
	for p in plan.points:
		var box:=Rect2(mat*p-Vector2.ONE*tile/2,Vector2.ONE*tile)
		var tint:=ROSE if p in plan.bad and plan.inspection=="" else MINT
		c.draw_rect(box,Color(tint,0.26))
		c.draw_rect(box,tint,false,1.5)
	c.draw_rect(Rect2(center-Vector2.ONE*(tile/2+2),Vector2.ONE*(tile+4)),GOLD,false,2)
	_box(c,Rect2(9,8,448,26),INK,Color("64977b"))
	_text(c,14,26,89,"마당 손질",GOLD,13)
	_text(c,103,26,143,["길 놓기","울타리","마당 시설"][index/4]+"  ·  "+Yard.LABELS[index],PAPER,12)
	_text(c,247,26,114,Yard.PERKS[index],MINT)
	_text(c,360,26,94,"%d원"%f.coins,GOLD,12)
	if index<8:
		_box(c,MODE,INK,MINT)
		_text(c,464,26,92,"R  범위 취소" if anchor!=Vector2.INF else "R  이어 놓기")
	_box(c,CLOSE,INK,PAPER)
	_text(c,563,26,68,"Esc  닫기")
	var msg:String=note if note!="" else plan.reason
	var inside:="안쪽 방어 %d%%"%plan.defense if plan.defense>0 else "방어 없음"
	if preload("res://scripts/field_plan.gd").safe(cursor):inside="안전한 마당"
	elif index==9 and f.yard.near(cursor,"flowers",36.0):inside="꽃쉼터 · 기력 +2"
	if msg=="":msg="%d칸  ·  %d원     |     보관 %d개     |     %s"%[plan.todo.size(),plan.price,f.yard.stock(selected),inside]
	if plan.inspection!="" and note=="":msg=plan.inspection
	elif plan.defense>0 and note=="" and plan.reason=="이미 놓여 있어요.":msg+="   ·   "+inside
	var py:=44 if center.y>232 else 252
	_box(c,Rect2(131,py,378,24),INK,MINT)
	_text(c,135,py+17,370,msg,ROSE if note=="" and plan.reason!="" and plan.inspection=="" else PAPER,12)
	_box(c,Rect2(9,282,622,72),INK,Color("64977b"))
	for i in Yard.IDS.size():
		var x:=14+i*51
		var active:bool=i==index
		var accent:Color=[Color("e8d3ad"),Color("d2dfb6"),Color("bfded6")][i/4]
		_box(c,Rect2(x,287,48,42),GOLD if active else accent,Color.WHITE if active else INK)
		Art.piece(c,Vector2(x+24,304 if i<4 else 309),Yard.IDS[i],3,0.0,false,0.8)
		var count:int=f.yard.stock(Yard.IDS[i])
		_text(c,x,325,48,"보관 %d"%count if count>0 else "%d원"%Yard.PRICES[i],INK,10)
	_text(c,16,346,608,"방향키 이동     Q/E 선택     Tab 종류     클릭·Space 설치     우클릭·Del 거두기     Home 내 위치",PAPER,11)
