extends SceneTree
const Main=preload("res://scenes/main.tscn")
const Farm=preload("res://scripts/game_state.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var checks:=0
var failures:=0

func _initialize()->void:
	run.call_deferred()

func verify(value:bool,note:String)->void:
	checks+=1
	if not value:
		printerr("FAIL ",note)
		failures+=1

func tap(k:int)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=k
		e.physical_keycode=k
		e.pressed=down
		root.push_input(e,true)

func click(panel:Control,at:Vector2)->void:
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		e.position=panel.get_global_transform_with_canvas()*at
		root.push_input(e,true)

func run()->void:
	var legacy:=Farm.new()
	legacy.guardians.choose("hyeonmu")
	var restored:=Farm.new()
	verify(restored.restore(legacy.snapshot()) and restored.companion.kind=="","legacy farm loads")
	for id in ["cat","dog"]:
		var w=Main.instantiate()
		var base:="user://companion_%s_%s_"%[id,OS.get_process_id()]
		w.options_path=base+"prefs.cfg"
		w.manual_path=base+"manual.json"
		w.night_path=base+"night.json"
		root.add_child(w)
		w.set_physics_process(false)
		w._start_from_title(false)
		var panel=w.guardians_view
		verify(panel.choosing_friend and w._modal_open() and w.state.guardians.pet_count()==0,"adopt first")
		tap(KEY_ESCAPE)
		verify(panel.visible and w.state.companion.kind=="","no accidental adoption")
		if id=="cat":
			tap(KEY_RIGHT)
			tap(KEY_ENTER)
		else:
			click(panel,panel._adopt_card(0).get_center())
			click(panel,panel.ADOPT.get_center())
		var buddy=w.state.companion
		verify(buddy.kind==id and not panel.visible and not w._modal_open(),"adopt "+id)
		verify(not buddy.adopt("cat") and buddy.kind==id,"no changing selection by key echo")
		var snapshot:Dictionary=w.state.snapshot()
		var copy:=Farm.new()
		verify(copy.restore(snapshot) and copy.companion.kind==id,"companion persisted")
		for invalid in ["fox","",3,false,{},null]:
			var broken:=snapshot.duplicate(true)
			broken.companion=invalid
			verify(not copy.restore(broken) and copy.companion.kind==id,"reject invalid companion")
		var positions:={}
		var poses:={}
		for i in 380:
			w._physics_process(1.0/15)
			positions[w.pet_at.round()]=true
			poses[buddy.pose]=true
			verify(not w._is_blocked(w.pet_at),"safe roaming")
			verify(w.Courtyard.YARD.has_point(buddy.spirit_at),"guardian stays at home")
		verify(positions.size()>20 and poses.has(2) and poses.has(3),"sniff, walk, sleep")
		verify(w.state.snapshot().companion==id,"no identity drift")
		var old:Vector2=buddy.spirit_at
		var area=w.regions
		for region in ["village","range","backmountain","coast","plain","creek","reservoir"]:
			verify(area.open_region(w.state,region),"map "+region)
			area.set_process(false)
			for i in 45:
				area._process(1.0/15)
				verify(not area.blocked(area.pet_position),"safe regional companion "+region)
			verify(area.pet_position.distance_to(area.avatar)>18 and area.pet_position.distance_to(area.avatar)<100,"companion spacing "+region)
			verify(buddy.spirit_at==old,"guardian not following on road")
			area.close_region()
		w.queue_free()
		await process_frame
	Art.clear_cache()
	print("COMPANION ",checks," checks, ",failures," failures")
	quit(int(failures>0))
