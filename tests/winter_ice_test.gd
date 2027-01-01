extends SceneTree
const Ice=preload("res://scripts/winter_ice.gd")
const Demo=preload("res://tests/ice_demo.gd")
var game=Ice.new()
var checks:=0
var failures:=0
var world={"winter":{"sport":game}}

func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<12:printerr("FAIL ",why)
func key(k:int,down:bool)->void:game.key(k,down)
func wait_frames(n:int)->void:
	for j in n:game.tick(1.0/15)
func press(k:int,n:int)->void:
	key(k,true)
	wait_frames(n)
	key(k,false)
func _initialize()->void:run.call_deferred()
func run()->void:
	var recording:=Demo.new()
	for i in 3:
		game.start(i)
		check(game.score==0 and not game.done and game.hint()!="","start")
		game.tick(-1)
		game.tick(INF)
		game.tick(NAN)
		check(game.elapsed==0,"bad frame time")
		await recording.play(self,i)
		print("Demo ",i," ",game.score," hits ",game.hits," m ",game.distance)
		check(game.done and game.elapsed==12 and game.score>=85,"real input "+str(i))
		var score:int=game.score
		game.key(KEY_SPACE,true)
		game.pointer(Vector2(30,60),true)
		game.tick(2.0)
		check(game.score==score and game.elapsed==12,"no post-finish score")
		game.start(i)
		game.pointer(Vector2(10,10),true)
		game.tick(60)
		check(game.done and game.score==0,"idle loses "+str(i))
		for fps in [12,15,30,60]:
			game.start(i)
			var dt:float=1.0/fps
			for j in fps*12:
				match i:
					0:
						if j%(fps/2)==0:game.pointer(Vector2(89 if game.pole!=-1 else 470,153),true)
					1:
						if absf(game.angle)<.35:game.pointer(Vector2(500,155),true)
					2:
						if game.gates<Ice.GATES:game.pointer(game.gate(game.gates),true)
				game.tick(dt)
				check(game.done==(j==fps*12-1),"accurate duration")
				check(game.score>=0 and game.score<=100,"bounded score")
			check(game.score>=90,"clicks "+str(i)+" fps "+str(fps)+" "+str(game.score))
	game.start(0)
	key(KEY_A,true)
	for j in 20:
		game.tick(.5)
		key(KEY_A,true)
	check(game.distance<3.0 and game.pole==-1,"no held repeats")
	press(KEY_LEFT,2)
	check(game.speed<.1,"same pole cannot build speed")
	press(KEY_RIGHT,2)
	check(game.speed>1,"other hand")
	game.start(1)
	for j in 30:
		if absf(game.angle)>1:press(KEY_SPACE,1)
		else:wait_frames(1)
	check(game.hits==0 and game.score==0,"missing window")
	game.start(2)
	key(KEY_W,true)
	game.tick(3)
	check(game.skater.y==147 and game.combo==0,"miss resets streak")
	game.start(2)
	check(game.held.is_empty() and game.trail.size()==1,"reset clears keys")
	print("WINTER ICE ",checks," checks, ",failures," failures")
	quit(int(failures>0))
