extends SceneTree
const Farm=preload("res://scripts/game_state.gd")
var checks:=0
var errors:=0
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL ",label)

func _initialize()->void:
	var f:=Farm.new()
	if f.has_method("start_farm"):f.call("start_farm")
	else:
		f.frontier=true
		f.buildings.start(f)
	f.buildings.roll_seed=73
	check(f.housing_level("coop")==1 and f.housing_capacity("coop")==2 and f.housing_count("coop")==1 and f.animal_count(12)==1,"첫날의 작은 닭장")
	check(f.item_count("feed")==3 and f.buildings.in_yard(f),"첫 닭의 사료")
	var first:=Farm.new()
	check(first.restore(JSON.parse_string(JSON.stringify(f.snapshot()))) and first.animal_count(12)==1,"새 농장 불러오기")
	first.start_farm()
	check(first.item_count("feed")==3,"첫날 사료 중복 방지")
	# Farms that saved an empty yard before v0.4.5 still build their own coop.
	f._housing.levels.erase("coop")
	f._livestock["12"].owned=false
	f.remove_item("feed",3)
	for id in Farm.Housing.SPECS:
		check(not f.housing_built(id) and f.housing_count(id)==0,"빈 축사 부지 "+id)
	check(f.buildings.in_yard(f),"마당 안 부지")
	var clear:=f.snapshot()
	check(Farm.new().restore(JSON.parse_string(JSON.stringify(clear))),"empty save")
	f.housing_buy(7)
	f.housing_buy(12)
	f.perform_action(12)
	f.perform_action(7)
	f.perform_action(11)
	check(f.snapshot()==clear,"사육장과 가축 입식 생략 불가")
	f.coins=799
	f.add_item("wood",50)
	var poor:=f.snapshot()
	f.housing_build("coop")
	check(f.snapshot()==poor,"건축비 부족 시 목재와 기력 보존")
	f.coins=2600
	f.housing_build("coop")
	check(f.coins==1800 and f.housing_capacity("coop")==2,"작은 닭장")
	check(f.housing_count("coop")==0,"건설만으로 가축이 생기지 않음")
	f.housing_buy(12)
	var one:=f.snapshot()
	f.housing_upgrade("coop")
	check(f.snapshot()==one,"한 마리만으로 이전할 수 없음")
	f.housing_buy(12)
	var two:=f.snapshot()
	f.housing_buy(12)
	check(f.snapshot()==two,"마당 닭장 수용량")
	f.add_item("feed",6)
	f.housing_feed(12)
	for n in 12:
		f.sleep_until_morning()
		check(f.buildings.visit==0 and not f.buildings.torn,"마당에서 보호")
	var residents:=f.animal_members(12)
	f.housing_upgrade("coop")
	check(f.coins==0 and f.item_count("wood")==40,"건설, 입식, 이전 정산")
	check(f.housing_capacity("coop")==8 and not f.buildings.in_yard(f),"바깥 목장")
	check(f.animal_members(12)==residents,"가축과 생산물 유지")
	f.housing_collect(12)
	check(f.item_count("egg")>=4,"달걀 수집")
	var clone:=Farm.new()
	check(clone.restore(JSON.parse_string(JSON.stringify(f.snapshot()))),"이전 후 데이터 불러오기")
	for i in 90:
		f.sleep_until_morning()
		clone.sleep_until_morning()
		check(f.buildings.visit==clone.buildings.visit,"같은 밤의 결과는 저장 후에도 일치")
		if f.buildings.torn:break
	check(f.buildings.torn and f.buildings.visit==1,"야생동물 피해")
	var broken:=f.snapshot()
	f.housing_feed(12)
	f.housing_care(12,0)
	f.perform_action(12)
	check(f.snapshot()==broken,"망가진 철망과 사료")
	check(clone.restore(JSON.parse_string(JSON.stringify(broken))) and clone.buildings.torn,"피해 상태 보존")
	f.buildings.secure(f)
	check(not f.buildings.torn and not f.buildings.reinforced,"기력으로 철망 수리")
	f.housing_feed(12)
	check(f.item_count("feed")==2 and f.animal_state(12)==1,"사료 급여 재개")
	f.buildings.secure(f)
	check(f.buildings.reinforced and f.item_count("wood")==38,"목재로 보강")
	var visits:=0
	for i in 45:
		f.sleep_until_morning()
		if f.buildings.visit==3:visits+=1
		check(not f.buildings.torn,"철망이 재발 방지")
	check(visits>0,"야생동물 접근 차단")
	f.coins=30000
	for id in ["cow","grazing","rabbit","pig"]:
		f.housing_build(id)
		check(f.housing_built(id) and f.housing_count(id)==0,"먼저 빈 축사 "+id)
		for t in Farm.Housing.SPECS[id].targets:
			f.housing_buy(t)
			check(f.animal_count(t)==1,"가축 입식 "+str(t))
	f.housing_buy(7)
	check(f.animal_count(7)==2 and not f._livestock.has("7"),"젖소 처음 입식과 추가 입식")
	check(clone.restore(JSON.parse_string(JSON.stringify(f.snapshot()))) and clone.animal_count(7)==2,"젖소 저장")
	var wrong:=f.snapshot()
	wrong.farm_buildings.torn=true
	var unchanged:=clone.snapshot()
	check(not clone.restore(wrong) and clone.snapshot()==unchanged,"동시에 보강되고 파손된 철망 거절")
	wrong=f.snapshot()
	wrong.ranch_housing.levels.erase("grazing")
	check(not clone.restore(wrong) and clone.snapshot()==unchanged,"축사를 잃은 가축 거절")
	var old:=Farm.new()
	old.add_item("feed",4)
	old.housing_feed(7)
	old.coins=1200
	old.housing_buy(12)
	old.housing_buy(15)
	var old_birds:=old.animal_members(12)
	var old_milk:=old.cow_timer
	if old.has_method("start_farm"):old.call("start_farm",true)
	else:
		old.frontier=true
		old.buildings.inherit_farm(old)
	check(old.housing_count("coop")==3 and old.housing_capacity("coop")==4 and not old.buildings.in_yard(old),"기존 닭장 위치와 크기 보존")
	check(old.animal_members(12)==old_birds and old.cow_timer==old_milk,"기존 개체와 생산시간 보존")
	check(clone.restore(JSON.parse_string(JSON.stringify(old.snapshot()))) and clone.housing_count("coop")==3,"전환된 목장 보존")
	print("FARM BUILDINGS ",checks," checks, ",errors," failures")
	quit(int(errors!=0))
