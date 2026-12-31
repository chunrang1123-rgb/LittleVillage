extends SceneTree
## Verify key and mouse routing, clock, sale and cure through the actual main scene.
const Scene=preload("res://scenes/main.tscn")
const D=preload("res://scripts/district.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var failures:=0
var checks:=0
func _initialize()->void:
	run.call_deferred()
func expect(ok:bool,description:String)->void:
	checks+=1
	if not ok:
		printerr("FAIL ",description)
		failures+=1
func tap(k:int)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=k
		e.physical_keycode=k
		e.pressed=down
		root.push_input(e,true)
func click(control:Control,where:Vector2)->void:
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		e.position=control.get_global_transform_with_canvas()*where
		root.push_input(e,true)
func run()->void:
	var w=Scene.instantiate()
	w.options_path="user://qa_civic.cfg"
	root.add_child(w)
	w.title_screen.hide()
	var s=w.state
	var r=w.regions
	var panel=r.counter
	s.vitals.stamina=2
	s.sleep_until_morning()
	s.vitals.damage(9)
	s.minute_of_day=623
	r.open_region(s,"village")
	for i in range(6):
		r.avatar=D.entrance(D.public_foot(i))
		expect(not r.blocked(r.avatar) and r.hint().contains(D.OFFICES[i]),"door "+str(i))
		var before:Dictionary=s.snapshot()
		tap(KEY_E)
		expect(panel.visible and panel.office==i and r.suspended and r.browsing(),"open "+str(i))
		tap(KEY_O)
		tap(KEY_M)
		w._physics_process(90.0)
		expect(not r.guide.visible and not w.skills_view.visible and s.snapshot()==before,"counter blocks shortcuts and time")
		tap(KEY_ESCAPE)
		expect(r.visible and not panel.visible and not r.suspended and before==s.snapshot(),"cancel")
		tap(KEY_E)
		if i%2==0: tap(KEY_ENTER)
		else: click(panel,panel.BUTTON.get_center())
		var after:Dictionary=s.snapshot()
		expect(after!=before and panel.receipt!="","committed "+str(i))
		tap(KEY_ENTER)
		expect(s.snapshot()==after and not panel.visible and not r.suspended,"receipt returns safely")
		tap(KEY_E)
		tap(KEY_SPACE)
		expect(s.snapshot()==after and panel.receipt=="","cannot claim twice")
		click(panel,panel.CLOSE.get_center())
		expect(not panel.visible and not r.suspended,"mouse close")
	expect(s.vitals.health==s.vitals.max_health and not s.civic.sick and s.vitals.stamina==s.vitals.max_stamina-8,"healed, both lessons spent")
	expect(s.career.xp("hunt")==1 and s.career.xp("forest")==1,"practice at two offices")
	s.day+=7
	s.minute_of_day=481
	r.avatar=D.entrance(D.public_foot(1))
	var old:int=s.item_count("rice_ball")
	tap(KEY_E)
	tap(KEY_ENTER)
	expect(s.item_count("rice_ball")==old and not panel.receipt,"counter closed")
	tap(KEY_ESCAPE)
	tap(KEY_T)
	expect(s.item_count("rice_ball")==old+1 and r.message.contains("주먹밥"),"carrier hands out weekly mail before counter opens")
	s.minute_of_day=671
	tap(KEY_E)
	tap(KEY_ENTER)
	expect(s.item_count("rice_ball")==old+1 and not panel.receipt,"counter respects hand delivery")
	r.close_region()
	expect(not panel.visible and not r.browsing(),"exit")
	w.queue_free()
	await process_frame
	Art.clear_cache()
	print("CIVIC VIEW ",checks," checks, ",failures," failures")
	quit(int(failures>0))
