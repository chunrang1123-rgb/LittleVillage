extends SceneTree
const Farm = preload("res://scripts/game_state.gd")
var checks:=0
var failures:=0
func check(ok:bool,note:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",note)

func _initialize()->void:
	apprenticeship()
	ownership()
	seasons()
	records()
	print("COOPERATIVE ",checks," checks, ",failures," failures")
	quit(int(failures>0))

func row(farm:Farm,index:int)->Dictionary:
	return farm.coop.rows(farm)[index]

func saved(farm:Farm)->Farm:
	var back:=Farm.new()
	check(back.restore(JSON.parse_string(JSON.stringify(farm.snapshot()))),"restore staged business")
	check(back.snapshot()==farm.snapshot(),"equal save after JSON round trip")
	return back

func apprenticeship()->void:
	var f:=Farm.new()
	var initial:=f.snapshot()
	check(not initial.has("coop") and f.coop.rows(f).size()==6 and initial==f.snapshot(),"optional, pure preview")
	for index in [-1,6,999]:
		f.coop.act(f,index)
		f.coop.upgrade(f,index)
	check(initial==f.snapshot(),"invalid index cannot change world")
	var first:=[220,240,260,300,180,240]
	for i in 6:
		var r:=row(f,i)
		check(r.title!="" and r.stage==0 and r.shifts==0 and r.tasks.size()==2,"unowned and tasks")
		check(not r.can_upgrade and r.can_act and r.wage==first[i],"owner grants a shift first")
		var before:=f.snapshot()
		f.coop.upgrade(f,i)
		check(f.snapshot()==before,"purchase cannot precede apprenticeship")
		var saved_stamina:=f.vitals.stamina
		var old_xp:int=f.progress.xp(r.field)
		f.coop.act(f,i)
		check(f.coins==before.coins+first[i] and f.vitals.stamina==saved_stamina-r.stamina,"correct wage and stamina")
		check(f.progress.xp(r.field)==old_xp+1,"increase proficiency")
		var after:=row(f,i)
		check(not after.can_act and not after.can_upgrade and after.shifts==1 and after.worked,"one shift per site")
		check(after.tasks!=r.tasks,"second task pair")
		before=f.snapshot()
		f.coop.act(f,i)
		f.coop.upgrade(f,i)
		check(f.snapshot()==before,"no second payment or early deed")
	check(f.coins==1840 and f.day==1,"independent daily payments, no time skip")
	f=saved(f)
	f.minute_of_day=0
	check(not row(f,0).can_act,"midnight remains same working day")
	f.sleep_until_morning()
	f.vitals.stamina=0
	var spent:=f.snapshot()
	f.coop.act(f,2)
	check(f.snapshot()==spent and not row(f,2).can_act,"tired shift not spent")
	f.vitals.refill()
	f.coins=Farm.MAX_COINS
	spent=f.snapshot()
	f.coop.act(f,2)
	check(spent==f.snapshot() and not row(f,2).can_act,"no wage overflow")
	f.coins=0
	f.coop.act(f,2)
	check(not row(f,2).can_upgrade and row(f,2).shifts==2,"savings required for ownership")
	check(f.life.points("forest",f.progress)==2 and not f.life.learned("forest"),"four tasks unlock skill without consuming Q lesson")
	f.sleep_until_morning()
	var cost:int=row(f,2).stamina
	f.activate_skill("forest")
	check(row(f,2).stamina==cost-1,"active skill saves energy on next shift")
	f.coop.act(f,2)
	check(row(f,2).shifts==3,"extra shifts allowed while saving money")

func prepared()->Farm:
	var f:=Farm.new()
	f.coins=30000
	for repeat in 2:
		for i in 6: f.coop.act(f,i)
		if repeat==0: f.sleep_until_morning()
	for i in 6:
		var r:=row(f,i)
		var before:=f.coins
		check(r.can_upgrade and r.price>=1200 and r.price<=1800,"can acquire "+r.title)
		f.coop.upgrade(f,i)
		check(f.coins==before-r.price and row(f,i).stage==1,"deed cost "+r.title)
	return f

func ownership()->void:
	var f:=prepared()
	var initial:=f.snapshot()
	for i in 5:
		check(not row(f,i).can_act,"ingredients missing")
		f.coop.act(f,i)
		f.coop.upgrade(f,i)
	check(f.snapshot()==initial,"no cost or timers without inputs")
	for i in 5:
		var r:=row(f,i)
		f.add_item(r.item_id,r.amount)
		check(row(f,i).can_act,"enough ingredients")
		var cash:=f.coins
		f.coop.act(f,i)
		var active:=row(f,i)
		check(f.coins==cash and f.item_count(r.item_id)==0 and active.processing and not active.ready,"consume once at start")
		check(active.remaining==60 and active.duration==60 and not active.can_upgrade,"timed batch locks upgrades")
		var once:=f.snapshot()
		f.coop.act(f,i)
		f.coop.upgrade(f,i)
		check(f.snapshot()==once,"no second queue and no in-process upgrade")
	f.tick(59.75)
	f=saved(f)
	for i in 5:
		check(row(f,i).remaining==1 and not row(f,i).ready,"remaining rounds up")
	f.tick(0.25)
	for i in 5:
		check(row(f,i).ready and not row(f,i).processing and not row(f,i).can_upgrade,"mature goods retained until sold")
	f.coins=Farm.MAX_COINS
	var locked:=f.snapshot()
	f.coop.act(f,0)
	check(f.snapshot()==locked and not row(f,0).can_act,"sell safely at currency cap")
	f.coins=30000
	f=saved(f)
	for i in 5:
		var cash:=f.coins
		var r:=row(f,i)
		f.coop.act(f,i)
		check(f.coins==cash+r.payout and row(f,i).batches==1,"payout once")
		var done:=f.snapshot()
		f.coop.act(f,i)
		check(f.snapshot()==done,"can't resell empty batch")
	f.coop.act(f,5)
	check(f.item_count("potato")==1 and not row(f,5).can_act,"seasonal land harvest is once per day")
	f.add_item("wood",50)
	for i in 6:
		check(row(f,i).can_upgrade,"first sale or harvest unlocks tier 2")
		f.coop.upgrade(f,i)
		check(row(f,i).stage==2 and row(f,i).amount==(6 if i==2 else 3),"stage 2 larger batches")
	check(not row(f,5).can_act,"no second harvest from new land upgrade")
	for round_no in 2:
		f.sleep_until_morning()
		f.coop.act(f,5)
		for i in 5:
			var r:=row(f,i)
			f.add_item(r.item_id,r.amount)
			f.coop.act(f,i)
		f.tick(90.0)
		for i in 5: f.coop.act(f,i)
	f=saved(f)
	var no_iron:=f.snapshot()
	f.coop.upgrade(f,0)
	check(f.snapshot()==no_iron,"missing iron does not spend coins or wood")
	f.add_item("wood",60)
	f.add_item("iron",20)
	for i in 6:
		check(row(f,i).can_upgrade,"third sale or harvest unlocks tier 3")
		f.coop.upgrade(f,i)
		check(row(f,i).stage==3 and not row(f,i).can_upgrade,"tier cap")
		var maxed:=f.snapshot()
		f.coop.upgrade(f,i)
		check(maxed==f.snapshot(),"no tier 4")
	f=saved(f)
	f.coop.act(f,2)
	check(row(f,2).remaining==120,"large batch time")
	f.rest_outside()
	check(row(f,2).remaining==60,"work continues through rest")
	f.sleep_until_morning()
	check(row(f,2).ready,"night completes production")
	f.day=Farm.MAX_DAY
	f.minute_of_day=115
	f.add_item("carrot",6)
	var last:=f.snapshot()
	f.coop.act(f,0)
	check(f.snapshot()==last,"no stranded work past date cap")

func seasons()->void:
	var f:=prepared()
	f.day=28
	f.minute_of_day=119
	f.add_item("potato",1)
	var spring:=row(f,4)
	f.coop.act(f,4)
	f.tick(1)
	var summer:=row(f,4)
	check(f.day==29 and summer.ready and summer.item_id=="potato" and summer.payout==spring.payout,"spring delivery retains value after 02:00 forced sleep")
	f=saved(f)
	f.coop.act(f,4)
	check(row(f,4).item_id=="corn","new crop after collecting spring sale")
	f.add_item("corn",Farm.MAX_ITEM_COUNT)
	var full:=f.snapshot()
	f.coop.act(f,5)
	check(full==f.snapshot(),"full stack retains seasonal harvest")
	f.remove_item("corn",Farm.MAX_ITEM_COUNT)
	for i in 4:
		f.day=113+i*28
		var fresh:=row(f,5)
		check(fresh.item_id==row(f,4).item_id and fresh.can_act,"seasonal supply matches store")
		f.coop.act(f,5)
		f.coop.act(f,4)
		check(row(f,4).processing,"land supplies store")
		f.sleep_until_morning()
		f.coop.act(f,4)
		check(row(f,4).batches==2+i,"seasonal payment")

func records()->void:
	var f:=prepared()
	f.add_item("carrot",1)
	f.coop.act(f,0)
	f.tick(12.5)
	var before:=f.snapshot()
	var victim:=Farm.new()
	victim.add_item("iron",7)
	var safe:=victim.snapshot()
	for bad in [null,[],{},true,42]:
		var data:=before.duplicate(true)
		data.coop=bad
		check(not victim.restore(data) and victim.snapshot()==safe,"reject malformed group")
	for change in [["stage",4],["stage",1.25],["stage",false],["stage",0],["stage",2],["timer",-0.5],["timer",61.0],["timer",INF],["timer",NAN],["timer",null],["season",-1],["season",4],["last",0],["last",f.day+1],["shifts",0],["shifts",3],["harvest",1],["batches",-1]]:
		var data:=before.duplicate(true)
		data.coop.field[change[0]]=change[1]
		check(not victim.restore(data) and victim.snapshot()==safe,"reject "+str(change))
	check(f.snapshot()==before,"detached offers and persistence")
	var legacy:=Farm.new().snapshot()
	check(f.restore(legacy) and f.coop.empty() and not f.snapshot().has("coop"),"existing save resets all ownership")
