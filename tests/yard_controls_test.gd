extends SceneTree
const World=preload("res://scenes/main.tscn")
const State=preload("res://scripts/game_state.gd")
var checks:=0
var fails:=0
var w
var f
var ed

func _initialize()->void:run.call_deferred()

func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		fails+=1
		printerr("FAIL ",msg)

func key(k:int)->void:
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.physical_keycode=k
		event.keycode=k
		event.pressed=down
		root.push_input(event,true)

func click(pos:Vector2,button:=MOUSE_BUTTON_LEFT)->void:
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=pos
		e.button_index=button
		e.pressed=down
		root.push_input(e,true)

func roads()->void:
	var initial:Vector2=w.camera.zoom
	key(KEY_PERIOD)
	check(w.garden_view.visible,"garden opened")
	click(w.garden_view.PATHS.get_center())
	check(not w.garden_view.visible and ed.visible,"garden to yard")
	var minute:int=f.minute_of_day
	key(KEY_SEMICOLON)
	w._physics_process(20)
	check(not w.wardrobe_view.visible and f.minute_of_day==minute,"modal")
	var cash:int=f.coins
	ed._move(Vector2(363,210),true)
	key(KEY_R)
	for i in 5:key(KEY_DOWN)
	check(ed.plan.todo.size()==6 and ed.plan.price==0,"free dirt preview")
	key(KEY_SPACE)
	check(f.yard.cells().size()==6 and cash==f.coins,"free road")
	key(KEY_2)
	key(KEY_R)
	for i in 5:key(KEY_UP)
	check(ed.plan.todo.size()==6 and ed.plan.price==90,"planks price")
	key(KEY_SPACE)
	check(f.coins==cash-90 and f.yard.speed(ed.cursor)==1.1,"wood road")
	key(KEY_4)
	key(KEY_R)
	for i in 6:key(KEY_DOWN)
	f.coins=15
	key(KEY_SPACE)
	check(f.coins==15 and f.yard.cells().size()==6 and f.yard.speed(ed.cursor)==1,"insufficient funds, zero mutation")
	key(KEY_ESCAPE)
	check(ed.visible and ed.anchor==Vector2.INF,"cancel span only")
	f.coins=cash-90
	var p:=Vector2(363,258)
	var screen:Vector2=w.get_global_transform_with_canvas()*p
	click(screen)
	check(f.coins==cash-205 and f.yard.at(p)=="concrete","mouse upgrade")
	click(screen,MOUSE_BUTTON_RIGHT)
	check(f.yard.at(p)=="" and f.yard.stock("concrete")==1,"stow")
	click(screen)
	check(f.yard.at(p)=="concrete" and f.coins==cash-205,"reuse")
	var old:Dictionary=f.yard.snapshot()
	var issue:String=f.yard.apply_order(f,[Vector2(363,354),Vector2(363,138)],"wood")
	check(issue!="" and old==f.yard.snapshot() and f.coins==cash-205,"rollback on building conflict")
	key(KEY_ESCAPE)
	check(not ed.visible and initial==w.camera.zoom and not w._modal_open(),"close")
	var p2:=Vector2(75,498)
	w.player=p2
	f.yard.act(f,p2,"bench")
	f.yard.act(f,p2+Vector2(24,0),"flowers")
	f.yard.act(f,p2-Vector2(24,0),"flowers")
	f.vitals.stamina=3
	key(KEY_C)
	check(f.vitals.stamina==11 and f.minute_of_day==minute+10,"flowers add exactly two stamina")
	for pos in [p2,p2+Vector2(24,0),p2-Vector2(24,0)]:f.yard.act(f,pos,"")

func fences()->void:
	check(f.site_plan.move(f,"plot0",Vector2(75,498))=="","move outside")
	for i in range(1,200):
		f.fields.seed=i
		if f.field_visit(0)==State.FieldVisit.DEER:break
	check(f.field_visit(0)==State.FieldVisit.DEER and f.field_visit(1)==State.FieldVisit.NONE,"safe zone")
	key(KEY_APOSTROPHE)
	key(KEY_TAB)
	key(KEY_1)
	ed._move(Vector2(27,450),true)
	key(KEY_R)
	for i in 4:
		key(KEY_RIGHT)
		key(KEY_DOWN)
	check(ed.plan.todo.size()==16 and ed.plan.price==64,"complete perimeter")
	key(KEY_SPACE)
	check(f.yard.defense(w.player)==30,"cord")
	key(KEY_4)
	key(KEY_R)
	ed._move(Vector2(27,450))
	check(ed.plan.price==3456,"upgrade credit")
	key(KEY_SPACE)
	check(f.yard.defense(w.player)==100 and f.field_visit(0)==State.FieldVisit.FENCE,"electric")
	key(KEY_DELETE)
	check(f.yard.defense(w.player)==0 and f.field_visit(0)==State.FieldVisit.DEER,"gap reopens")
	key(KEY_SPACE)
	f.fields.wild.erase(Vector2(880,223))
	f.add_item("wood",35)
	f.vitals.stamina=29
	f.housing_buy(12)
	f.housing_upgrade("coop")
	ed._move(Vector2(891,186),true)
	key(KEY_R)
	ed._move(Vector2(1131,378))
	check(ed.plan.todo.size()==36 and ed.plan.reason=="","coop perimeter")
	key(KEY_SPACE)
	key(KEY_ESCAPE)
	for i in range(1,100):
		f.buildings.roll_seed=i
		f.buildings.night(f)
		if f.buildings.visit!=0:break
	check(f.buildings.visit==4 and not f.buildings.torn,"protected coop")
	var other:=State.new()
	check(other.restore(JSON.parse_string(JSON.stringify(f.snapshot()))) and other.buildings.visit==4,"save after night")
	f.yard.act(f,Vector2(891,186),"")
	f.buildings.night(f)
	check(f.buildings.torn,"same roll after opening")
	# Compare same crop, hand score, field seed and day.
	var qty:=[]
	for sample in [other,f]:
		sample.crop_states[0]=State.CropState.RIPE
		sample.crop_ids[0]="carrot"
		sample.fertilized[0]=true
		var initial:int=sample.item_count("carrot")
		if sample==f:sample.yard.act(sample,Vector2(27,450),"")
		sample.perform_action(0)
		qty.append(sample.item_count("carrot")-initial)
	check(qty[0]==qty[1]+1 and qty[1]>=1,"limited harvest loss")

func gear()->void:
	var farm:=State.new()
	farm.start_farm()
	farm.day=14
	farm.letter.claim(farm)
	check(farm.enterprise._care_grade(farm,29)==0,"base care")
	check(farm.wardrobe.claim(farm,0,4) and farm.wardrobe.wear(0,4),"season headwear")
	check(farm.enterprise._care_grade(farm,29)==1 and farm.enterprise._care_grade(farm,0)==0,"hand care only")
	var before:int=farm._housing_stamina("feed",2)
	farm.wardrobe.owned[1]|=4
	farm.wardrobe.wear(1,2)
	check(farm._housing_stamina("feed",2)==before-2,"vest with two animals")
	check(farm._equipped_cost("feed",1)==1 and farm._equipped_cost("feed",0)==0,"work minimum")
	var old:=State.new()
	old.start_farm()
	check(farm.restore(old.snapshot()) and farm.wardrobe.look().is_empty() and farm.yard.cells().is_empty(),"older save without optional fields")

func run()->void:
	w=World.instantiate()
	w.options_path="user://yard_test_%d.cfg"%OS.get_process_id()
	root.add_child(w)
	w.title_screen.hide()
	f=w.state
	f.start_farm()
	f.companion.adopt("cat")
	f.coins=32000
	w._refresh_land()
	ed=w.yard_view
	roads()
	fences()
	gear()
	w.free()
	print("yard controls ",checks," checks, ",fails," failures")
	quit(1 if fails else 0)
