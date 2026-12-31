extends SceneTree
## Public desk, shops and classroom helpers all settle only after listening
## and completing three requests. Verify every case and the legacy snapshots.
const Farm=preload("res://scripts/game_state.gd")
const Jobs=preload("res://scripts/neighbor_jobs.gd")
const OPEN:=[540,540,540,360,360,360,660,960,900,360,600,420,360,360,360,480,480]
const LAST:=[1020,1020,900,1499,1499,1499,1320,1380,1380,1140,1200,1200,1499,1499,1499,960,960]
var checks:=0
var failures:=0

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func data_check()->void:
	var prompts:={}
	check(Jobs.SITES.size()==17 and Jobs.REQUESTS.size()==17,"all indoor workplaces")
	for i in Jobs.SITES.size():
		var records:Array=Jobs.REQUESTS[i]
		check(records.size()>=(12 if i==4 else 8 if i<6 else 4),"variety at site %d"%i)
		check(Jobs.Career.IDS.has(Jobs.SITES[i][1]),"real skill type")
		for record in records:
			check(record.size()==7 and not prompts.has(record[1]),"unique request "+record[1])
			prompts[record[1]]=true
			check(record[2]!=record[3] and record[3]!=record[4] and record[2]!=record[4],"distinct choices")
			for col in record.size():
				check(not record[col].is_empty() and record[col].length()<=[13,42,14,14,14,38,38][col],"short response "+record[col])
	print("REQUESTS ",prompts.size()," distinct stories")

func solve(f:Farm,idx:int)->Dictionary:
	var j=f.jobs
	var o:Dictionary=j.offer(f,idx)
	var cash:=f.coins
	var xp:=f.career.xp(o.field)
	var stamina:=f.vitals.stamina
	var start:=f.minute_of_day
	var before:=f.snapshot()
	check(o.enabled and j.begin(f,idx) and j.site==idx,"begin "+o.title+" "+o.reason)
	check(j.active() and not j.begin(f,idx),"no overlapping shift")
	check(before==f.snapshot(),"begin has no cost")
	var order:={}
	var result:={}
	for k in 3:
		var card:Dictionary=j.card()
		if card.is_empty():
			check(false,"missing card")
			return {}
		var source:Array=Jobs.REQUESTS[idx][(o.visits*3+k)%Jobs.REQUESTS[idx].size()]
		check(card.speaker==source[0] and card.prompt==source[1],"rotating narratives "+o.title)
		check(card.round==k+1 and card.total==3,"live round number")
		var answer:int=card.choices.find(source[2])
		check(answer>=0 and card.choices.size()==3,"solvable prompt")
		order[answer]=true
		card.choices[answer]=""
		check(j.card().choices[answer]==source[2],"outward values independent")
		var clue:Dictionary=j.answer(f,(answer+1)%3)
		check(not clue.done and not clue.correct and clue.text==source[5],"hint without dismissal")
		check(before==f.snapshot() and j.card().round==k+1,"wrong answer leaves simulation unchanged")
		result=j.answer(f,answer)
		check(result.correct and result.text==source[6] and result.done==(k==2),"specific reply")
		if k<2: check(before==f.snapshot() and result.wage==0,"intermediate answers never pay")
	check(order.size()==3,"varied choice placement")
	check(result.wage==o.wage and result.xp==o.xp and result.skill==o.skill,"offer matches pay")
	check(f.coins==cash+o.wage and f.vitals.stamina==stamina-4 and f.career.xp(o.field)==xp+o.xp,"cash, stamina and class applied once")
	check(f.minute_of_day==posmod(start+60,1440),"one in-game hour")
	check(j.offer(f,idx).visits==o.visits+1 and not j.offer(f,idx).enabled,"visited today")
	check(not j.active() and j.card().is_empty() and not j.begin(f,idx),"no repeat at same site")
	var settled:=f.snapshot()
	check(not j.answer(f,1).correct and f.snapshot()==settled,"double submit blocked")
	return result

func workplaces()->void:
	for idx in 17:
		var f:=Farm.new()
		var j=f.jobs
		for m in [OPEN[idx]-1,OPEN[idx],LAST[idx],LAST[idx]+1]:
			f.minute_of_day=m%1440
			check(j.offer(f,idx).enabled==(m>=OPEN[idx] and m<=LAST[idx]),"hours "+str(idx)+" "+str(m))
		f.minute_of_day=OPEN[idx]
		var repeat_count:=4 if idx==4 else 3 if idx<6 else 2
		for visit in repeat_count:
			f.minute_of_day=OPEN[idx]
			solve(f,idx)
			var restored:=Farm.new()
			check(restored.restore(JSON.parse_string(JSON.stringify(f.snapshot()))),"read paid JSON")
			check(restored.jobs.snapshot()==f.jobs.snapshot() and not restored.jobs.offer(restored,idx).enabled,"no earning twice on reload")
			f=restored
			f.sleep_until_morning()
		if idx>=15:
			f.day=6
			f.minute_of_day=540
			check(not f.jobs.begin(f,idx) and "주말" in f.jobs.offer(f,idx).reason,"no weekend class")

func payroll()->void:
	var f:=Farm.new()
	var original:=f.snapshot()
	check(not original.has("jobs"),"no section in untouched 0.3.0 records")
	var j=f.jobs
	check(not j.begin(f,-1) and not j.begin(f,17),"unknown office")
	f.vitals.stamina=3
	check(not j.begin(f,4),"no stamina")
	f.vitals.refill()
	f.coins=f.MAX_COINS-239
	check(not j.begin(f,4),"wallet overflow")
	f.coins=f.START_COINS
	check(j.begin(f,4),"police day one")
	var first:Dictionary=j.card()
	check(first.speaker=="장터 옥분" and first.choices[0]=="쪽빛 꽃무늬 목도리","first day local request")
	check(not j.answer(f,-1).correct and not j.answer(f,3).correct and j.card()==first,"invalid click")
	check(j.answer(f,0).correct and j.answer(f,2).correct,"first two day-one requests")
	j.cancel()
	check(f.snapshot()==original and j.begin(f,4) and j.card()==first,"withdrawal free, cannot reshuffle")
	f.minute_of_day+=1
	check(j.answer(f,0).done and not j.active(),"stale offer closed")
	f.minute_of_day-=1
	check(j.begin(f,4),"begin again")
	f.vitals.stamina=0
	check(not j.answer(f,0).correct and not j.active() and j.empty(),"late resource check")
	f.vitals.refill()
	f.train_class("hunt",2)
	f.tree_states[0]=Farm.TreeState.GROWING
	f.tree_timers[0]=12
	var reward:=solve(f,4)
	check(reward.xp==0 and reward.wage==240,"paid without excess XP")
	check(f.tree_timers[0]==6,"growing crops and trees use normal time")
	check(j.offer(f,5).remaining==1 and j.offer(f,5).enabled,"second workplace available")
	solve(f,5)
	check(not j.offer(f,3).enabled and j.offer(f,3).remaining==0,"two different shifts per day")
	var load_game:=Farm.new()
	check(load_game.restore(f.snapshot()) and not load_game.jobs.begin(load_game,3),"daily cap persists")
	load_game.sleep_until_morning()
	check(load_game.jobs.offer(load_game,4).remaining==2 and load_game.jobs.begin(load_game,4),"sleep refreshes jobs")
	load_game.sleep_until_morning()
	check(not load_game.jobs.active(),"sleep cancels an open queue")
	check(f.restore(original) and f.snapshot()==original and f.jobs.empty(),"old farm gets empty ledger")
	f.minute_of_day=1435
	solve(f,3)
	check(f.day==1 and f.minute_of_day==55,"crossing midnight keeps same pay day")
	f.minute_of_day=59
	solve(f,4)
	check(f.day==1 and f.minute_of_day==119 and f.auto_sleep_serial==0,"never crosses forced sleep")
	f.tick(1.0)
	check(f.day==2 and f.jobs.offer(f,3).remaining==2,"automatic dawn resets cap too")

func malformed()->void:
	var farm:=Farm.new()
	solve(farm,3)
	var good:=farm.snapshot()
	var bads:=[null,[],{},{"last":1,"visits":[],"worked":[]}]
	for field in [["last",0],["last",2],["last",false],["last",0.5],["last",NAN],["visits",{}],["worked",[4]],["worked",[3,3]],["worked",[3,4,5]],["worked",[false]],["worked",[-1]],["worked",[]]]:
		var broken:Dictionary=JSON.parse_string(JSON.stringify(good.jobs))
		broken[field[0]]=field[1]
		bads.append(broken)
	for n in [0,9,-1,0.7,true,INF,"3"]:
		var broken:Dictionary=JSON.parse_string(JSON.stringify(good.jobs))
		broken.visits[3]=n
		bads.append(broken)
	for record in bads:
		var attempted:=good.duplicate(true)
		attempted.jobs=record
		attempted.coins=45
		check(not farm.restore(attempted) and farm.snapshot()==good,"invalid ledger is atomic")

func _initialize()->void:
	data_check()
	workplaces()
	payroll()
	malformed()
	print("NEIGHBOR JOBS ",checks," checks, ",failures," failures")
	quit(int(failures!=0))
