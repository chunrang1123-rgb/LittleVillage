extends SceneTree
## Check the reference images in memory without changing the simulation RNG.
const House=preload("res://scripts/hanok_facades.gd")
var checks:=0
var errors:=0
func check(test:bool,what:String)->void:
	checks+=1
	if not test:
		printerr("FAIL ",what)
		errors+=1

func _initialize()->void:
	var shapes:={}
	for lot in [1,4,5,6,7,10,11,14,15,18,19,20,21]:
		var art:=House.new()
		var day:Image=art.paint(lot,0,false)
		var pixels:=day.get_data()
		var bounds:=day.get_used_rect()
		check(bounds.size.x>90 and bounds.size.y>62,"exterior fills canvas "+str(lot))
		check(day.get_pixel(56,73).a>0 and day.get_pixel(56,86).a==0,"approach "+str(lot))
		check(not shapes.has(hash(pixels)),"distinct silhouette and details "+str(lot))
		shapes[hash(pixels)]=lot
		for season in 4:
			var afternoon:=art.paint(lot,season,false).get_data()
			var evening:=art.paint(lot,season,true).get_data()
			check(afternoon!=evening,"lamps "+str(lot))
			if season==3:check(afternoon!=pixels,"snow "+str(lot))
		check(pixels==art.paint(lot,0,false).get_data(),"season returns "+str(lot))
		var later:=art.paint(lot,0,false,House.wear(9)).get_data()
		check(later!=pixels,"ten-year ageing "+str(lot))
		check(later==art.paint(lot,0,false,House.wear(9)).get_data(),"repeatable wear "+str(lot))
		check(House.age_caption(lot,9)!=House.age_caption(lot,0),"building date "+str(lot))
	check(House.wear(2)==0 and House.wear(3)==1 and House.wear(200)==4,"bounded patina")
	print("Valley homes ",checks," checks, ",errors," failures")
	quit(int(errors>0))
