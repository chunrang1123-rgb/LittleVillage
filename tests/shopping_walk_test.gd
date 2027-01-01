extends SceneTree
## Walk the actual public road and each entrance, stopping short of the wall.
const Area=preload("res://scripts/region_map.gd")
const State=preload("res://scripts/game_state.gd")
const Street=preload("res://scripts/shopping_street.gd")
const Life=preload("res://scripts/side_street.gd")
var area:=Area.new()
var f:=State.new()
var errors:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,msg:String)->void:
	if ok:return
	errors+=1
	if errors<=12:printerr("FAIL ",msg)

func walk(a:Vector2,b:Vector2,what:String)->void:
	var n:=ceili(a.distance_to(b)/2)
	for j in n+1:
		var p:=a.lerp(b,j/float(maxi(n,1)))
		if area.blocked(p):
			check(false,"%s %s"%[what,p])
			break

func run()->void:
	f.start_farm()
	root.add_child(area)
	area.open_region(f,"village")
	check(Street.DOORS.size()==Life.START.size() and Street.IDS.size()==Life.ACT.size(),"door registry")
	for i in Street.DOORS.size():
		var p:Vector2=Street.DOORS[i]
		var box:=Street.footprint(i)
		check(area.blocked(box.get_center()),"shop wall "+Street.NAMES[i])
		check(Street.near(box.get_center())<0,"cannot enter via interior")
		check(Street.near(p)==i,"door "+Street.IDS[i])
		check(not area.blocked(p),"blocked vestibule "+Street.NAMES[i])
		check(not Street.behind(i,p),"front stays visible")
		check(Street.behind(i,p-Vector2(0,78)),"rear cutaway")
		check(Street.near(p+Vector2(0,33))==-1,"remote entrance")
		walk(p,Vector2(p.x,713 if i<5 else 1231 if i<7 else 1327 if i==7 else 1415),"front")
		area.avatar=p+Vector2(0,15)
		area.move(Vector2(0,-80))
		check(area.avatar.y>=box.end.y and Street.near(area.avatar)==i,"movement "+Street.NAMES[i])
		f.day=1
		f.minute_of_day=Life.START[i]*60
		check(Life.open(f,i),"open "+Street.NAMES[i])
		f.minute_of_day=Life.END[i]*60
		check(not Life.open(f,i),"closed "+Street.NAMES[i])
	for person in Life.FOLKS:
		walk(person[6],person[7],"sidewalk "+person[3])
	for path in [
		[Vector2(1020,713),Vector2(1744,713),Vector2(1772,698),Vector2(1819,667),Vector2(1874,529)],
		[Vector2(1170,712),Vector2(1170,526)],
		[Vector2(2073,1231),Vector2(2518,1231)],
		[Vector2(1900,1327),Vector2(2073,1327),Vector2(2073,1415),Vector2(2286,1415),Vector2(2311,1492),Vector2(2407,1531),Vector2(2605,1531)],
		[Vector2(2073,975),Vector2(2073,1585)],
	]:
		for j in range(1,path.size()):walk(path[j-1],path[j],"link")
	area.close_region()
	area.queue_free()
	await process_frame
	print("SHOPPING WALK  ",Street.IDS.size()," doors / ",Life.FOLKS.size()," routines / ",errors," failures")
	quit(int(errors!=0))
