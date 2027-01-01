extends SceneTree
## Run after solnae_farm.gd. The renovated showcase is exported separately.
const Store=preload("res://scripts/save_store.gd")
const Farm=preload("res://scripts/game_state.gd")
const OUTPUT:="user://solnae_retreat.json"
# A numeric ID reuses an existing furnishing. A string orders a new one.
const ROOMS:=[
	[[1,0,0],[2,2,0],["bed",3,0,2],["lamp",5,0],["wardrobe",7,0],["vanity",0,2],["rug",3,1,1],["bench",3,3],["plant",8,2]],
	[["screen",0,0],["bonsai",2,0],["tv",4,0],["plant",7,0],["lamp",8,0],[0,0,2],[3,4,2],[4,4,3],["vase",8,3]],
	[[6,3,1,1],["bookcase",0,0],["sofa",3,0,1],["lamp",6,0],["bonsai",7,0],[7,8,0],["armchair",1,2,2],["low_table",3,2],["tea",6,2],["gramophone",8,2],["vase",0,3]],
	[["fridge",0,0,1],[9,1,0],[10,3,0],[11,5,0],[5,7,0],["island",2,2,1],["dining",6,2],["lamp",0,3],["plant",8,2]],
	[["sauna",0,0],[12,3,0],[14,5,0],["plant",6,0],["bath",7,0],["basin",0,2],["rug",3,2,1],[13,3,2],["vase",8,3]],
	[[17,0,0],["desk",1,0],["lamp",3,0],["fireplace",5,0],["bookcase",7,0],[8,0,2],[15,3,2,1],[16,3,3],["armchair",6,2,1],["bonsai",8,2]]]

func remodel(f)->bool:
	var plan=f.interior
	plan.enter(f)
	if plan.tier!=0 or plan.rooms!=6:return false
	for i in 3:
		if plan.quote(f,"finish").reason!="":return false
		plan.buy(f,"finish")
	plan.refinish(1)
	plan.change_layout()
	plan.refinish(3)
	for i in plan.items.size():plan.store(i)
	for room in ROOMS.size():
		for row in ROOMS[room]:
			var piece:int
			if row[0] is String:
				if plan.quote(f,row[0]).reason!="":return false
				plan.buy(f,row[0])
				piece=plan.items.size()-1
			else:piece=int(row[0])
			if not plan.put(piece,room,row[1],row[2],0,row[3] if row.size()>3 else 0):
				printerr("Cannot place ",row," in room ",room)
				return false
	# Keep the original six rooms and their pine finish as B.
	plan.side=0
	var spot:=Vector2(360,92)
	var issue:String=f.site_plan.move(f,"home",spot)
	if issue!="":printerr(issue)
	return issue==""

func _initialize()->void:
	var f=Farm.new()
	var loaded:=Store.load_game(f,"user://solnae_sample.json")
	if not loaded.ok or f.day!=1153:
		printerr("Run solnae_farm.gd first.")
		quit(1)
		return
	var won:int=f.coins
	if not remodel(f) or not Store.save_game(f,loaded.position,OUTPUT).is_empty():
		quit(1)
		return
	var other=Farm.new()
	var test:=Store.load_game(other,OUTPUT)
	if not test.ok or other.snapshot()!=f.snapshot():
		printerr("Showcase roundtrip failed")
		quit(1)
		return
	print("Solnae • ",f.interior.count_placed()," pieces • ",won-f.coins," won invested • ",f.coins," won remaining • ",ProjectSettings.globalize_path(OUTPUT))
	quit()
