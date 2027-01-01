extends SceneTree
## Accelerated calendar through normal state commands. No edits to wallets,
## day counters or experience. Travel, UI and overnight menus are omitted.
const Game=preload("res://scripts/game_state.gd")
var failed:=0
var checks:=0

func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		failed+=1
		if failed<6:printerr("FAIL ",msg)

func loaded(f):
	var temp=Game.new()
	var valid:bool=temp.restore(JSON.parse_string(JSON.stringify(f.snapshot())))
	check(valid,"round trip day "+str(f.day))
	if valid:check(temp.snapshot()==f.snapshot(),"restore preserved all fields")
	return temp if valid else f

func run(work_days:int,neighbor_days:int,expected:int)->void:
	var f=Game.new()
	f.start_farm()
	var source:=f.snapshot()
	check(f.coins==400 and f.item_count("feed")==3 and f.item_count("carrot_seed")==4,"starter farm")
	check(f.neighborhood.reason(f,0)!="" and source==f.snapshot(),"not open at dawn")
	var first:=0
	var buy_day:=0
	while f.day<=112*16:
		var dow:int=(f.day-1)%7
		if dow<work_days:
			f.tick(180.0)
			if f.vitals.stamina<65:
				for i in 3:f.rest_at_home()
			if dow<neighbor_days:
				# Two paid shifts in one day count as only one neighbor day.
				var start:int=f.minute_of_day
				var minutes:int=f.coop.rows(f)[3].shift_time
				f.coop.act(f,3)
				check(f.minute_of_day==start+minutes and minutes>=90,"a shift costs time")
				if f.coop.stage(0)==0:f.coop.act(f,0)
				if not f.coop.owned() and f.coop.rows(f)[0].can_upgrade:
					f.coop.upgrade(f,0)
					buy_day=f.day
				if f.neighborhood.reason(f,3)=="":
					f.neighborhood.act(f,3)
					check(not f.neighborhood.reason(f,4).is_empty(),"one parcel per week")
			f.perform_action(8)
			f.perform_action(9)
			f.tick(120.0)
			f.perform_action(8)
			f.perform_action(9)
			if f.neighborhood.ready(f):
				first=f.day
				f.neighborhood.act(f,1)
				check(f.neighborhood.feast==first and f.neighborhood.rank()==4,"epilogue")
				f=loaded(f)
				var snap=f.snapshot()
				f.neighborhood.act(f,1)
				check(snap==f.snapshot(),"no repeat ending")
				f.sleep_until_morning()
				check(f.day==first+1 and f.neighborhood.feast==first,"play after feast")
				break
		if f.day%112==0:f=loaded(f)
		f.sleep_until_morning()
	var year:=1+(first-1)/112
	print("PACE ",work_days,"+",neighbor_days," day=",first," year=",year," trust=",f.neighborhood.score()," help=",f.neighborhood.help," bought=",buy_day," coins=",f.coins)
	check(year==expected and first>0,"target year")
	check(buy_day>0 and buy_day<=first,"paid deed with earned wages")

func _initialize()->void:
	seed(54)
	var f=Game.new()
	f.start_farm()
	f.tick(60)
	var n=f.neighborhood
	var before:int=f.vitals.stamina
	n.act(f,0)
	check(f.minute_of_day==570 and n.help==1 and f.vitals.stamina==before-10,"shift reserved 150 min")
	var snap=f.snapshot()
	n.act(f,0)
	check(f.snapshot()==snap,"cannot repeat shift")
	for i in 6:n.record(1,"farm")
	check(n.work==1,"repeating one job has daily limit")
	var bad=f.snapshot()
	bad.neighborhood[0]=2
	check(not f.restore(bad) and f.snapshot()!=bad and n.work==1,"reject forged work")
	f=loaded(f)
	for i in 112*15:f.sleep_until_morning()
	check(f.neighborhood.score()==2 and not f.neighborhood.ready(f),"sleep is not participation")
	var late=Game.new()
	late.start_farm()
	late.tick(1090.0)
	var frozen=late.snapshot()
	late.coop.act(late,0)
	check(frozen==late.snapshot(),"no shift ending past 02:00")
	var old=f.snapshot()
	old.erase("neighborhood")
	var migrant=Game.new()
	check(migrant.restore(old) and migrant.neighborhood.help==0 and migrant.neighborhood.score()==f.career.total()/2,"legacy credit only from actual work")
	migrant=loaded(migrant)
	var before_sleep=migrant.neighborhood.score()
	migrant.sleep_until_morning()
	check(before_sleep==migrant.neighborhood.score(),"legacy credit paid once")
	run(4,2,10)
	run(3,1,15)
	print("NEIGHBORHOOD ",checks," checks, ",failed," failures")
	quit(int(failed>0))
