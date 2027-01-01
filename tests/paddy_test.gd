extends SceneTree
const Farm=preload("res://scripts/game_state.gd")
const Region=preload("res://scripts/region_map.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var checks:=0
var bad:=0

func _initialize()->void:run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok and bad<10:printerr("FAIL ",label)
	if not ok:bad+=1

func rounds(f)->void:
	var g:=Farm.new()
	check(g.restore(JSON.parse_string(JSON.stringify(f.snapshot()))) and g.paddy.snapshot()==f.paddy.snapshot(),"restore "+str(f.day))

func decade(mode:int)->void:
	var f:=Farm.new()
	f.start_farm()
	f.companion.adopt("dog")
	var shop:=Region.new()
	root.add_child(shop)
	shop.listen(false)
	shop.open_region(f,"village")
	shop.avatar=shop.SHOPS[0][1]
	shop.interact()
	var p=f.paddy
	for y in 10:
		check(p.stage==0 and p.cuts==y,"new year")
		if y>0 and mode==2:
			p.expand(f)
			check(p.tier==mini(3,y+1),"unlock tiers")
			check(p.fertile,"compost")
		var v:=y%2
		p.perform(f,v)
		p.perform(f,v)
		rounds(f)
		check(p.stage==1 and p.variety==v,"sowing")
		p.perform(f,v)
		rounds(f)
		p.perform(f,v)
		check(p.stage==1,"early")
		for d in 8:f.sleep_until_morning()
		p.perform(f,v)
		check(p.stage==2 and p.gate==1,"transplant")
		for d in range(9,p.READY[v]):
			if mode==2:p.change(f,p.target(d))
			if mode==2 and p.problem(f)>0 and not (p.care&p.problem(f)):p.tend(f,1 if p.problem(f)==1 else 0)
			if d%10==0:rounds(f)
			f.sleep_until_morning()
		if mode!=0:p.perform(f,v)
		if mode!=0:p.perform(f,v)
		else:
			while p.date(f)<85:f.sleep_until_morning()
		check(p.stage==3 and p.recovered==(mode==0),"manual or rescue")
		check((p.premium>0)==(mode==2),"water affects grade")
		check(p.cuts==y+1,"one harvest")
		rounds(f)
		var price:int=p.proceeds()
		var coins:int=f.coins
		p.ship(f,null)
		check(p.proceeds()==price,"requires mart")
		p.ship(f,shop)
		p.ship(f,shop)
		check(f.coins==coins+price and not p.proceeds(),"atomic sale")
		while p.date(f)<85:f.sleep_until_morning()
		p.perform(f,v)
		check(p.stage==4,"mulch")
		rounds(f)
		# An expanding household works off-season to finance irrigation and
		# the next spring's seedlings. Use real paid shifts instead of a cash grant.
		while p.date(f)>1:
			if mode==2 and (p.date(f)-1)%7<5:
				f.coop.act(f,0)
				f.coop.act(f,1)
			f.sleep_until_morning()
		if mode==2:check(f.bills.arrears==0,"winter work covers the monthly bill")
	print("PADDY profile=",mode," cash=",f.coins," best=",p.best)
	shop.free()

func run()->void:
	for i in 3:decade(i)
	var f:=Farm.new()
	check(not f.snapshot().has("paddy"),"old saves")
	var p=f.paddy
	f.vitals.spend(100)
	p.perform(f,1)
	check(not p.stage,"no stamina")
	f.sleep_until_morning()
	p.perform(f,1)
	p.perform(f,1)
	for k in ["variety","sow","fit","worked","tier","premium","cuts","gate"]:
		var d:Dictionary=p.snapshot()
		d[k]=4000
		check(not p.restore(d,f.day) and p.stage==1,"reject "+k)
	for day in 27:f.sleep_until_morning()
	check(p.stage==0,"missed transplant")
	Art.clear_cache()
	print("PADDY ",checks," checks, ",bad," failures")
	quit(int(bad>0))
