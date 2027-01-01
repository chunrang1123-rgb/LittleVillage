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
	var pots=h.onggi
	var land=h.land
	var home:=Vector2.ZERO
	var wild:=Vector2(361,247)
	land.sow(f,"backmountain",wild,1)
	check(h.snapshot().is_empty(),"reject wrong season")
	f.coins=5000
	var prev:Dictionary=f.snapshot()
	for k in [2,4,5]:pots.fill(f,0,k)
	check(f.snapshot()==prev,"no crop, no trade")
	for id in ["carrot","honeybean","pepper"]:f.add_item(id,2)
	land.sow(f,"farm",home,1)
	for k in [2,4,5]:pots.fill(f,k-2,k)
	check(f.coins==4340 and pots.slots[0].stage==1 and land.fields[0].start==1,"opening four batches")
	for id in ["carrot","honeybean","pepper"]:check(f.item_count(id)==0,"ingredient consumed")
	saved(f)
	f.day=14
	pots.work(f,0)
	check(pots.slots[0].stage==1,"not ready day 14")
	f.day=15
	pots.work(f,0)
	check(pots.slots[0].stage==2,"two weeks")
	saved(f)
	f.day=42
	pots.work(f,0)
	check(pots.slots[0].stage==2,"not ready until day 43")
	f.day=43
	pots.work(f,0)
	check(pots.slots[0].start==43 and pots.slots[1].start==43,"two vessels")
	saved(f)
	f.day=57
	land.sow(f,"backmountain",wild,1)
	check(land.fields.size()==2 and land.fields[1].start==57,"autumn sow")
	for i in 6:
		var local:="farm" if i==0 else "backmountain"
		if i<2:land.tend(f,i,local,wild)
		else:pots.tend(f,i-2)
		var data:Dictionary=f.snapshot()
		if i<2:land.tend(f,i,local,wild)
		else:pots.tend(f,i-2)
		check(data==f.snapshot(),"season care cap")
		var start:int=land.fields[i].start if i<2 else pots.slots[i-2].start
		for d in range(start,start+H.PEAK[i]+100):
			f.day=d
			var amount:int=land.quote(f,i,1) if i<2 else pots.quote(f,i-2)
			check((amount>0)==(d-start>=H.FIRST[i]),"timing")
			f.day+=1
			var next:int=land.quote(f,i,1) if i<2 else pots.quote(f,i-2)
			check(next>=amount and next<=H.FINE[i]*1.30,"bounded age premium")
		f.day=57
	for i in [2,3,1,0,4,5]:
		f.day=1177
		if i<2:land.collect(f,i,"farm" if i==0 else "backmountain",wild,1)
		else:pots.work(f,i-2)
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
	for i in 4:
		var data:Dictionary=f.snapshot()
		data.heirloom.stock[i][1]=[3,999999,1177,0][i]
		load_error(f,data,"bad stock "+str(i))
	for fam in [[0,380,380,0],[43,120,120,0],[43,379,379,9],[43,379,1178,2],[],[0.2,0,0,0]]:
		var data:Dictionary=f.snapshot()
		data.heirloom.family=fam
		load_error(f,data,"bad household")
	for invalid in [null,{},{"v":4}]:
		var data:Dictionary=f.snapshot()
		data.heirloom=invalid
		load_error(f,data,"missing keys")
	family_jar()
	print("HEIRLOOM ",checks," checks, ",failures," failures")
	quit(int(failures>0))

func family_jar()->void:
	var f=Game.new()
	f.start_farm()
	f.companion.adopt("cat")
	var h=f.heirloom
	var o=h.onggi
	f.coins=5000
	f.add_item("honeybean",20)
	o.expand(f,6)
	o.fill(f,0,2,2)
	f.day=15
	o.work(f,0,0,2)
	f.day=43
	o.work(f,0,1,2)
	f.day=378
	h.blend(f,0)
	check(not h.seed_day,"seed requires three years")
	f.day=379
	h.blend(f,0)
	check(h.seed_day==43 and o.slots[0].stage==0 and h.pantry[3]==0,"set aside without selling")
	o.fill(f,2,2,8)
	f.day+=14
	o.work(f,2,0,8)
	f.day+=28
	o.work(f,2,1,8)
	saved(f)
	f.day+=111
	h.blend(f,2)
	check(h.blends==0,"reject immature")
	f.day+=1
	h.blend(f,1)
	check(h.blends==0,"no same vintage")
	for j in 8:
		var price:int=o.quote(f,2+j)
		var value:int=h.values[3]
		h.blend(f,2+j)
		check(h.blends==j+1 and h.values[3]-value==roundi(price*(1.0+minf(5,j+1)*0.05)),"annual vintage %d"%j)
		h.blend(f,mini(3+j,9))
		check(h.blends==j+1 and h.pantry[3]==j+1,"only one refill")
		saved(f)
		f.day+=112
	check(h.seed_day==43 and h.record[3]==896,"original age and drawn vintage independent")
	h.ship(f,3)
	saved(f)
