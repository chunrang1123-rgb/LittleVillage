extends SceneTree
const Traffic=preload("res://scripts/traffic.gd")
const Farm=preload("res://scripts/game_state.gd")
const Region=preload("res://scripts/region_map.gd")
const Hills=preload("res://scripts/hill_stamps.gd")
const D=preload("res://scripts/district.gd")
var checks:=0
var failures:=0

func _initialize()->void:run.call_deferred()
func check(ok:bool,note:String)->void:
	checks+=1
	if not ok:
		if failures<14:printerr("FAIL ",note)
		failures+=1

func run()->void:
	var f=Farm.new()
	f.start_farm()
	var town=Region.new()
	root.add_child(town)
	town.listen(false)
	town.open_region(f,"village")
	var street=town.streets
	var traffic=Traffic.new()
	traffic._build()
	for key in traffic._routes:
		var route=traffic._routes[key]
		for j in ceili(route.length):
			var p:Vector2=route.at(j)
			if p.x>30 and p.x<D.TOWN.end.x-6:
				check(street.margin(p)<=0,"pavement "+key+" "+str(p))
	var board:=Hills.point(Hills.START)
	check(not town.blocked(board) and Hills.near(board)==Hills.START,"accessible walking guide")
	for dx in [-40,0,40]:
		for dy in [-80,-40,0]:
			check(street.margin(board+Vector2(dx,dy))>12,"guide clear of road and pavement")
	check(street.path_cost(Vector2(362,180))<street.path_cost(Vector2(315,180)),"farm crossing favoured")
	for y in range(135,234,4):
		check(not town.blocked(Vector2(362,y)),"clear walk to farm")
	check(street.path_cost(Vector2(street.CROSSINGS[0][0],180))<street.path_cost(Vector2(591,180)),"crosswalk favoured")
	check(street.path_cost(Vector2(1488,213))<street.path_cost(Vector2(1488,180)),"pavement favoured")
	for i in 4:
		town.guide.scenic(town,i)
		var dest:Vector2=D.Ridge.POINTS[i]
		check(town.guide.strolling,"began "+str(i))
		for j in 5000:
			if not town.guide.strolling:break
			town.guide.step_walk(106,.05)
		check(town.avatar.distance_to(dest)<24,"walk to "+str(dest)+" ended "+str(town.avatar))
	town.close_region()
	town.queue_free()
	await process_frame
	Region.Art.clear_cache()
	print("STREETS ",checks," checks, ",failures," failures")
	quit(int(failures>0))
