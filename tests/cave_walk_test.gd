extends SceneTree
const Walk=preload("res://scripts/cave_walk.gd")
const ROUTES:=[
	["RRRRUU","RRRRRRUU","RRRRRDDDRRRR"],
	["LLLUUU","LLLLDDDLLLL","UUUULLLLLLLL"],
	["UUULLLLLL","RRRRRRUUU","RRRRRRDDDRRR"]]
var checks:=0
var failures:=0
func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		if failures<10:printerr("FAIL ",why)
		failures+=1

func _initialize()->void:
	var c:=Walk.new()
	for id in 3:
		c.begin(id)
		check(not c.complete and c.seen==0 and c.index==id,"fresh route")
		var spawn:=c.pos
		for invalid in [Vector2i.ZERO,Vector2i(1,1),Vector2i(0,-2),Vector2i.DOWN]:
			c.step(invalid)
			check(c.pos==spawn,"no shortcuts")
		c.act()
		check(not c.seen,"only at a station")
		var cells:={spawn:true}
		var q:=[spawn]
		var head:=0
		while head<q.size():
			var p:Vector2i=q[head]
			head+=1
			check(Rect2i(0,0,24,8).has_point(p),"inside scene")
			for dir in Walk.ARROWS.values():
				var d:Vector2i=p+dir
				c.pos=p
				c.step(dir)
				check(c.pos==(d if c.trail.has(d) else p),"respect protected area")
				if not cells.has(c.pos):
					cells[c.pos]=true
					q.append(c.pos)
		check(cells.size()==c.trail.size() and cells.size()>26,"boardwalk connected")
		for prior in range(8):
			c.begin(id)
			c.seen=prior
			c.complete=prior==7
			var mask:=prior
			for i in 3:
				for key in ROUTES[id][i]:
					var start:=c.pos
					c.step(Walk.ARROWS[key])
					check(c.pos!=start and c.seen==mask,"move without marking")
				check(c.pos==Walk.SPOTS[id][i],"at viewpoint")
				mask|=1<<i
				c.act()
				check(c.seen==mask and c.complete==(mask==7),"merge visited with saved progress")
				c.act()
				check(c.seen==mask and c.message==Walk.NOTES[id][i],"repeat observation")
			check(c.complete,"all observations")
	print("CAVE WALK ",checks," checks, ",failures," failures")
	quit(int(failures>0))
