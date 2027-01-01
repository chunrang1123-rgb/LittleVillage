extends SceneTree
const State=preload("res://scripts/game_state.gd")
var failures:=0
var checks:=0
func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<6:printerr("FAIL ",msg)
func _initialize()->void:
	var f=State.new()
	f.start_farm()
	var w=f.winter_log
	check(not f.snapshot().has("winter_log"),"previous saves")
	for day in [1,29,84,113,196]:
		f.day=day
		check(w.finish(f,1,100)=="" and w.snapshot().is_empty(),"not open")
	f.day=85
	for v in [[-1,1],[0,-1],[6,100],[1,101]]:
		check(w.finish(f,v[0],v[1])=="","reject invalid")
	for y in 12:
		f.day=85+112*y
		check(w.stamps(f.day)==0,"clear current winter")
		f.vitals.spend(35)
		var before:int=f.vitals.stamina
		w.finish(f,0,59)
		check(w.stamps(f.day)==0 and f.vitals.stamina==before,"no consolation exploit")
		for i in 6:
			w.finish(f,i,65+i)
			check(w.stamps(f.day)==i+1,"event stamp")
			w.finish(f,i,60)
			check(w.score(f.day,i)==65+i and w.best[i]>=65+i,"keep best")
			check(f.vitals.stamina==before+14,"one bowl")
			var copy=State.new()
			check(copy.restore(JSON.parse_string(JSON.stringify(f.snapshot()))) and w.snapshot()==copy.winter_log.snapshot(),"restore")
		check(w.lanterns==y+1,"one light")
		f.day+=27
		w.finish(f,1,100)
		check(w.lanterns==y+1 and w.best[1]==100,"personal record")
	for key in ["last","tea","lanterns","winter","best"]:
		var invalid=f.snapshot()
		var previous=f.snapshot()
		invalid.winter_log[key]=["oops"]
		check(not f.restore(invalid) and previous==f.snapshot(),"atomic "+key)
	print("WINTER LOG ",checks," checks, ",failures," failures")
	quit(int(failures>0))
