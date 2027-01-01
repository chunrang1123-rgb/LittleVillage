extends SceneTree
const Scene=preload("res://scenes/main.tscn")
const Art=preload("res://scripts/minhwa_art.gd")
var checks:=0
var failures:=0
var base:="user://album_%d_%d_"%[OS.get_process_id(),Time.get_ticks_usec()]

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
	var world=create_world()
	var album=world.country_album
	var farm=world.state
	world._present_title()
	world.title_screen.options[0].grab_focus()
	await process_frame
	check(album.title_button.is_visible_in_tree() and not album.visible,"title shortcut")
	tap(KEY_SLASH)
	check(album.visible and paused and album.credits and album.rows.is_empty(),"credits only before loading")
	var reader:TextEdit=album.reader
	check(not reader.editable and reader.text.contains(Engine.get_license_text()),"Godot license text")
	reader.select(0,0,0,6)
	check(reader.get_selected_text()=="Little","selection")
	tap(KEY_COMMA)
	check(not world.pc_options.visible and album.visible,"no setting overlay")
	tap(KEY_TAB)
	var credit:Dictionary=Engine.get_copyright_info()[0]
	check(album.page==1 and reader.text.contains(credit.name) and reader.text.contains(credit.parts[0].copyright[0]),"attribution")
	await process_frame
	reader.scroll_vertical=20
	check(reader.scroll_vertical>0,"scrollable")
	tap(KEY_3)
	var licenses:=Engine.get_license_info()
	for key in licenses:
		check(reader.text.contains(licenses[key].replace("\r","")),"license "+key)
	tap(KEY_ESCAPE)
	check(not album.visible and not paused and root.gui_get_focus_owner()==world.title_screen.options[0],"restore title")
	mouse(Vector2(550,64),true)
	mouse(Vector2(550,64),false)
	check(album.visible and album.page==0,"click to reopen")
	mouse(Vector2(567,30),true)
	mouse(Vector2(567,30),false)
	tap(KEY_COMMA)
	tap(KEY_SLASH)
	check(not album.visible and world.pc_options.visible,"respect settings")
	tap(KEY_ESCAPE)
	world.title_screen.hide()
	farm.start_farm()
	farm.companion.adopt("dog")
	world._refresh_land()
	world.player=world.START_POSITION
	var before:Dictionary=farm.snapshot()
	tap(KEY_SLASH)
	check(paused and album.visible and world._modal_open() and not album.credits and album.rows.size()==12,"farm album")
	for row in album.rows:
		check(row.value<row.goal,"stamp starts incomplete "+row.title)
	tap(KEY_LEFT)
	check(album.selected==11,"wrap")
	mouse(Vector2(270,172),true)
	mouse(Vector2(270,172),false)
	check(album.selected==7,"mouse selection")
	tap(KEY_TAB)
	check(album.credits and album.page==0,"credits from farm")
	tap(KEY_TAB)
	check(not album.credits and album.selected==7,"selection retained")
	tap(KEY_ESCAPE)
	check(not paused and not world._modal_open() and before==farm.snapshot(),"no mutation")
	farm.train_class("farm")
	farm.add_item("wood",5)
	farm.coins=1200
	for id in farm.garden.IDS:farm.garden.buy(farm,id)
	tap(KEY_SLASH)
	for i in [0,6]:
		check(album.rows[i].value>=album.rows[i].goal,"stamp earned "+album.rows[i].title)
	var restored=preload("res://scripts/game_state.gd").new()
	check(restored.restore(farm.snapshot()) and album.stamps(restored)==album.rows,"derived stamps persist after restore")
	check(not FileAccess.file_exists(world.manual_path) and not FileAccess.file_exists(world.night_path),"no saves")
	world.queue_free()
	await process_frame
	check(not paused,"paused cleanup")
	Art.clear_cache()
	print("COUNTRY ALBUM ",checks," checks, ",failures," failures")
	quit(int(failures>0))
