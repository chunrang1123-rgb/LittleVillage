extends SceneTree
## Rendering cache must preserve source art and map every sprite to its
## same atlas location; nearest sampling must not alter gameplay or HUD data.
const Art = preload("res://scripts/minhwa_art.gd")
const Scene = preload("res://scenes/main.tscn")
var failures := 0
var checks := 0
func _initialize() -> void:
	run.call_deferred()
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)
func run() -> void:
	var world = Scene.instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	check(world.texture_filter==CanvasItem.TEXTURE_FILTER_NEAREST,"farm pixel filter")
	check(world.regions.texture_filter==CanvasItem.TEXTURE_FILTER_NEAREST,"region pixel filter")
	check(world.mine_view.texture_filter==CanvasItem.TEXTURE_FILTER_NEAREST,"mine pixel filter")
	check(world.angling.texture_filter==CanvasItem.TEXTURE_FILTER_NEAREST,"fishing pixel filter")
	var before: Dictionary = world.state.snapshot()
	var scaled := 0
	for sheet in Art.SHEETS:
		var raw := Art.texture(sheet)
		var reduced := Art.world_texture(sheet)
		check(raw!=null and reduced!=null,"both textures "+sheet)
		if raw==null or reduced==null: continue
		var actual := reduced.get_size()/raw.get_size()
		if actual.x<0.99 and actual.y<0.99: scaled+=1
		check(actual.x<=1.0 and actual.y<=1.0 and actual.x>0 and actual.y>0,"bounded sample grid "+sheet)
		check(reduced==Art.world_texture(sheet),"cache reuse "+sheet)
		if sheet in Art.BACKDROPS: continue
		var count := 3 if sheet=="yeon_home" else 2 if sheet in ["yeon_school","sports"] else 8 if sheet=="yeon_folk" else 6 if sheet in Art.SIX or sheet in ["civic","wildlife","road_farmer","staff_public","yeon_brides","yeon_portraits"] else 12 if sheet=="road_extra" or sheet in Art.TWELVE else 4 if sheet in Art.FOUR else (8 if sheet in ["road_east","road_south","road_north","park","terrain","mounts","fishes","catches","hillside","bluebay"] else 16)
		for index in range(count):
			var orig := Art.source_box(sheet,index)
			var pixel := Art.world_source_box(sheet,index)
			check(pixel.has_area() and pixel.position.is_equal_approx(orig.position*actual) and pixel.size.is_equal_approx(orig.size*actual) and pixel.end.x<=reduced.get_width()+0.01 and pixel.end.y<=reduced.get_height()+0.01,"same sprite footprint "+sheet+" "+str(index))
		check(raw==Art.texture(sheet),"source texture unaffected "+sheet)
	check(world.state.snapshot()==before,"rendering cache does not touch save state")
	if DisplayServer.get_name()!="headless":
		check(scaled==Art.SHEETS.size(),"all gameplay textures reduced in real GL")
	print("WORLD ART: %d/%d checks, %d/%d textures reduced" % [checks-failures,checks,scaled,Art.SHEETS.size()])
	world.queue_free()
	await process_frame
	world=null
	Art.clear_cache()
	quit(int(failures>0))
