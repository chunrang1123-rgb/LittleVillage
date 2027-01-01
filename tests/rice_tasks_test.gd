extends SceneTree
const Farm=preload("res://scripts/game_state.gd")
const Paddy=preload("res://scripts/paddy.gd")
const View=preload("res://scripts/paddy_view.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var checks:=0
var bad:=0
var c
var f
var p

func _initialize()->void:run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok and bad<12:printerr("FAIL ",label)
	if not ok:bad+=1

func save()->void:
	var copy:=Farm.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(f.snapshot()))) and copy.paddy.snapshot()==p.snapshot(),"save day %d"%f.day)

func click(x:int,y:int,down:=true)->void:
	var input:=InputEventMouseButton.new()
	input.button_index=MOUSE_BUTTON_LEFT
	input.pressed=down
	input.position=c.get_global_transform_with_canvas()*Vector2(x,y)
	c._input(input)

func travel(to:int)->void:
	c.close_view()
	while f.day<to:
		if p.depth_option(f):p.change(f,p.target(p.date(f)))
		f.sleep_until_morning()
	c.open_view(f,false)

func hold()->void:
	click(330,198)
	for i in 27:c._process(.1)
	click(330,198,false)

func cultivate()->void:
	f=Farm.new()
	f.start_farm()
	f.companion.adopt("dog")
	f.guardians.choose("hyeonmu",1)
	p=f.paddy
	c.open_view(f,false)
	var before:int=f.vitals.stamina
	click(500,260)
	click(160,168)
	c._process(.1)
	c._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not c.jobs.held and c.jobs.elapsed>0,"focus pauses hold")
	c._press(KEY_ESCAPE)
	check(not p.tilled and f.vitals.stamina==before and f.coins==400,"cancel tilling")
	click(500,260)
	hold()
	check(p.tilled and not p.sow and f.coins==400 and f.vitals.stamina<before,"plow")
	save()
	click(500,260)
	click(127,110)
	click(127,110)
	check(c.jobs.step==1 and f.coins==400,"tray duplicate")
	for i in [1,2,3]:click(125+i*128,123)
	check(p.sow==1 and f.coins==220,"single seed purchase")
	save()
	click(500,260)
	click(444,266)
	check(c.jobs.step==0,"wrong stroke")
	for i in 4:click(102+i*136,264)
	check(p.leveled and p.stage==1,"level")
	save()
	click(500,260)
	check(p.stage==1 and not c.work,"young roots")
	travel(9)
	click(500,260)
	for x in [330,90,330,90]:click(x,266)
	check(p.stage==2 and p.planted==9 and p.gate==1,"rows")
	save()
	click(500,260)
	check(not c.jobs.busy() and not p.problem(f),"no early care")
	travel(13)
	check(p.problem(f)==1,"weed window")

func hand()->void:
	click(500,260)
	click(62,194)
	for i in 6:
		if not c.jobs.targets&(1<<i):click(80+i*96,189)
	check(c.jobs.step==0,"healthy untouched")
	for i in 6:
		if c.jobs.targets&(1<<i):click(80+i*96,189)
	check(not c.jobs.busy(),"pick three")
	save()

func corrupt()->void:
	for pair in [[0,false],[1,false],[2,true],[3,true],[4,10],[4,2.5],[4,99],[5,4],[5,2],[5,null]]:
		var d:Dictionary=p.snapshot()
		d.tasks[pair[0]]=pair[1]
		var before:Dictionary=p.snapshot()
		check(not p.restore(d,f.day) and p.snapshot()==before,"reject "+str(pair))

func run()->void:
	c=View.new()
	root.add_child(c)
	cultivate()
	var before:int=f.coins
	click(500,260)
	click(530,190)
	click(420,150)
	c._process(.1)
	c._press(KEY_ESCAPE)
	check(p.care==0 and f.coins==before,"spray cancel")
	click(500,260)
	click(530,190)
	hold()
	check(p.sprayed==13 and p.care==1 and f.coins==before-35,"spray fee")
	save()
	corrupt()
	p.tend(f,2)
	p.tend(f,1)
	check(not p.ducks and f.coins==before-35,"no duplicate")
	for d in range(13,17):
		travel(d)
		check(p.marsh.resting(f)==(d<16),"marsh day "+str(d))
	travel(40)
	hand()
	check(p.care==3,"both")
	travel(60)
	var old:Dictionary=p.snapshot()
	old.erase("tasks")
	var migrated:=Paddy.new()
	check(migrated.restore(old,f.day) and migrated.grade()==p.grade() and migrated.job()==Paddy.CUT,"old planted field")
	click(500,260)
	for x in [330,90,330,90]:click(x,266)
	check(p.bundled and p.cuts==0 and p.rice+p.premium==0,"bundled")
	save()
	click(500,260)
	for x in [40,520,40]:click(x,260)
	c._press(KEY_ESCAPE)
	check(p.bundled and p.cuts==0,"abort thresh")
	click(500,260)
	for x in [40,520,40,520,40,520]:click(x,260)
	check(p.cuts==1 and p.premium>0,"thresh")
	var full:int=p.previous
	save()
	cultivate()
	hand()
	travel(40)
	check(p.care==1 and f.coins==220,"manual free")
	travel(60)
	p.perform(f,0)
	p.perform(f,0)
	check(p.previous<full,"neglect reduces yield")
	cultivate()
	click(500,260)
	click(300,168)
	for i in 3:click(320,234)
	check(p.ducks and p.hired and p.care==1 and f.coins==120,"borrow flock")
	save()
	travel(38)
	check(not p.ducks and p.hired,"retire at heading")
	save()
	travel(40)
	p.tend(f,2)
	check(p.care==1 and f.coins==120 and p.sprayed==0,"no spray in duck year")
	hand()
	travel(60)
	p.perform(f,0)
	p.perform(f,0)
	check(p.previous==full+1,"fertility bonus")
	travel(113)
	check(not p.tilled and not p.hired and p.care==0 and p.sprayed==0,"new spring")
	save()
	c.free()
	Art.clear_cache()
	print("RICE TASKS ",checks," checks, ",bad," failures")
	quit(int(bad>0))
