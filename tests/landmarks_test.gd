extends SceneTree
## The distinctive curbside art must be visible, remain clear of doorways
## and never change inventory or obstruct a counter on a return visit.
const Map=preload("res://scripts/region_map.gd")
const Art=preload("res://scripts/minhwa_art.gd")
const Marks=preload("res://scripts/landmarks.gd")
const Farm=preload("res://scripts/game_state.gd")
var checks:=0
var failures:=0

func check(ok:bool,what:String)->void:
	checks+=1
	if ok: return
	failures+=1
	printerr("FAIL ",what)

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var area:=Map.new()
	var farm:=Farm.new()
	root.add_child(area)
	area.open_region(farm,"village")
	area.set_process(false)
	var before:=farm.snapshot()
	var rows:=Marks.plots(area)
	var frames:={}
	var boxes:Array[Rect2]=[]
	var civic:={}
	var addresses:={}
	check(rows.size()==32,"32 exterior signs in addition to the market cooking cart")
	for row in rows:
		var key:="%s %d"%[row.key,row.index]
		var box:=Marks.footprint(row)
		check(not addresses.has(key),"unique signature "+key)
		addresses[key]=box
		frames[[row.atlas,row.frame]]=true
		check(box.has_area() and Map.District.TOWN.encloses(box),"visible sprite "+key)
		check(absf(box.end.y-row.anchor.y)<0.01,"sprite reaches ground "+key)
		check(not box.grow(24).has_point(row.foot+Vector2(0,19)),"clear entrance "+key)
		for other in boxes:
			check(not box.intersects(other),"separate signatures "+key)
		boxes.append(box)
		if row.key=="office":
			check(not civic.has(row.frame) and row.atlas==Marks.CIVIC,"six civic identities")
			civic[row.frame]=true
			if row.index==4:
				check(row.frame==0 and box.size.x>=80,"distinct blue-white patrol car")
				check(box.get_center().distance_to(row.foot)<125,"car parked at station")
			area.avatar=row.foot+Vector2(0,19)
			check(area._office()==row.index and not area.blocked(area.avatar),"reachable office "+key)
		if row.key=="diner":
			check(row.frame==row.index and row.atlas==Marks.LANE,"matching restaurant "+key)
	check(civic.size()==6 and frames.size()==22,"both complete sprite atlases used")
	for i in Map.SHOPS.size():
		var counter:Vector2=Map.SHOPS[i][1]
		check(not area.blocked(counter),"shop counter is walkable")
		for box in boxes:
			check(not box.grow(15).has_point(counter),"counter clear of props")
	check(Marks.plots(area)==rows and farm.snapshot()==before,"no saved simulation state on props")
	area.queue_free()
	await process_frame
	Art.clear_cache()
	print("LANDMARKS ",checks," checks, ",failures," failures")
	quit(int(failures>0))
