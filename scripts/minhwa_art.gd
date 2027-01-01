extends RefCounted
## Original minhwa atlas renderer. No authoritative state is modified.
## Textures are imported by Godot; use precomputed content boxes so every
## transparent sprite is anchored by its visible feet rather than sheet padding.
const FOUR := ["pumps","yeon_days","legends","season_places","housing","ranch_front","homesteads","ranch_extensions","porch","porch_objects"]
const TWELVE := ["orchard","pastimes","dining_street","trade_sites"]
const SIX := ["high","culture","room_public","room_food","room_life","sign_civic"]
const SHEETS := ["orchard","pastimes","sports","high","road_east","road_south","road_north","road_farmer","road_extra","pumps","park","culture","homely","desks","interiors","room_public","room_food","room_life","sign_civic","sign_lane","staff_public","yeon_home","yeon_brides","yeon_days","yeon_portraits","yeon_folk","yeon_school","jangteo","cafe","wildfoods","bluebay","blueboat","bluerocks","moonsea","wildlife","catches","hillside","seafront","legends","civic","dining_street","trade_sites","village_life","bapsang","implements","supplies","market_life","snow_friends","outings","courtyard","season_places","homesteads","ranch_extensions","porch","porch_objects","characters","animals","world_objects","crops","terrain","fishing","mounts","fishes","spirits","mine_props","cavern","housing","ranch_cow","ranch_coop","ranch_grazing","ranch_front","neighbors","pond","reservoir","grazing_summer","grazing_autumn","grazing_winter"]
const BACKDROPS := ["blueboat","bluerocks","moonsea","seafront","fishing","cavern","ranch_cow","ranch_coop","ranch_grazing","pond","reservoir","grazing_summer","grazing_autumn","grazing_winter"]
# Presentation-only pixel sampling. Source artwork is retained intact for
# book illustrations and future high-resolution rendering. Each gameplay
# sheet is cached as a smaller texture suited to its in-world footprint,
# then sampled with nearest filtering to make the painted silhouettes
# slightly more blocky without affecting HUD type or movement.
const WORLD_SCALE := {"orchard":0.54,"pastimes":0.62,"sports":0.55,"high":0.55,
	"road_east":0.54,"road_south":0.54,"road_north":0.54,"road_farmer":0.54,"road_extra":0.54,"pumps":0.54,"park":0.54,"culture":0.54,
	"homely":0.50,
	"desks":0.5, "interiors":0.5,
	"room_public":0.70, "room_food":0.70, "room_life":0.70, "sign_civic":0.35, "sign_lane":0.35, "staff_public":0.62,
	"yeon_home":0.54, "yeon_brides":0.52, "yeon_days":0.76, "yeon_portraits":0.78, "yeon_folk":0.37, "yeon_school":0.25,
	"jangteo":0.48,
	"cafe":0.52,"wildfoods":0.36,"bluebay":0.40,"blueboat":0.81,"bluerocks":0.81,"moonsea":0.81,
	"wildlife":0.27,"catches":0.32,"hillside":0.53,"seafront":0.80,
	"legends":0.36,"civic":0.32,"dining_street":0.44,"trade_sites":0.44,
	"village_life":0.42,"bapsang":0.45,"implements":0.29,"supplies":0.28,"market_life":0.37,
	"snow_friends":0.34,"outings":0.36,"courtyard":0.38,"season_places":0.78,
	"homesteads":0.38,"ranch_extensions":0.34,"porch":0.82,"porch_objects":0.25,
	"characters":0.20,"animals":0.39,"crops":0.23,"world_objects":0.40,
	"grazing_summer":0.64,"grazing_autumn":0.64,"grazing_winter":0.64,
	"neighbors":0.31,"pond":0.52,"reservoir":0.52,
	"ranch_front":0.28,"ranch_cow":0.52,"ranch_coop":0.52,"ranch_grazing":0.52,
	"housing":0.30,"terrain":0.24,"mounts":0.23,"fishes":0.25,
	"spirits":0.22,"mine_props":0.23,"fishing":0.43,"cavern":0.43
}
static var _textures: Dictionary = {}
static var _world_textures: Dictionary = {}
static var _boxes: Dictionary = {}
static var _manifest_loaded := false

static func _manifest() -> void:
	if _manifest_loaded: return
	_manifest_loaded = true
	if FileAccess.file_exists("res://assets/minhwa/layout.json"):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://assets/minhwa/layout.json"))
		if parsed is Dictionary: _boxes = parsed

static func texture(sheet: String) -> Texture2D:
	if not SHEETS.has(sheet): return null
	if not _textures.has(sheet):
		var path := "res://assets/minhwa/" + sheet + ".webp"
		_textures[sheet] = load(path) if ResourceLoader.exists(path) else null
	return _textures[sheet] as Texture2D

static func world_texture(sheet: String) -> Texture2D:
	if _world_textures.has(sheet): return _world_textures[sheet] as Texture2D
	var original := texture(sheet)
	if original == null: return null
	var source := original.get_image()
	var scale := float(WORLD_SCALE.get(sheet,1.0))
	if source == null or source.is_empty() or scale >= 1.0:
		_world_textures[sheet] = original
		return original
	if source.is_compressed() and source.decompress() != OK:
		_world_textures[sheet] = original
		return original
	# Downsampling is a rendering cache, never a modification of the file.
	# Smoothly aggregate fine brush texture at the smaller native pixel grid;
	# nearest sampling on the destination exposes those discrete art pixels.
	source.resize(maxi(1,roundi(original.get_width()*scale)),maxi(1,roundi(original.get_height()*scale)),Image.INTERPOLATE_LANCZOS)
	var reduced := ImageTexture.create_from_image(source)
	_world_textures[sheet] = reduced if reduced != null else original
	return _world_textures[sheet] as Texture2D

static func world_source_box(sheet: String,index: int) -> Rect2:
	var original := texture(sheet)
	var reduced := world_texture(sheet)
	if original == null or reduced == null: return Rect2()
	var rect := source_box(sheet,index)
	var factor := reduced.get_size()/original.get_size()
	return Rect2(rect.position*factor,rect.size*factor)

static func uses_world_pixels(c: CanvasItem) -> bool:
	return c.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST

static func clear_cache() -> void:
	# Release art handles during world teardown; imported assets reload when needed.
	_textures.clear()
	_world_textures.clear()
	_boxes.clear()
	_manifest_loaded = false

static func source_box(sheet: String,index: int) -> Rect2:
	_manifest()
	var tex := texture(sheet)
	if tex == null: return Rect2()
	var cols := 3 if sheet in ["road_extra","yeon_home","civic","wildlife","road_farmer","staff_public","yeon_brides","yeon_portraits"] else 2 if sheet in SIX or sheet in FOUR or sheet in ["yeon_school","sports"] else 4
	var rows := 1 if sheet in ["yeon_home","yeon_school","sports"] else 2 if sheet in ["civic","wildlife","road_farmer","staff_public","yeon_brides","yeon_portraits","yeon_folk"] else 3 if sheet in SIX or sheet in TWELVE else 2 if sheet in FOUR or sheet in ["road_east","road_south","road_north","park","terrain","mounts","fishes","catches","hillside","bluebay"] else 4
	if index < 0 or index >= rows*cols: return Rect2()
	if _boxes.has(sheet) and index < _boxes[sheet].size():
		var v: Array = _boxes[sheet][index]
		if v.size()==4:
			return Rect2(float(v[0]),float(v[1]),float(v[2]),float(v[3]))
	var cw := float(tex.get_width())/float(cols)
	var ch := float(tex.get_height())/float(rows)
	return Rect2(Vector2(float(index%cols)*cw+1.0,floorf(float(index)/float(cols))*ch+1.0),Vector2(cw-2,ch-2))

static func sprite(c, sheet: String, index: int, bounds: Rect2, tint: Color = Color.WHITE, fit: bool = true, flip_x: bool = false) -> bool:
	if not c is CanvasItem or bounds.size.x <= 0 or bounds.size.y <= 0: return false
	if sheet=="animals" and index==3 and texture("neighbors")!=null:
		sheet = "neighbors"
		index = 0
	var pixel := uses_world_pixels(c)
	var tex := world_texture(sheet) if pixel else texture(sheet)
	if tex == null: return false
	var source := world_source_box(sheet,index) if pixel else source_box(sheet,index)
	if source.size.x < 1.0 or source.size.y < 1.0: return false
	var dest := bounds
	if fit:
		var scale := minf(bounds.size.x/source.size.x,bounds.size.y/source.size.y)
		var sz := source.size * scale
		dest = Rect2(Vector2(bounds.get_center().x-sz.x*0.5,bounds.end.y-sz.y),sz)
	# Godot flips the destination texture in place when its size is negative.
	# Keep the left edge and the actor foot anchor fixed.
	if flip_x:
		dest.size.x = -dest.size.x
	c.draw_texture_rect_region(tex,dest,source,tint,false,true)
	return true

static func tile(c,index: int,bounds: Rect2,tint: Color = Color.WHITE,tile_size: float = 96.0) -> bool:
	if not c is CanvasItem or bounds.size.x <= 0 or bounds.size.y <= 0: return false
	var pixel := uses_world_pixels(c)
	var tex := world_texture("terrain") if pixel else texture("terrain")
	if tex == null: return false
	var source := world_source_box("terrain",index) if pixel else source_box("terrain",index)
	if source.size.x < 1.0 or source.size.y < 1.0: return false
	var step := clampf(tile_size,16.0,512.0)
	# World-aligned repeat: two adjacent terrain rectangles refer to the
	# same brushwork phase; partial boundary tiles never spill into paths.
	var x0 := floorf(bounds.position.x/step)*step
	var y0 := floorf(bounds.position.y/step)*step
	var y := y0
	while y < bounds.end.y:
		var x := x0
		while x < bounds.end.x:
			var full := Rect2(x,y,step,step)
			var dest := full.intersection(bounds)
			if dest.has_area():
				var off := (dest.position-full.position)/step
				var fraction := dest.size/step
				var crop := Rect2(source.position+off*source.size,fraction*source.size)
				c.draw_texture_rect_region(tex,dest,crop,tint,false,true)
			x += step
		y += step
	return true

static func fishing_background(c,bounds: Rect2,tint: Color = Color.WHITE,location: String = "산골 계곡") -> bool:
	var water: String = {"산울 낚시터":"reservoir","솔내강":"fishing","달숨섬":"moonsea","동해 갯바위":"bluerocks","동해 앞바다":"blueboat","동해 방파제":"seafront","동해 바닷가":"seafront","산골 연못":"pond","호수와 댐":"reservoir"}.get(location,"fishing")
	if texture(water) == null: water = "fishing"
	return backdrop(c,water,bounds,tint,0.68)

static func backdrop(c,sheet: String,bounds: Rect2,tint: Color = Color.WHITE,vertical_bias: float = 0.5) -> bool:
	if not c is CanvasItem or not bounds.has_area(): return false
	var tex := world_texture(sheet) if uses_world_pixels(c) else texture(sheet)
	if tex == null: return false
	var w := float(tex.get_width())
	var h := float(tex.get_height())
	# Wide crop biased downward: bank and open water are always visible.
	var crop_h := minf(h,w*bounds.size.y/bounds.size.x)
	var crop_w := minf(w,h*bounds.size.x/bounds.size.y)
	var crop := Rect2((w-crop_w)*0.5,(h-crop_h)*clampf(vertical_bias,0.0,1.0),crop_w,crop_h)
	c.draw_texture_rect_region(tex,bounds,crop,tint,false,true)
	return true


# The same elevation appears on the farm and in the animal house register.
static func ranch_sprite(c: CanvasItem, id: String, level: int, bounds: Rect2) -> bool:
	var expanded := {"cow":0,"coop":1,"rabbit":2,"pig":3}
	if level > 1:
		if id == "grazing" and sprite(c,"ranch_front",2,bounds): return true
		if expanded.has(id) and sprite(c,"ranch_extensions",expanded[id],bounds): return true
	if id in ["cow","coop"] and sprite(c,"ranch_front",0 if id=="cow" else 1,bounds):
		return true
	var small := {"coop":0,"grazing":1,"rabbit":2,"pig":3}
	return small.has(id) and sprite(c,"housing",small[id],bounds)

const CATCHES:=["fish_crucian","fish_carp","fish_catfish","fish_mandarin","fish_mackerel","fish_rockfish","fish_flounder","fish_black_porgy"]
const OFFSHORE:=["fish_red_bream","fish_yellowtail","fish_knifejaw","fish_blue_spot","fish_moonfin","fish_star"]
static func catch_box(item:String)->Rect2:
	if item in OFFSHORE: return source_box("bluebay",OFFSHORE.find(item))
	if item in CATCHES: return source_box("catches",CATCHES.find(item))
	return source_box("fishes",["fish_minnow","fish_pale_chub","fish_dark_chub","fish_shiner","fish_gudgeon","fish_mountain_trout"].find(item))

static func catch_sprite(c,item:String,rect:Rect2,tint:Color=Color.WHITE)->bool:
	if item in OFFSHORE: return sprite(c,"bluebay",OFFSHORE.find(item),rect,tint,false)
	var index:=CATCHES.find(item)
	if index>=0: return sprite(c,"catches",index,rect,tint,false)
	var old:=["fish_minnow","fish_pale_chub","fish_dark_chub","fish_shiner","fish_gudgeon","fish_mountain_trout"].find(item)
	return old>=0 and sprite(c,"fishes",old,rect,tint,false)
