extends SceneTree
## Use the same keyboard and pointer paths as a round on screen. No position
## or score writes. This lives independently of the video recorder.
const Game=preload("res://scripts/winter_snow.gd")
var checks:=0
var failures:=0

func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<=12:printerr("FAIL ",why)

func press(g,k:int,hold:bool,mouse:bool)->void:
	if mouse:
		var x:=320 if k==KEY_SPACE else (220 if k==KEY_LEFT else 420)
		g.pointer(Vector2(x,253),hold)
	else:
		g.key(k,hold)

func course(g,kind:int,fps:int,mouse:bool,variation:int=0)->int:
	g.start(kind)
	var held:=0
	var title:String=g.hint()
	for frame in fps*20:
		var want:=0
		if variation!=1:
			match kind:
				0:
					if g.idx<10:
						var diff:float=g.GATES[g.idx]-g.x-g.speed*.095
						if absf(diff)>14:want=KEY_LEFT if diff<0 else KEY_RIGHT
				1:
					if g.airtime<=0:
						if g.ramp_gap()<.74 and g.ramp_gap()>.04:want=KEY_SPACE
					elif variation!=2 and absf(g.pitch)<(PI if variation==3 else 6.1):
						want=KEY_LEFT if g.idx%2 else KEY_RIGHT
				2:
					if g.distance>=g.MARK and variation!=2:want=KEY_SPACE
					elif g.idx<10 and held==0 and g.STARS[g.idx]!=g.lane:
						want=KEY_LEFT if g.STARS[g.idx]<g.lane else KEY_RIGHT
		if want!=held:
			if held:press(g,held,false,mouse)
			if want:press(g,want,true,mouse)
			held=want
		var before:int=g.score
		var hit:int=g.flash
		g.tick(1.0/fps)
		check(g.score>=before and g.score<=100 and g.flash>=hit,"monotonic "+title)
		if g.flash>hit:check(g.score-before==g.gain,"hit points "+title)
		if g.done:break
	check(g.done and g.time>8 and g.time<19 and g.hint()==title,"duration "+title)
	var end:int=g.score
	g.key(KEY_LEFT,true)
	g.pointer(Vector2(420,90),true)
	g.tick(1.5)
	check(g.score==end and g.done,"after finish")
	return end

func _initialize()->void:
	var g=Game.new()
	for kind in 3:
		for hz in [15,30,60]:
			for mouse in [false,true]:
				var points:=course(g,kind,hz,mouse)
				check(points==100,"event %d %dHz mouse=%s points=%d"%[kind,hz,mouse,points])
		check(course(g,kind,15,false,1)<60,"idle cannot earn stamp")
		g.start(kind)
		g.tick(NAN)
		g.tick(INF)
		g.tick(-1)
		g.pointer(Vector2(NAN,0),true)
		check(g.score==0 and g.time==0 and g.idx==0 and not g.space and not g.right,"clean restart")
		g.key(KEY_SPACE,true)
		g.tick(21.0)
		check(g.done and g.score<60,"held button or long frame")
	check(course(g,1,15,false,2)==60,"upright jumps can earn stamp without tricks")
	check(course(g,1,15,false,3)==12,"upside-down landing")
	check(course(g,2,15,false,2)==70,"ten stars with no brake")
	g.start(2)
	g.key(KEY_RIGHT,true)
	g.key(KEY_RIGHT,true)
	g.tick(.4)
	check(g.lane==1 and g.x==110,"lane changes are discrete and bounded")
	g.start(0)
	g.key(KEY_LEFT,true)
	g.tick(.5)
	g.key(KEY_LEFT,false)
	var before:float=g.x
	g.tick(.04)
	check(g.x<before and g.speed<0,"carve has inertia")
	g.start(1)
	g.key(KEY_SPACE,true)
	g.tick(.8)
	g.key(KEY_SPACE,false)
	check(g.airtime==0,"early release missed lip")
	print("SNOW ",checks," checks, ",failures," failures")
	quit(int(failures!=0))
