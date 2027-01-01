extends SceneTree
const Room=preload("res://scripts/workplace.gd")
const Moments=preload("res://scripts/room_moments.gd")
const Yard=preload("res://scripts/courtyard_life.gd")
const Notice=preload("res://scripts/passing_notice.gd")
const Farm=preload("res://scripts/game_state.gd")
var checks:=0
var bad:=0

func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		bad+=1
		printerr("FAIL ",what)

func key(k:int)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=k
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func inspect(room,stop:Array,entry:Vector2)->void:
	var pos:=Vector2(stop[0],stop[1]).snapped(Vector2(4,4))
	for dy in [-36,-44,32,0,-52]:
		for dx in [0,24,-24,36,-36]:
			var t:=pos+Vector2(dx,dy)
			if not room._plan.free_at(t):continue
			if Moments.nearby(room.site,room._floors.storey,t)!=stop:continue
			if room._plan.route(entry,t).is_empty():continue
			check(not room._plan.route(t,entry.snapped(Vector2(4,4))).is_empty(),"돌아오는 길 "+stop[2])
			room.foot=t
			key(KEY_R)
			check(room.mode=="look" and room._note==stop,"해설 "+stop[2])
			key(KEY_ESCAPE)
			check(room.mode=="walk" and room.foot==t,"원위치 "+stop[2])
			return
	check(false,"갈 수 없는 자리 "+stop[2])

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var room=Room.new()
	root.add_child(room)
	var f:=Farm.new()
	f.start_farm()
	var desks:={}
	var before:=f.snapshot()
	for i in 17:
		room.open_view(f,i,false)
		if i<6:
			var point:Vector2=room._plan.clerk_position()
			desks[point.x]=true
			check(room._plan.service_hit(point),"직원 클릭")
			check(not room._plan.route(Room.START,room._plan.service_point()).is_empty(),"창구 길")
		key(KEY_R)
		check(room.mode=="walk","현관에서 엉뚱한 안내가 안 뜸 "+str(i))
		for stop in Moments.STOPS[i]:inspect(room,stop,Room.START)
		if i==5:
			room._floors.move_to(2)
			for stop in Moments.WARD:inspect(room,stop,Vector2(248,228))
			room._floors.move_to(3)
			check(room._moment().is_empty(),"층간 간섭 방지")
		room.close_view()
	check(desks.size()==6,"기관별 창구 분리")
	check(before==f.snapshot(),"일자리와 저장 데이터 유지")
	var n:=Notice.new()
	for i in 6:
		n.step(Yard.board(i),0)
		check(n.board==i and n.lines(f)[0].contains("게시판"),"야외 게시판")
		n.step(Vector2.ZERO,1.1)
		check(n.board==i,"걸어가며 읽기")
		n.step(Vector2.ZERO,1.4)
		check(n.lines(f).is_empty(),"알림 사라짐")
	for i in 4:
		n.step(Yard.hearth(i),0)
		check(n.pot==i and n.lines(f)[0].contains("아궁이"),"마당의 솥")
	check(Yard.lit(690) and not Yard.lit(870),"점심시간")
	room.queue_free()
	await process_frame
	print("ROOM MOMENTS ",checks," checks, ",bad," failures")
	quit(int(bad>0))
