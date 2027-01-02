extends SceneTree
const Farm=preload("res://scripts/game_state.gd")
const Rest=preload("res://scripts/rest_timer.gd")
const Mine=preload("res://scripts/expedition.gd")
const Rod=preload("res://scripts/creek_angling.gd")
const IDS:=["egg","wood","fish_minnow","iron"]
var checks:=0
var errors:=0
func check(good:bool,what:String)->void:
	checks+=1
	if good:return
	errors+=1
	if errors<10:printerr("FAIL ",what)

func _initialize()->void:
	run.call_deferred()

func corrupt(f)->void:
	var first:Dictionary=f.dure.snapshot()
	for wrong in [null,{},{"pending":true,"records":[[],[],[],[]]},
		{"pending":0,"records":[[[1,"wood"]],[],[],[]]},
		{"pending":0,"records":[[[1,"egg"]],[[1,"wood"]],[],[]]},
		{"pending":1,"records":[[[1,"egg"]],[],[],[]]},
		{"pending":0,"records":[[[1.5,"egg"]],[],[],[]]},
		{"pending":0,"records":[[[90,"egg"]],[],[],[]]},
		{"pending":0,"records":[[[1,"egg"],[2,"egg"],[3,"egg"],[4,"egg"]],[],[],[]]}]:
		check(not f.dure.restore(wrong,5) and first==f.dure.snapshot(),"invalid restore atomic")
	var other=Farm.new()
	other.start_farm()
	check(not other.snapshot().has("dure"),"untouched v056 save format")
	other.add_item("carrot",1)
	other.dure.act(other,0,"carrot",true)
	other.day=85
	other._inventory["frostleaf_seed"]=other.MAX_ITEM_COUNT
	other.dure.act(other,0,"",false)
	check(other.dure.ready(85),"full stack holds gift across three seasons")
	other.remove_item("frostleaf_seed",1)
	other.dure.act(other,0,"",false)
	check(other.item_count("frostleaf_seed")==other.MAX_ITEM_COUNT and other.dure.pending()<0,"claim winter seeds")

func seed_calendar()->void:
	# Give on the last day of the previous season. The envelope must
	# contain a seed the recipient can plant on collection day.
	for cycle in range(1,5):
		var f:=Farm.new()
		f.start_farm()
		f.day=cycle*28
		f.add_item("egg",1)
		f.dure.act(f,0,"egg",true)
		f.day+=1
		var seed:String=f.dure.Gifts[0][cycle%4][0]
		var crop:Dictionary=f.CROPS[seed.trim_suffix("_seed")]
		var before:=f.item_count(seed)
		f.dure.act(f,0,"",false)
		check(f.item_count(seed)==before+1 and f.season_name() in crop.seasons,"seed for "+f.season_name())

func run()->void:
	seed_calendar()
	var f:=Farm.new()
	f.start_farm()
	f.companion.adopt("dog")
	var total:=f.coins
	var rod:=Rod.new()
	root.add_child(rod)
	rod.open_cast(f)
	var initial:float=rod._base_hook
	rod.close_cast()
	var mine:=Mine.new()
	var base:=mine.mining_cost(f)
	check(f.enterprise._care_grade(f,28)==0,"no farm support yet")
	for i in 4:
		for id in f.dure.Needs[i]:
			check(f.add_item(id,1) and f.dure.label(f,id)!="" and f.remove_item(id,1),"valid item "+id)
		check(f.add_item(IDS[i],50),"stock")
	f.dure.act(f,0,"wood",true)
	f.dure.act(f,0,"carrot",true)
	f.dure.act(f,0,"egg",false)
	check(f.dure.snapshot().is_empty(),"wrong category, missing item, remote give")
	for day in 12:
		var i:int=posmod(day+2,4)
		f.dure.act(f,i,IDS[i],true)
		var old:=f.dure.snapshot()
		check(f.dure.level(i)==1+day/4 and f.dure.pending()==i and not f.dure.memory(f,i).is_empty(),"project stage")
		f.dure.act(f,i,"",false)
		f.dure.act(f,0,"egg",true)
		check(f.dure.snapshot()==old,"one per day")
		f.day+=1
		f.dure.act(f,i,"",false)
		check(f.dure.pending()<0,"claim")
	corrupt(f)
	var done:=f.dure.snapshot()
	for i in 4:
		f.dure.act(f,i,IDS[i],true)
		check(f.dure.built(i) and f.dure.snapshot()==done,"finished and no same-season repeat")
	check(f.enterprise._care_grade(f,28)==1 and f.enterprise._care_grade(f,0)==0,"only manual care")
	check(mine.mining_cost(f)==maxi(1,base-1),"mine bonus")
	f.vitals.stamina=10
	Rest.take(f,"outside")
	check(f.vitals.stamina==15,"outside rest")
	f.vitals.stamina=10
	Rest.take(f,"home")
	check(f.vitals.stamina==16,"no home effect")
	rod.open_cast(f)
	check(is_equal_approx(rod._base_hook,initial+0.1),"bite window")
	rod.close_cast()
	rod.queue_free()
	for cycle in range(1,40):
		f.day=1+cycle*28
		for i in 4:
			f.dure.act(f,i,IDS[i],true)
			check(f.dure.pending()==i and f.dure.level(i)==3,"optional seasonal support")
			f.day+=1
			f.dure.act(f,i,"",false)
			var wire:=JSON.stringify(f.dure.snapshot())
			check(f.dure.restore(JSON.parse_string(wire),f.day) and JSON.stringify(f.dure.snapshot())==wire and wire.length()<480,"bounded ten-year records")
		for i in 4:
			f.dure.act(f,i,IDS[i],true)
			check(f.dure.pending()<0,"no second top-up")
	check(f.coins==total,"no cash from contributions")
	for id in IDS:check(f.item_count(id)==8,"exact consumption "+id)
	print("Dure model: ",checks," checks, ",errors," errors")
	quit(int(errors>0))
