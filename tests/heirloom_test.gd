extends SceneTree
## Check exact maturity boundaries, inventory exchanges and a reload between
## every stage. The live input replay separately sleeps through all 1176 nights.
const Game=preload("res://scripts/game_state.gd")
const H=preload("res://scripts/heirloom.gd")
var checks:=0
var failures:=0

func check(flag:bool,why:String)->void:
	checks+=1
	if not flag:
		failures+=1
		if failures<9:printerr("FAIL ",why)

func saved(f)->void:
	var old:Dictionary=f.snapshot()
	var copy=Game.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(old))),"read "+str(f.day))
	check(copy.heirloom.snapshot()==f.heirloom.snapshot(),"restore "+str(f.day))

func load_error(f,data:Dictionary,why:String)->void:
	var before:Dictionary=f.snapshot()
	check(not f.restore(data) and before==f.snapshot(),why)

func _initialize()->void:
	var f=Game.new()
	f.start_farm()
	f.guardians.choose("hyeonmu",1)
	f.companion.adopt("cat")
	var h=f.heirloom
	check(not f.snapshot().has("heirloom"),"unmodified old save")
	h.act(f,1)
	check(h.snapshot().is_empty(),"reject wrong season")
	f.coins=5000
	var prev:Dictionary=f.snapshot()
	for i in range(2,6):h.act(f,i)
	check(f.snapshot()==prev,"no crop, no trade")
	for id in ["carrot","honeybean","pepper"]:f.add_item(id,2)
	for i in [0,2,4,5]:h.act(f,i)
	check(f.coins==4340 and h.start==[1,0,1,0,1,1],"opening four batches")
	for id in ["carrot","honeybean","pepper"]:check(f.item_count(id)==0,"ingredient consumed")
	saved(f)
	f.day=14
	h.act(f,2)
	check(not h.brine,"not ready day 14")
	f.day=15
	h.act(f,2)
	check(h.brine==15 and h.split==0,"two weeks")
	saved(f)
	f.day=42
	h.act(f,2)
	check(h.brine==15 and h.split==0,"not ready until day 43")
	f.day=43
	h.act(f,2)
	check(h.split==43 and h.start[3]==43 and h.start[2]==43,"two vessels")
	saved(f)
	f.day=57
	h.act(f,1)
	check(h.start[1]==57,"autumn sow")
	for i in 6:
		h.tend(f,i)
		var data:Dictionary=f.snapshot()
		h.tend(f,i)
		check(data==f.snapshot(),"season care cap")
		for d in range(h.start[i],h.start[i]+H.PEAK[i]+100):
			f.day=d
			var amount:int=h.quote(f,i)
			check((amount>0)==(h.age(f,i)>=H.FIRST[i]),"timing")
			f.day+=1
			check(h.quote(f,i)>=amount and h.quote(f,i)<=H.FINE[i]*1.30,"bounded age premium")
		f.day=57
	for i in [2,3,0,1,4,5]:
		f.day=1177
		h.act(f,i)
		check(h.pantry[i]==1 and h.record[i]>=H.PEAK[i],"harvest "+str(i))
		saved(f)
	var old:Dictionary=f.snapshot()
	f.coins=f.MAX_COINS
	h.ship(f,0)
	check(h.pantry[0]==1,"wallet cap")
	f.coins=old.coins
	var price:int=h.values[0]
	h.ship(f,0)
	h.ship(f,0)
	check(f.coins==old.coins+price and not h.pantry[0],"one-time sale")
	f.vitals.spend(5)
	var stamina:int=f.vitals.stamina
	h.meal(f,3)
	check(f.vitals.stamina>stamina and h.pantry[3]==0,"soy meal")
	saved(f)
	for i in 7:
		var data:Dictionary=f.snapshot()
		data.heirloom.batches[i][1]=[1178,1178,13,3,999999,1178,999999][i]
		load_error(f,data,"bad row "+str(i))
	var split:Dictionary=f.snapshot()
	split.heirloom.split=1177
	load_error(f,split,"ghost split")
	print("HEIRLOOM ",checks," checks, ",failures," failures")
	quit(int(failures>0))
