extends RefCounted
## Shortened intervals of the farm diary. No clock jumps, purchases of
## equipment, plot changes, or direct changes to the wallet or inventory.
const Village=preload("res://scripts/region_map.gd")
const TIMBER:=68
const FEED:=24
const ROUTE:=[0,1,2,3,5]

func _supplies(farm)->void:
	# Keep a cash reserve, even on the earliest mornings. Buy feed only
	# after earning the money to do so. The market and shop check range.
	if farm.item_count("feed")>=FEED or farm.coins<1370:return
	var area=Village.new()
	Engine.get_main_loop().root.add_child(area)
	var station:=3 if farm.day%5==0 else 1
	if area.open_region(farm,"village"):
		area.avatar=area.SHOPS[station][1]
		area.interact()
		var price:=155 if station==3 else 170
		for n in mini(8,FEED-farm.item_count("feed")):
			if farm.coins<1200+price or not area.purchase("feed"):break
	area.close_region()
	area.free()

func work(farm)->void:
	# Learn at the store for eight days, then rotate through the other
	# apprenticeships. No shift can pay twice on the same date.
	var rows:Array=farm.coop.rows(farm)
	var worked:=0
	for row in rows:
		if row.stage==0 and row.worked:worked+=1
	if rows[4].stage==0 and rows[4].shifts<8 and rows[4].can_act and worked<3:
		farm.coop.act(farm,4)
		worked+=1
	for offset in ROUTE.size():
		if worked>=3:break
		var i:int=ROUTE[(offset+farm.day)%ROUTE.size()]
		if rows[i].stage==0 and rows[i].can_act:
			farm.coop.act(farm,i)
			worked+=1
	if farm.frontier:
		# Leave a few trees standing so the player can also fell them on camera.
		for n in 2:
			if farm.item_count("wood")>=TIMBER or farm.fields.wild.size()<=2:break
			farm.fields.chop(farm,farm.fields.wild.back())
	_supplies(farm)
