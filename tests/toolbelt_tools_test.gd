extends SceneTree
const Belt = preload("res://scripts/toolbelt.gd")
const View = preload("res://scripts/toolbelt_view.gd")
var errors := 0
var checks := 0

class Sketch:
	var strokes := 0
	func draw_circle(_p,_r,_t,_fill,_width,_aa): strokes += 1
	func draw_colored_polygon(_points,_color): strokes += 1
	func draw_polyline(_array,_t,_w,_aa): strokes += 1
	func draw_line(_from,_to,_color,_width=1.0,_aa=false): strokes += 1

func check(condition: bool, why: String) -> void:
	checks += 1
	if not condition:
		printerr("FAIL ",why)
		errors += 1

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var path := "user://toolbelt_tools_%s.json" % Time.get_ticks_usec()
	var belt := Belt.new()
	var view := View.new()
	root.add_child(view)
	view.setup(belt,path)
	view.set_compact(true)
	var initial := view.bar_bounds()
	check(belt.save_layout(path) and belt.load_layout(path),"original layout compatible")
	check(view.handle_key(KEY_B) and view.editor_open,"open from compact rail")
	var expected := ["hoe","sickle","water","axe","saw","milk_pail","shears","egg_basket","basket","woodpack","shovel","grain_scoop","rod","pickaxe","knife","seed"]
	for i in range(expected.size()):
		check(Belt.art_index(expected[i])==i,"art mapping "+str(i))
	check(Belt.art_index("hand")==-1 and Belt.art_index("")==-1,"legacy glyphs")
	for i in range(Belt.TOOL_IDS.size()):
		var bounds := view._palette_rect(i)
		check(Rect2(17,118,605,136).encloses(bounds),"fully visible "+str(i))
		for j in range(i):
			check(not bounds.intersects(view._palette_rect(j)),"separate choices")
	var extras := ["milk_pail","shears","egg_basket","saw","basket","rod","shovel","knife","woodpack","grain_scoop"]
	view.handle_key(KEY_TAB)
	for i in range(10):
		var id: String = extras[i]
		var sketch := Sketch.new()
		view._icon(id,Vector2.ZERO,sketch)
		check(sketch.strokes>1,"fallback icon "+id)
		view.handle_key(KEY_1+i if i<9 else KEY_0)
		check(view.handle_click(view._palette_rect(Belt.TOOL_IDS.find(id)).get_center()) and belt.selected_tool()==id,"assign "+id)
	var other := Belt.new()
	check(other.load_layout(path) and other.row_slots(1)==extras and other.row_slots(0)==Belt.DEFAULT_ROWS[0],"save custom B and preserve A")
	view.handle_key(KEY_DELETE)
	check(belt.selected_tool()=="","clear")
	view.handle_key(KEY_RIGHT)
	view.handle_key(KEY_DOWN)
	check(belt.selected_tool()=="","preview is not assignment")
	view.handle_key(KEY_ENTER)
	check(belt.selected_tool()=="rod","move and commit")
	view.handle_key(KEY_ESCAPE)
	check(view.bar_bounds()==initial and not view.editor_open,"restore compact")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	view.queue_free()
	await process_frame
	print("TOOL CATALOG %d checks, %d failures" % [checks,errors])
	quit(int(errors>0))
