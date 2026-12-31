extends RefCounted
## Original minhwa atlas renderer. No authoritative state is modified.
## Textures are imported by Godot; use precomputed content boxes so every
## transparent sprite is anchored by its visible feet rather than sheet padding.
const SHEETS := ["characters","animals","world_objects","crops","terrain","fishing","mounts","fishes","spirits","mine_props","cavern","housing"]
static var _textures: Dictionary = {}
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

static func clear_cache() -> void:
	# Release art handles during world teardown; imported assets reload when needed.
	_textures.clear()
	_boxes.clear()
	_manifest_loaded = false

static func source_box(sheet: String,index: int) -> Rect2:
	_manifest()
	var tex := texture(sheet)
	if tex == null: return Rect2()
	var cols := 2 if sheet=="housing" else 4
	var rows := 2 if sheet in ["terrain","mounts","fishes","housing"] else 4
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
	var tex := texture(sheet)
	if tex == null: return false
	var source := source_box(sheet,index)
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
	var tex := texture("terrain")
	if tex == null: return false
	var source := source_box("terrain",index)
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

static func fishing_background(c,bounds: Rect2,tint: Color = Color.WHITE) -> bool:
	return backdrop(c,"fishing",bounds,tint,0.68)

static func backdrop(c,sheet: String,bounds: Rect2,tint: Color = Color.WHITE,vertical_bias: float = 0.5) -> bool:
	if not c is CanvasItem or not bounds.has_area(): return false
	var tex := texture(sheet)
	if tex == null: return false
	var w := float(tex.get_width())
	var h := float(tex.get_height())
	# Wide crop biased downward: bank and open water are always visible.
	var crop_h := minf(h,w*bounds.size.y/bounds.size.x)
	var crop_w := minf(w,h*bounds.size.x/bounds.size.y)
	var crop := Rect2((w-crop_w)*0.5,(h-crop_h)*clampf(vertical_bias,0.0,1.0),crop_w,crop_h)
	c.draw_texture_rect_region(tex,bounds,crop,tint,false,true)
	return true
