extends SceneTree
## Drive the playable title through both completion paths. No established save
## is opened, advanced or replaced by our dialogue.
const Menu := preload("res://scripts/dawn_menu.gd")
const Story := preload("res://scripts/homecoming.gd")
var starts := 0
var resumes := 0
var errors:Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok:bool,label:String) -> void:
	if not ok: errors.append(label)

func tap(code:Key,echo:=false) -> void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=code
		e.pressed=down
		e.echo=echo
		root.push_input(e,true)

func click(point:Vector2) -> void:
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.position=point
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
		root.push_input(event,true)

func run() -> void:
	var menu:=Menu.new()
	root.add_child(menu)
	menu.start_new.connect(func():starts+=1)
	menu.resume_manual.connect(func():resumes+=1)
	menu.present(true,{"ok":false,"error":"빈 기록"},true)
	menu._select(2)
	check(resumes==1 and menu.prologue==null,"returning farmer bypasses prologue")
	menu._select(0)
	check(starts==0 and menu.prologue==null,"require protection of earlier night")
	menu._select(0)
	var clip:Story=menu.prologue
	check(clip!=null and starts==0,"wait until arrival")
	if clip != null:
		clip.set_process(false)
		tap(KEY_N)
		tap(KEY_V)
		tap(KEY_SPACE,true)
		check(clip.shot==0 and menu.visit_until==0,"underlying menu and repeats blocked")
		tap(KEY_ENTER)
		check(clip.shot==1,"advance")
		tap(KEY_LEFT)
		check(clip.shot==0,"reread")
		clip._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		clip._process(20.0)
		check(clip.shot==0,"focus loss pauses story")
		clip._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		for i in Story.SHOTS.size():
			check(clip.shot==i and starts==0,"frame %d"%i)
			clip._process(Story.SHOTS[i][0]+.01)
		check(starts==1 and menu.prologue==null,"arrive once by autoplay")
		clip._process(12)
		check(starts==1,"no duplicate during release")
	menu.present(false,{"ok":false},false)
	menu.reduced=true
	menu._select(0)
	check(menu.prologue.reduced,"reduced motion")
	tap(KEY_ESCAPE)
	check(starts==2 and menu.prologue==null,"Escape skips, still starts")
	menu._select(0)
	click(Vector2(200,150))
	check(menu.prologue != null and menu.prologue.shot==1,"left click advances")
	click(Story.SKIP.get_center())
	check(starts==3 and menu.prologue==null,"visible skip target")
	menu.hide()
	menu.queue_free()
	await process_frame
	for problem in errors:printerr("FAIL ",problem)
	print("HOMECOMING ",errors.size()," failures")
	quit(int(not errors.is_empty()))
