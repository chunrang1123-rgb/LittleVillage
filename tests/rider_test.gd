extends SceneTree
const Rider = preload("res://scripts/rider.gd")
const Actor = preload("res://scripts/rural_actor.gd")
var failures := 0

class Recorder extends RefCounted:
	var pixels: Dictionary = {}
	func draw_rect(rect:Rect2,tint:Color)->void:
		for y in range(int(rect.position.y),int(rect.end.y)):
			for x in range(int(rect.position.x),int(rect.end.x)):
				pixels[Vector2i(x,y)] = tint

func render(facing:Vector2,phase:float,mounted:bool,walking:=true,running:=true)->Dictionary:
	var recorder := Recorder.new()
	Actor.draw_actor(recorder,Vector2.ZERO,facing,walking,phase,mounted,running)
	return recorder.pixels

func body(pixels:Dictionary)->Dictionary:
	var result := {}
	for point in pixels:
		if point.y>=-23 and point.y<=-5:
			result[point]=pixels[point]
	return result

func mirror(pixels:Dictionary)->Dictionary:
	var result := {}
	for point in pixels:
		result[Vector2i(-point.x,point.y)]=pixels[point]
	return result

func check(ok:bool,caption:String)->void:
	if not ok:
		failures+=1
		printerr("FAIL ",caption)

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var r:=Rider.new()
	check(not r.owned and not r.mounted and not r.running,"initial state")
	check(r.speed(false)==86 and r.speed(true)==144,"hold Shift")
	r.toggle_mount()
	check(not r.mounted,"ownership gate")
	check(r.toggle_run() and r.speed(false)==144,"run toggle")
	check(not r.toggle_run() and r.speed(false)==86,"run toggle off")
	check(r.unlock() and not r.unlock(),"one-time unlock")
	r.toggle_mount()
	check(r.mounted and r.speed(false)==198 and r.speed(true)==248,"mount travel")
	r.toggle_run()
	check(r.speed(false)==248 and r.animation_rate(false)>12,"gallop animation")
	var saved:=r.snapshot()
	check(saved,"save ownership")
	check(not r.restore(1) and r.owned and r.mounted and r.running,"reject malformed saved value")
	check(r.restore(saved) and r.owned and not r.mounted and not r.running,"ownership only survives save")
	r.toggle_mount()
	r.dismount()
	check(not r.mounted and r.owned,"safe automatic dismount")
	check(Actor.orientation(Vector2.RIGHT)==1 and Actor.orientation(Vector2.LEFT)==3 and Actor.orientation(Vector2.UP)==2 and Actor.orientation(Vector2.DOWN)==0,"full body orientation")
	var front:=render(Vector2.DOWN,0,false,false)
	var back:=render(Vector2.UP,0,false,false)
	var left:=render(Vector2.LEFT,0,false,false)
	var right:=render(Vector2.RIGHT,0,false,false)
	check(not front.is_empty() and body(front)!=body(back) and body(front)!=body(right) and body(left)!=body(right),"body and clothes change by direction")
	check(body(left)==mirror(body(right)),"right and left turn whole body")
	check(render(Vector2.RIGHT,PI/2,false)!=render(Vector2.RIGHT,3*PI/2,false),"walking profile has separate stride frames")
	for d in [Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT]:
		var ride:=render(d,0,true,false)
		check(ride.size()>render(d,0,false,false).size()*1.25 and ride!=render(d,PI/2,true),"seated pony animation and silhouette")
		for frame in [0.0,PI/2,PI,3*PI/2]:
			for point in render(d,frame,true):
				check(point.x>=-40 and point.x<=40 and point.y>=-66 and point.y<=2,"mount sprite bounds")
	if failures==0: print("RIDER PASS: directional actor, run, one-time mount grant, travel speed and save")
	quit(0 if failures==0 else 1)
