extends "res://tools/record_decade.gd"
## Replay with --headless --script res://tools/solnae_farm.gd after the
## ten-year run. Like its parent, cut travel between stops and use only
## real counters, transactions, crop timers and the regular overnight loop.
const Store=preload("res://scripts/save_store.gd")
const SAMPLE:="user://solnae_sample.json"
const MORNING:=1153 # Year eleven, fifth day of summer, clear skies.
const BLUFF:=[
	[Vector2(75,498),2],[Vector2(171,498),1],[Vector2(267,546),2],
	[Vector2(123,594),3],[Vector2(219,594),2]]
const FLOCK:=[12,15,32,33,7,13,14]
# Plot order and age in days on the summer walk. The household's first
# four kitchen beds remain nearest the house. West rows are 4 x 2.
const SOW:=[
	["tomato",4],["corn",4],["cucumber",3],["pepper",2],
	["corn",4],["tomato",4],["onion",4],["zucchini",3],
	["potato",3],["buckwheat",2],["honeybean",1],["pepper",4]]

func visit(shop:int)->void:
	area.open_region(farm,"village")
	place(area.SHOPS[shop][1])
	area.interact()
	verify(area.serves(farm,[area.SHOPS[shop][2]]),"마을 가게에 도착")

func stock()->void:
	visit(0)
	farm.buy_supply(area,"fruit_sapling",BLUFF.size())
	verify(farm.item_count("fruit_sapling")>=BLUFF.size(),"묘목 구입")
	var quantities:={}
	for row in SOW:quantities[row[0]]=1+quantities.get(row[0],0)
	for id in quantities:
		farm.buy_seeds(id,quantities[id]+1,area)
		verify(farm.item_count(id+"_seed")>quantities[id],"파종분과 여분 씨앗 "+id)
	area.close_region()
	visit(1)
	for id in ["saw","irrigator"]:
		if not farm.item_count(id):farm.buy_supply(area,id,1)
		verify(farm.item_count(id)==1,"철물점에서 장비 구입 "+id)
	# Four laying birds all spring, then add three pasture animals.
	for i in 181:
		if not area.purchase("feed"):break
	verify(farm.item_count("feed")>=181,"여름까지 쓸 사료 구입")
	area.close_region()

func expand()->void:
	# Move the single existing bed before planting the orchard in its place.
	verify(farm.fields.beds.size()==1 and farm.fields.expanded,"자리 옮길 밭 확인")
	for i in 8:
		var p:=Vector2(-21+(i%4)*48,258+floori(i/4.0)*48)
		place(p)
		if i==0:farm.fields.move_bed(farm,0,p)
		else:world.field_view.apply(world,p,0)
		verify(farm.fields.beds.has(p) and not world._is_blocked(p),"서쪽 텃밭 "+str(p))
	for tree in BLUFF:
		var p:Vector2=tree[0]
		place(p+Vector2(0,18))
		world.field_view.apply(world,p,tree[1])
		verify(farm.fields.trees.back().at==p,"남서쪽 과수 "+str(p))

func fell()->void:
	if farm.item_count("wood")>=56:return
	for p in farm.fields.wild.duplicate():
		if farm.item_count("wood")>=56:break
		place(p+Vector2(0,14))
		var prev:int=farm.item_count("wood")
		farm.fields.chop(farm,p)
		verify(farm.item_count("wood")>prev,"장작나무 벌채")

func landscape(tier:int)->void:
	place(world.START_POSITION)
	for id in farm.garden.IDS:
		var offer:Dictionary=farm.garden.quote(farm,id)
		var won:int=farm.coins
		var wood:int=farm.item_count("wood")
		var note:String=farm.garden.buy(farm,id)
		verify(farm.garden.level(id)==tier and farm.coins==won-offer.price and farm.item_count("wood")==wood-offer.wood,note)
	if tier==1:
		farm.garden.cycle("orchard")
		farm.garden.cycle("arbor",-1)

func herd()->void:
	for id in ["cow","grazing"]:
		place(world._ranch_entrance(id))
		if not farm.housing_built(id):farm.housing_build(id)
		verify(farm.housing_built(id),"축사 짓기 "+id)
	for target in FLOCK:
		place(world._ranch_entrance(farm.Housing.group_for(target)))
		if not farm.animal_owned(target):farm.housing_buy(target)
		verify(farm.animal_owned(target),farm.Housing.NAMES[target]+" 입식")

func care()->void:
	for target in FLOCK:
		if not farm.animal_owned(target):continue
		place(world._ranch_entrance(farm.Housing.group_for(target)))
		# Family takes care of the first hen at dawn. During morning
		# chores, hand-collect the other products, then feed each group.
		if target!=12 and farm.harvest_ready(target):farm.housing_collect(target)
		if farm.animal_state(target)==farm.CowState.HUNGRY:farm.housing_feed(target)
		if farm.animal_state(target)==farm.CowState.HUNGRY:
			verify(false,"사료나 기력 부족 "+str(target))

func sow()->void:
	for i in SOW.size():
		if MORNING-farm.day!=SOW[i][1]:continue
		var p:Vector2=world.PLOTS[i] if i<4 else farm.fields.beds[i-4]
		place(p)
		var target:int=farm.plot_target(i)
		var id:String=SOW[i][0]
		farm.select_crop(id)
		if not farm.tilled[i]:farm.perform_action(target)
		farm.perform_action(target)
		if farm.crop_states[i]==farm.CropState.PLANTED:
			if not farm.fields.water:farm.fields.fill(farm)
			farm.perform_action(target)
		verify(farm.crop_ids[i]==id and farm.crop_states[i]==farm.CropState.WATERED,"여름 파종과 급수 "+id)

func homestead()->void:
	var won:int=farm.coins
	var wood:int=farm.item_count("wood")
	# Leave ripe summer produce standing for a hand harvest. Restore this
	# household's harvest preference after the last morning shift.
	var helpers=farm.household
	var pick:bool=(helpers.tasks&4)!=0
	if helpers.sow!="":helpers.toggle_seed(farm)
	if pick:helpers.toggle_task(2)
	if farm.auto_reap:farm.toggle_auto_reap()
	for day in range(1121,MORNING+1):
		next_day()
		if farm.day!=day:
			verify(false,"하루씩 진행")
			return
		if day==1121:stock()
		if day<1142:fell()
		if day==1122:expand()
		if day in [1125,1132,1139]:landscape(1+int((day-1125)/7.0))
		if day==1144:herd()
		if day<MORNING:
			care()
			if day>=1149:sow()
			farm.tick(270.0/farm.GAME_MINUTES_PER_SECOND)
			growth._land(farm)
			growth._store(farm)
		else:farm.tick(270.0/farm.GAME_MINUTES_PER_SECOND)
		if failures:return
	if pick:helpers.toggle_task(2)
	farm.select_crop("tomato")
	helpers.toggle_seed(farm)
	world._refresh_land()
	place(world.START_POSITION)
	verify(farm.day==MORNING and farm.minute_of_day==630 and farm.weather_name()=="Clear","여름 5일 맑은 아침 10시 30분")
	verify(farm.garden.levels==[3,3,3] and farm.garden.styles==[0,1,2],"마당 완성")
	verify(farm.fields.trees.size()==7 and farm.fields.beds.size()==8,"과수 일곱 그루와 새 밭 여덟 칸")
	for i in farm.fields.trees.size():
		var row:Dictionary=farm.fields.trees[i]
		var foot:Vector2=row.at+Vector2(0,16)
		verify(not world._is_blocked(foot) and world._target_at(foot)==41+i and farm.fields.ready(farm,row)==(row.fruit==1),"과수 접근과 복숭아 수확 확인 "+str(i))
	verify(farm.crop_states.count(farm.CropState.RIPE)==9 and farm.crop_states.count(farm.CropState.WATERED)==3,"익은 작물 아홉 칸, 자라는 작물 세 칸")
	print("SOLNAE ",farm.day," ",farm.time_text()," ",farm.weather_name()," won ",won," -> ",farm.coins," wood ",wood," -> ",farm.item_count("wood")," feed ",farm.item_count("feed")," trees ",farm.fields.snapshot()," crops ",farm.crop_ids," ",farm.crop_states," garden ",farm.garden.snapshot())
	if failures:return
	var error:=Store.save_game(farm,world.player,SAMPLE)
	verify(error.is_empty(),"여름 농장 저장 "+error)
	if not error.is_empty():return
	var clone:=Farm.new()
	var loaded:=Store.load_game(clone,SAMPLE)
	verify(loaded.ok and loaded.position==world.START_POSITION and clone.coins==farm.coins and clone.day==farm.day and clone.garden.snapshot()==farm.garden.snapshot() and clone.crop_states==farm.crop_states and clone.fields.snapshot()==farm.fields.snapshot(),"불러오기 및 배치 대조")

func run()->void:
	seed(501153)
	setup()
	verify(resume_year(10) and farm.day==1120,"십 년 차 농장 이어하기")
	if not failures:homestead()
	await finish()
