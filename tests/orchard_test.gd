extends SceneTree
## The home pair and every pre-existing field keep their yield history across the yard rebuild.
const Plan=preload("res://scripts/field_plan.gd")
const Yard=preload("res://scripts/courtyard.gd")
var checks:=0
var failures:=0

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func load_copy(data:Dictionary):
	var result:=Plan.new()
	var empty:=[]
	empty.resize(12)
	empty.fill(0)
	if not result.restore(JSON.parse_string(JSON.stringify(data)),62,12,empty,empty):return null
	return result

func _initialize()->void:
	var plan:=Plan.new()
	plan.start(false)
	plan.expanded=true
	check(plan.trees.size()==2 and plan.trees[0].fruit==0 and plan.trees[1].fruit==1,"사과와 복숭아로 시작")
	for p in Plan.INITIAL:
		check(Yard.BASE_YARD.grow(-40).has_point(p),"안쪽 과수원 "+str(p))
	for p in Plan.FELLING:
		check(not Yard.BASE_YARD.grow(30).has_point(p),"장작나무의 마당 침범 방지 "+str(p))
	for day in range(1,1121):
		if day%2==0 and not plan.wild.is_empty():plan.wild.pop_front()
		plan.spawn(day)
		for p in plan.wild:
			if Plan.safe(p):check(false,"장작나무 재생 위치 "+str(day))
	check(not plan.wild.is_empty() and plan.wild.size()<=7,"10년간 벌목과 재생")
	for p in [Vector2(-21,210),Vector2(-21,-30),Vector2(555,66)]:
		check(plan.error(p,0)=="" and "울타리 밖" in plan.error(p,1),"안쪽 빈터 이용 "+str(p))
		plan.beds.append(p)
	check(load_copy(plan.snapshot())!=null,"서쪽과 북쪽 음수 좌표 저장")
	for p in [Vector2(-85,286),Vector2(-92,25),Plan.WELL,Yard.GATE,Vector2(390,106),Vector2(510,136),Vector2(-82,167)]:
		check(not plan.allowed(plan.snap(p)),"시설 동선 확보 "+str(p))
	var original:={"expanded":true,"water":5,"seed":785,
		"beds":[[123,162],[459,66],[171,450]],
		"trees":[[218,180,0,0,57],[536,185,1,0,33],[75,66,2,15,60],[363,66,0,6,58],[75,498,1,21,40]],
		"wild":[0,1,2,4,6,7,8]}
	var updated=load_copy(original)
	check(updated!=null,"기존 농장의 개간 밭과 과수, 장작나무 전환")
	if updated:
		var saved:Dictionary=updated.snapshot()
		check(saved.wild==original.wild and saved.beds.size()==3 and saved.beds[2]==original.beds[2],"장작나무 색인과 기존 밭 순서 유지")
		check(saved.beds[0]!=original.beds[0] and saved.beds[1]!=original.beds[1],"과수원과 집에 겹치는 밭만 이전")
		check(saved.trees[2]==original.trees[2] and saved.trees[4]==original.trees[4],"기존 안팎의 과수 보존")
		check(not Plan.safe(updated.trees[3].at),"집과 겹친 옛 추가 과수는 밖으로")
		for i in original.trees.size():
			check(saved.trees[i].slice(2)==original.trees[i].slice(2),"수종과 성장일, 수확일 보존 "+str(i))
		var again=load_copy(saved)
		check(again!=null and again.snapshot()==saved,"재저장 후 추가 이동 없음")
		saved.erase("kept")
		check(load_copy(saved)==null,"이전 기록 없이 마당 안 추가 과수 불가")
	original.trees[1][0]+=1
	check(load_copy(original)==null,"불완전한 이전 좌표 거부")
	print("ORCHARD ",checks," checks, ",failures," failures")
	quit(int(failures>0))
