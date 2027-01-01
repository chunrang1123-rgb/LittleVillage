extends SceneTree
## Test the actual scene signal chain, including opening and dismissing a
## cast, to distinguish a visible shoreline from an actionable one.
const Main=preload("res://scenes/main.tscn")
const Art=preload("res://scripts/minhwa_art.gd")
const District=preload("res://scripts/district.gd")
const Trail=preload("res://scripts/trail_walk.gd")
var world
var town
var cast
var farm
var checks:=0
var visits:=0
var errors:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<15:printerr("FAIL shore ",why)

func tap(code:int)->void:
	for down in [true,false]:
		var key:=InputEventKey.new()
		key.physical_keycode=code
		key.keycode=code
		key.pressed=down
		root.push_input(key,true)

func verify_cast(site:String,where_:String)->void:
	var before:Dictionary=farm.snapshot()
	tap(KEY_F5)
	if site=="":
		check(not cast.active and not town.suspended,"refuse on dry land "+where_)
	else:
		check(cast.active and cast.site_id==site and not cast.ticket and cast.stage==0,"free "+where_)
		check(town.suspended==town.visible,"modal "+where_)
	if cast.active:tap(KEY_ESCAPE)
	check(not cast.active and not town.suspended and farm.snapshot()==before,"no charge on preview "+where_)
	if site!="":visits+=1

func point(p:Vector2,site:String)->void:
	var label:String=town.id+" "+str(p)
	check(not town.blocked(p),"accessible "+label)
	town.avatar=p
	check(town.bank()==site,"bank "+label+" expected "+site+" got "+town.bank())
	verify_cast(site,label)

func enter(id:String,dry:Vector2)->void:
	if town.visible:town.close_region()
	check(town.open_region(farm,id),"enter "+id)
	point(dry,"")
	tap(KEY_F9)
	check(not cast.active,"paid fishery only at reservoir bank "+id)

func records(view)->void:
	var before:Dictionary=farm.snapshot()
	tap(KEY_F8)
	check(view.visible and world._modal_open(),"F8 records")
	tap(KEY_F8)
	check(not view.visible and not town.suspended and before==farm.snapshot(),"close F8 safely")

func home()->void:
	world.player=world.START_POSITION
	verify_cast("","farm start")
	records(world.fish_album)
	for side in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		var found:=false
		for shift in [0,-19,19,-39,39,-53,53]:
			var p:Vector2=world.POND.get_center()+side*(world.POND.size*.5+Vector2.ONE*20)+side.orthogonal()*shift
			if world._is_blocked(p):continue
			world.player=p
			check(world._by_pond(),"farm pond "+str(side))
			verify_cast("pond","farm pond "+str(side))
			found=true
			break
		check(found,"open farm bank "+str(side))

func waterways()->void:
	enter("village",Vector2(158,168))
	for y in District.BRIDGES:
		point(Vector2(District.river(y),y),"river")
	for y in [-1360,-756,12,510,910]:
		for sign_ in [-1,1]:point(Vector2(District.river(y)+sign_*54,y),"river")
	records(town.fish_album)
	for area in ["backmountain","range"]:
		enter(area,Vector2(320,186))
		var forest:bool=area=="backmountain"
		for y in (Trail.STREAM_CROSSINGS if forest else [336,630]):
			point(Vector2(Trail._stream(y,forest),y),"creek")
		for s in [-1,1]:
			var found:=false
			for y in range(100,550,27):
				var p:=Vector2(Trail._stream(y,forest)+s*35,y)
				if town.blocked(p) or Trail._bridge(y,forest):continue
				point(p,"creek")
				found=true
				break
			check(found,area+" both banks")
	enter("creek",Vector2(322,102))
	for x in [95,215,412,540]:
		for y in [170,256]:point(Vector2(x,y),"creek")
	enter("meadow",Vector2(318,113))
	for p in [Vector2(147,176),Vector2(191,254),Vector2(342,196),Vector2(402,278),Vector2(515,220),Vector2(590,288)]:point(p,"pond")
	enter("coast",Vector2(253,180))
	for y in [112,182,255]:point(Vector2(423,y),"coast")
	enter("reservoir",Vector2(83,178))
	for p in [Vector2(228,83),Vector2(450,86),Vector2(280,258),Vector2(126,179),Vector2(606,162)]:point(p,"reservoir")

func paid()->void:
	var cash:int=farm.coins
	var logbook=farm.fishing.logbook
	var fee:int=logbook.FEES.fishery
	var remaining:int=farm.fishing.remaining(farm.day)
	check(cash>=fee,"initial fishery fare")
	tap(KEY_F9)
	check(cast.active and cast.ticket and cast.site_id=="fishery" and farm.coins==cash,"enter fishery")
	tap(KEY_ESCAPE)
	check(farm.coins==cash and logbook.spot=="" and not town.suspended,"cancel before payment")
	tap(KEY_F9)
	tap(KEY_SPACE)
	check(farm.coins==cash-fee and logbook.spot=="fishery" and logbook.seconds>0,"charge on cast")
	tap(KEY_ESCAPE)
	if cast.active:tap(KEY_ESCAPE)
	check(not cast.active and logbook.spot=="" and farm.coins==cash-fee,"end timed session")
	check(farm.fishing.remaining(farm.day)==remaining,"separate daily quota")
	tap(KEY_F9)
	tap(KEY_SPACE)
	check(cast.active and cast.stage==0 and cast.refusal!="" and farm.coins==cash-fee,"insufficient funds")
	tap(KEY_ESCAPE)

func run()->void:
	var path:="user://shore_access_%d_"%OS.get_process_id()
	world=Main.instantiate()
	world.options_path=path+"options.cfg"
	world.manual_path=path+"manual.json"
	world.night_path=path+"auto.json"
	root.add_child(world)
	world.set_physics_process(false)
	world.title_screen.hide()
	world.music.stop()
	town=world.regions
	town.listen(false)
	cast=world.angling
	farm=world.state
	farm.start_farm()
	farm.guardians.choose("hyeonmu",1)
	farm.companion.adopt("cat")
	farm.minute_of_day=545
	world._refresh_land()
	home()
	waterways()
	paid()
	town.close_region()
	world.queue_free()
	await process_frame
	Art.clear_cache()
	print("SHORE ACCESS ",visits," casts, ",checks," checks, ",errors," failures")
	quit(int(errors>0))
