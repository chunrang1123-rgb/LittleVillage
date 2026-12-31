extends SceneTree
## The renderer must use the supplied clock and leave the schedule intact.
const Person = preload("res://scripts/resident_art.gd")
const Art = preload("res://scripts/minhwa_art.gd")
const ACTIONS := ["walk","carry","cart","talk","sit","lunch","warm","shelter",
	"sweep","stock","repair","cook","water","hoe","harvest","shovel","fish",
	"inspect","gather","patrol","guide","play","wave"]
var failures := 0
var checks := 0

class Sample extends Node2D:
	var residents: Array[Dictionary]=[]
	var rendered := false
	func _draw() -> void:
		for p in residents:
			Person.draw(self,p,1.2,"Clear","Spring")
			Person.draw(self,p,2.1,"Rain","Summer")
			Person.draw(self,p,3.3,"Snow","Winter",true)
		rendered=true

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func run() -> void:
	var person := {"id":"keeper","frame":1,"pos":Vector2(122,141),"facing":Vector2.RIGHT,
		"walking":true,"activity":"walk","phase":0.0}
	var before := person.duplicate()
	var start := Person.pose(person,0.0,false)
	check(person==before,"pose is read-only")
	check(start.side==1 and start.umbrella and not start.vertical,"eastward open-road stance")
	check(Person.foot_offset(start,1,0).y<0 and Person.foot_offset(start,-1,0).y==0,"support and rising foot")
	person.facing=Vector2.LEFT
	person.phase=PI*0.5
	var stride := Person.pose(person,1.0,false)
	check(stride.side==-1 and stride.lift>0,"westward mirrored gait")
	var left := Person.foot_offset(stride,-1,person.phase)
	var right := Person.foot_offset(stride,1,person.phase)
	check(left.x<0 and right.x>0 and left.x==-right.x,"split leg arcs at full extension")
	person.phase+=PI
	var opposite := Person.pose(person,1.0,false)
	check(is_equal_approx(Person.foot_offset(opposite,-1,person.phase).x,right.x),"alternate feet after half a stride")
	person.facing=Vector2.UP
	var north := Person.pose(person,1.0,false)
	check(north.vertical and absf(Person.foot_offset(north,1,person.phase).x)<1.0,"shorter projected stride on north trail")
	person.walking=false
	person.covered=true
	person.activity="repair"
	var work := Person.pose(person,0.5,false)
	check(not work.umbrella and Person.foot_offset(work,-1,0).is_zero_approx(),"no sliding under awning")
	check(work.lean!=Person.pose(person,0.5,true).lean,"pause hammering to chat")
	person.covered=false
	person.activity="warm"
	var rest := Person.pose(person,2.0,false)
	check(rest.seated and not rest.umbrella,"warm up in shelter")
	check(rest==Person.pose(person,2.0,false),"stable when clock is paused")
	var panel:=Sample.new()
	panel.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	for i in range(1,16):
		var box := Art.world_source_box("neighbors",i)
		check(box.has_area() and Person.HIPS[i]>0.3 and Person.HIPS[i]<0.7 and Person.KNEES[i]<1.0,"slices inside character "+str(i))
	for i in range(ACTIONS.size()):
		var p := person.duplicate()
		p.frame=i%15+1
		p.pos=Vector2(50+72*(i%8),70+floori(i/8.0)*85)
		p.activity=ACTIONS[i]
		p.walking=i<3
		p.facing=Vector2.RIGHT if i%2==0 else Vector2.LEFT
		p.opacity=0.32 if i==3 else 1.0
		panel.residents.append(p)
	for i in range(12,16):
		var p:=person.duplicate()
		p.sheet="village_life"
		p.frame=i
		p.walking=true
		p.phase=i*0.5
		p.activity="walk"
		panel.residents.append(p)
		check(Art.world_source_box(p.sheet,i).has_area(),"town worker "+str(i))
	var snapshot := panel.residents.duplicate(true)
	root.add_child(panel)
	await process_frame
	await process_frame
	check(panel.rendered and panel.residents==snapshot,"all activities draw without mutating locations")
	panel.queue_free()
	await process_frame
	Art.clear_cache()
	print("RESIDENT ART ",checks," checks, ",failures," failures")
	quit(int(failures>0))
