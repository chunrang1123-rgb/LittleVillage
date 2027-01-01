extends SceneTree

const Region = preload("res://scripts/region_map.gd")
const Farm = preload("res://scripts/game_state.gd")
const Art = preload("res://scripts/minhwa_art.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func run() -> void:
	var area := Region.new()
	var farm := Farm.new()
	root.add_child(area)
	var roles: Array = Region.IDS.duplicate()
	for shop in Region.SHOPS:
		roles.append(shop[2])
	check(Art.texture("neighbors")!=null,"new resident atlas loads")
	for i in range(roles.size()):
		var role: String = roles[i]
		var art: Vector2i = Region.NPC_ART[role]
		check(art.x == i+1 and art.y in [3,7,11,15], "resident and seller sprite mapping "+role)
		check(Art.source_box("neighbors",art.x).has_area(),"resident atlas frame "+role)

	for location in Region.IDS:
		var seasonal_lines: Array[String] = []
		for season in range(Farm.SEASONS.size()):
			farm.day = season*Farm.DAYS_PER_SEASON+1
			var before := farm.snapshot()
			check(area.open_region(farm,location),"opens "+location)
			var resident: Array = Region.NPC[location]
			area.avatar = resident[1]
			area.interact()
			var introduction := area.message
			check(introduction.contains(resident[2]),"first conversation gives area introduction "+location)
			area.interact()
			var follow_up := area.message
			check(follow_up.begins_with(resident[0]) and follow_up!=introduction and follow_up not in seasonal_lines,
					"second conversation varies with season "+location+" "+Farm.SEASONS[season])
			seasonal_lines.append(follow_up)
			area.interact()
			check(area.message==introduction,"repeat dialogue is reversible "+location)
			var after:=farm.snapshot()
			if location in ["backmountain","reservoir","coast"]:
				check(after.has("rumors"),"a first local story persists "+location)
				after.erase("rumors")
				before.erase("rumors")
			check(after==before,"conversation only records the local story "+location)

	var requested: Array[String] = []
	area.fishing_requested.connect(func(location: String): requested.append(location))
	for location in Region.FISHING:
		area.open_region(farm,location)
		area.avatar = Region.FISHING[location]
		var pier := Region.fishing_pier_bounds(location)
		var water: Rect2 = Region.BLOCKERS[location][1 if location=="creek" else 0]
		check(pier.has_point(area.avatar) and pier.intersection(water).size.y>=8.0,
				"pier visually connects interaction point with water "+location)
		check(not area.blocked(area.avatar) and area.blocked(Vector2(pier.get_center().x,pier.end.y-1)),
				"north bank approach and water collision remain intact "+location)
		check(area.hint().contains("화면에서 Space로 던지기"),"hint explains casting key "+location)
		area.interact()
	check(requested==["coast","creek","reservoir"],"all piers use the normal fishing request")
	test_village_deliveries(area)
	area.queue_free()
	await process_frame
	Art.clear_cache()
	print("REGION PEOPLE ", "PASS" if failures==0 else "FAIL")
	quit(int(failures!=0))

func test_village_deliveries(area: Region) -> void:
	for season in range(Farm.SEASONS.size()):
		var farm := Farm.new()
		farm.day = season*Farm.DAYS_PER_SEASON+1
		var name: String = Farm.SEASONS[season]
		var supplies: Dictionary = Region.VILLAGE_SUPPLIES[name]
		area.open_region(farm,"village")
		area.avatar = Region.NPC.village[1]
		check(area._completed_village_orders().is_empty(),"no supplies before deliveries "+name)
		for index in [1,0]:
			var order: Dictionary = farm.seasonal_orders()[index]
			for item in order.needs:
				farm.add_item(item,order.needs[item])
			farm.complete_seasonal_order(index)
			var delivered: Array = [1] if index==1 else [0,1]
			var before := farm.snapshot()
			check(area._completed_village_orders()==delivered,"only fulfilled orders leave supplies "+name)
			area.interact()
			check(area.message.contains(supplies.orders[index][0]) and area.message.contains(supplies.thanks),
					"chief mentions the season and supplies actually delivered "+name)
			check(area.message.contains(supplies.orders[0][0]) == (index==0),
					"chief acknowledges both supplies only when both are delivered "+name)
			check(farm.snapshot()==before,"thanks does not issue any extra reward "+name)
		area.open_region(farm,"coast")
		check(area._completed_village_orders().is_empty(),"supplies stay in the village "+name)
		farm.day+=Farm.DAYS_PER_SEASON
		area.open_region(farm,"village")
		check(area._completed_village_orders().is_empty(),"fresh season starts with no supplied baskets "+name)
