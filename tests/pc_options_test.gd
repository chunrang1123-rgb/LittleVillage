extends SceneTree
## Title/fluid pause handoff, hardware preferences and non-destructive input.
const Scene=preload("res://scenes/main.tscn")
const Options=preload("res://scripts/pc_options.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var checks:=0
var failures:=0
var base:="user://pcs_%d_%d_"%[OS.get_process_id(),Time.get_ticks_usec()]

func _initialize()->void:_run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		printerr("FAIL ",label)
		failures+=1

func tap(k:Key,alt:=false)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.physical_keycode=k
		e.keycode=k
		e.pressed=down
		e.alt_pressed=alt
		root.push_input(e,true)

func mouse(p:Vector2,down:bool,button:=MOUSE_BUTTON_LEFT)->void:
	var e:=InputEventMouseButton.new()
	e.pressed=down
	e.button_index=button
	e.position=p
	root.push_input(e,true)

func create_world():
	var world=Scene.instantiate()
	world.options_path=base+"prefs.cfg"
	world.night_path=base+"night.json"
	world.manual_path=base+"manual.json"
	root.add_child(world)
	world.set_physics_process(false)
	return world

func _run()->void:
	var master_db:=AudioServer.get_bus_volume_db(0)
	var master_mute:=AudioServer.is_bus_mute(0)
	var world=create_world()
	var pc=world.pc_options
	var path:String=pc._path()
	world._present_title()
	world.title_screen.options[0].grab_focus()
	await process_frame
	check(pc.title_button.is_visible_in_tree() and not pc.visible,"title shortcut")
	tap(KEY_COMMA)
	check(pc.visible and paused and world.title_screen.visible,"menu freezes title")
	tap(KEY_N)
	check(not world.outing.visible,"preview input blocked")
	tap(KEY_LEFT)
	check(pc.volume==95 and AudioServer.get_bus_volume_db(0)<0,"keyboard master volume")
	mouse(Vector2(201,88),true)
	check(pc.volume==0 and AudioServer.is_bus_mute(0),"mute at slider minimum")
	var motion:=InputEventMouseMotion.new()
	motion.position=Vector2(262.5,91)
	root.push_input(motion,true)
	mouse(motion.position,false)
	check(pc.volume==50 and not AudioServer.is_bus_mute(0),"drag restores sound")
	tap(KEY_DOWN)
	tap(KEY_RIGHT)
	check(not world.music_enabled,"same music control")
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	check(pc.fullscreen,"fullscreen requested")
	tap(KEY_DOWN)
	tap(KEY_RIGHT)
	check(not pc.fullscreen and pc.window_width==960,"windowed resolution")
	tap(KEY_DOWN)
	tap(KEY_RIGHT)
	check(world.gentle and world.title_screen.reduced,"reduced movement")
	tap(KEY_DOWN)
	tap(KEY_RIGHT)
	check(pc.farm_speed==0.5,"leisure pace")
	pc._set_focus_pause(true)
	tap(KEY_ESCAPE)
	check(pc.visible and paused,"no accidental input out of focus")
	pc._set_focus_pause(false)
	check(pc.visible and paused,"keep menu paused after focus returns")
	tap(KEY_ESCAPE)
	check(not pc.visible and not paused and world.title_screen.visible,"escape returns to title")
	check(root.gui_get_focus_owner()==world.title_screen.options[0],"title focus")
	check(FileAccess.file_exists(path) and FileAccess.file_exists(world.options_path),"isolated settings saved")
	check(not FileAccess.file_exists(world.manual_path) and not FileAccess.file_exists(world.night_path),"no farm data written")
	mouse(Vector2(558,29),true)
	mouse(Vector2(558,29),false)
	check(pc.visible and paused,"title button opens preference panel")
	mouse(Vector2(558,29),true,MOUSE_BUTTON_RIGHT)
	mouse(Vector2(558,29),false,MOUSE_BUTTON_RIGHT)
	check(not pc.visible and world.title_screen.visible,"right button returns to title")
	tap(KEY_ENTER,true)
	check(pc.fullscreen and world.title_screen.visible and not world.guardians_view.visible,"Alt+Enter does not start")
	tap(KEY_ENTER,true)
	world.title_screen.hide()
	world.state.start_farm()
	world.state.companion.adopt("dog")
	world._refresh_land()
	world.player=world.START_POSITION
	var before:Dictionary=world.state.snapshot()
	tap(KEY_COMMA)
	check(pc.visible and world._modal_open(),"open in yard")
	for k in [KEY_K,KEY_E,KEY_R,KEY_T,KEY_1,KEY_L,KEY_J,KEY_B,KEY_M,KEY_F12]:tap(k)
	check(pc.visible and not world.book.visible and not FileAccess.file_exists(world.manual_path),"underlying keys blocked")
	check(world.state.snapshot()==before and not world.music_enabled,"opening settings cannot spend or change time")
	mouse(Vector2(520,310),true)
	mouse(Vector2(520,310),false)
	check(not paused and not world._modal_open(),"mouse close")
	var minutes:int=world.state.minute_of_day
	world._physics_process(8.0)
	check(world.state.minute_of_day==minutes+4,"walking time passes at half speed")
	tap(KEY_ESCAPE)
	check(world.book.visible,"journal pause")
	tap(KEY_COMMA)
	check(pc.visible and paused,"open above journal")
	tap(KEY_ESCAPE)
	check(world.book.visible and not pc.visible and not paused,"close to journal")
	tap(KEY_ESCAPE)
	pc._set_focus_pause(true)
	check(paused,"app focus pause")
	pc._set_focus_pause(false)
	check(not paused,"resume on focus")
	paused=true
	pc._set_focus_pause(true)
	pc._set_focus_pause(false)
	check(paused,"respect external pause")
	paused=false
	tap(KEY_I)
	tap(KEY_COMMA)
	check(world.pack.visible and not pc.visible,"do not intercept other dialogs")
	world.queue_free()
	await process_frame
	check(not paused and AudioServer.is_bus_mute(0)==master_mute and is_equal_approx(AudioServer.get_bus_volume_db(0),master_db),"restore engine on exit")
	world=create_world()
	pc=world.pc_options
	check(pc.volume==50 and not pc.fullscreen and pc.window_width==960 and pc.farm_speed==0.5,"reload local preferences")
	check(world.gentle and not world.music_enabled,"reload existing preferences")
	var cfg:=ConfigFile.new()
	cfg.set_value("pc","fullscreen","true")
	cfg.set_value("pc","slow_farm",1)
	cfg.set_value("pc","width",9000)
	cfg.set_value("pc","volume",-22)
	cfg.save(path)
	world.queue_free()
	await process_frame
	world=create_world()
	pc=world.pc_options
	check(pc.volume==100 and not pc.fullscreen and pc.window_width==0 and pc.farm_speed==1.0,"ignore malformed hardware preferences")
	for screen in [Vector2i(3840,2160),Vector2i(1920,1030),Vector2i(1366,728),Vector2i(1024,620),Vector2i(800,550)]:
		for request in Options.SIZES:
			var fit:=Options.fit_size(screen,request)
			check(fit.x*9==fit.y*16 and fit.x<=screen.x-20 and fit.y<=screen.y-60,"fits "+str(screen))
	pc.open_menu()
	world.queue_free()
	await process_frame
	check(not paused,"clean up while menu is open")
	for suffix in ["prefs.cfg","prefs.cfg.pc.cfg","manual.json","night.json"]:
		if FileAccess.file_exists(base+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(base+suffix))
	Art.clear_cache()
	print("PC OPTIONS ",checks," checks, ",failures," failures")
	quit(int(failures>0))
