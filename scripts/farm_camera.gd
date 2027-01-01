extends Node
## Compose a postcard without changing the saved play zoom, clock or position.
var active:=false
var busy:=false
var host
var focus:=Vector2.ZERO
var lens:=Vector2.ONE
var offset:=Vector2.ZERO
var shutter:=0
var hint:PanelContainer
const FOLDER:="user://photos"

func setup(world)->void:
	host=world
	var layer:=CanvasLayer.new()
	layer.layer=92
	add_child(layer)
	hint=PanelContainer.new()
	hint.hide()
	hint.position=Vector2(85,320)
	hint.custom_minimum_size=Vector2(470,26)
	var plate:=StyleBoxFlat.new()
	plate.set_corner_radius_all(8)
	plate.bg_color=Color("193632e6")
	hint.add_theme_stylebox_override("panel",plate)
	var label:=Label.new()
	label.text="방향키 이동   ·   휠 또는 + − 확대/축소   ·   Enter 사진 저장   ·   Esc 돌아가기"
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font",host.world_font)
	label.add_theme_font_size_override("font_size",12)
	hint.add_child(label)
	layer.add_child(hint)

func _input(event:InputEvent)->void:
	if not is_instance_valid(host) or host.unfocused:return
	var k:=0
	if event is InputEventKey and event.pressed and not event.echo:
		k=event.physical_keycode if event.physical_keycode else event.keycode
	if not active:
		if k!=KEY_BRACKETLEFT or host._modal_open() or host.field_view.mode>=0:return
		active=true
		focus=host.camera.position
		lens=host.camera.zoom
		offset=host.camera.offset
		host.camera.offset=Vector2.ZERO
		host.walking=false
		host.move_velocity=Vector2.ZERO
		host.hud_clock.get_parent().hide()
		get_viewport().set_input_as_handled()
		hint.show()
		shutter=0
		host.queue_redraw()
		return
	get_viewport().set_input_as_handled()
	if busy:return
	if k in [KEY_ESCAPE,KEY_BRACKETLEFT]:
		_leave()
		return
	if k in [KEY_ENTER,KEY_KP_ENTER]:
		_shoot()
		return
	var diff:=0
	if k in [KEY_EQUAL,KEY_PLUS,KEY_KP_ADD]:diff=1
	if k in [KEY_MINUS,KEY_KP_SUBTRACT]:diff=-1
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:diff=1
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:diff=-1
	if diff:
		host.camera.zoom=Vector2.ONE*clampf(host.camera.zoom.x+0.12*diff,0.62,1.9)
		host.queue_redraw()

func _physics_process(delta:float)->void:
	if not active or busy or host.unfocused:return
	shutter+=1
	if shutter>=165:hint.hide()
	var d:=Vector2(Input.get_axis("ui_left","ui_right"),Input.get_axis("ui_up","ui_down")).limit_length()
	if d!=Vector2.ZERO:
		host.camera.position=(host.camera.position+d*delta*156.0/host.camera.zoom.x).clamp(Vector2.ZERO,host.MAP)
		host.queue_redraw()

func _leave()->void:
	hint.hide()
	host.camera.position=focus
	host.camera.zoom=lens
	host.camera.offset=offset
	host.hud_clock.get_parent().show()
	host.queue_redraw()
	active=false
	busy=false

func _shoot()->void:
	busy=true
	hint.hide()
	var folder:=ProjectSettings.globalize_path(FOLDER)
	var error:=ERR_UNAVAILABLE
	if DisplayServer.get_name()!="headless" and DirAccess.make_dir_recursive_absolute(folder)==OK:
		await RenderingServer.frame_post_draw
		var frame:=get_viewport().get_texture().get_image()
		if frame and not frame.is_empty():
			var name:="Solnae_%04d_%s_%d.png"%[host.state.day,Time.get_datetime_string_from_system().replace(":","-"),Time.get_ticks_msec()]
			var path:=folder.path_join(name)
			if not FileAccess.file_exists(path):error=frame.save_png(path)
	_leave()
	host._notify("사진을 저장했어요. 저장 폴더 안의 photos에서 확인하세요." if error==OK else "사진을 저장할 수 없어요. 창과 저장 공간을 확인해 주세요.")
