extends SceneTree
## Measure the outside of each sprite box, not just distances between doors.
## Roads, smoke, shade trees and small market props are not buildings.
const Region := preload("res://scripts/region_map.gd")
const D := preload("res://scripts/district.gd")
const Farm := preload("res://scripts/game_state.gd")
const Art := preload("res://scripts/minhwa_art.gd")
# Archived ground anchors from v0.3.0. Use the historical footprint even when new roofs change size.
# Compare the same building to its nearest neighbour in each version, even
# when that neighbour changes. No legacy game files are needed to run this.
const OLD_TOWN := Rect2(24,-318,1800,1020)
const OLD_VILLAS := [
	Vector2(130,-151),Vector2(320,-204),Vector2(549,-157),Vector2(747,-180),
	Vector2(992,-212),Vector2(1199,-170),Vector2(1500,-167),Vector2(1715,-208),
	Vector2(782,376),Vector2(949,324),Vector2(1482,337),Vector2(1687,379),
	Vector2(168,454),Vector2(459,431),Vector2(630,599),Vector2(318,626),
	Vector2(889,611),Vector2(1160,626),Vector2(1479,625),Vector2(1673,586)
]
const OLD_DINERS := [Vector2(882,110),Vector2(1115,58),Vector2(1190,341),
	Vector2(1487,126),Vector2(1693,70),Vector2(949,324)]
const OLD_MAIN := [Vector2(175,88),Vector2(392.5,110),Vector2(608,80),Vector2(217,307)]
const OLD_SIDE := [Vector2(69,-27),Vector2(719,-26),Vector2(397,275)]
var old_lots := {}
var town := Region.new()
var lots := {}
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func building(label: String, foot: Vector2, w: float, h: float, old_foot: Vector2, solid := true) -> void:
	var box := Rect2(foot.x-w*0.5,foot.y-h,w,h)
	check(D.TOWN.encloses(box),"roof inside town "+label)
	if solid:
		check(town.blocked(foot-Vector2(0,14)),"blocker under "+label)
	lots[label] = box
	var archived:={"villa 1":[89,65],"villa 4":[104,76],"villa 5":[79,58],"villa 6":[109,81],
		"villa 7":[100,86],"villa 10":[78,64],"villa 11":[117,102],"villa 18":[89,72],"villa 19":[125,84],"side 5":[65,58]}
	if label in archived:
		w=archived[label][0]
		h=archived[label][1]
	old_lots[label] = Rect2(old_foot.x-w*0.5,old_foot.y-h,w,h)

func spacing(bounds: Rect2, buildings: Dictionary, current: bool) -> Dictionary:
	var names := buildings.keys()
	var nearest := {}
	var north := INF
	var south := INF
	for label in names: nearest[label] = INF
	for i in names.size():
		var a: Rect2 = buildings[names[i]]
		north = minf(north,a.position.y-bounds.position.y)
		south = minf(south,bounds.end.y-a.end.y)
		for j in i:
			var b: Rect2 = buildings[names[j]]
			var delta := (a.get_center()-b.get_center()).abs()-(a.size+b.size)*0.5
			var gap := delta.max(Vector2.ZERO).length()
			if current:
				check(gap>=110,"%s and %s only %.1f px apart"%[names[i],names[j],gap])
			nearest[names[i]] = minf(nearest[names[i]],gap)
			nearest[names[j]] = minf(nearest[names[j]],gap)
	var gaps := nearest.values()
	gaps.sort()
	var total := 0.0
	for gap in gaps: total+=gap
	return {"nearest":nearest,"minimum":gaps[0],"median":gaps[gaps.size()>>1],
		"mean":total/gaps.size(),"north":north,"south":south}

func measure_town() -> void:
	check(D.TOWN.size.x>=2880 and D.TOWN.size.y>=1800,"room to spread the town")
	for i in D.VILLAS.size():
		var row: Array = D.VILLAS[i]
		var feet := Vector2(row[1],row[2])
		if i==9:
			# Historical lot now houses the café, counted in DINERS below.
			check(feet==D.DINERS[5],"café replaces the old villa")
			continue
		var school := D.SCHOOL_FEET.find(feet)
		if school>=0:
			building(D.SCHOOLS[school],feet,[138,115][school],[95,65][school],OLD_VILLAS[i])
		elif i in D.PUBLIC:
			building(D.OFFICES[D.PUBLIC.find(i)],feet,row[3]+12,row[4]+12,OLD_VILLAS[i])
		else:
			building("villa %d"%i,feet,row[3],row[4],OLD_VILLAS[i])
	for i in D.DINERS.size():
		building("diner %d"%i,D.DINERS[i],132,[105,106,80,106,116,106][i],OLD_DINERS[i])
	for i in Region.BLOCKERS.village.size():
		var base: Rect2 = Region.BLOCKERS.village[i]
		building("main %d"%i,Vector2(base.get_center().x,base.end.y+3),114,72 if i<3 else 65,OLD_MAIN[i])
	for prop in Region.TOWN_PROPS:
		if prop[0] in [4,5,6]:
			building("side %d"%prop[0],Vector2(prop[1],prop[2]),prop[3],prop[4],OLD_SIDE[prop[0]-4],prop[0]!=6)
	var stall: Rect2 = Region.MARKET_STALL
	building("market",Vector2(stall.get_center().x,stall.end.y),stall.size.x,stall.size.y,Vector2(573,249))
	check(lots.size()==33,"all village buildings retained")
	var before := spacing(OLD_TOWN,old_lots,false)
	var after := spacing(D.TOWN,lots,true)
	# The old convenience store and red-roofed cottage were separated by
	# 21.5 pixels east to west and 34 pixels north to south.
	check(is_equal_approx(before.minimum,Vector2(21.5,34).length()) and before.north==24 and before.south==76,
		"v0.3.0 ground anchors reproduce the measured baseline")
	check(after.north>=140 and after.north>=2*before.north,"north roofs clear of map edge")
	check(after.south>=190 and after.south>=2*before.south,"south doors clear of map edge")
	var ratio := INF
	for label in lots:
		var increase:float = after.nearest[label]/before.nearest[label]
		check(increase>=2.0,"nearest neighbour gap grew only %.2fx at %s"%[increase,label])
		ratio = minf(ratio,increase)
	for i in 2:
		var left: Rect2 = lots["main %d"%i]
		var right: Rect2 = lots["main %d"%(i+1)]
		check(right.position.x-left.end.x>=220,"room between the three original shops")
	print("VILLAGE GAP %d buildings, smallest individual increase %.3fx"%[lots.size(),ratio])
	for key in ["minimum","median","mean","north","south"]:
		print("  %s %.2f -> %.2f px"%[key,before[key],after[key]])

func walk_map() -> void:
	# Follow each marked path through actual movement collisions. The other
	# gate is the start for routes back to the farm, including river crossings.
	var west: Vector2 = Region.GATES.village[0][1]
	var east: Vector2 = Region.GATES.village[1][1]
	var map := town.guide
	for public_page in [false,true]:
		map.open_view(town)
		map._page(public_page)
		var entries := map.entries.duplicate()
		map.close_view()
		check(entries.size()==(6 if public_page else 15),"map retains every destination")
		for i in entries.size():
			var target: Vector2 = entries[i][1]
			var label: String = entries[i][0]
			check(not town.blocked(target),"standing room at "+label)
			town.avatar = east if target==west else west
			map.open_view(town)
			map._page(public_page)
			map.selected = i
			map._guide()
			check(map.target==target and not map.route.is_empty(),"marked path to "+label)
			for point in map.route:
				town.move(point-town.avatar)
			check(town._near(target) and not town.blocked(town.avatar),"walk up to "+label)
		map.reset()
	for i in Region.SHOPS.size():
		var shop: Array = Region.SHOPS[i]
		var box: Rect2 = lots["market" if i==3 else "main %d"%i]
		var door := Vector2(box.get_center().x,box.end.y)
		check(door.distance_to(shop[1])<=Region.REACH and shop[1].y>door.y,
			"counter still faces the shop "+shop[0])
		town.avatar = shop[1]
		check(town._job_site()==(12+i if i<3 else -1),"independent shop entrance "+shop[0])
		town.interact()
		check(town._shop==shop[2],"trade at "+shop[0])
		town._shop = ""
	for i in D.PUBLIC.size():
		town.avatar = D.entrance(D.public_foot(i))
		check(town._office()==i,"service at "+D.OFFICES[i])
		check(town._job_site()==i,"public workplace "+D.OFFICES[i])
	for i in D.DINERS.size():
		town.avatar = D.entrance(D.DINERS[i])
		check(town._site()==i,"restaurant %d"%i)
		check(town._job_site()==6+i,"restaurant workplace %d"%i)
	for i in D.SCHOOLS.size():
		town.avatar = D.entrance(D.SCHOOL_FEET[i])
		check(lots.has(D.SCHOOLS[i]) and not town.blocked(town.avatar),"schoolyard "+D.SCHOOLS[i])
		check(town._job_site()==15+i,"school workplace "+D.SCHOOLS[i])

func walk_bridges() -> void:
	check(D.BRIDGES.size()==5,"three road bridges and two footbridges")
	for y in D.BRIDGES:
		var p := Vector2(D.river(y),y)
		for side in [-1,1]:
			town.avatar = p-Vector2(55*side,0)
			town.move(Vector2(110*side,0))
			check(town.avatar.distance_to(p+Vector2(55*side,0))<0.1,"cross bridge at %d"%y)
			var off: int = y+side*(44 if y==180 else 35)
			check(town.blocked(Vector2(D.river(off),off)),"water remains solid near %d"%y)
	# A player holding one horizontal direction should be able to stay on
	# the main road in both directions, not just find a detour on the map.
	for i in 2:
		var start: Vector2 = Region.GATES.village[i][1]
		var finish: Vector2 = Region.GATES.village[1-i][1]
		for dy in [-12,0,12]:
			town.avatar = start+Vector2(0,dy)
			var steps:=ceili(start.distance_to(finish)/200.0)
			for j in steps:
				town.move((finish-start)/float(steps))
			check(town.avatar.distance_to(finish+Vector2(0,dy))<0.1,
				"unobstructed main street from gate %d, offset %d"%[i,dy])

func run() -> void:
	var farm := Farm.new()
	farm.day = 5
	farm.minute_of_day = 650
	root.add_child(town)
	check(town.open_region(farm,"village"),"enter from farm")
	town.set_process(false)
	measure_town()
	walk_map()
	walk_bridges()
	town.queue_free()
	await process_frame
	Art.clear_cache()
	print("VILLAGE SPACE ",checks," checks, ",failures," failures")
	quit(int(failures>0))
