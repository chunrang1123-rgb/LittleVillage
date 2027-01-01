extends RefCounted
## Mountain homestead around a fixed threshold. Keep extensions within the
## no-plant strip, including fields migrated from the smaller prototype.
const Art=preload("res://scripts/minhwa_art.gd")
const NAMES:=["오두막","산골집","너른 한옥","부엌채 한옥","온돌 사랑채","솔내 대가"]
const BODY:=[Vector2(86,53),Vector2(124,62),Vector2(152,72),Vector2(180,84),Vector2(202,89),Vector2(214,102)]
const ART:=[Vector2(114,92),Vector2(166,89),Vector2(218,105),Vector2(232,119),Vector2(246,126),Vector2(260,142)]

static func level(f)->int:
	if not f.frontier or f.home_level<3:return f.home_level
	return f.improvements.home(f)

static func facade(c:CanvasItem,tier:int,b:Rect2,t:=0.0)->void:
	var s:=b.size
	if tier<=3:
		Art.sprite(c,"homesteads",tier-1,b)
		return
	# A rear pavilion, then two lower wings around the entrance steps.
	var top:=b.position
	var center:=Rect2(top+s*Vector2(0.15,0.22),s*Vector2(0.7,0.78))
	if tier==4:center=Rect2(top+s*Vector2(0.16,0.06),s*Vector2(0.84,0.94))
	elif tier==5:center=Rect2(top+s*Vector2(0.12,0.08),s*Vector2(0.76,0.92))
	if tier==6:
		Art.sprite(c,"homesteads",1,Rect2(top+s*Vector2(0.23,0),s*Vector2(0.54,0.52)),Color("#f8e1c7"),false)
	Art.sprite(c,"homesteads",1,Rect2(top+s*Vector2(0,0.32),s*Vector2(0.47,0.63)),Color("#ebd6bf"),false)
	if tier>=5:
		Art.sprite(c,"homesteads",1,Rect2(top+s*Vector2(0.53,0.32),s*Vector2(0.47,0.63)),Color("#e3c9b7"),false,true)
	Art.sprite(c,"homesteads",2,center,Color.WHITE,false)
	Art.sprite(c,"courtyard",4,Rect2(top+s*Vector2(0.036,0.8),s*Vector2(0.135,0.19)))
	if tier>=5:
		Art.sprite(c,"porch_objects",3,Rect2(top+s*Vector2(0.883,0.78),s*Vector2(0.105,0.21)))
	if tier==6:
		Art.sprite(c,"porch_objects",2,Rect2(top+s*Vector2(0.19+0.006*sin(t*3),0.54),s*Vector2(0.061,0.146)))
		Art.sprite(c,"homesteads",3,Rect2(top+s*Vector2(0.68,0.8),s*Vector2(0.174,0.153)))
