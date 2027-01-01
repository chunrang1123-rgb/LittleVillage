extends SceneTree
const Game=preload("res://scripts/game_state.gd")
const Paths=preload("res://scripts/pathways.gd")
const Meal=preload("res://scripts/table_meal.gd")
var failed:=0
var checks:=0

func check(ok:bool,title:String)->void:
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL ",title)

func _initialize()->void:
	for i in 8:exercise(i)
	table()
	deeds()
	print("PATHWAYS ",checks," checks, ",failed," failures")
	quit(int(failed>0))

func exercise(i:int)->void:
	var f:=Game.new()
	f.start_farm()
	var p=f.pathways
	var job:String=Paths.IDS[i]
	var other:String=Paths.IDS[i^1]
	f.day=112
	check(not p.choose(f,job),"마지막 겨울날은 체험")
	for sample in Paths.IDS:f.train_class(sample,1)
	check(p.breadth()==4 and p.visits==255 and p.grade()==0 and p.days[i]==0,"첫해 체험과 전문 경력 구분")
	f.day=113
	check(p.choose(f,job) and p.grade()==1 and p.domain()==Paths.DOMAINS[i/2],"두 번째 봄")
	f.train_class(other,2)
	check(p.days[i]==0 and p.rank_for(other)==0,"이웃 활동 독립")
	for k in 42:
		f.day=113+k
		f.train_class("forest",2)
		f.train_class("farm",2)
		f.train_class(job,2)
		f.train_class(job,2)
		check(p.days[i]==k+1,"숙련 한도와 별개로 하루 한 번")
		check(p.grade()==(1 if k<13 else (2 if k<41 else 3)),"14일과 42일")
		if k==27:check(not p.choose(f,other),"28일 유지")
	f.day+=1
	f.train_class(job,1)
	check(p.days[i]==42 and p.produce(job)==2 and p.effort(job,3)==2 and p.effort(job,1)==1,"생산 보너스 한도")
	check(p.choose(f,other) and p.grade()==1 and p.rank_for(job)==0,"주특기 변경")
	f.train_class(other,2)
	check(p.days[i^1]==0,"변경일 중복 방지")
	var resumed:=Game.new()
	check(resumed.restore(JSON.parse_string(JSON.stringify(f.snapshot()))) and resumed.pathways.days==p.days,"주특기를 바꾼 당일의 저장을 불러오기")
	var damaged:=f.snapshot()
	damaged.pathways.last+=1
	damaged.day+=1
	check(not resumed.restore(damaged),"변경 다음 날 무기록 숙련 거절")
	f.day+=28
	check(p.choose(f,job) and p.grade()==3,"다시 선택해도 숙련 보존")
	var saved:=f.snapshot()
	var g:=Game.new()
	check(g.restore(JSON.parse_string(JSON.stringify(saved))) and g.snapshot()==saved,"저장 복구 "+job)
	for pair in [["focus","bad"],["chosen",110],["last",42],["days",[1]],["visits",-1],["visits",0]]:
		var edited:=saved.duplicate(true)
		edited.pathways[pair[0]]=pair[1]
		check(not g.restore(edited) and g.snapshot()==saved,"손상 자료 거절 "+str(pair))
	saved.erase("pathways")
	check(g.restore(saved) and g.pathways.empty() and g.snapshot()==saved,"이전 저장 호환")

func table()->void:
	var f:=Game.new()
	f.start_farm()
	for crop in Meal.GARDEN:
		check(crop in f.CROPS and f.add_item(crop,1),"채소 "+crop)
	f.add_item("egg",3)
	var before:=f.snapshot()
	Meal.eat(f,"carrot")
	check(before==f.snapshot(),"가득 찬 상태에서 재료 보존")
	f.vitals.spend(60,12)
	f.vitals.health=15
	before=f.snapshot()
	for id in ["egg","milk","carrot_seed",""]:
		Meal.eat(f,id)
		check(f.snapshot()==before,"재료 검증")
	Meal.eat(f,"carrot")
	check(f.item_count("carrot")==0 and f.item_count("egg")==2 and f.vitals.stamina==72 and f.vitals.mana==34 and f.vitals.health==23,"밥상 회복량")
	var copy:=Game.new()
	before=f.snapshot()
	check(copy.restore(before),"식사 저장")
	Meal.eat(copy,"potato")
	check(copy.snapshot()==before,"불러온 당일 식사 제한")
	var bad:=before.duplicate(true)
	bad.table_day=2
	check(not copy.restore(bad) and copy.snapshot()==before,"미래 식사 기록 거절")
	copy.day=2
	Meal.eat(copy,"potato")
	check(copy.table_day==2 and copy.item_count("egg")==1 and copy.item_count("potato")==0,"다음날 식사")

func deeds()->void:
	for first in [4,5]:
		var f:=Game.new()
		f.start_farm()
		for d in range(1,9):
			f.day=d
			f.minute_of_day=Game.WAKE_MINUTE
			f.vitals.refill()
			for i in [4,5]:f.coop.act(f,i)
		f.day=224
		f.coins=225000
		check(not f.coop.rows(f)[first].can_upgrade,"아직 두 번째 겨울")
		f.day=225
		for i in [first,9-first]:
			var price:=120000 if i==4 else 105000
			var cash:=f.coins
			f.coins=price-1
			check(not f.coop.rows(f)[i].can_upgrade,"매입금 부족")
			f.coins=cash
			f.coop.upgrade(f,i)
			check(f.coop.stage(i)==1 and f.coins==cash-price,"인수 순서에 무관한 정가")
		check(f.coins==0,"두 곳 모두 인수")
