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

func outings(farm:Farm)->void:
	var m=zone.guide
	var origin:=Vector2(120,179)
	var targets:=[D.GAS]
	for lot in D.ARTS.slice(0,6): targets.append(D.entrance(lot))
	targets.append(m.Park.ENTRY)
	targets.append_array(D.STOPS)
	for lot in D.ARTS.slice(6): targets.append(D.entrance(lot))
	zone.avatar=origin
	tap(KEY_M)
	var main:Array=m.entries.duplicate(true)
	tap(KEY_P)
	check(m.outing and not m.civic and m.entries.size()==targets.size(),"M P opens outings")
	check(m.entries.size()==D.ARTS.size()+D.STOPS.size()+2 and m.entries[0][1]==D.GAS,"gas first")
	tap(KEY_P)
	check(not m.outing and m.entries==main,"P returns to town")
	tap(KEY_TAB)
	click(m.OUTINGS.get_center())
	check(m.outing and not m.civic,"click outings tab from civic map")
	tap(KEY_0)
	check(not m.outing and m.entries[m.selected][1]==zone.SHOPS[3][1],"market hotkey works across pages")
	click(m.OUTINGS.get_center())
	tap(KEY_UP)
	check(m.selected==targets.size()-1,"up wraps to final marker")
	tap(KEY_DOWN)
	check(m.selected==0,"down wraps to station")
	var before:=farm.snapshot()
	for i in targets.size():
		var destination:Vector2=targets[i]
		var name_:String=m.entries[i][0]
		check(m.entries[i][1]==destination and not zone.blocked(destination),"approach "+name_)
		if i in [0,1,4,7,8]:
			tap(KEY_KP_1+i)
			tap(KEY_ENTER)
		elif i%2==0: click(m._button(i).get_center())
		else: click(m._project(destination))
		check(m.goal==name_ and m.target==destination and not m.visible and not zone.suspended,"guide "+name_)
		var path:PackedVector2Array=m.route.duplicate()
		var clear:=not path.is_empty()
		for point in path:
			if zone.blocked(point): clear=false
			zone.move(point-zone.avatar)
		check(clear and zone.avatar.distance_to(destination)<zone.REACH and not zone.blocked(zone.avatar),"walk to "+name_)
		zone.avatar=origin
		tap(KEY_M)
		check(m.outing and m.selected==i,"M restores active outing "+name_)
		tap(KEY_TAB)
		check(m.civic and not m.outing,"Tab returns to services")
		tap(KEY_P)
		check(m.outing and m.selected==i and m.route==path,"preview leaves route intact")
	tap(KEY_X)
	check(not m.visible and m.goal=="" and zone.avatar==origin and before==farm.snapshot(),"no time or travel costs for map")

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
	outings(farm)
	zone.close_region()
	zone.open_region(farm,"westfield")
	tap(KEY_M)
	tap(KEY_3)
	tap(KEY_TAB)
	click(m.SERVICES.get_center())
	tap(KEY_P)
	click(m.OUTINGS.get_center())
	check(not m.outing and not m.civic and m.selected==2 and m.entries[2][1]==D.entrance(D.SITES[2]),"western work map unaffected")
	tap(KEY_ENTER)
	check(not m.route.is_empty() and m.target==D.entrance(D.SITES[2]),"work route still active")
	zone.queue_free()
	await process_frame
	Art.clear_cache()
	print("CIVIC GUIDE ",checks," checks, ",failures," failures")
	quit(int(failures>0))
