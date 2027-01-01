extends SceneTree
## Run with godot --headless --path . --script res://tests/hill_walk_test.gd
const Region=preload("res://scripts/region_map.gd")
const Farm=preload("res://scripts/game_state.gd")
const H=preload("res://scripts/hill_stamps.gd")
var town:=Region.new()
var farm:=Farm.new()
var checks:=0
var errors:=0
var paths:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL hill walk: ",what)

func tap(code:Key)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=code
		e.physical_keycode=code
		e.pressed=down
		root.push_input(e,true)

# Always walk through Region.move. A valid A* path alone can miss a narrow
# stone wall or clip a bridge edge between two twelve-pixel grid cells.
func walk(i:int,origin:String,running:=false)->bool:
	var g=town.guide
	var label:=origin+" -> "+H.title(i)
	var start:=town.avatar
	tap(KEY_M)
	tap(KEY_H)
	if not g.visible or not g.walk_map or g.entries.size()!=H.SIZE:
		check(false,label+" M/H failed to open all destinations")
		g.close_view()
		return false
	g.selected=H.VISIT_ORDER.find(i)
	check(g.entries[g.selected][0]==H.title(i),label+" title")
	g._guide(true)
	check(not town.suspended and not g.visible and g.strolling and g.target==H.point(i) and town.avatar==start,label+" start on foot")
	var speed:float=farm.rider.speed(running)
	const DT:=1.0/30.0
	var valid:=true
	# Allow one full town width and height at this gait, including detours.
	var extent:Vector2=town.District.TOWN.size
	var max_ticks:=ceili((extent.x+extent.y)/(speed*DT))
	for tick in max_ticks:
		if not g.strolling:break
		var old:=town.avatar
		g.step_walk(speed,DT)
		if old.distance_to(town.avatar)>speed*DT+0.01 or town.blocked(town.avatar):
			valid=false
			break
	var reached:bool=valid and not g.strolling and H.near(town.avatar)==i
	check(reached,label+" ended at %s, expected %s"%[town.avatar,H.point(i)])
	check(g.route.is_empty() and g.goal=="",label+" clear pin")
	if reached:
		check(town.hint().contains(H.title(i)),label+" interaction hint")
		paths+=1
	else:g.cancel_pin()
	return reached

func routes()->void:
	var spawn:=town.avatar
	var visited:={}
	for i in H.VISIT_ORDER:
		check(not visited.has(i) and not town.blocked(H.point(i)) and H.near(H.point(i))==i,"free and unique stop %d"%i)
		visited[i]=true
	check(visited.size()==14 and H.SIZE==14,"14 distinct stops")
	for i in H.SIZE:
		town.avatar=spawn
		walk(i,"village entry")
		for j in H.SIZE:
			if i==j:continue
			town.avatar=H.point(i)
			walk(j,H.title(i))
	check(paths==196,"14 from spawn and 182 directed pairs")
	town.avatar=spawn
	tap(KEY_M)
	tap(KEY_H)
	check(town.guide.selected==0,"walk starts at first unvisited site")
	tap(KEY_SPACE)
	town.guide.step_walk(farm.rider.speed(false),0.1)
	tap(KEY_X)
	check(not town.guide.strolling and town.guide.goal=="" and farm.hills.total()==0,"cancel walk without a stamp")

func indoors(i:int)->void:
	var room=town.rooms
	check(room.visible and room.site==i and town.suspended and room.phase==0,"enter "+H.title(i))
	if not room.visible:return
	tap(KEY_E)
	for frame in 120:
		if room._route.is_empty():break
		room._process(1.0/30)
		check(room._plan.free_at(room.player),"room path clear at "+H.title(i))
	check(room._near(),"approach counter "+H.title(i))
	tap(KEY_E)
	check(room.phase==1 and not farm.hills.done(farm.day,i),"task starts without stamp")
	match i:
		0:
			tap(KEY_SPACE)
			check(room._step==0,"wrong ticket rejected")
			for k in [KEY_LEFT,KEY_SPACE,KEY_RIGHT,KEY_RIGHT,KEY_SPACE,KEY_RIGHT,KEY_SPACE]:tap(k)
		1:
			for n in 5:tap(KEY_RIGHT if room.bench.right_grain() else KEY_LEFT)
			tap(KEY_RIGHT)
			check(room.bench.stage==1 and room.bench.steps==0,"mill requires alternating hands")
			for k in 8:tap(KEY_LEFT if k%2==0 else KEY_RIGHT)
			for k in 6:tap(KEY_UP if k%2==0 else KEY_DOWN)
		2:
			for k in [KEY_3,KEY_1,KEY_2]:tap(k)
			check(room._picture==[2,0,1],"chosen pigments persist")
		3:
			tap(KEY_1)
			room._play(KEY_SPACE)
			for frame in 12:room._process(0.1)
			room.bench.release(room,KEY_SPACE)
			tap(KEY_SPACE)
			check(room.phase==1 and room.bench.stage==2,"tea must steep")
			for frame in 25:room._process(0.1)
			tap(KEY_SPACE)
			for sip in 3:
				tap(KEY_SPACE)
				room._process(.8)
	check(room.phase==2 and not room.note.is_empty(),"room activity finished "+H.title(i))
	tap(KEY_ESCAPE)
	tap(KEY_ESCAPE)

func outdoors(i:int)->void:
	var game=town.outing_game
	check(game.visible and game.site==i and town.suspended and game.season==farm._season_index(),"open "+H.title(i))
	if not game.visible:return
	tap(KEY_SPACE)
	check(not game.finished and game._warn>0 and not farm.hills.done(farm.day,i),"mistimed input costs no stamp")
	if i in H.PHOTO:
		tap(KEY_A)
		check(game.focus==308,"adjust photo focus")
	for shot in (1 if i in H.PHOTO else 3):
		for frame in 125:
			if game.aim_ok():break
			game._process(1.0/30)
		check(game.aim_ok(),"playable timing window at "+H.title(i))
		tap(KEY_SPACE)
		if i in H.STACK and shot<2:check(not game.finished and game.t==0.0,"reset stone timer without winning")
	check(game.finished and not game.note.is_empty(),"complete "+H.title(i))
	tap(KEY_ESCAPE)

func visit(i:int)->void:
	var title:=H.title(i)
	var before:=farm.hills.total()
	if i<4 or i in H.PHOTO or i in H.STACK:
		tap(KEY_E)
		tap(KEY_ESCAPE)
		check(not town.browsing() and not farm.hills.done(farm.day,i),"cancel without consuming "+title)
	tap(KEY_E)
	if i<4:indoors(i)
	elif i in H.PHOTO or i in H.STACK:outdoors(i)
	elif i==H.START:
		check(town.guide.visible and town.guide.walk_map and town.guide.selected==1,"trailhead opens map at next stop")
		tap(KEY_ESCAPE)
	else:check(not town.message.is_empty(),"feedback at "+title)
	check(not town.browsing() and not town.suspended,"resume after "+title)
	check(farm.hills.done(farm.day,i) and farm.hills.total()==before+1,"E earns one stamp at "+title)
	var claimed:=farm.snapshot()
	farm.hills.finish(farm,i)
	check(farm.snapshot()==claimed,"same-day duplicate has no reward at "+title)

func seasons()->void:
	for s in 4:
		while farm.day<1+s*Farm.DAYS_PER_SEASON:farm.sleep_until_morning()
		check(farm._season_index()==s and farm.hills.count_at(s)==0,"fresh season "+str(s))
		var herb:String=farm.TrailFood.BASIC[s]
		var old_seed:=farm.item_count("buckwheat_seed")
		var old_herb:=farm.item_count(herb)
		var pools:=farm.vitals
		pools.spend(60,30)
		pools.damage(12)
		farm.fields.water=0
		for i in H.VISIT_ORDER:
			if not walk(i,H.SEASONS[s],true):return
			var stats:=pools.snapshot()
			visit(i)
			match i:
				0:check(pools.mana==stats.mana+4,"ticket mana")
				1:check(farm.item_count("buckwheat_seed")==old_seed+1,"mill seed")
				2:check(pools.health==stats.health+3 and pools.mana==stats.mana+6,"painting")
				3:check(pools.stamina==stats.stamina+15 and pools.mana==stats.mana+4,"tea")
				H.WATER:
					check(farm.fields.water==farm.can_capacity() and pools.stamina==stats.stamina+6,"spring water")
					farm.fields.water=0
					tap(KEY_E)
					check(farm.fields.water==farm.can_capacity() and pools.stamina==stats.stamina+6,"refill again without extra stamina")
				H.HERBS:check(farm.item_count(herb)==old_herb+1,"seasonal herb "+herb)
				H.DECK:check(pools.stamina==stats.stamina+10 and pools.health==stats.health+2 and pools.mana==stats.mana+2,"deck rest")
		check(farm.career.today("water",farm.day)==1 and farm.career.today("forest",farm.day)==2,"practice respects daily caps")
		check(farm.hills.count_at(s)==14 and farm.hills.total()==14*(s+1),"album count")
		check(pools.stamina==pools.max_stamina and pools.health==pools.max_health and pools.mana==pools.max_mana,"season completion restores all pools")
		check(farm.hills.letter(farm.day)=="","no same-day mail")
		save_checks()
		farm.sleep_until_morning()
		check(farm.hills.letter(farm.day).contains(H.POST[s]) and farm.hills.letter(farm.day+1)=="","one-day postcard")
		tap(KEY_M)
		tap(KEY_H)
		town.guide.selected=H.VISIT_ORDER.find(H.LETTER)
		check(town.guide._walk_tip().contains(H.POST[s]),"reread morning postcards on map")
		tap(KEY_ESCAPE)
		farm.hills.finish(farm,H.HERBS)
		check(farm.item_count(herb)==old_herb+2 and farm.hills.total()==14*(s+1),"next day new herb, same stamp")
	check(farm.hills.total()==56,"complete album")
	for mask in farm.hills.masks:check(mask==15,"every location in all seasons")

func save_checks()->void:
	var data:Dictionary=JSON.parse_string(JSON.stringify(farm.snapshot()))
	var loaded:=Farm.new()
	check(loaded.restore(data),"restore JSON save")
	check(loaded.hills.snapshot()==farm.hills.snapshot(),"stamps, daily locks and mail survive reload")
	var expected:=loaded.snapshot()
	for bad in ["future","mask","mail","size","fraction","empty"]:
		var copy:=data.duplicate(true)
		match bad:
			"future":copy.hill_walk.last[1]=farm.day+1
			"mask":copy.hill_walk.masks[2]=16
			"mail":copy.hill_walk.mailed=0
			"size":copy.hill_walk.last.pop_back()
			"fraction":copy.hill_walk.masks[1]=1.5
			"empty":copy.hill_walk.masks[6]=0
		check(not loaded.restore(copy) and loaded.snapshot()==expected,"reject corrupt save atomically: "+bad)
	data.erase("hill_walk")
	check(loaded.restore(data) and loaded.hills.total()==0,"pre-walk saves default to an empty album")

func full_bag()->void:
	var f:=Farm.new()
	f.start_farm()
	for i in [1,H.HERBS]:
		var item:String="buckwheat_seed" if i==1 else f.TrailFood.BASIC[0]
		check(f.add_item(item,f.MAX_ITEM_COUNT-f.item_count(item)),"fill stack "+item)
		var before:=f.snapshot()
		f.hills.finish(f,i)
		check(f.snapshot()==before and not f.hills.done(f.day,i),"full stack preserves stamp "+item)
		f.remove_item(item,1)
		f.hills.finish(f,i)
		check(f.item_count(item)==f.MAX_ITEM_COUNT and f.hills.done(f.day,i),"retry after creating space "+item)

func run()->void:
	farm.start_farm()
	check(not farm.snapshot().has("hill_walk"),"new farm has no walk record")
	root.add_child(town)
	town.listen(false)
	check(town.open_region(farm,"village"),"enter village")
	routes()
	seasons()
	full_bag()
	town.close_region()
	town.free()
	print("HILL WALK: %d checks, %d completed walks, %d errors"%[checks,paths,errors])
	quit(int(errors>0))
