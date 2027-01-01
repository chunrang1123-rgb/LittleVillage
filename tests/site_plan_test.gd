extends SceneTree
## Retain object identity, access and future upgrade space through relocation.
const Farm=preload("res://scripts/game_state.gd")
const Store=preload("res://scripts/save_store.gd")
const Plan=preload("res://scripts/site_plan.gd")

# Force the final validation step to fail, so the test also covers a
# future farm where every backup farming slot has been exhausted.
class PackedField extends "res://scripts/field_plan.gd":
	func _spare_point(_farm,_p:Vector2,_changes:Dictionary,_current:Vector2)->Vector2:
		return Vector2.INF

var checks:=0
var failures:=0
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func roundtrip(f,label:String)->void:
	var saved:Dictionary=f.snapshot()
	var clone=Farm.new()
	var ok:=clone.restore(JSON.parse_string(JSON.stringify(saved)))
	check(ok and clone.site_plan.snapshot()==f.site_plan.snapshot() and clone.fields.snapshot()==f.fields.snapshot(),label)

func move_all(late:bool)->void:
	var f=Farm.new()
	if late:
		check(Store._restore_file(f,"res://assets/solnae_summer.json").ok,"여름 농장 읽기")
		f.coins=90000
		f.add_item("wood",30)
		for id in ["pig","rabbit"]:
			f.housing_build(id)
		f.mushroom_day=f.day
		f.add_item("fruit_sapling",3)
		for area in f.fields.PASTURES:
			var first:Vector2=f.fields.snap(area.position)
			for y in range(int(first.y),int(area.end.y),48):
				for x in range(int(first.x),int(area.end.x),48):
					if f.fields.trees.size()<10:f.fields.plant(f,Vector2(x,y),3)
	else:
		f.start_farm()
	var plan:Plan=f.site_plan
	var active:=plan.ids(f)
	check(active.size()==(39 if late else 16),"보유 시설만 표시 "+str(active))
	var before:=f.snapshot()
	for id in active:
		var pos:=plan.suggest(f,id)
		var old:=plan.at(f,id)
		check(pos.is_finite() and pos!=old and plan.label(id)!="","후보 "+id)
		check(plan.move(f,id,pos)=="" and plan.valid(f) and plan.at(f,id)==pos,"이전 "+id)
	var after:=f.snapshot()
	before.erase("site_plan")
	after.erase("site_plan")
	check(before==after,"위치 외 비용 및 상태 변경 없음")
	if late:f.mushroom_day=0
	roundtrip(f,"전체 배치 복원")
	active.reverse()
	for id in active:
		check(plan.move(f,id,plan.default_at(f,id))=="" and plan.valid(f),"원래 자리 "+id)
	check(plan.placed.is_empty() and not f.snapshot().has("site_plan"),"무변경 시 이전 버전 호환")
	roundtrip(f,"기본 배치 복원")

func yard()->void:
	var f=Farm.new()
	f.start_farm()
	var plan:Plan=f.site_plan
	var before:=f.snapshot()
	for target in [["home",Vector2(372,335)],["well",Vector2(164,149)],["cow",Vector2(845,554)],["tree1",Vector2(1162,72)],["plot0",Vector2(700,300)],["tree0",Plan.BASE.cow],["plot3",Plan.BASE.coop],["plot2",Vector2.INF],["tree0",Vector2(90.5,273)]]:
		check(plan.move(f,target[0],target[1])!="" and f.snapshot()==before,"점유·동선·공사 예정지 보호 "+str(target))
	check(plan.move(f,"home",Vector2(360,93))=="","집 이전")
	check(plan.move(f,"well",Plan.BASE.home)=="","집 자리 재사용")
	check(plan.move(f,"tree0",Plan.BASE.well)=="","우물 자리 재사용")
	check(plan.move(f,"plot0",f.fields.INITIAL[0])=="","과수 자리 재사용")
	check(plan.move(f,"home",Plan.BASE.home)!="","다른 시설이 들어선 자리 복귀 방지")
	roundtrip(f,"자리를 바꾼 집과 우물 복원")
	check(plan.move(f,"coop",plan.suggest(f,"coop"))=="","닭장 마당 안 이전")
	f.housing_upgrade("coop")
	check(plan.placed.has("coop"),"증축 실패 시 닭장 위치 보존")
	f.coins=90000
	f.add_item("wood",20)
	f.housing_buy(15)
	f.housing_upgrade("coop")
	check(f.housing_level("coop")==2 and plan.at(f,"coop")==Plan.BASE.coop and not plan.placed.has("coop"),"확장 닭장 목장 이전")
	check(plan.move(f,"coop",Plan.COURT)!="" and plan.move(f,"coop",plan.suggest(f,"coop"))=="" and f.housing_count("coop")==2,"두 마리 보존")
	roundtrip(f,"확장한 닭장 이전 저장")

func fields()->void:
	var f=Farm.new()
	f.start_farm()
	var plan:Plan=f.site_plan
	var land=f.fields
	land.expanded=true
	var a:=Vector2(75,450)
	var b:=Vector2(219,450)
	land.plant(f,a,0)
	check(plan.move(f,"plot4",Vector2(172,310))=="" and land.error(a,0,f)=="","빈 터 개간 가능")
	var before:=f.snapshot()
	check("묘목" in land.plant(f,a,1) and f.snapshot()==before,"묘목 부족 시 기록 보존")
	land.plant(f,a,0)
	check(land.beds.size()==2 and plan.at(f,"plot5")==a and plan.at(f,"plot4")==Vector2(172,310),"개간한 밭의 옛 자리 재사용")
	f.add_item("fruit_sapling",1)
	land.plant(f,b,2)
	check(plan.move(f,"tree2",Vector2(70,275))=="" and land.empty_for_move(f,1,b),"나무의 옛 자리에 밭 옮기기")
	check("옮겼" in land.move_bed(f,1,b) and plan.at(f,"tree2")==Vector2(70,275) and land.trees[2].fruit==1 and land.trees[2].planted==f.day,"나무 수종과 심은 날 보존")
	check("옮겼" in land.move_bed(f,0,a) and plan.at(f,"plot4")==a and not plan.placed.has("plot4"),"개간 도구로 재이전")
	check(plan.move(f,"tree2",Vector2(123,498))=="" and land.error(Vector2(123,498),0,f)!="","이전한 나무가 있는 밭 보호")
	roundtrip(f,"밭과 추가 과수 옛 자리 재사용 후 저장")
	var yard=Farm.new()
	yard.start_farm()
	yard.fields.expanded=true
	yard.garden.levels[1]=2
	var opening:=Vector2(27,66)
	check(yard.fields.error(opening,0,yard)!="","장독대 자리 보호")
	check(yard.site_plan.move(yard,"jars",Vector2(90,266))=="","장독대 이전")
	yard.fields.plant(yard,opening,0)
	check(yard.fields.beds.size()==1 and yard.site_plan.move(yard,"jars",Plan.BASE.jars)!="","장독대 원위치 복귀 시 새 밭 보호")
	roundtrip(yard,"장독대 기존 위치에 새 밭 저장")

func multiple_slots()->void:
	for full in [false,true]:
		var f=Farm.new()
		if full:f.fields=PackedField.new()
		f.start_farm()
		f.fields.expanded=true
		for x in [75,171]:f.fields.plant(f,Vector2(x,450),0)
		f.perform_action(21)
		var active=f.crop_states[4]
		check(active==f.CropState.PLANTED,"이전할 밭에 파종")
		for i in 2:
			var id:="plot"+str(4+i)
			check(f.site_plan.move(f,id,Vector2(120+70*i,310))=="","근처 두 밭 이전")
		f.add_item("fruit_sapling",1)
		var before:=f.snapshot()
		# The new tree needs more than one tile of clearance on both sides.
		f.fields.plant(f,Vector2(123,450),1)
		if full:
			check(before==f.snapshot(),"예비 자리 부족 시 묘목·기력과 이전 기록 보존")
		else:
			check(f.fields.trees.size()==3 and f.crop_states[4]==active and f.site_plan.at(f,"plot4")==Vector2(120,310) and f.site_plan.at(f,"plot5")==Vector2(190,310),"한 번에 두 밭의 빈 터 재사용")
		roundtrip(f,"두 밭을 이전한 농장의 성장 보존")

func malformed()->void:
	var f=Farm.new()
	f.start_farm()
	f.site_plan.move(f,"home",Vector2(360,93))
	var before:=f.snapshot()
	for sample in [false,["cow"],{"foo":[0,0]},{"plot12":[0,0]},{"tree03":[0,0]},{"tree3":[true,0]},{"home":[1,INF]},{"home":[10000,30]},{"well":[31.5,104]},{"well":[-10,10],"home":[-10,10]}]:
		check(not f.site_plan.restore(sample) and f.snapshot()==before,"깨진 좌표표 거절 "+str(sample))
	for sample in [{"cow":[1120,210]},{"tree9":[77,269]},{"plot11":[90,270]},{"home":[372,335]},{"well":[372,165]},{"home":[372,165]}]:
		var bad:Dictionary=before.duplicate(true)
		bad.site_plan=sample
		check(not f.restore(bad) and f.snapshot()==before,"불가능한 배치 거절 "+str(sample))

func _initialize()->void:
	seed(51036)
	move_all(false)
	move_all(true)
	yard()
	fields()
	multiple_slots()
	malformed()
	print("SITE ",checks," checks, ",failures," failures")
	quit(int(failures>0))
