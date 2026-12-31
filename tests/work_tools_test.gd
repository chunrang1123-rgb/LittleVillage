extends SceneTree
const Farm = preload("res://scripts/game_state.gd")
const Tools = preload("res://scripts/work_tools.gd")
const View = preload("res://scripts/ranch_housing_view.gd")
const Barn = preload("res://scripts/ranch_visit.gd")
const Art = preload("res://scripts/minhwa_art.gd")
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func reject(f: Farm, tool: String, target: int, detail := "") -> void:
	var before := f.snapshot()
	var result := Tools.use(f,tool,target)
	check(f.snapshot()==before and not result.is_empty() and (detail.is_empty() or result.contains(detail)),"no mutation %s %d, %s" % [tool,target,result])

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	fields()
	forest()
	ranch()
	await panels()
	Art.clear_cache()
	print("WORK TOOLS ",checks," checks, ",failures," failures")
	quit(int(failures>0))

func fields() -> void:
	var f := Farm.new()
	check(Tools.recommended(f,0)=="seed" and Tools.recommended(f,21)=="hoe","plot needs")
	reject(f,"knife",21,"호미")
	Tools.use(f,"shovel",21)
	check(f.tilled[4] and Tools.recommended(f,21)=="seed","dig raw earth")
	Tools.use(f,"seed",21)
	reject(f,"shovel",21,"물뿌리개")
	Tools.use(f,"water",21)
	reject(f,"knife",21)
	f.tick(Farm.production_real_seconds(Farm.GROW_SECONDS))
	check(Tools.recommended(f,21)=="shovel","root harvest")
	reject(f,"knife",21,"삽")
	Tools.use(f,"shovel",21)
	check(f.item_count("carrot")>0,"root dug")
	for id in Farm.CROPS:
		var s := Farm.new()
		s.crop_ids[0] = id
		s.crop_states[0] = Farm.CropState.RIPE
		var tool := Tools.recommended(s,0)
		var expected := Farm.new()
		expected.crop_ids[0] = id
		expected.crop_states[0] = Farm.CropState.RIPE
		expected.perform_action(0)
		reject(s,"milk_pail",0)
		Tools.use(s,tool,0)
		check(expected.snapshot()==s.snapshot() and s.item_count(id)>0,"harvest parity "+id)
	for tool in ["knife","sickle","basket"]:
		var s := Farm.new()
		s.crop_ids[0] = "cucumber"
		s.crop_states[0] = Farm.CropState.RIPE
		Tools.use(s,tool,0)
		check(s.item_count("cucumber")>0,"vegetable "+tool)
	f.add_item("manure",1)
	f.add_item("wood",2)
	reject(f,"shovel",10,"망치")
	Tools.use(f,"build",10)
	Tools.use(f,"shovel",10)
	check(f.item_count("compost")==1,"turn compost")
	Tools.use(f,"seed",1)
	Tools.use(f,"fertilizer",1)
	check(f.fertilized[1],"fertilizer remains valid")
	reject(f,"hand",5)
	reject(f,"axe",4)
	reject(f,"sickle",38,"낚싯대")
	reject(f,"rod",20,"곡괭이")
	reject(f,"",0,"씨앗")

func forest() -> void:
	var f := Farm.new()
	reject(f,"knife",29,"채집 바구니")
	Tools.use(f,"basket",29)
	check(f.item_count("springbell_seed")==1,"wild seed")
	reject(f,"basket",29)
	Tools.use(f,"sapling",8)
	Tools.use(f,"sapling",9)
	reject(f,"woodpack",8)
	f.tick(Farm.production_real_seconds(Farm.TREE_SECONDS))
	reject(f,"saw",8,"철제 톱")
	check(Tools.recommended(f,8)=="axe","without crafted saw")
	Tools.use(f,"woodpack",8)
	check(f.item_count("wood")==2 and f.tree_states[0]==Farm.TreeState.EMPTY,"wood carried home")
	f.add_item("iron",2)
	f.add_item("copper",1)
	f.forge("saw")
	check(Tools.recommended(f,9)=="saw","crafted saw ready")
	Tools.use(f,"saw",9)
	check(f.item_count("wood")==3 and f.item_count("saw")==1,"same forged saw bonus exactly once")
	reject(f,"axe",9,"묘목")

func ranch() -> void:
	var f := Farm.new()
	f.coins=50000
	f.add_item("wood",30)
	f.add_item("feed",30)
	for house in ["grazing","pig","rabbit"]: f.housing_build(house)
	for species in [13,14,17,15,32,33,16,18]: f.housing_buy(species)
	check(Tools.recommended(f,7)=="grain_scoop","hungry cow")
	reject(f,"shears",7,"사료 바가지")
	for entrance in [7,12,12,12,12,13,13,13,16,18]:
		Tools.use(f,"feed" if entrance==7 else "grain_scoop",entrance)
	check(f.item_count("feed")==18,"one species batch per use with species-specific feed")
	reject(f,"egg_basket",12)
	f.tick(Farm.production_real_seconds(15))
	reject(f,"milk_pail",12,"달걀 바구니")
	reject(f,"egg_basket",13,"털가위")
	Tools.use(f,"milk_pail",13)
	check(f.item_count("goat_milk")==1 and f.item_count("wool")==0,"milk only the goat at shared pasture")
	Tools.use(f,"shears",13)
	check(f.item_count("wool")==1 and f.item_count("alpaca_fiber")==0,"first ready shearing species")
	Tools.use(f,"shears",13)
	check(f.item_count("alpaca_fiber")==2,"second ready shearing species")
	for id in ["egg","duck_egg","silkie_egg","pheasant_egg"]:
		Tools.use(f,"egg_basket",12)
		check(f.item_count(id)>0,"same entrance, one ready species "+id)
	Tools.use(f,"basket",18)
	Tools.use(f,"shears",16)
	Tools.use(f,"collect",7)
	check(f.item_count("milk")>0 and f.item_count("truffle")>0 and f.item_count("angora_wool")>0,"legacy collect, truffle basket and rabbit shears")
	check(f.item_count("manure")==11,"ten animals, correct manure totals")
	var mixed := Farm.new()
	mixed.coins=1000
	mixed.housing_buy(12)
	mixed.add_item("feed",1)
	reject(mixed,"grain_scoop",12,"사료")
	mixed.housing_care(12,1)
	mixed.tick(Farm.production_real_seconds(5))
	check(Tools.recommended(mixed,12)=="egg_basket","ready extra found even when original hungry")
	Tools.use(mixed,"egg_basket",12)
	check(mixed.item_count("egg")==2,"extra collected")
	reject(mixed,"shears",13)
	reject(mixed,"build",13)

func panels() -> void:
	var f := Farm.new()
	f.add_item("feed",2)
	var v := View.new()
	var barn := Barn.new()
	root.add_child(v)
	root.add_child(barn)
	v.open_house(f,"cow")
	check(v._rows[0].timer.text.contains("자동 도구") and v._rows[0].timer.text.contains("사료 바가지"),"automatic feed label")
	v.close_view()
	barn.enter(f,"cow")
	barn.avatar = barn.approach(0)
	barn._care(0)
	check(barn.care_implement=="grain_scoop" and f.cow_state==1,"individual feed tool")
	f.tick(Farm.production_real_seconds(7))
	v.open_house(f,"cow")
	check(v._rows[0].timer.text.contains("착유통"),"automatic milk label")
	v.close_view()
	barn._care(0)
	check(barn.care_implement=="milk_pail" and f.item_count("milk")==1,"individual milk tool")
	barn.leave()
	v.queue_free()
	barn.queue_free()
	await process_frame
