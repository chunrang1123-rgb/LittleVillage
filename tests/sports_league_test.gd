extends SceneTree
const Sports=preload("res://scripts/sports.gd")
const Farm=preload("res://scripts/game_state.gd")
const Hall=preload("res://scripts/sports_hall.gd")
var checks:=0
var errors:=0

func check(ok:bool,reason:String)->void:
	checks+=1
	if ok:return
	errors+=1
	if errors<=10:printerr("FAIL sports ",reason)

func model()->void:
	for id in range(6,14):
		var s:=Sports.new()
		check(s.snapshot().is_empty() and s.rank(id)==0 and not s.eligible(id),"initial")
		check(s.finish(id,1,4,true,true)=="" and s.finish(id,1,1,false,true)=="","skip denied")
		check(not s.finish(id,1,0,false,false).is_empty(),"completed first training")
		check(s.eligible(id) and s.rank(id)==1,"first event")
		s.finish(id,1,1,true,true)
		check(s.row(id)[4]==1 and not s.golden(id),"semifinal")
		s.finish(id,1,1,true,false)
		check(s.row(id)[4]==0,"elimination")
		s.finish(id,1,1,true,true)
		var xp:int=s.row(id)[2]
		for k in 8:s.finish(id,1,1,false,true)
		check(s.left(id,1)==0 and s.row(id)[2]==xp,"daily credit limit")
		s.finish(id,2,1,true,true)
		check(s.row(id)[3]==1 and not s.eligible(id),"first cup")
		var seen:=[0,1]
		for day in range(3,24):
			var cup_before:int=s.row(id)[3]
			for n in 4:
				var level:=s.rank(id)
				if level not in seen:seen.append(level)
				var cup:=s.eligible(id)
				if cup:level=Sports.QUALIFY[s.row(id)[3]]
				s.finish(id,day,level,cup,true)
				var data=JSON.parse_string(JSON.stringify(s.snapshot()))
				var copy:=Sports.new()
				check(copy.restore(data,day) and copy.snapshot()==s.snapshot(),"json round trip")
				check(s.row(id)[3]>=cup_before and s.row(id)[3]<=3,"cup order")
				if s.golden(id):break
			if s.golden(id):break
		check(seen==[0,1,2,3,4] and s.golden(id),"all levels")
		check(s.finish(id,40,4,true,true)=="" and s.row(id)[3]==3,"champion only once")
		var prior:=s.snapshot()
		for n in 7:
			var d:=s.snapshot()
			d[str(id)][n]=[0,999999,9999,4,1,80,5][n]
			check(not s.restore(d,40) and s.snapshot()==prior,"reject invalid field "+str(n))
		check(not s.restore({"x":[]},40) and not s.restore([],40),"invalid container")
		check(s.row(13 if id==6 else 6)[0]==0,"independent records")

func persistence()->void:
	var farm:=Farm.new()
	farm.start_farm()
	var legacy:=farm.snapshot()
	check(not legacy.has("sports"),"untouched save")
	var hall:=Hall.new()
	hall.setup(farm,6)
	hall.choose(4)
	check(hall.level==0 and not hall.cup,"rank lock")
	hall.finish(true)
	hall.finish(true)
	check(farm.sports.row(6)[0]==1,"receipt only once")
	hall.setup(farm,6)
	hall.choose(1,true)
	hall.finish(true)
	var restored:=Farm.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(farm.snapshot()))),"save")
	check(restored.sports.title(6)=="동네 대회 결승","next opponent")
	var before:=restored.snapshot()
	var broken:=before.duplicate(true)
	broken.sports["6"][3]=3
	check(not restored.restore(broken) and restored.snapshot()==before,"atomic save rejects unearned gear")
	check(restored.restore(legacy) and restored.sports.snapshot()=={},"old save clears new data")

func _initialize()->void:
	model()
	persistence()
	print("SPORTS LEAGUE ",checks," checks, ",errors," errors")
	quit(int(errors>0))
