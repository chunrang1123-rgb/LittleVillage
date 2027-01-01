extends SceneTree
## Verify the preview/settlement boundary separately from pointer input.
const Farm = preload("res://scripts/game_state.gd")
const Pond = preload("res://scripts/stream_fishing.gd")
const Scale = preload("res://scripts/fish_lengths.gd")
var checks := 0
var failures := 0

func check(ok: bool, note: String) -> void:
	checks += 1
	if ok: return
	if failures < 12: printerr("FAIL shoal ",note)
	failures += 1

func setup() -> Farm:
	var f := Farm.new()
	f.start_farm()
	f.guardians.choose("cheongryong",1)
	f.companion.adopt("dog")
	f.coins = 1800
	f.minute_of_day = 436
	return f

func samples() -> void:
	var f := setup()
	var stream := f.fishing
	var diversity := {}
	var releases := 0
	var rare := 0
	var boosted := 0
	for day in range(1,113):
		f.day = day
		for hour in [436,720,1090,1300]:
			f.minute_of_day = hour
			var live := stream._active_pool(f,"fishery")
			for rig in Pond.RIGS.fishery:
				stream.rod_grade = 1
				stream.bait = 0
				stream.use_bait = false
				var normal := stream.shoal(f,rig)
				stream.rod_grade = 3
				stream.bait = 3
				stream.use_bait = true
				var premium := stream.shoal(f,rig)
				check(normal.size()==8 and premium.size()==8,"slot count")
				if normal.size()!=8 or premium.size()!=8: return
				for i in 8:
					var a: Dictionary = normal[i]
					var b: Dictionary = premium[i]
					var spec: Array = Scale.SCALE[a.id]
					check(a.id in live and b.id in live and a.gold==(i==7) and b.gold==a.gold,"habitat and species")
					check(a.mm>=spec[0] and a.mm<=spec[2],"bounded length")
					if a.id==b.id: check(b.mm>=a.mm,"gear progression")
					if i==7:
						check(a.mm>=spec[2]*.82 and ("fish_carp" not in live or a.id=="fish_carp"),"visitor")
					else:
						if Pond.FISH[a.id].rare: rare += 1
						if Pond.FISH[b.id].rare: boosted += 1
						if Scale.release(a.id,a.mm): releases += 1
						diversity[a.id]=true
	check(diversity.size()==4 and boosted>rare and releases>0,"diverse shoals and gear benefit")

func catches() -> void:
	for i in 8:
		var f := setup()
		var stream := f.fishing
		var book := stream.logbook
		var rig: String = Pond.RIGS.fishery[i%3]
		var initial := f.snapshot()
		var list := stream.shoal(f,rig)
		check(not stream.gold_open() and f.snapshot()==initial,"free planning")
		check(book.buy(f,"fishery") and f.coins==1520 and stream.gold_open(),"ticket")
		check(stream.shoal(f,rig)==list,"same after payment")
		var seen: Dictionary = list[i].duplicate()
		list[i].mm = 1
		list[i].id = "fish_star"
		var before := f.item_count(seen.id)
		var stamina := f.vitals.stamina
		var result := stream.attempt(f,true,1,"fishery",rig,i)
		check(result.ok and result.caught and result.item==seen.id and result.mm==seen.mm,"exact settlement")
		check(f.item_count(seen.id)==before+int(not result.released) and book.records[seen.id]==seen.mm,"inventory and record")
		check(book.paid_casts==1 and book.tickets==1 and book.cast_count==1 and book.kept==int(not result.released),"counters")
		check(stream.gold_open()==(i!=7) and f.vitals.stamina==stamina-3 and stream.remaining(f.day)==3,"costs")
		check(f.sale_prices()[seen.id]==Pond.FISH[seen.id].price,"existing resale price")
		book.end()
		var copy := Farm.new()
		check(copy.restore(JSON.parse_string(JSON.stringify(f.snapshot()))) and copy.fishing.snapshot()==stream.snapshot(),"reload")
		check(not copy.fishing.gold_open() and copy.fishing.logbook.buy(copy,"fishery") and copy.fishing.gold_open(),"new ticket")

func refusals() -> void:
	var f := setup()
	var stream := f.fishing
	var book := stream.logbook
	var before := f.snapshot()
	check(stream.shoal(f,"surf").is_empty(),"wrong gear")
	check(not stream.attempt(f,true,1,"fishery","float",0).ok and f.snapshot()==before,"unpaid")
	check(book.buy(f,"fishery"),"admission")
	before = f.snapshot()
	for i in [-2,8,99]:
		check(not stream.attempt(f,true,1,"fishery","pole",i).ok and f.snapshot()==before,"bad index")
	check(not stream.attempt(f,true,1,"reservoir","float",0).ok and f.snapshot()==before,"free site")
	check(not stream.attempt(f,true,0,"fishery","float",0).ok and f.snapshot()==before,"no implicit success")
	var guest: Dictionary = stream.shoal(f,"float")[7]
	check(stream.attempt(f,false,-1,"fishery","float",7).ok and stream.gold_open(),"miss may retry")
	check(stream.shoal(f,"float")[7]==guest,"visitor size stable")
	check(f.add_item(guest.id,Farm.MAX_ITEM_COUNT),"full bag")
	before = f.snapshot()
	check(not stream.attempt(f,true,1,"fishery","float",7).ok and f.snapshot()==before and stream.gold_open(),"no claim on failed exchange")
	check(f.remove_item(guest.id,Farm.MAX_ITEM_COUNT),"free bag")
	check(stream.attempt(f,true,1,"fishery","float",7).ok and not stream.gold_open(),"claim visitor")
	before = f.snapshot()
	check(not stream.attempt(f,true,1,"fishery","lure",7).ok and f.snapshot()==before,"one per ticket across rigs")
	check(book.paid_casts==2 and book.kept==1 and f.coins==1520,"miss and success settled once")
	book.end()
	check(book.buy(f,"fishery") and stream.gold_open(),"new admission")
	stream.buy_bait(f)
	var lucky: Dictionary = stream.shoal(f,"pole")[7]
	var result := stream.attempt(f,true,1,"fishery","pole",7)
	check(result.ok and result.mm==lucky.mm and stream.bait==2,"one premium bait used")

func _initialize() -> void:
	samples()
	catches()
	refusals()
	print("SHOAL ROSTER ",checks," checks, ",failures," failures")
	quit(int(failures>0))
