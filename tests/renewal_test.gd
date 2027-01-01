extends SceneTree
## Every town facade compared to its own nearest building in v0.4.2.
## Keep the archived draw rectangles independent of collision footprints,
## current artwork and new neighbours. Coordinates are bottom-centre x,y,w,h.
## Check both the original 42 (no hillside) and the whole 46. Exclude loose
## signs, vehicles, fences and shadows. For hillside buildings the conservative
## envelope is HillArt.draw's full culling rectangle in both versions, including
## the station tracks and clock, mill wheel, roof ridges and front steps.
const HILL_RECT:=Rect2(-155,-180,310,205)
const OLD_HILL:=[Vector2(480,-1000),Vector2(1470,-1300),Vector2(2580,-970),Vector2(3670,-1310)]
const D=preload("res://scripts/district.gd")
const R=preload("res://scripts/region_map.gd")
const OLD:={
	"villa 0":[194,-366,99,73], "villa 1":[564,-198,106,75],
	"villa 2":[864,-376,165,131], "villa 3":[1181,-414,122,100],
	"villa 4":[1539,-577,128,87], "villa 5":[1899,-433,91,68],
	"villa 6":[2289,-424,119,85], "villa 7":[2635,-561,106,90],
	"villa 8":[1237,503,162,106], # Lot 9 is the cafe in both maps.
	"villa 10":[2287,481,96,76], "villa 11":[2680,443,126,116],
	"villa 12":[254,632,151,105], "villa 13":[720,594,134,147],
	"villa 14":[994,871,92,72], "villa 15":[494,916,92,81],
	"villa 16":[1408,891,138,95], "villa 17":[1842,916,115,65],
	"villa 18":[2245,899,113,86], "villa 19":[2591,1026,139,99],
	"diner 0":[1397,65,151,108], "diner 1":[1770,-21,112,92],
	"diner 2":[1890,446,92,71], "diner 3":[2365,91,162,121],
	"diner 4":[2694,-2,146,123], "diner 5":[1504,418,127,100],
	"arts 0":[3060,-128,155,151], "arts 1":[3438,-208,216,133],
	"arts 2":[3823,-130,177,130], "arts 3":[3080,369,102,127],
	"arts 4":[3465,344,132,79], "arts 5":[3840,396,185,131],
	"arts 6":[3150,-463,195,154], "arts 7":[3660,-463,131,123],
	"main 0":[266,26,114,72], "main 1":[613.5,63,114,72],
	"main 2":[958,13,114,72], "main 3":[333,388,114,65],
	"side 4":[96,-162,60,55], "side 5":[1042,-172,86,62], "side 6":[621,337,85,74],
	"market":[902,294,86,64], "gas":[410,-147,184,103]
}
# Draw sizes from District._dress, not the smaller collision boxes.
const OFFICES:=[Vector2(165,131),Vector2(99,73),Vector2(151,105),Vector2(162,106),Vector2(122,100),Vector2(134,147)]
const SCHOOLS:=[Vector2(138,95),Vector2(115,65)]
const DINERS:=[Vector2(151,108),Vector2(112,92),Vector2(92,71),Vector2(162,121),Vector2(146,123),Vector2(127,100)]
var failures:=0
var checks:=0

func check(ok:bool,line:String)->void:
	checks+=1
	if ok:return
	failures+=1
	printerr("FAIL ",line)

func box(foot:Vector2,size:Vector2)->Rect2:
	return Rect2(foot-Vector2(size.x*0.5,size.y),size)

func current()->Dictionary:
	var result:={}
	for i in D.VILLAS.size():
		if i==9:continue
		var row:Array=D.VILLAS[i]
		var p:=Vector2(row[1],row[2])
		var size:=Vector2(row[3],row[4])
		if i in D.PUBLIC:size=OFFICES[D.PUBLIC.find(i)]
		if p in D.SCHOOL_FEET:size=SCHOOLS[D.SCHOOL_FEET.find(p)]
		result["villa %d"%i]=box(p,size)
	for i in D.DINERS.size():result["diner %d"%i]=box(D.DINERS[i],DINERS[i])
	for i in D.ARTS.size():result["arts %d"%i]=box(D.ARTS[i],D.Motors.ARTS_SIZE[i])
	for i in R.BLOCKERS.village.size():
		var b:Rect2=R.BLOCKERS.village[i]
		result["main %d"%i]=box(Vector2(b.get_center().x,b.end.y+3),Vector2(114,72 if i<3 else 65))
	for row in R.TOWN_PROPS.slice(0,3):
		result["side %d"%row[0]]=box(Vector2(row[1],row[2]),Vector2(row[3],row[4]))
	result.market=R.MARKET_STALL
	result.gas=box(D.GAS-Vector2(0,17),Vector2(184,103))
	return result

func nearest(rects:Dictionary)->Dictionary:
	var gaps:={}
	var neighbours:={}
	var total:=0.0
	for k in rects:
		var a:Rect2=rects[k]
		gaps[k]=INF
		for other in rects:
			if other==k:continue
			var b:Rect2=rects[other]
			var offset:Vector2=(a.get_center()-b.get_center()).abs()-(a.size+b.size)*0.5
			var gap:=offset.max(Vector2.ZERO).length()
			if gap<gaps[k]:
				gaps[k]=gap
				neighbours[k]=other
		total+=gaps[k]
	var sorted:=gaps.values()
	sorted.sort()
	var median:float=(sorted[(sorted.size()-1)/2]+sorted[sorted.size()/2])*0.5
	return {"gaps":gaps,"near":neighbours,"min":sorted[0],"median":median,"mean":total/sorted.size()}

func compare(old:Dictionary,now:Dictionary,count:int)->void:
	var matched:=old.size()==count and now.size()==count and now.has_all(old.keys())
	check(matched,"all %d facades matched"%count)
	if not matched:return
	var a:=nearest(old)
	var b:=nearest(now)
	var smallest:=INF
	var closest:=""
	for key in old:
		var ratio:float=b.gaps[key]/a.gaps[key]
		var detail:="%s %.3fx (%.2f px to %s -> %.2f px to %s)"%[key,ratio,a.gaps[key],a.near[key],b.gaps[key],b.near[key]]
		check(ratio>=2.0,detail)
		if ratio<smallest:
			smallest=ratio
			closest=detail
	print("RENEWAL %d facades, smallest individual increase "%now.size(),closest)
	for profile in [a,b]:
		var key:String=profile.gaps.find_key(profile.min)
		print("  closest pair: %s and %s (%.2f px)"%[key,profile.near[key],profile.min])
	for stat in ["min","median","mean"]:
		print("  %s %.2f -> %.2f px"%[stat,a[stat],b[stat]])

func _initialize()->void:
	var old:={}
	for key in OLD:
		var row:Array=OLD[key]
		old[key]=box(Vector2(row[0],row[1]),Vector2(row[2],row[3]))
	var now:=current()
	compare(old,now,42)
	for i in OLD_HILL.size():
		old["hill %d"%i]=Rect2(OLD_HILL[i]+HILL_RECT.position,HILL_RECT.size)
	for i in D.HillArt.FEET.size():
		now["hill %d"%i]=Rect2(D.HillArt.FEET[i]+HILL_RECT.position,HILL_RECT.size)
	compare(old,now,46)
	print("RENEWAL ",checks," checks, ",failures," failures")
	quit(int(failures>0))
