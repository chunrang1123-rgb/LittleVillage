extends SceneTree
const State = preload("res://scripts/game_state.gd")
const God = preload("res://scripts/guardian_pet.gd")
const Store = preload("res://scripts/save_store.gd")
var failures := 0
var checks := 0
func _initialize() -> void:
	choices_and_bonuses()
	trials_and_growth()
	save_validation()
	angling_outcomes()
	print("GUARDIAN TEST ",checks," checks, ",failures," failures")
	quit(int(failures>0))
func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",description)

func choices_and_bonuses() -> void:
	var empty := State.new()
	check(not empty.snapshot().has("guardians") and not empty.snapshot().has("rider"),"unchosen old save shape")
	for id in God.IDS:
		var s := State.new()
		check(not s.guardians.choose("missing",s.day),"invalid choice only")
		check(s.guardians.choose(id,s.day) and s.guardians.active==id and s.guardians.stage(id)==0,"baby "+id)
		check(not s.guardians.choose(id,s.day) and not s.guardians.choose(God.IDS[(God.IDS.find(id)+1)%4],s.day),"starter locked")
		for other in God.IDS:
			if other!=id:
				check(not s.guardians.activate(other) and s.guardians.bonus(other)==0,"no unowned activation or buff")
		for n in range(9):
			check(s.guardians.can_care(s.day),"daily care "+id)
			var before := s.guardians.xp(id)
			s.guardians.care(s.day)
			s.guardians.care(s.day)
			check(s.guardians.xp(id)==mini(18,before+2) and not s.guardians.can_care(s.day),"one care per pet per day")
			s.sleep_until_morning()
		check(s.guardians.stage(id)==2 and s.guardians.xp(id)==18,"mature "+id)
		match id:
			"hyeonmu":
				check(s.work_cost(0)==1,"adult farming stamina")
				var before := s.vitals.stamina
				s.perform_action(0)
				check(s.vitals.stamina==before-1,"actual transplant discount")
				if s.crop_states[0]==State.CropState.PLANTED:
					s.perform_action(0)
				for i in range(3):
					s.sleep_until_morning()
				check(s.harvest_ready(0),"actual mature test crop")
				var expected := 1+s.crop_bonus(0)+2
				check(s.action_hint(0).contains("%d개 수확" % expected),"accurate adult crop hint")
				s.perform_action(0)
				check(s.item_count("carrot")==expected,"actual mature yield")
			"jujak":
				s.add_item("feed",1)
				var before := s.vitals.stamina
				s.perform_action(7)
				check(s.vitals.stamina==before-1,"actual pet feed discount")
				s.tick(60)
				s.perform_action(7)
				check(s.item_count("milk")==3 and s.item_count("manure")==1 and s.vitals.stamina==before-3,"actual adult milk +2, not byproduct")
			"baekho":
				s.mine.begin(s)
				check(s.mine.attack_power(s)==10,"actual adult combat bonus")
				s.mine._enter_floor(0,"G")
				s.mine.act(s)
				s.mine.battle(s,"attack")
				check(s.mine.enemy_hp==10,"attack uses power")
				s.mine.battle(s,"attack")
				check(s.item_count("prism")==1 and not s.mine.fighting,"victory")
			"cheongryong":
				check(s.guardians.fishing_chance()==15 and s.guardians.rare_weight_extra()==3,"adult fishing assistance")
				var res := s.fishing.attempt(s,true,1)
				check(res.ok and res.caught and s.vitals.stamina==94,"guaranteed played catch")
		var copy := State.new()
		var snap := s.snapshot()
		check(copy.restore(JSON.parse_string(JSON.stringify(snap))) and copy.snapshot()==snap,"guardian full roundtrip "+id)

func trials_and_growth() -> void:
	var s := State.new()
	var g := s.guardians
	g.choose("hyeonmu",s.day)
	for id in ["cheongryong","baekho","jujak"]:
		g.trial(id,s)
		g.trial(id,s)
		check(not g.has_pet(id) and g.trial_text(id).contains("0/3"),"trial starts once "+id)
	s.add_item("feed",6)
	for n in range(3):
		s.vitals.refill()
		s.fishing.attempt(s,false,-1)
		check(g.trial_text("cheongryong").contains("%d/3"%n),"loss no trial")
		s.fishing.attempt(s,true,1)
		s.fishing.attempt(s,true,1)
		s.perform_action(7)
		s.tick(60)
		s.perform_action(7)
		s.perform_action(7)
		s.tick(60)
		s.perform_action(7)
		s.mine.begin(s)
		s.mine._enter_floor(0,"G")
		s.mine.act(s)
		s.mine.battle(s,"flee")
		check(g.trial_text("baekho").contains("%d/3"%n),"retreat no trial")
		s.mine.act(s)
		s.mine.battle(s,"skill")
		s.mine.battle(s,"skill")
		s.mine.act(s)
		s.mine.end()
		if n<2:
			for id in ["cheongryong","baekho","jujak"]:
				check(g.trial_text(id).contains("%d/3"%(n+1)),"one daily actual event "+id)
			s.sleep_until_morning()
	for id in ["cheongryong","baekho","jujak"]:
		check(g.trial_text(id).contains("완료"),"ready to claim "+id)
		g.trial(id,s)
		check(g.has_pet(id) and g.stage(id)==0 and g.xp(id)==0,"claim new baby "+id)
		g.trial(id,s)
		check(g.xp(id)==0,"prevent duplicate reward "+id)
	check(g.pet_count()==4,"all four attainable")
	g.activate("jujak")
	check(g.attack_bonus()==0 and g.fishing_chance()==0 and g.bonus("jujak")==1,"active only")
	g.activate("hyeonmu")
	g.care(s.day)
	check(g.xp("hyeonmu")==2,"active care")
	# A farm trial also requires real harvests (different days), not watered/ripe states.
	var other := State.new()
	other.guardians.choose("jujak",1)
	other.guardians.trial("hyeonmu",other)
	for plot in range(3):
		other.perform_action(plot)
		other.perform_action(plot)
		if other.crop_states[plot]==State.CropState.PLANTED:
			other.perform_action(plot)
		other.sleep_until_morning()
	for n in range(3):
		other.sleep_until_morning()
	for plot in range(3):
		check(other.harvest_ready(plot),"staggered harvest ready")
		other.perform_action(plot)
		if plot<2: other.sleep_until_morning()
	check(other.guardians.trial_text("hyeonmu").contains("완료"),"actual farm trial")
	other.guardians.trial("hyeonmu",other)
	check(other.guardians.has_pet("hyeonmu"),"farm trial claim")
	# Growth from relevant work independent of the trial.
	other.guardians.activate("jujak")
	other.add_item("feed",2)
	other.perform_action(7)
	other.tick(60)
	other.perform_action(7)
	other.perform_action(7)
	other.tick(60)
	other.perform_action(7)
	check(other.guardians.xp("jujak")==1,"only one ranch growth credit per day")
	check(other.guardians.xp("hyeonmu")==0,"inactive does not gain XP")

func save_validation() -> void:
	var s := State.new()
	s.guardians.choose("baekho",1)
	s.guardians.trial("hyeonmu",s)
	s.guardians.care(1)
	s.rider.unlock()
	s.rider.toggle_mount()
	var snap := s.snapshot()
	check(snap.rider and snap.guardians.starter=="baekho","owned state saves")
	var copy := State.new()
	check(copy.restore(snap) and copy.rider.owned and not copy.rider.mounted and copy.snapshot()==snap,"save persistent only")
	var slot := "user://guardian_qa_%d.json"%OS.get_process_id()
	check(Store.save_game(copy,Vector2(41,52),slot).is_empty(),"guardian file")
	check(Store.load_game(s,slot).ok and s.snapshot()==snap,"guardian file restore")
	for suffix in ["",".bak",".rollback",".tmp"]:
		if FileAccess.file_exists(slot+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
	for invalid in [null,{},[],true,42]:
		var bad := snap.duplicate(true)
		bad.guardians = invalid
		check(not s.restore(bad) and s.snapshot()==snap,"invalid guardian shape")
	for pair in [["xp",3],["xp",-1],["care_day",2],["born",2],["activity_day",true],["xp",19]]:
		var bad := snap.duplicate(true)
		bad.guardians.pets.baekho[pair[0]]=pair[1]
		check(not s.restore(bad) and s.snapshot()==snap,"bad "+str(pair))
	var bad := snap.duplicate(true)
	bad.guardians.active = "ghost"
	check(not s.restore(bad) and s.snapshot()==snap,"active unknown")
	bad=snap.duplicate(true)
	bad.guardians.trials.hyeonmu.days=[1,1]
	check(not s.restore(bad) and s.snapshot()==snap,"duplicate trial credit")
	bad=snap.duplicate(true)
	bad.guardians.pets.baekho=[]
	check(not s.restore(bad) and s.snapshot()==snap,"invalid initial pet rejects")
	bad=snap.duplicate(true)
	bad.rider="true"
	check(not s.restore(bad) and s.snapshot()==snap,"invalid mount flag")
	var legacy := State.new().snapshot()
	check(s.restore(legacy) and s.guardians.active.is_empty() and not s.rider.owned and s.snapshot()==legacy,"migration no free pets or mount")

func angling_outcomes() -> void:
	var s := State.new()
	s.guardians.choose("cheongryong",1)
	var before := s.snapshot()
	check(not s.fishing.attempt(s,false,22).ok and s.snapshot()==before,"unknown outcome rejected")
	var failed := s.fishing.attempt(s,false,-1)
	check(failed.ok and not failed.caught and failed.remaining==2 and s.vitals.stamina==94 and s.guardians.xp("cheongryong")==0,"lost cast charged once")
	var copy := State.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(s.snapshot()))) and copy.snapshot()==s.snapshot(),"first cast loss restores")
	var hit := copy.fishing.attempt(copy,true,1)
	check(hit.ok and hit.caught and copy.fishing.discovered().size()==1 and not copy.fishing.snapshot().has("missed_only") and copy.guardians.xp("cheongryong")==1,"next catch grants once")
	copy.fishing.attempt(copy,true,1)
	check(copy.guardians.xp("cheongryong")==1 and copy.fishing.remaining(copy.day)==0,"duplicate activity no XP")
	before=copy.snapshot()
	check(not copy.fishing.attempt(copy,true,1).ok and before==copy.snapshot(),"no attempt bypass")
