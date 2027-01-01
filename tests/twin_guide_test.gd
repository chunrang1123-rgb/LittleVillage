extends "res://tests/mine_guide_test.gd"
## Check both pages of real key bindings, locked travel and telegraphs.
func test_wave(f:State,up:bool)->void:
	var m:=f.mine
	check(m.transfer(98,up),"switch routes")
	var mob:Dictionary=m.mobs[0]
	check(mob.pos==Vector2i(10,2),"sentry")
	m.pos=Vector2i(9,2)
	m.advance_field(.01)
	var cells:=m.danger_cells(mob)
	check(mob.charge>0 and cells.has(m.pos),"first target")
	var threatened:=Vector2i(9,3) if up else Vector2i(8,2)
	var safe:=Vector2i(8,2) if up else Vector2i(9,3)
	check(cells.has(threatened) and not cells.has(safe),"ice fans or lava flows")
	var health:=m.hp
	m.move(safe-m.pos)
	m.advance_field(1.0)
	check(m.hp==health,"dodge")
	m.pos=Vector2i(9,2)
	m.advance_field(1.06)
	m.move(threatened-m.pos)
	m.advance_field(1.0)
	check(m.hp==health-22,"warned outer cell takes damage")
	m.hp=health
	# Isolate the third patrol type on the open lane at the landing.
	for actor in m.mobs:actor.hp=0
	var archer:Dictionary=m.mobs[2]
	archer.hp=archer.max
	archer.charge=0.0
	archer.recover=0.0
	archer.pos=Vector2i(10,2)
	m.invulnerable=0.0
	m.pos=Vector2i(5,2)
	m.move(Vector2i.RIGHT)
	m.advance_field(.01)
	check(archer.volley and archer.aim==Vector2i(11,2) and archer.charge>0,"incoming shot")
	m.advance_field(.75)
	check(m.hp==health,"stop short to dodge")
	archer.recover=0.0
	m.advance_field(.01)
	for i in 5:m.move(Vector2i.RIGHT)
	m.advance_field(.75)
	check(m.hp==health-6,"charged marker damage")
	m.pos=Vector2i.ONE
	m.hp=health

func run()->void:
	var f:=State.new()
	f.start_farm()
	f.guardians.choose("hyeonmu",1)
	f.companion.adopt("cat")
	var v:=View.new()
	root.add_child(v)
	v.set_toolbelt(preload("res://scripts/toolbelt.gd").new())
	check(v.open_mine(f),"start")
	tap(KEY_V)
	tap(KEY_TAB)
	tap(KEY_UP)
	tap(KEY_LEFT)
	tap(KEY_ENTER)
	check(v.lift_sky and v.lift_target==98 and v.guide and not f.mine.sky,"icy summit locked")
	tap(KEY_HOME)
	tap(KEY_ENTER)
	check(not v.guide and f.mine.sky and f.mine.floor_index==0,"first sky stop")
	tap(KEY_RIGHT)
	tap(KEY_V)
	check(not v.guide,"must stand on stair")
	tap(KEY_LEFT)
	tap(KEY_V)
	tap(KEY_TAB)
	tap(KEY_ENTER)
	check(not f.mine.sky and not v.guide,"back down")
	v.force_exit()
	check(f.mine.restore({"day":1,"exhausted":[],"journal":[8,511],"routes":[98,98,0]}),"late game fixture")
	check(v.open_mine(f),"resume")
	tap(KEY_V)
	check(v.lift_target==98 and not v.lift_sky,"deepest selected")
	tap(KEY_TAB)
	tap(KEY_HOME)
	tap(KEY_DOWN)
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	check(f.mine.sky and f.mine.floor_index==18,"third page")
	tap(KEY_V)
	tap(KEY_TAB)
	tap(KEY_END)
	tap(KEY_ENTER)
	check(not f.mine.sky and f.mine.floor_index==98,"last underground stop")
	test_wave(f,true)
	test_wave(f,false)
	v.force_exit()
	v.queue_free()
	await process_frame
	View.Minhwa.clear_cache()
	print("TWIN GUIDE ",failures," failures")
	quit(int(failures>0))
