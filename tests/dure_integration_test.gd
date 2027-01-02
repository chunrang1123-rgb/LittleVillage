extends SceneTree
## Exercise the same routes, controls and save format that the player uses.
## Never read or write a player's normal slots.
const Main=preload("res://scenes/main.tscn")
var checks:=0
var errors:=0
var world
var farm
var town
var panel

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<=12:printerr("FAIL dure ",why)

func tap(code:int)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.physical_keycode=code
		e.keycode=code
		e.pressed=down
		root.push_input(e,true)

func farm_preview()->void:
	tap(KEY_F6)
	check(world.paddy_view.visible and not panel.visible,"F6 still opens paddy")
	tap(KEY_END)
	check(world.paddy_view.visible and not panel.visible,"paddy owns its input")
	tap(KEY_ESCAPE)
	var before:Dictionary=farm.snapshot()
	tap(KEY_END)
	check(panel.visible and not panel.town and world._modal_open(),"preview from home")
	tap(KEY_F6)
	tap(KEY_M)
	tap(KEY_SEMICOLON)
	world._physics_process(15.0)
	check(panel.visible and not world.paddy_view.visible and not world.wardrobe_view.visible and not world.atlas.visible,"preview owns its input")
	tap(KEY_1)
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	check(farm.snapshot()==before,"neither preview nor a remote donation changes the farm clock or inventory")
	tap(KEY_END)
	check(not panel.visible and not world._modal_open(),"close preview")

func visit_square()->void:
	check(town.open_region(farm,"village"),"enter village")
	var entry:Vector2=town.avatar
	tap(KEY_END)
	check(not panel.visible and town.avatar==entry and not world.dure_at_square(),"no teleport or remote contribution from village gate")
	tap(KEY_M)
	check(town.guide.visible,"open map")
	tap(KEY_J)
	check(town.guide.strolling and not town.suspended,"start walk to spring")
	for step in 480:
		if not town.guide.strolling:break
		town.guide.step_walk(86,.07)
	check(world.dure_at_square() and not town.blocked(town.avatar),"walking route ends in range on traversable ground")
	var here:Vector2=town.avatar
	tap(KEY_END)
	check(panel.visible and panel.town and town.suspended,"open at square")
	var before:Dictionary=farm.snapshot()
	tap(KEY_SEMICOLON)
	tap(KEY_M)
	town._process(.5)
	world._physics_process(10.0)
	check(not town.guide.visible and not world.wardrobe_view.visible and farm.snapshot()==before and town.avatar==here,"town and clock pause")
	tap(KEY_1)
	tap(KEY_ENTER)
	check(farm.snapshot()==before,"one key only previews")
	tap(KEY_ESCAPE)
	check(panel.visible and town.suspended and farm.snapshot()==before,"cancel confirmation without leaving square")
	tap(KEY_ENTER)
	# An external reposition between preview and confirmation must void the offer.
	town.avatar=entry
	tap(KEY_ENTER)
	check(farm.snapshot()==before,"re-check proximity on commit")
	town.avatar=here
	if panel.visible:tap(KEY_END)
	check(town.visible and not town.suspended and not panel.visible,"End resumes town")
	tap(KEY_END)
	tap(KEY_1)
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	check(farm.item_count("carrot")==1 and farm.dure.level(0)==1 and farm.dure.pending()==0,"spend one carrot on the seed cupboard")
	check(farm.dure.memory(farm,0).contains("당근") and farm.neighborhood.help==1,"remember the actual produce and record one day of neighbor work")
	var after:Dictionary=farm.snapshot()
	tap(KEY_2)
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	check(after==farm.snapshot() and farm.dure.level(1)==0,"no second project on the same day")
	tap(KEY_ESCAPE)
	check(town.visible and not town.suspended and not panel.visible and town.avatar==here,"Escape resumes square")
	dialogue_after_donation()
	tap(KEY_ESCAPE)
	check(not town.visible and not world._modal_open(),"back home")

func dialogue_after_donation()->void:
	var before:Dictionary=farm.snapshot()
	var chat=town.chat
	var met:={}
	for who in town.residents():
		if who.id not in ["farmer","spring_1"]:continue
		met[who.id]=true
		chat.open(town,who,who.line)
		if who.id=="farmer":
			check(chat.replies[0][0]=="두레 소식" and chat.replies[0][2].contains("당근"),"farmer remembers donated carrot")
			var report:Dictionary=farm.Rates.news(farm,farm.day,true)
			check(chat.replies[1][0]=="올해 급식" and chat.replies[1][2]==report.text,"annual forecast stays in the second reply")
			tap(KEY_1)
			tap(KEY_ENTER)
			check(chat.turn==2 and chat.topic==0,"read the farmer's reply")
		else:
			check(chat.lead==farm._season_index() and chat.replies[1][0]=="이웃 소식","spring gossip still offers a seasonal lead")
			tap(KEY_2)
			tap(KEY_ENTER)
			check(chat.turn==2 and chat.story==farm._season_index(),"reading the lead unlocks the walk")
		tap(KEY_ENTER)
		check(chat.name_tag=="" and town.visible,"return to square after conversation")
	check(met.size()==2 and farm.snapshot()==before,"both neighbours can talk without awarding another gift")

func claim_after_sleep()->void:
	var before:Dictionary=farm.snapshot()
	tap(KEY_END)
	tap(KEY_ENTER)
	check(farm.snapshot()==before,"no same-day gift")
	tap(KEY_ESCAPE)
	check(world._save_game(),"save donation")
	farm.sleep_until_morning()
	check(world._load_game() and farm.dure.pending()==0 and farm.day==before.day,"restore real game slot before delivery")
	farm.sleep_until_morning()
	farm.sleep_until_morning()
	check(farm.dure.info(farm,0,false).action=="claim","uncollected gift lasts past the next morning")
	tap(KEY_END)
	check(panel.visible and panel.selected==0,"open on the waiting gift")
	var seeds:int=farm.item_count("lettuce_seed")
	tap(KEY_ENTER)
	check(farm.item_count("lettuce_seed")==seeds+1 and farm.dure.pending()==-1 and farm.dure.level(0)==1,"collect spring seeds without losing progress")
	var claimed:Dictionary=farm.snapshot()
	tap(KEY_ENTER)
	check(farm.snapshot()==claimed,"no duplicate gift")
	tap(KEY_ESCAPE)
	check(world._save_game() and world._load_game() and farm.dure.pending()==-1 and farm.dure.level(0)==1,"collected state survives save rotation")

func run()->void:
	world=Main.instantiate()
	var prefix:="user://dure_%d_%d_"%[OS.get_process_id(),Time.get_ticks_usec()]
	world.options_path=prefix+"prefs.cfg"
	world.manual_path=prefix+"manual.json"
	world.night_path=prefix+"night.json"
	root.add_child(world)
	world.set_physics_process(false)
	world.title_screen.hide()
	world.music.stop()
	town=world.regions
	town.listen(false)
	panel=world.dure_view
	farm=world.state
	farm.start_farm()
	farm.companion.adopt("cat")
	farm.minute_of_day=631
	farm.add_item("carrot",2)
	farm.add_item("wood",2)
	world._refresh_land()
	farm_preview()
	if errors==0:visit_square()
	if errors==0:claim_after_sleep()
	for suffix in ["",".bak",".rollback",".tmp"]:
		var path:String=world.manual_path+suffix
		if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	world.free()
	print("dure integration ",checks," checks, ",errors," failures")
	quit(1 if errors else 0)
