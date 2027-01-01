extends SceneTree
const Main=preload("res://scenes/main.tscn")
const Art=preload("res://scripts/minhwa_art.gd")
var failures:=0
var checks:=0

func _initialize()->void:run.call_deferred()

func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",why)

func tap(k:int)->void:
	var ev:=InputEventKey.new()
	ev.physical_keycode=k
	for down in [true,false]:
		ev.pressed=down
		root.push_input(ev,true)

func run()->void:
	var m=Main.instantiate()
	root.add_child(m)
	m.title_screen.hide()
	var f=m.state
	var page=m.heirloom_view
	var w=m.winter
	var region=m.regions
	f.start_farm()
	f.companion.adopt("cat")
	m.music.stop()
	tap(KEY_F11)
	check(not w.visible,"spring")
	tap(KEY_F10)
	check(page.visible and page.tab==0 and not w.visible,"home jars")
	var before:Dictionary=f.snapshot()
	tap(KEY_E)
	tap(KEY_SPACE)
	tap(KEY_ESCAPE)
	check(page.visible and page.confirm==0 and f.snapshot()==before,"cancel order charge")
	tap(KEY_ESCAPE)
	tap(KEY_3)
	tap(KEY_SPACE)
	check(page.visible and f.heirloom.land.fields.is_empty() and f.snapshot()==before,"no forest sow at home")
	tap(KEY_ESCAPE)
	f.day=57
	f.coins=5000
	region.open_region(f,"backmountain")
	tap(KEY_F10)
	tap(KEY_SPACE)
	check(page.visible and region.suspended and f.heirloom.land.fields.is_empty(),"mountain trail excluded")
	tap(KEY_ESCAPE)
	region.avatar=Vector2(670,210)
	tap(KEY_F10)
	tap(KEY_1)
	tap(KEY_SPACE)
	check(page.tab==2 and f.heirloom.land.fields.size()==1,"mountain sow, no remote jar access")
	tap(KEY_G)
	check(not region.suspended and region.sam_markers.zone=="backmountain","trail marker")
	tap(KEY_X)
	check(region.sam_markers.zone=="","clear trail marker")
	tap(KEY_ESCAPE)
	f.day=91
	tap(KEY_F11)
	check(w.visible and not w.snow and not page.visible,"winter shuttle")
	tap(KEY_TAB)
	check(w.snow and w.choice==0,"change venue")
	tap(KEY_2)
	tap(KEY_SPACE)
	check(w.playing and w.choice==1,"board")
	var t:float=w.sport.time
	w._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	w._process(.1)
	check(w.sport.time==t,"focus pauses clock")
	w._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	tap(KEY_ESCAPE)
	check(w.visible and not w.playing and not f.winter_log.last,"cancel gives no score")
	tap(KEY_ESCAPE)
	for snow in [false,true]:
		var id:="backmountain" if snow else "village"
		var gate:Vector2=f.winter_log.SLOPE if snow else f.winter_log.RINK
		region.open_region(f,id)
		region.avatar=gate+Vector2(0,16)
		check(not region.blocked(region.avatar),"reachable entrance "+id)
		tap(KEY_E)
		check(w.visible and w.snow==snow and region.suspended,"open on site "+id)
		for i in 3:
			tap(KEY_1+i)
			tap(KEY_SPACE)
			for j in 400:
				if not w.playing:break
				w._process(.06)
			check(not w.playing and w.last_score>=0 and f.winter_log.last==91,"complete "+id+str(i))
		tap(KEY_ESCAPE)
		check(not w.visible and not region.suspended,"return to "+id)
		tap(KEY_ESCAPE)
	check(not region.visible and not m._modal_open(),"arrive back home")
	m.queue_free()
	await process_frame
	Art.clear_cache()
	print("LONG PLAY VIEW ",checks," checks, ",failures," failures")
	quit(int(failures>0))
