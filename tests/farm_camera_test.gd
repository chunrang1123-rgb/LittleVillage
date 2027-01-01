extends SceneTree
const World=preload("res://scenes/main.tscn")
var w
var errors:=0
func _initialize()->void:run.call_deferred()
func tap(k:int)->void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	root.push_input(e,true)
func check(value:bool,label:String)->void:
	if value:return
	printerr("FAIL ",label)
	errors+=1
func run()->void:
	w=World.instantiate()
	w.options_path="user://photo_test_%d.cfg"%OS.get_process_id()
	root.add_child(w)
	w.title_screen.hide()
	w.state.frontier=true
	var before=w.state.minute_of_day
	var old_pos:Vector2=w.player
	var old_zoom:Vector2=w.camera.zoom
	tap(KEY_BRACKETLEFT)
	check(w.farm_camera.active and not w.hud_clock.is_visible_in_tree(),"hidden controls")
	tap(KEY_J)
	tap(KEY_COMMA)
	tap(KEY_SLASH)
	tap(KEY_PERIOD)
	check(not w.book.visible and not w.pc_options.visible and not w.country_album.visible and not w.garden_view.visible,"camera consumes menu keys")
	w._physics_process(12.0)
	check(w.state.minute_of_day==before and w.player==old_pos,"still clock and position")
	for i in 30:tap(KEY_EQUAL)
	check(is_equal_approx(w.camera.zoom.x,1.9),"lens limit")
	tap(KEY_ESCAPE)
	check(w.hud_clock.is_visible_in_tree() and not w.farm_camera.active and w.camera.zoom==old_zoom,"camera restored")
	tap(KEY_BRACKETRIGHT)
	tap(KEY_BRACKETLEFT)
	check(w.improvement_view.visible and not w.farm_camera.active,"open upgrade menu blocks camera")
	tap(KEY_ESCAPE)
	tap(KEY_BRACKETLEFT)
	tap(KEY_ENTER)
	await process_frame
	await process_frame
	check(not w.farm_camera.active and w.hud_clock.is_visible_in_tree(),"shutter returns to game")
	print("CAMERA 7 checks, ",errors," failures")
	w.queue_free()
	await process_frame
	preload("res://scripts/minhwa_art.gd").clear_cache()
	quit(int(errors>0))
