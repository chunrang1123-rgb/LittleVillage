extends SceneTree
const Game=preload("res://scripts/game_state.gd")
const Main=preload("res://scenes/main.tscn")
var errors:=0
var checks:=0
func expect(ok:bool,what:String):
	checks+=1
	if not ok:
		printerr("FAIL ",what)
		errors+=1
func _initialize():run.call_deferred()
func tap(k:int):
	var e:=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)
func run():
	var f:=Game.new()
	f.start_farm()
	f.coins=100000
	for i in 27:f.sleep_until_morning()
	expect(f.coins==100000 and f.bills.closed==0,"morning 28 still available")
	var q=f.bills.quote(f)
	expect(q.total==800 and q.interest==280 and q.principal==0 and q.tuition==280,"first instalment, interest-only grace")
	var old:=f.snapshot()
	old.erase("bills")
	var past:=Game.new()
	expect(past.restore(old),"old save")
	past.sleep_until_morning()
	expect(past.coins==99760 and not past.bills.financed,"no invented old debt")
	f.tick(1200)
	expect(f.day==29 and f.coins==99200 and f.bills.total_paid==800,"forced bedtime")
	var g:=Game.new()
	expect(g.restore(JSON.parse_string(JSON.stringify(f.snapshot(),"",true,true))) and g.snapshot()==f.snapshot(),"history roundtrip")
	g.sleep_until_morning()
	expect(g.coins==99200,"no duplicate")
	var before:=g.snapshot()
	for key in ["wages","meter","land","arrears","closed","total_paid"]:
		var bad=before.duplicate(true)
		bad.bills[key]=-1
		expect(not g.restore(bad) and before==g.snapshot(),"atomic rejection "+key)
	var bad=before.duplicate(true)
	bad.bills.receipts[0].paid=0
	expect(not g.restore(bad) and before==g.snapshot(),"inconsistent statement")
	for i in 83:g.sleep_until_morning()
	expect(g.day==113 and g.bills.total_paid==3580 and g.bills.quote(g).principal==1400,"first year and grace")
	for i in 3:g.sleep_until_morning()
	g.enterprise.upgrade(g)
	var due=g.bills.quote(g)
	expect(due.tax>0 and due.tax<220 and due.electric>130,"prorated land and power")
	var h:=Game.new()
	h.start_farm()
	h.coins=5000
	h.household.hired=true
	h.sleep_until_morning()
	h.household.hired=false
	expect(h.coins==5000 and h.bills.wages==65,"task accrued; cancelling does not erase earned wage")
	for i in 27:h.sleep_until_morning()
	expect(h.coins==4135 and h.bills.receipts[0].hands==65 and h.bills.wages==0,"pay once")
	var poor:=Game.new()
	poor.start_farm()
	for i in 28:poor.sleep_until_morning()
	expect(poor.coins==300 and poor.bills.arrears==700 and poor.bills.pay(poor)==0,"staple reserve")
	poor.coins+=400
	expect(poor.bills.pay(poor)==400 and poor.bills.arrears==300,"partial payment")
	for i in 28:poor.sleep_until_morning()
	expect(poor.bills.arrears==1100 and g.restore(poor.snapshot()),"interest free debt")
	var long:=Game.new()
	long.start_farm()
	long.coins=500000
	var fast:=Game.new()
	expect(fast.restore(long.snapshot()),"fast forward baseline")
	for i in 1344:long.sleep_until_morning()
	fast.tick(1200.0*1344)
	expect(long.bills.snapshot()==fast.bills.snapshot() and long.coins==fast.coins,"bulk clock and regular sleep agree")
	var done=long.bills.quote(long)
	expect(done.interest==0 and done.principal==0 and done.tuition==0 and done.gas>0 and long.bills.receipts.size()==8 and g.restore(long.snapshot()),"retire debts")
	print("12y base bills ",long.bills.total_paid)
	# Same working days, different number of shifts. No external capital.
	for days in [0,2,5]:
		var sim:=Game.new()
		sim.start_farm()
		for i in 112:
			if i%7<days:
				sim.coop.act(sim,0)
				sim.coop.act(sim,1)
			sim.sleep_until_morning()
		print("Y1 work days/wk ",days," wallet ",sim.coins," paid ",sim.bills.total_paid," due ",sim.bills.arrears)
		expect(sim.coins+sim.bills.total_paid==400+days*16*460,"payroll conservation")
	var w=Main.instantiate()
	root.add_child(w)
	await process_frame
	w.title_screen.hide()
	w.state=poor
	w.state.coins+=1200
	w._refresh_land()
	tap(KEY_HOME)
	expect(w.bills_view.visible and w._modal_open(),"ledger reachable")
	tap(KEY_LEFT)
	tap(KEY_ENTER)
	expect(w.bills_view.index==1 and not w.bills_view.confirm,"past bill read only")
	tap(KEY_RIGHT)
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)
	expect(poor.bills.arrears==1100 and not w.bills_view.confirm,"cancel")
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)
	expect(not w.bills_view.visible and poor.bills.arrears==0 and poor.coins==400 and g.restore(poor.snapshot()),"paid and restored")
	w.queue_free()
	await process_frame
	print("HOUSEHOLD BILLS ",checks," assertions, ",errors," failures")
	quit(int(errors>0))
