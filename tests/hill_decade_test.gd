extends SceneTree
## Upper bound on daily reward claims, independent of walking and minigame
## proficiency (covered by hill_walk_test). Each seed is taken out of the
## test inventory, never credited as cash. Use the actual mart for wild goods.
const Farm=preload("res://scripts/game_state.gd")
const Region=preload("res://scripts/region_map.gd")
const H=preload("res://scripts/hill_stamps.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var bad:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,what:String)->void:
	if not ok:
		if bad<5:printerr("FAIL ",what)
		bad+=1

func run()->void:
	seed(361120)
	var f:=Farm.new()
	f.start_farm()
	f.companion.adopt("dog")
	f.guardians.choose("hyeonmu",1)
	var shop:=Region.new()
	root.add_child(shop)
	shop.listen(false)
	shop.open_region(f,"village")
	shop.avatar=shop.SHOPS[0][1]
	shop.interact()
	check(shop.serves(f,["seeds"]),"merchant")
	var refills:=0
	var sales:=0
	var grain:=0
	for day in range(1,1121):
		var s:int=f._season_index()
		var herb:String=f.TrailFood.BASIC[s]
		var before:=f.item_count(herb)
		var seeds:=f.item_count("buckwheat_seed")
		for i in H.VISIT_ORDER:
			var receipt:String=f.hills.finish(f,i)
			if receipt.contains("완주"):refills+=1
			check(f.hills.done(day,i),"visit")
		var primary:=f.snapshot()
		for i in H.VISIT_ORDER:f.hills.finish(f,i)
		check(primary==f.snapshot(),"second visit changes rewards")
		check(f.item_count(herb)==before+1 and f.item_count("buckwheat_seed")==seeds+1,"daily bundle")
		var starting:=f.coins
		f.sell_goods({herb:1},shop)
		check(f.coins==starting+int(f.sale_prices()[herb]),"mart value")
		sales+=f.coins-starting
		f.remove_item("buckwheat_seed",1)
		grain+=1
		f.sleep_until_morning()
		check(f.hills.letter(f.day).contains(H.POST[s]),"postcard season")
		if day%28==0:
			var data=JSON.parse_string(JSON.stringify(f.snapshot()))
			check(f.restore(data) and f.hills.total()==mini(56,day/28*14),"boundary restore")
		if bad:break
	check(refills==4 and f.hills.total()==56,"only four completion bonuses")
	check(sales==131600 and grain==1120,"ten years totals")
	shop.free()
	Art.clear_cache()
	print("TRAIL DECADE: sales=",sales," seeds=",grain," completions=",refills," errors=",bad)
	quit(int(bad>0))
