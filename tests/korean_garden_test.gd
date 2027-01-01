extends SceneTree
const G=preload("res://scripts/korean_garden.gd")
var checks:=0
var failures:=0

func check(ok:bool,description:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",description)

func _initialize()->void:
	var canvas:=Node2D.new()
	var keys:={}
	seed(2027)
	var expected:=randi()
	seed(2027)
	for flower in [false,true]:
		var names:Array=G.FLOWERS if flower else G.TREES
		var size:=Vector2i(G.HEDGE if flower else G.CANOPY)
		var root_at:=Vector2i(G.BED if flower else G.ROOT)
		for alt in [false,true]:
			for s in 4:
				var unique:={}
				for k in names.size():
					var label:String="%s-%d-%s"%[names[k],s,alt]
					var im:=G.bake(k,s,flower,alt)
					var used:=im.get_used_rect()
					check(im.get_size()==size and used.has_point(root_at),label+" rooted")
					check(used.position.x>0 and used.end.x<size.x and used.position.y>0,label+" fits")
					var mark:=hash(im.get_data())
					check(mark==hash(G.bake(k,s,flower,alt).get_data()),label+" repeatable")
					check(not unique.has(mark),label+" distinct silhouette")
					unique[mark]=true
					var tex:=G._sprite(canvas,k,s,flower,alt)
					check(G._sprite(canvas,k,s,flower,alt)==tex,label+" reused")
					check(not keys.has(tex),label+" separate cache key")
					keys[tex]=true
	check(randi()==expected,"garden does not consume gameplay RNG")
	check(keys.size()==160,"12 trees and 8 garden plants, four seasons, two forms")
	canvas.free()
	print("SOLNAE GARDEN ",checks," checks, ",failures," failures")
	quit(int(failures>0))
