extends SceneTree
## Year-one village pottery order, parallel settling, care and re-use.
const Game=preload("res://scripts/game_state.gd")
const Jars=preload("res://scripts/onggi.gd")
var checks:=0
var failures:=0

func check(ok:bool, why:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<12:printerr("FAIL ",why)

func farm():
	var f=Game.new()
	f.start_farm()
	f.guardians.choose("hyeonmu",1)
	f.companion.adopt("cat")
	f.coins=5000
	return f

func saved(f)->void:
	var data:Dictionary=f.snapshot()
	var copy=Game.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(data))),"game restore "+str(f.day))
	check(copy.heirloom.snapshot()==f.heirloom.snapshot(),"save round trip "+str(f.day))
	check(copy.heirloom.onggi.slots==f.heirloom.onggi.slots,"jar identity "+str(f.day))

func unchanged(f, call:Callable, why:String)->void:
	var before:Dictionary=f.snapshot()
	call.call()
	check(before==f.snapshot(),why)

func ten_soy()->void:
	var f=farm()
	var h=f.heirloom
	var o=h.onggi
	check(o.snapshot().is_empty() and o.empty_count()==4,"four free starter jars")
	check(o.price(6)==1440,"order six")
	unchanged(f,func():o.expand(f,0),"zero order")
	unchanged(f,func():o.expand(f,-2),"negative order")
	unchanged(f,func():o.expand(f,21),"unaffordable order")
	o.expand(f,6)
	check(f.day==1 and f.coins==3560 and o.empty_count()==10,"ten jars available year one")
	saved(f)
	f.day=33 # First summer harvest
	f.add_item("honeybean",20)
	unchanged(f,func():o.fill(f,0,3,10),"no direct soy launch")
	unchanged(f,func():o.fill(f,-1,2,10),"invalid index")
	unchanged(f,func():o.fill(f,0,2,11),"too many jars")
	f.vitals.stamina=49
	unchanged(f,func():o.fill(f,0,2,10),"stamina shortage")
	f.vitals.refill()
	f.remove_item("honeybean",1)
	unchanged(f,func():o.fill(f,0,2,10),"one ingredient short")
	f.add_item("honeybean",1)
	o.fill(f,7,2,10)
	check(f.coins==2660 and f.item_count("honeybean")==0 and f.vitals.stamina==50,"ten batches charged exactly once")
	check(o.empty_count()==0 and o.label(1)=="메주","filled all ten")
	unchanged(f,func():o.fill(f,7,2,1),"no overwrite")
	f.day=46
	unchanged(f,func():o.work(f,0,0,10),"brine one day early")
	f.day=47
	check(o.matched(f,7)==[7,8,9,0,1,2,3,4,5,6],"wraparound order")
	o.work(f,7,0,10)
	for i in 10:check(o.label(i)=="장물" and o.target(i)==28 and o.slots[i].start==47,"brine "+str(i))
	f.day=57
	o.tend(f,7)
	unchanged(f,func():o.tend(f,7),"once per jar each season")
	check(o.slots[7].care==1 and o.slots[8].care==0,"independent care")
	saved(f)
	f.day=74
	unchanged(f,func():o.work(f,0,1,10),"split one day early")
	f.day=75
	unchanged(f,func():o.work(f,0,0,10),"no spare jars for both")
	o.work(f,0,1,10)
	for i in 10:
		check(o.slots[i].k==3 and o.label(i)=="간장" and o.target(i)==112 and o.slots[i].start==75,"ten soy year one")
	saved(f)
	f.day=75+111
	unchanged(f,func():o.work(f,0,0,10),"not one full year")
	f.day+=1
	var total:int=o.potentials(f,0,10)
	check(total==780*9+roundi(780*1.025),"sum individually cared jar prices")
	o.work(f,7)
	check(h.pantry[3]==1 and o.empty_count()==1 and h.values[3]==roundi(780*1.025),"selected soy only")
	f.add_item("pepper",2)
	o.fill(f,7,4)
	check(o.label(7)=="고추장" and o.matched(f,8).size()==9,"free assignment")
	unchanged(f,func():o.work(f,8,0,10),"no accidental partial collection")
	o.work(f,8,0,9)
	check(h.pantry[3]==10 and h.values[3]==total and o.empty_count()==9 and o.slots[7].start==f.day,"other jars left alone")
	saved(f)
	var coins:int=f.coins
	h.ship(f,3)
	check(f.coins==coins+total and h.pantry[3]==0 and o.label(7)=="고추장","ship once")
	saved(f)

func mixed()->void:
	var f=farm()
	var o=f.heirloom.onggi
	f.add_item("honeybean",8)
	f.add_item("carrot",2)
	o.fill(f,3,2,2)
	check(o.slots[3].k==2 and o.slots[0].k==2 and o.empty_count()==2,"sparse wrap")
	f.day=4
	o.fill(f,1,2,1)
	f.day=15
	unchanged(f,func():o.work(f,3,0,3),"later meju not ready")
	o.work(f,3,0,2)
	f.day=18
	o.work(f,1)
	f.day=29
	o.tend(f,0)
	f.day=43
	unchanged(f,func():o.work(f,3,0,2),"one spare short")
	o.work(f,0,0,1)
	check(o.label(0)=="된장" and o.label(2)=="간장" and o.slots[2].care==1,"both split into free slot")
	o.work(f,3,2)
	check(o.label(3)=="된장" and o.label(1)=="장물","paste only")
	f.day=46
	o.work(f,1,1)
	f.day=57
	o.tend(f,2)
	check(o.slots[0].care==1 and o.slots[2].care==2,"split jars never alias")
	saved(f)
	f.day=155
	o.work(f,0,0,2)
	check(f.heirloom.pantry[2]==2 and o.empty_count()==2,"harvest pastes before sauces")
	o.fill(f,0,2)
	o.fill(f,3,5)
	check(o.label(0)=="메주" and o.label(3)=="당근주" and o.slots[2].start==43,"new meju overlaps old soy")
	saved(f)
	f.day=378
	check(not o.ready(f,3) and o.target(3)==224,"wine matures later")
	f.day+=1
	check(o.quote(f,3)==1780,"first wine sale")
	o.work(f,3)
	f.day=46+560
	var total:int=o.potentials(f,1,2)
	check(total==3270+roundi(3270*1.05),"peak and care")
	o.work(f,1,0,2)
	check(f.heirloom.record[3]==563 and f.heirloom.values[3]==total,"longest age per group")
	saved(f)

func stress()->void:
	var f=farm()
	var o=f.heirloom.onggi
	f.coins=1000000
	o.expand(f,996)
	unchanged(f,func():o.expand(f,1),"save limit")
	f.add_item("pepper",2000)
	for i in 50:
		f.vitals.refill()
		o.fill(f,i*20,4,20)
		f.day+=1
	check(o.empty_count()==0 and o.slots.size()==1000 and o.slots[999].start==50,"thousand numbered jars")
	check(JSON.stringify(o.snapshot()).length()<50000,"compact save")
	saved(f)
	f.day=500
	for i in 1000:
		check(o.quote(f,i)==3650,"one thousand at peak")
	var before:int=f.heirloom.values[4]
	f.heirloom.values[4]=f.MAX_COINS
	unchanged(f,func():o.work(f,800,0,1000),"full pantry no loss")
	f.heirloom.values[4]=before
	o.work(f,800,0,1000)
	check(o.empty_count()==1000 and f.heirloom.pantry[4]==1000 and f.heirloom.values[4]==3650000,"whole harvest")
	saved(f)

func corruption()->void:
	var j=Jars.new()
	var old={"start":[0,0,43,43,5,2],"care":[0,0,1,1,0,0],"last":[0,0,29,29,5,2],"split":43,"brine":0}
	check(j.migrate(old) and j.slots[0].k==2 and j.slots[3].k==5,"old fixed jars")
	var data:Dictionary=j.snapshot()
	check(j.restore(data,43),"restore split")
	for malformed in [null,[],{"rows":[]},{"size":3,"rows":[]},{"size":1001,"rows":[]},{"size":4,"rows":[[0,2,1,1,1]]},{"size":4,"rows":[data.rows[0],data.rows[0]]}]:
		check(not j.restore(malformed,43) and j.snapshot()==data,"invalid record")
	for i in 6:
		for bad in [[-1,4,1.5],[1,6,3.5],[0,4,2.5],[0,42,44],[0,44,2.1],[-1,13,2]][i]:
			var row:Dictionary=data.duplicate(true)
			row.rows[0][i]=bad
			check(not j.restore(row,43) and j.snapshot()==data,"bad column "+str(i))
	old.split=0
	old.start[3]=0
	old.brine=43
	check(j.migrate(old) and j.label(0)=="장물" and j.empty_count()==1,"brine migration")
	old.brine=0
	old.start[2]=1
	check(j.migrate(old) and j.label(0)=="메주","meju migration")

# Captured from 0.3.8 by filling three jars together, caring on day 29,
# then loading both possible single-product withdrawals after the split.
func legacy_game()->void:
	var fixtures:=[
		{"batches":[[0,0,1,0,1,1],[0,0,1,0,1,1],[0,0,0,0,0,0],[0,0,0,0,0,0],[0,0,0,0,0,0],[0,0,0,0,0,0],[0,0,0,0,0,0]],"brine":0,"split":0},
		{"batches":[[0,0,15,0,1,1],[0,0,29,0,1,1],[0,0,1,0,0,0],[0,0,0,0,0,0],[0,0,0,0,0,0],[0,0,0,0,0,0],[0,0,0,0,0,0]],"brine":15,"split":0},
		{"batches":[[0,0,43,43,1,1],[0,0,29,29,1,1],[0,0,1,1,0,0],[0,0,0,0,0,0],[0,0,0,0,0,0],[0,0,0,0,0,0],[0,0,0,0,0,0]],"brine":0,"split":43},
		{"batches":[[0,0,0,43,1,1],[0,0,0,29,1,1],[0,0,0,1,0,0],[0,0,1,0,0,0],[0,0,861,0,0,0],[0,0,112,0,0,0],[0,0,1,0,0,0]],"brine":0,"split":0},
		{"batches":[[0,0,43,0,1,1],[0,0,29,0,1,1],[0,0,1,0,0,0],[0,0,0,1,0,0],[0,0,0,799,0,0],[0,0,0,112,0,0],[0,0,0,1,0,0]],"brine":0,"split":43},
	]
	for i in fixtures.size():
		var f=farm()
		f.day=[1,29,43,155,155][i]
		var data:Dictionary=f.snapshot()
		data.heirloom=fixtures[i]
		check(f.restore(JSON.parse_string(JSON.stringify(data))),"0.3.8 restore "+str(i))
		var rows:Array=fixtures[i].batches
		var h=f.heirloom
		var o=h.onggi
		check(o.slots.size()==4 and o.slots[0].stage==[1,2,3,0,3][i],"preserved stage")
		for k in range(2,6):
			var jar:Dictionary=o.slots[k-2]
			check(jar.k==(k if rows[0][k] else 0) and jar.start==rows[0][k],"preserved start")
			check(jar.last==rows[1][k] and jar.care==rows[2][k],"preserved care")
		check(h.pantry==rows[3] and h.values==rows[4] and h.record==rows[5] and h.count==rows[6],"legacy pantry")
		saved(f)
		if i==3:
			f.add_item("honeybean",2)
			o.fill(f,0,2)
			check(o.label(0)=="메주" and o.quote(f,1)==799,"restart beside aged soy")
			saved(f)

func _initialize()->void:
	legacy_game()
	ten_soy()
	mixed()
	stress()
	corruption()
	print("ONGGI ",checks," checks, ",failures," failures")
	quit(int(failures>0))
