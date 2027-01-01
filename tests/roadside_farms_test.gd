extends SceneTree
## Seed fixed scenes, check access, stage art and non-mutating redraws.
const Region=preload("res://scripts/region_map.gd")
const Farm=preload("res://scripts/game_state.gd")
const Roads=preload("res://scripts/roadside_farms.gd")
const Terrace=Roads.Terrace
var errors:Array[String]=[]

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,description:String)->void:
	if not ok:errors.append(description)

func run()->void:
	var f:=Farm.new()
	f.start_farm()
	f.day=29
	f.minute_of_day=825
	var c:=Region.new()
	root.add_child(c)
	check(Roads.Hands.working(f),"summer shift")
	f.day=31
	check(not Roads.Hands.working(f),"rain break")
	f.day=29
	f.minute_of_day=1260
	check(not Roads.Hands.working(f),"evening")
	f.minute_of_day=825
	for spec in [[0,1,Terrace.CLAY],[0,11,Terrace.DEEP],[0,20,Terrace.PLANT],[1,1,Terrace.PLANT],[1,20,Terrace.GREEN],[2,1,Terrace.GOLD],[2,23,Terrace.CUT],[3,1,Terrace.ICE]]:
		check(Roads.phase(spec[0],spec[1])==spec[2],"seasonal crop phase")
	for plots:Array in [Roads.VILLAGE,Roads.WEST]:
		var lots:Array[Rect2]=[]
		for plot:Array in plots:
			var lot:=Rect2(plot[0],plot[1],plot[2],plot[3])
			check(lot.has_area() and lot.get_center().distance_to(Roads.spot(plot,.5,.5))<1,"visible parcel")
			check(plot[4]==0 and plot[5]==0 and Roads.spot(plot,1,1)==lot.end,"surveyed rectangle "+str(lot))
			for other in lots:check(not lot.grow(6).intersects(other),"parcel spacing "+str(lot))
			lots.append(lot)
	for area in ["village","westfield","plain"]:
		c.open_region(f,area)
		check(not c.blocked(c.avatar),"arrival "+area)
		for gate in Region.GATES[area]:check(not c.blocked(gate[1]),"gate "+gate[0])
		for x in range(48,582,12):check(not c.blocked(Vector2(x,180)),"main street "+area)
		if area=="village":
			for plot:Array in Roads.VILLAGE:
				for v in [0,.5,1]:
					for u in [0,.5,1]:
						var pt:=Roads.spot(plot,u,v)
						check(c.streets.margin(pt)>12,"pavement clearance "+str(pt))
			for x in [338,612]:
				for y in range(228,502,4):
					check(not c.blocked(Vector2(x,y)),"rice paddy crossing "+str(Vector2(x,y)))
					check(not Roads.cultivated(area,Vector2(x,y)),"clear farm lane "+str(Vector2(x,y)))
			for y in [233,374,502]:
				for x in range(46,860,5):
					check(not c.blocked(Vector2(x,y)),"farm approach "+str(Vector2(x,y)))
			c.avatar=Vector2(340,280)
			check(Roads.cultivated(area,Vector2(111,291)),"no scattered shrubs in paddy")
		elif area=="westfield":
			for x in range(-729,40,12):check(not c.blocked(Vector2(x,180)),"plain approach")
			c.avatar=Vector2(460,158)
			check(not c.blocked(c.avatar),"enterprise approach")
			for tier in 7:
				f.enterprise.tier=tier
				f.enterprise.crop="" if tier==0 else "tomato"
				f.enterprise.start=1
				var previous:=f.enterprise.snapshot()
				check(Roads.crop_frame(f)==(Roads.EMPTY if tier==0 else 9),"enterprise crop art "+str(tier))
				c.queue_redraw()
				await process_frame
				check(previous==f.enterprise.snapshot(),"render cannot change production")
			f.enterprise.start=f.day
			check(Roads.crop_frame(f)==14,"just planted crop")
			f.enterprise.start-=2
			check(Roads.crop_frame(f)==15,"growing crop")
		c.queue_redraw()
		await process_frame
	c.queue_free()
	await process_frame
	for label in errors:push_error(label)
	if errors.is_empty():print("ROADSIDE PASS: %d parcels, 4 seasons, 7 enterprise facades, 3 through roads"%(Roads.VILLAGE.size()+Roads.WEST.size()))
	quit(0 if errors.is_empty() else 1)
