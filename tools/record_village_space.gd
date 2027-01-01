extends SceneTree
## Spring afternoon walk, using the game's live input and camera. Run with
## --fixed-fps 24 --write-movie village.avi --script res://tools/record_village_space.gd
## For stills instead, omit --write-movie and add -- --shots <existing folder>.
const Scene=preload("res://scenes/main.tscn")
const Art=preload("res://scripts/minhwa_art.gd")
const District=preload("res://scripts/district.gd")
const FPS:=24
const VIEWS:=[
	Vector2(396,175),Vector2(1022,175),Vector2(764,468),Vector2(472,-64),
	Vector2(538,429),Vector2(215,173),Vector2(950,180),Vector2(855,450),
	Vector2(398,159),Vector2(380,145),
	Vector2(625,-100),Vector2(752,562),Vector2(462,445)
]
var world
var area
var fails:=0
var checks:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,note:String)->void:
	checks+=1
	if ok: return
	fails+=1
	printerr("VILLAGE WALK ",note," at ",area.avatar)

# Preserve the 0.2.9 reference marks used by earlier footage. Scale the marks
# around the farm road in the same steps as the town, never the camera or art.
func site(x:float,y:float)->Vector2:
	if District.TOWN.size.x<1600: return Vector2(x,y)
	var old:=Vector2(roundf(24+(x-24)*1.25),roundf(180+(y-180)*1.2))
	if District.TOWN.size.x<2800: return old
	return Vector2(roundf(24+(old.x-24)*1.6),roundf(180+(old.y-180)*1.65))

func stage(p:Vector2)->void:
	area.avatar=p
	area.facing=Vector2.RIGHT
	area.pet_position=p-Vector2(25,0)
	area.queue_redraw()
	check(not area.blocked(p),"walkable starting point")

func key(k:int,down:bool)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=k
	e.keycode=k
	e.pressed=down
	root.push_input(e,true)

func hold(seconds:float)->void:
	for frame in roundi(seconds*FPS): await process_frame

func walk(k:int,target:float,pause:float)->void:
	var horizontal:=k==KEY_A or k==KEY_D
	var increasing:=k==KEY_D or k==KEY_S
	var last:float=area.avatar.x if horizontal else area.avatar.y
	var stuck:=0
	key(k,true)
	for frame in FPS*12:
		await process_frame
		var current:float=area.avatar.x if horizontal else area.avatar.y
		stuck=stuck+1 if is_equal_approx(current,last) else 0
		last=current
		if stuck>3 or (current>=target if increasing else current<=target): break
	key(k,false)
	check(absf(last-target)<6,"reached %s"%target)
	print("WALK ",Engine.get_process_frames()," ",area.avatar)
	await hold(pause)

func walk_town()->void:
	stage(site(97,180))
	await hold(1.5)
	await walk(KEY_D,site(389,180).x,1.3)
	await walk(KEY_D,site(760,180).x,1.2)
	await walk(KEY_D,site(1055,180).x,1.6)
	await walk(KEY_D,site(1261,180).x,0.85)
	await walk(KEY_S,site(1261,445).y,0.65)
	# The old shortcut crosses a building plot. Return along its pavement
	# before continuing east on the village high street.
	await walk(KEY_W,180,0.6)
	await walk(KEY_D,3016,0.8)
	await walk(KEY_D,3374,1.4)
	await walk(KEY_D,3667,2.25)
	check(area.visible and area.id=="village" and not area.suspended,"still walking in village")

func stills(folder:String)->void:
	if DisplayServer.get_name()=="headless" or not DirAccess.dir_exists_absolute(folder):
		check(false,"stills need a display and an existing directory")
		return
	var prefix:="before" if District.TOWN.size.x<2800 else "after"
	for i in VIEWS.size():
		var p:Vector2=VIEWS[i]
		stage(site(p.x,p.y))
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var file:=folder.path_join("%s%02d.png"%[prefix,i+1])
		var status:=root.get_texture().get_image().save_png(file)
		check(status==OK,file)
		print("STILL ",file," ",area.avatar," ",area.lens)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var shots:=args.find("--shots")
	world=Scene.instantiate()
	var base:="user://village_walk_%d_"%OS.get_process_id()
	world.options_path=base+"options.cfg"
	world.manual_path=base+"manual.json"
	world.night_path=base+"dawn.json"
	root.add_child(world)
	world.toolbelt_view.setup(world.toolbelt,base+"belt.json")
	world.title_screen.hide()
	world.state.start_farm()
	world.state.companion.adopt("dog")
	world._refresh_land()
	world.state.minute_of_day=600 if shots>=0 else 960
	area=world.regions
	area.open_region(world.state,"village")
	area.message=""
	if shots>=0:
		world.music.stop()
		area.listen(false)
		await stills(args[shots+1] if shots+1<args.size() else "user://")
	else:
		await walk_town()
	print("VILLAGE WALK ",checks," checks, ",fails," failures, ",Engine.get_process_frames()," frames")
	world.queue_free()
	await process_frame
	world=null
	area=null
	Art.clear_cache()
	quit(int(fails>0))
