extends RefCounted
## Shared, font-independent bubbles. Coordinates are logical screen pixels.
## Keep the same silhouette and contrast indoors and at any outdoor zoom.
const Day=preload("res://scripts/village_day.gd")
const INK:=Color("#2a3333")
const SIZE:=Vector2(23,19)
const LIMIT:=4

static func draw(canvas:CanvasItem,center:Vector2,mark:String)->void:
	if mark not in ["!","?","..."]: return
	var p:=center.round()-Vector2(11,9)
	var paper:=Color("#ffda69") if mark=="!" else Color("#abefde") if mark=="?" else Color("#fff4d8")
	# Stair-stepped corners, a two-pixel lip and a short pointer.
	for box in [Rect2(3,0,17,16),Rect2(1,1,21,14),Rect2(0,3,23,10),Rect2(8,16,7,1),Rect2(9,17,5,1),Rect2(10,18,3,1)]:
		canvas.draw_rect(Rect2(p+box.position,box.size),INK)
	for box in [Rect2(3,1,17,13),Rect2(2,2,19,12),Rect2(1,3,21,10),Rect2(9,14,5,2),Rect2(10,16,3,1)]:
		canvas.draw_rect(Rect2(p+box.position,box.size),paper)
	canvas.draw_rect(Rect2(p+Vector2(4,1),Vector2(14,1)),Color("#fffdf3"))
	match mark:
		"!":
			var red:=Color("#902e20")
			canvas.draw_rect(Rect2(p+Vector2(10,3),Vector2(3,6)),red)
			canvas.draw_rect(Rect2(p+Vector2(10,10),Vector2(3,3)),red)
		"?":
			for box in [Rect2(9,3,5,2),Rect2(8,4,2,2),Rect2(13,4,2,3),Rect2(11,7,3,2),Rect2(10,8,2,2),Rect2(10,11,2,2)]:
				canvas.draw_rect(Rect2(p+box.position,box.size),Color("#154f52"))
		"...":
			for x in [5,10,15]: canvas.draw_rect(Rect2(p+Vector2(x,7),Vector2(3,3)),INK)

static func mail_ready(farm)->bool:
	# Use the courier's actual weekly offer, even before the office opens.
	var count:int=farm.item_count("rice_ball")
	return count<farm.MAX_ITEM_COUNT and (count>0 or farm._inventory.size()<farm.MAX_ITEM_TYPES) and farm.civic._offer(farm,1,true).enabled

static func heart_event(farm,index:int)->String:
	for action in ["wedding","propose","story","confess","date"]:
		if farm.family.reason(farm,index,action)=="": return action
	return ""

static func mark_for(farm,person:Dictionary,greeted:bool)->String:
	if person.is_empty() or person.opacity<0.45: return ""
	if person.has("heart_index"):
		if heart_event(farm,person.heart_index)!="": return "!"
		return "?" if farm.family.reason(farm,person.heart_index,"talk")=="" else "..."
	if person.id=="courier" and mail_ready(farm): return "!"
	if Day.moment(person,farm)!="": return "!"
	return "..." if greeted else "?"

static func _fits(box:Rect2,bounds:Rect2,taken:Array)->bool:
	if not bounds.encloses(box): return false
	for occupied in taken:
		if box.grow(1).intersects(occupied): return false
	return true

# The nearest person has input focus. Reserve room for the marks first, then
# add names or spontaneous dialogue only where the full text fits.
static func layout(candidates:Array,bounds:Rect2,occupied:Array)->Array:
	var rows:=[]
	var taken:=occupied.duplicate()
	candidates.sort_custom(func(a,b):return a.rank<b.rank)
	for item in candidates:
		if rows.size()>=LIMIT: break
		for offset in [Vector2.ZERO,Vector2(0,1),Vector2(0,-5),Vector2(10,-1),Vector2(-10,-1),Vector2(-25,19),Vector2(25,19),Vector2(-31,26),Vector2(31,26)]:
			var box:=Rect2((item.head+offset-Vector2(11,21)).round(),SIZE)
			if not _fits(box,bounds,taken): continue
			taken.append(box)
			item.box=box
			rows.append(item)
			break
	var captions:=0
	for row in rows:
		if row.line=="" or captions>=2: continue
		var box:Rect2=row.box
		var w:float=row.width
		for at in [Vector2(box.end.x+3,box.position.y+1),Vector2(box.position.x-3-w,box.position.y+1),
				Vector2(box.get_center().x-w*0.5,box.position.y-17)]:
			var label:=Rect2(at.round(),Vector2(w,14))
			if not _fits(label,bounds,taken): continue
			row.label=label
			taken.append(label)
			captions+=1
			break
	return rows
