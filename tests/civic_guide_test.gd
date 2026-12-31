extends SceneTree
## Test actual map input and the walkable approaches on both sides of the river.
const Region=preload("res://scripts/region_map.gd")
const Farm=preload("res://scripts/game_state.gd")
const Art=preload("res://scripts/minhwa_art.gd")
const D=preload("res://scripts/district.gd")
var zone:=Region.new()
var checks:=0
var failures:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func tap(k:int)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=k
		e.physical_keycode=k
		e.pressed=down
		root.push_input(e,true)

func click(p:Vector2)->void:
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=zone.guide.get_global_transform_with_canvas()*p
		e.pressed=down
		root.push_input(e,true)

func run()->void:
	var farm:=Farm.new()
	root.add_child(zone)
	await process_frame
	zone.open_region(farm,"village")
	zone.set_process(false)
	var m=zone.guide
	var before:=farm.snapshot()
	for origin in [zone.avatar,zone.GATES.village[1][1]-Vector2(33,0)]:
		zone.avatar=origin
		tap(KEY_M)
		check(m.visible and zone.suspended and not m.civic,"M shows streets")
		var streets:Array=m.entries.duplicate(true)
		tap(KEY_TAB)
		check(m.civic and m.entries.size()==6,"Tab opens six public services")
		click(m.STREETS.get_center())
		check(not m.civic and m.entries==streets,"click returns to unchanged streets")
		click(m.SERVICES.get_center())
		tap(KEY_UP)
		check(m.civic and m.selected==5,"up wraps to hospital")
		for i in D.PUBLIC.size():
			var lot:Array=D.VILLAS[D.PUBLIC[i]]
			var door:=D.entrance(Vector2(lot[1],lot[2]))
			var name_:String=D.OFFICES[i]
			check(m.entries[i][0]==name_ and m.entries[i][1]==door and not zone.blocked(door),"entrance "+name_)
			match i%3:
				0:
					tap(KEY_1+i)
					tap(KEY_ENTER)
				1: click(m._button(i).get_center())
				2: click(m._project(door))
			check(not zone.suspended and not m.visible and m.goal==name_ and m.target==door,"select "+name_)
			var path:PackedVector2Array=m.route.duplicate()
			var clear:=not path.is_empty()
			for point in path:
				if zone.blocked(point): clear=false
			check(clear and path[-1].distance_to(door)<zone.REACH,"walkable route "+name_)
			for point in path:
				zone.move(point-zone.avatar)
			check(zone.avatar.distance_to(door)<zone.REACH and not zone.blocked(zone.avatar),"follow directions "+name_)
			zone.avatar=origin
			tap(KEY_M)
			check(m.civic and m.selected==i,"reopen at "+name_)
			tap(KEY_TAB)
			tap(KEY_TAB)
			check(m.goal==name_ and m.route==path and m.selected==i,"page preview preserves active route")
		tap(KEY_X)
		check(m.goal=="" and m.route.is_empty() and zone.avatar==origin,"cancel without teleport")
	check(farm.snapshot()==before,"no map side effects")
	zone.close_region()
	zone.open_region(farm,"westfield")
	tap(KEY_M)
	tap(KEY_3)
	tap(KEY_TAB)
	click(m.SERVICES.get_center())
	check(not m.civic and m.selected==2 and m.entries[2][1]==D.entrance(D.SITES[2]),"western work map unaffected")
	tap(KEY_ENTER)
	check(not m.route.is_empty() and m.target==D.entrance(D.SITES[2]),"work route still active")
	zone.queue_free()
	await process_frame
	Art.clear_cache()
	print("CIVIC GUIDE ",checks," checks, ",failures," failures")
	quit(int(failures>0))
