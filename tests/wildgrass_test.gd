extends SceneTree
const Farm=preload("res://scripts/game_state.gd")
const Region=preload("res://scripts/region_map.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var checks:=0
var bad:=0
var c
var f
var g

func _initialize()->void:run.call_deferred()

func check(ok:bool,reason:String)->void:
	checks+=1
	if not ok and bad<12:printerr("FAIL wildgrass ",reason)
	if not ok:bad+=1

func setup()->void:
	f=Farm.new()
	f.start_farm()
	f.guardians.choose("hyeonmu",1)
	f.companion.adopt("dog")
	g=f.wildgrass

func tap(k:int)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.physical_keycode=k
		e.keycode=k
		e.pressed=down
		root.push_input(e,true)

func roundtrip()->void:
	var other:=Farm.new()
	check(other.restore(JSON.parse_string(JSON.stringify(f.snapshot()))) and other.wildgrass.snapshot()==g.snapshot(),"roundtrip day "+str(f.day))

func select_patch(i:int)->void:
	var row:Array=g.STANDS[c.id][i]
	c.avatar=Vector2(row[0],row[1])

func inspect()->void:
	var n:=0
	for area in g.STANDS:
		c.open_region(f,area)
		for i in g.STANDS[area].size():
			select_patch(i)
			var label:String=area+" #"+str(i)
			check(not c.blocked(c.avatar),label+" reachable")
			if area=="village":
				check(c.streets.margin(c.avatar)>=20 and not c.Precinct.contains(c.avatar),label+" off road")
			check(g.nearest(c)==i and g.prompt(c).contains("Y"),label+" available")
			var item:String="feed" if g.STANDS[area][i][2]==0 else "compost"
			var before:int=f.item_count(item)
			var stamina:int=f.vitals.stamina
			tap(KEY_Y)
			check(f.item_count(item)==before+1 and f.vitals.stamina<stamina,label+" collected")
			var one:Dictionary=f.snapshot()
			tap(KEY_Y)
			check(one==f.snapshot(),label+" lockout")
			n+=1
			if n%4==0:
				roundtrip()
				f.sleep_until_morning()
		c.close_region()
	check(n==52,"harvestable sites "+str(n))
	roundtrip()

func cooldown()->void:
	setup()
	c.open_region(f,"meadow")
	for i in 4:
		select_patch(i)
		tap(KEY_Y)
	check(g.snapshot().size()==4,"four daily")
	select_patch(5)
	var before:Dictionary=f.snapshot()
	tap(KEY_Y)
	check(f.snapshot()==before,"daily limit")
	roundtrip()
	select_patch(1)
	for i in 3:
		check(g.left(c,1)==3-i,"regrowth "+str(i))
		f.sleep_until_morning()
	check(g.left(c,1)==0 and g.left(c,2)==1,"species cadence")
	tap(KEY_Y)
	check(g.left(c,1)==3,"repeat mowing")
	roundtrip()
	before=f.snapshot()
	var d:Dictionary=before.duplicate(true)
	for invalid in [[],null,{"meadow/1":1.5},{"forest/1":1},{"meadow/1":5},{"meadow/1":false},{"plain/01":0},{"plain/0":1,"plain/1":1,"plain/2":1,"plain/3":1,"meadow/0":1}]:
		d.wildgrass=invalid
		check(not f.restore(d) and f.snapshot()==before,"atomic rejection")
	while f.day<85:f.sleep_until_morning()
	before=f.snapshot()
	tap(KEY_Y)
	check(f.snapshot()==before and g.prompt(c).contains("겨울"),"winter")
	d=before.duplicate(true)
	d.wildgrass={"meadow/1":85}
	check(not f.restore(d) and f.snapshot()==before,"winter stamp")
	while f.day<113:f.sleep_until_morning()
	tap(KEY_Y)
	check(g.left(c,1)==3,"next spring")
	roundtrip()
	c.close_region()

func failure()->void:
	setup()
	c.open_region(f,"westfield")
	select_patch(0)
	f.add_item("feed",f.MAX_ITEM_COUNT-f.item_count("feed"))
	var before:Dictionary=f.snapshot()
	tap(KEY_Y)
	check(before==f.snapshot(),"full feed bag")
	select_patch(2)
	f.vitals.spend(f.vitals.stamina)
	before=f.snapshot()
	tap(KEY_Y)
	check(before==f.snapshot(),"stamina")
	c.close_region()
	c.open_region(f,"coast")
	before=f.snapshot()
	tap(KEY_Y)
	check(before==f.snapshot() and g.prompt(c)=="","no sea grass")
	c.close_region()

func run()->void:
	c=Region.new()
	root.add_child(c)
	c.listen(false)
	setup()
	inspect()
	cooldown()
	failure()
	c.queue_free()
	await process_frame
	Art.clear_cache()
	print("WILD GRASS ",checks," checks, ",bad," failures")
	quit(int(bad>0))
