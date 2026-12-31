extends SceneTree
const Art = preload("res://scripts/minhwa_art.gd")
func _initialize() -> void:
	var failures := 0
	var count := 0
	for sheet in Art.SHEETS:
		var texture := Art.texture(sheet)
		if texture == null:
			printerr("FAIL missing art ",sheet)
			failures += 1
			continue
		if sheet in Art.BACKDROPS:
			if texture.get_width() < 1000: failures += 1
			continue
		var seen := {}
		for index in range(3 if sheet=="yeon_home" else 2 if sheet in ["yeon_school","sports"] else 8 if sheet=="yeon_folk" else 6 if sheet in Art.SIX or sheet in ["civic","wildlife","road_farmer","staff_public","yeon_brides","yeon_portraits"] else 12 if sheet=="road_extra" or sheet in Art.TWELVE else 4 if sheet in Art.FOUR else (8 if sheet in ["road_east","road_south","road_north","park","terrain","mounts","fishes","catches","hillside","bluebay"] else 16)):
			var box := Art.source_box(sheet,index)
			if not box.has_area() or box.position.x < 0 or box.position.y < 0 or box.end.x > texture.get_width() or box.end.y > texture.get_height() or seen.has(box):
				printerr("FAIL invalid slice ",sheet," ",index)
				failures += 1
			seen[box] = true
			count += 1
	if not FileAccess.file_exists("res://assets/minhwa/layout.json"):
		printerr("FAIL missing atlas layout")
		failures += 1
	print("minhwa atlas: ",count," slices, ",failures," failures")
	quit(int(failures > 0))
