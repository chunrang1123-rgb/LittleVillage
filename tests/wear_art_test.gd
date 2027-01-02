extends SceneTree
## Run with godot --headless --script tests/wear_art_test.gd
const Actor = preload("res://scripts/rural_actor.gd")
const Wear = preload("res://scripts/wear_art.gd")
const Clothes = preload("res://scripts/wardrobe.gd")
var failures:=0

class Recorder extends RefCounted:
	var pixels:Dictionary={}
	func draw_rect(r:Rect2,color:Color)->void:
		pixels[Vector2i(r.position)] = color.to_rgba32()

func check(ok:bool,note:String)->void:
	if not ok:
		printerr("FAIL ",note)
		failures+=1

func render(look:Dictionary,face:Vector2,stride:int=0,riding:=false)->Dictionary:
	var out:=Recorder.new()
	Actor.draw_actor(out,Vector2.ZERO,face,stride!=0,PI*0.5*stride,riding,true,look)
	return out.pixels

func _initialize()->void:
	run.call_deferred()

func run()->void:
	check(Clothes.SLOTS==Wear.SLOTS,"wardrobe order matches artwork")
	for face in [Vector2.DOWN,Vector2.UP,Vector2.RIGHT,Vector2.LEFT]:
		for slot in Clothes.SLOTS:
			var seen:={}
			for style in range(1,6):
				var pix:=render({slot:style},face)
				check(not pix.is_empty() and not seen.has(pix.hash()),"%s %s %d is unique"%[face,slot,style])
				seen[pix.hash()]=true
		for style in range(1,6):
			var look:={}
			for slot in Clothes.SLOTS: look[slot]=style
			for mounted in [false,true]:
				var still:=render(look,face,0,mounted)
				var walking:=render(look,face,1,mounted)
				check(still!=walking,"walk cycle %s"%face)
				for point in walking:
					if point.y<(-66 if mounted else -45) or point.y>2 or absi(point.x)>(40 if mounted else 19):
						check(false,"bounds %s"%point)
						break
				if not mounted:
					check(walking!=render(look,face,-1),"alternate step %s"%face)
				if face==Vector2.RIGHT:
					var left:=render(look,Vector2.LEFT,1,mounted)
					for point in walking:
						if point.y>=-3: continue
						if left.get(Vector2i(-point.x,point.y))!=walking[point]:
							check(false,"whole body mirrors on turn")
							break
	if failures==0: print("WEAR ART PASS: 30 distinct items, 4 directions, run cycle, mirror and rider")
	quit(0 if failures==0 else 1)
