extends SceneTree
const Trail = preload("res://scripts/boot_trail.gd")
func _initialize() -> void:
	var trail := Trail.new()
	for i in range(85):
		trail.advance(99,true,Vector2.ZERO,Vector2(10,0),false,0.1)
	var ok: bool = trail.marks.size()==Trail.LIMIT and trail.marks[0].at.y!=trail.marks[1].at.y
	trail.advance(99,true,Vector2.ZERO,Vector2(150,0),true,1)
	ok = ok and not trail.marks.back().hoof
	trail.advance(99,true,Vector2.ZERO,Vector2.ZERO,false,30)
	ok = ok and trail.marks.is_empty()
	trail.advance(99,true,Vector2.ZERO,Vector2(15,0),true,1)
	ok = ok and trail.marks.size()==1 and trail.marks.back().hoof
	trail.advance(100,true,Vector2.ZERO,Vector2.ZERO,false,1)
	ok = ok and trail.marks.is_empty()
	trail.advance(113,false,Vector2.ZERO,Vector2(15,0),false,1)
	ok = ok and trail.marks.is_empty()
	print("Snow trail ",ok)
	quit(0 if ok else 1)
