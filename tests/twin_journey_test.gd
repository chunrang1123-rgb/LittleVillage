extends "res://tests/shaft_journey_test.gd"
## The main farmer walks every landing and clears all ten gates by mining.
## A separate save branch at each gate tests the first vein + one enemy path.
## Only those combat branches tick patrols. This checks routes, not real-time
## survival or how many game days the whole expedition should take.
const HALLS := [19,39,59,79,99]
var floors := 0
var battles := 0
var meals := 0

func invalid_records() -> void:
	var m := Shaft.new()
	check(m.restore({"day":1,"exhausted":[8192],"journal":[8,511]}), "nine-floor journal")
	var before := m.snapshot()
	check(m.deepest == 8 and m.highest == 0 and m.power_bonus() == 0 and m.survey == 511, "old save restored")
	for bad in [null,{},[],[98,98],[98,98,0,0],[98,99,0],[99,98,0],[8,0,1],[8,97,2],[97,98,3],[98,98,4],[98,0.5,1],[7,0,0],["8",0,0]]:
		var data := before.duplicate(true)
		data.routes = bad
		check(not m.restore(data) and m.snapshot()==before, "invalid progress rejected atomically")
	var sample := before.duplicate(true)
	sample.routes = [18,0,0]
	var base := Shaft.FIRST_NEW + 18*Shaft.STRIDE
	var first := base + 2*51 + 6
	var guard := base + Shaft.PATROL
	sample.exhausted = [first,guard]
	check(m.restore(sample), "known ore and enemy on B19")
	before = m.snapshot()
	for bad in [Shaft.FIRST_NEW,base,base+52,base+51*31,guard+14,base+Shaft.STRIDE+Shaft.PATROL,
			Shaft.FIRST_NEW+100*Shaft.STRIDE+Shaft.PATROL,first,guard,first+0.5,Shaft.FIRST_NEW+198*Shaft.STRIDE]:
		var data := before.duplicate(true)
		data.exhausted.append(bad)
		check(not m.restore(data) and m.snapshot()==before, "duplicate, invalid or unreached claim")

func dig(f: Farm, symbol: String) -> bool:
	var m := f.mine
	if not walk(m,symbol): return false
	var cost := m.mining_cost(f)
	if f.vitals.stamina < cost:
		var stalled := m.snapshot()
		m.act(f)
		check(stalled==m.snapshot() and m.tile(m.pos)==symbol,"empty stamina costs no claim")
		f.eat_food("rice_ball")
		meals += 1
	var previous := f.vitals.stamina
	var id: String = Shaft.ORE[symbol]
	var count := f.item_count(id)
	var gain := m.ore_yield(f)
	m.act(f)
	check(f.vitals.stamina == previous-cost and f.item_count(id) == count+gain, "mining transaction")
	check(f.sale_prices().get(id)==Shaft.VALUES[id], "rare can be sold")
	var spent := m.snapshot()
	m.act(f)
	return check(m.tile(m.pos)=="." and spent==m.snapshot(), "claim once")

func alternate(source: Farm, number: int, up: bool, marker: String) -> void:
	var f := reload_farm(source)
	var m := f.mine
	m.begin(f)
	if not check(m.transfer(number-1, up) and m.crystals()==1 and m.slain()==0 and not m.pass_open(), "mid-hall resume"): return
	if not check(m.tile(Vector2i(6,2))=="." and m.field_zone(Vector2i(6,2)), "first rare exhausted"): return
	if not walk(m, m.mobs[0].pos + Vector2i.LEFT): return
	var start := m.hp
	var bonus := m.power_bonus()
	var loot: String = Shaft.ORE[m.rare_symbol()]
	var stock := f.item_count(loot)
	var enemy: Dictionary = m.mobs[0]
	for i in 32:
		m.advance_field(0.01)
		if enemy.charge>0 and enemy.aim==m.pos:
			# Step between the two adjacent lanes without breaking sword range.
			m.move(Vector2i.RIGHT if m.pos.x < enemy.pos.x else Vector2i.LEFT)
		var hit := m.strike(f,false)
		if not check(not hit.is_empty(),"field attack"): return
		if hit.killed: break
		m.advance_field(m.strike_delay+0.01)
	if not check(m.hp==start and m.slain()==1 and f.item_count(loot)==stock+1 and m.pass_open(),"dodge, defeat, unlock"): return
	battles += 1
	var loaded := reload_farm(f)
	m = loaded.mine
	m.begin(loaded)
	if not check(m.transfer(number-1,up) and m.pass_open() and m.mobs[0].hp==0 and m.mobs[1].hp>0, "enemy saved"): return
	if not walk(m,marker): return
	m.act(loaded)
	check(m.power_bonus()==bonus+2, "mixed unlock has equal reward")

func hall(f: Farm, number: int, up: bool) -> bool:
	var m := f.mine
	var tier := HALLS.find(number)
	var marker := "Z" if number==99 else "D"
	var rare := ("fghij" if up else "abcde")[tier]
	var bonus := m.power_bonus()
	check(m.special() and not m.pass_open() and m.rare_symbol()==rare, "fresh gate")
	check(m.mobs.size()==14+3*tier and m.seals(up)==tier, "patrol and seal count")
	if not walk(m,marker): return false
	var locked := m.snapshot()
	m.act(f)
	check(locked==m.snapshot() and m.floor_index==number-1 and not m.exited, "no free passage")
	if not walk(m,"S") or not dig(f,rare): return false
	check(m.crystals()==1 and not m.pass_open() and m.slain()==0, "one vein alone is insufficient")
	alternate(f,number,up,marker)
	if not dig(f,rare): return false
	check(m.crystals()==2 and m.pass_open() and m.slain()==0, "two veins, zero deaths")
	if not walk(m,marker): return false
	var before := m.attack_power(f)
	var strength: int = m.mobs[0].max
	var damage := m.field_damage()
	m.act(f)
	check(m.power_bonus()==bonus+2 and m.attack_power(f)==before+2 and m.seals(up)==tier+1, "permanent attack gain")
	if number==99:
		check(m.conquered() and m.crowns==(3 if up else 1) and m.floor_index==98, "crown recorded")
		m.act(f)
		check(m.power_bonus()==bonus+2, "summit cannot be farmed")
		if not walk(m,"S"): return false
	else:
		if not check(m.floor_index==number and m.lift(number-1) and m.conquered(), "return to cleared hall"): return false
		if not walk(m,marker): return false
		m.act(f)
		check(m.floor_index==number and m.power_bonus()==bonus+2, "cross without duplicate boost")
	print("HALL ", "sky " if up else "mine ", number, " hp=", strength, " damage=", damage, " attack bonus=", m.power_bonus())
	return true

func route(f: Farm, up: bool) -> bool:
	var m := f.mine
	var prev_hp := 0
	var prev_damage := 0
	for n in range(1,100):
		if not check(m.sky==up and m.floor_index==n-1 and m.limit(up)==n-1 and m.tile(m.pos)=="S", "landing %d" % n): return false
		floors += 1
		check(not m.lift(n) and not m.lift(-1) and not m.lift(n-1), "cannot skip ahead")
		check(m.limit(not up)==(98 if up else 0), "separate routes")
		check(m.mobs[0].max>prev_hp and m.field_damage()>=prev_damage, "strength rises from ordinary floors")
		if n in HALLS:
			if not hall(f,n,up): return false
			continue
		prev_hp = m.mobs[0].max
		prev_damage = m.field_damage()
		if not walk(m,"D"): return false
		check(not m.transfer(0,not up), "transfer only at landing")
		m.act(f)
	return true

func journey() -> void:
	var f := Farm.new()
	f.start_farm()
	f.guardians.choose("cheongryong",1)
	f.companion.adopt("dog")
	f.add_item("rice_ball",8)
	f.tick(180)
	f.mine.begin(f)
	if not route(f,false): return
	if not check(f.mine.transfer(0,true), "mountain lift"): return
	if not route(f,true): return
	check(f.mine.crowns==3 and f.mine.power_bonus()==20 and meals>0,"both crowns and provisions used")
	f = reload_farm(f)
	var m := f.mine
	m.begin(f)
	for up in [false,true]:
		for n in HALLS:
			check(m.transfer(n-1,up) and m.crystals()==2 and m.slain()==0 and m.conquered(), "restored cleared gate")
	m.end()
	f.sleep_until_morning()
	m.begin(f)
	for up in [false,true]:
		for n in HALLS:
			check(m.transfer(n-1,up) and m.crystals()==0 and m.slain()==0 and m.conquered() and m.pass_open(), "gate persists after reset")
			check(m.tile(Vector2i(6,2))==m.rare_symbol() and m.power_bonus()==20,"new ore, permanent attack")

func run() -> void:
	invalid_records()
	journey()
	check(floors==198 and battles==10,"full walk and alternate branches")
	print("TWIN JOURNEY ",checks," checks, ",failures," failures, ",floors," floors, ",battles," fights, ",meals," meals")
	quit(int(failures>0))
