extends SceneTree
## Exercise the same view and input handlers that run on the west field.
## With a display, append -- --capture to write the comparison to user://house55.
## All fixtures are in memory. No game save or user's settings are loaded.
const Farm=preload("res://scripts/game_state.gd")
const View=preload("res://scripts/crop_enterprise_view.gd")
const OUTPUT:="user://house55/"
var ui:=View.new()
var capture:=false
var rendered:=false
var checks:=0
var errors:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL ",what)

func key(code:int,down:=true,release:=true)->void:
	if down:
		var press:=InputEventKey.new()
		press.keycode=code as Key
		press.pressed=true
		root.push_input(press,true)
	if release:
		var up:=InputEventKey.new()
		up.keycode=code as Key
		up.pressed=false
		root.push_input(up,true)

func inspect(stage:int,mode:String)->void:
	var label:="%d_%s"%[stage,mode]
	var task=ui._task
	check(ui.visible and ui._row.tier==stage,label+" farm")
	if mode=="overview":
		check(not task.visible and (stage==0 or ui._row.ready),label+" overview")
	else:
		check(task.visible and task._tier==stage and task.hands.mode==mode,label+" closeup")
	if not rendered:return
	ui.queue_redraw()
	task.queue_redraw()
	await RenderingServer.frame_post_draw
	if mode=="overview":
		check(ui._art.tier==stage,label+" panorama")
	else:
		check(task._garden.tier==stage and task._bed.tier==stage,label+" matching foreground and background")
	if capture:
		var image:=root.get_texture().get_image()
		check(not image.is_empty() and image.save_png(OUTPUT+label+".png")==OK,"write "+label)

func inspect_offer(stage:int,kind:String)->void:
	var label:="%d_%s"%[stage,kind]
	check(ui._confirm==kind and ui.visible and not ui._task.visible,label+" confirmation")
	if not capture:return
	ui.queue_redraw()
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	check(not image.is_empty() and image.save_png(OUTPUT+label+".png")==OK,"write "+label)

func visit(stage:int)->void:
	var f:=Farm.new()
	f.start_farm()
	f.coins=3000000
	f.enterprise.in_tier=1 if stage else 0
	f.enterprise.growing_days=1200 if stage else 0
	f.enterprise.cycles=80 if stage else 0
	f.enterprise.tier=stage
	f.day=2
	f.minute_of_day=650
	var crop:="tomato" if stage>=2 else "carrot"
	check(ui.open_view(f),"open")
	ui._listen=false
	ui.set_process(false)
	ui._clock=1.25
	for i in ui._choices.size():
		if ui._pick==crop:break
		key(KEY_RIGHT)
	check(ui._row.crop==crop,"crop selection")
	var initial:=f.snapshot()
	if stage<6:
		key(KEY_U)
		await inspect_offer(stage,"upgrade")
		key(KEY_ESCAPE)
		check(ui._confirm.is_empty() and initial==f.snapshot(),"dismiss upgrade without debit")
	key(KEY_SPACE)
	if stage:
		await inspect_offer(stage,"act")
		key(KEY_ENTER)
	ui._task.set_process(false)
	ui._task.hands.advance(1.6)
	await inspect(stage,"sow")
	key(KEY_ESCAPE)
	check(ui.visible and not ui._task.visible and initial==f.snapshot(),"cancel sowing without debit")
	key(KEY_SPACE)
	if stage:key(KEY_ENTER)
	ui._task.set_process(false)
	# Practice transitions immediately. The other crops grow on later dates.
	for hole in 4:
		ui._task._process(.7 if hole==0 else .9)
		key(KEY_SPACE)
	ui._task._process(.6)
	if stage:
		check(f.enterprise.crop==crop and f.enterprise.touch==32,"sown")
		f.day=5
		ui._refresh()
		key(KEY_SPACE)
		ui._task.set_process(false)
	if stage<5:
		key(KEY_SPACE,true,false)
		ui._task.hands.advance(.52)
		await inspect(stage,"water")
		ui._task._process(.18)
		key(KEY_SPACE,false,true)
		for i in 2:
			key(KEY_SPACE,true,false)
			ui._task._process(.7)
			key(KEY_SPACE,false,true)
		ui._task._process(.6)
		if stage:check(f.enterprise.touch==50,"watered")
	else:
		check(not ui._task.visible and ui._row.care==2,"sensor irrigation")
	if stage:
		# The same rainy day and time at every tier, including the open field.
		f.day=16
		f.minute_of_day=660
		check(f.weather_name()=="Rain","rainy reference day")
		ui._refresh()
		ui._process(4.0)
		await inspect(stage,"overview")
		key(KEY_SPACE)
	ui._task.set_process(false)
	key(ui._hands.KEYS[ui._hands.target()])
	ui._task.hands.advance(.62)
	await inspect(stage,"harvest")
	key(KEY_ESCAPE)
	check(not ui._task.visible and ui.visible,"cancel harvest")
	check(f.enterprise.cycles==(80 if stage else 0) and (f.enterprise.ready(f) if stage else initial==f.snapshot()),"no loss on cancel")
	if not stage:
		ui._process(4.0)
		await inspect(stage,"overview")
	key(KEY_ESCAPE)
	check(not ui.visible and not ui._task.visible,"return to walk")

func run()->void:
	capture="--capture" in OS.get_cmdline_user_args()
	rendered=DisplayServer.get_name()!="headless"
	if capture:
		var out:=ProjectSettings.globalize_path(OUTPUT)
		check(rendered and DirAccess.make_dir_recursive_absolute(out)==OK,"capture requires display and writable output")
		print("Output ",out)
	root.add_child(ui)
	for stage in 7:await visit(stage)
	ui.queue_free()
	await process_frame
	print("GREENHOUSE VIEW ",checks," checks, ",errors," failures")
	quit(int(errors>0))
