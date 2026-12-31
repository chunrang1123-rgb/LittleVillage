extends SceneTree
## Reproducible household pacing audit. No save slots. Visit times, gifts and
## recipe ingredients are controlled inputs, never changes to relationship XP.
const Farm = preload("res://scripts/game_state.gd")
const Walks = preload("res://scripts/heart_walks.gd")
const YEARS := 10
const DAYS := Farm.DAYS_PER_YEAR * YEARS
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 12: printerr("FAIL ", label)

func run_household(i: int, route: String) -> Dictionary:
	var f := Farm.new()
	f.start_farm()
	var family := f.family
	var walks := Walks.new()
	var lines := {}
	var seasons := {}
	var weddings := 0
	var birthdays := 0
	var harvest := 0
	var extra := 0
	var previous := ""
	var repeats := 0
	var busy := route == "daily"
	var gifts := route == "gifts"
	var duration := DAYS if busy else 3 * f.DAYS_PER_YEAR
	var item: String = family.PEOPLE[i].likes[0]
	if gifts: f.add_item(item, 64)
	f.companion.adopt("cat" if i % 2 == 0 else "dog")
	for n in duration:
		if n > 0: f.sleep_until_morning()
		check(f.day == n + 1, "calendar")
		if family.spouse == -1:
			if not busy and not gifts and n % 3 != 0: continue
			f.tick(240.0 / Farm.GAME_MINUTES_PER_SECOND)
			check(walks.location(f, i).available, "meeting in village")
			family.talk(f, i)
			if gifts: family.gift(f, i, item)
			var points := family.points(i)
			var inventory := f.item_count(item)
			for duplicate in 4:
				family.talk(f, i)
				if gifts: family.gift(f, i, item)
			check(family.points(i) == points and f.item_count(item) == inventory, "repeat greeting or gift")
			if family.reason(f, i, "story").is_empty(): family.story(f, i)
			if family.reason(f, i, "confess").is_empty(): family.confess(f, i)
			if family.reason(f, i, "date").is_empty(): family.date(f, i)
			if family.reason(f, i, "propose").is_empty(): family.propose(f, i)
			if family.reason(f, i, "wedding").is_empty(): family.wedding(f, i)
			continue
		check(walks.location(f, i).home, "home at breakfast")
		var line := family.talk(f, i)
		if "결혼기념일" in line: weddings += 1
		if "생일" in line: birthdays += 1
		if line == previous: repeats += 1
		lines[line] = 1
		previous = line
		if line in family.PEOPLE[i].seasons: seasons[line] = 1
		if family.children.size() < 2:
			var child: String = family.CHILD_NAMES[family.children.size()]
			if family.reason(f, i, "welcome", child).is_empty(): family.welcome(f, child)
		if f.day % 3 == 1:
			f.vitals.refill()
			f.vitals.spend(35, 10)
			var before := f.vitals.stamina
			family.help_farm(f, "rest")
			check(f.vitals.stamina - before == 15 + 5 * family.helpers(f), "rest scales with helpers")
		else:
			var pick := f.hillside_id()
			var before := f.item_count(pick)
			family.help_farm(f, "forage")
			var gain := f.item_count(pick) - before
			check(gain == (2 if f.day % 7 == 6 and f.companion.kind == "cat" else 1), "Saturday gathering")
			harvest += 1
			extra += gain - 1
		var stock := f.item_count(f.hillside_id())
		family.help_farm(f, "forage")
		check(family.help_day == f.day and f.item_count(f.hillside_id()) == stock, "one family activity")
		f.tick(300.0 / Farm.GAME_MINUTES_PER_SECOND)
		var at_work := walks.location(f, i)
		check(at_work.home == (f.day % 7 in [0, 6]) and at_work.available != at_work.home, "weekday shifts")
		f.tick(390.0 / Farm.GAME_MINUTES_PER_SECOND)
		check(walks.location(f, i).home, "home for supper")
		if f.day % Farm.DAYS_PER_YEAR == 0:
			var copy := Farm.new()
			check(copy.restore(f.snapshot()) and copy.snapshot() == f.snapshot(), "year-end household save")
	check(family.spouse == i and family.helpers(f) == 2, "spouse and two grown children")
	check(repeats == 0, "no consecutive household lines")
	if family.children.size() == 2:
		check(family.children[0].born == family.married_day + 28 and family.children[1].born == family.married_day + 112, "siblings")
	if busy:
		check(weddings == YEARS - 1 and birthdays == 2 * YEARS - 3, "birthdays and anniversaries")
		check(seasons.size() == 4 and lines.size() >= 30, "distinct household conversations")
	return {"route":route, "index":i, "wedding":family.married_day, "lines":lines.size(), "seasonal":seasons.size(),
		"repeats":repeats, "gathers":harvest, "extra":extra}

func kitchen() -> void:
	var f := Farm.new()
	var seen := {}
	var ingredients := {}
	for dish in f.Kitchen.RECIPES.values():
		for item in dish.needs: ingredients[item] = 1
	for item in ingredients: check(f.add_item(item, 1000), "pantry " + item)
	var last := -10
	var offers := 0
	var yearly := []
	for n in DAYS:
		if n > 0: f.sleep_until_morning()
		if n == 0:
			f.tick(180.0 / Farm.GAME_MINUTES_PER_SECOND)
			for dish in f.Kitchen.MARKET_ART: f.finish_market_class(dish)
		if n % f.DAYS_PER_YEAR == 0: yearly.append(0)
		var id := f.meal_recommendation()
		if id.is_empty(): continue
		var before := f.item_count(id)
		check(f.meal_recommendation().is_empty() and f.day - last >= 2, "recipe cooldown")
		check(f.can_cook_meal(id), "available ingredients")
		f.cook_meal(id)
		check(f.item_count(id) == before + 1, "cook suggestion")
		last = f.day
		seen[id] = true
		offers += 1
		yearly[-1] += 1
	check(seen.size() == f.Kitchen.RECIPES.size() and offers == 32 * YEARS, "all recipes enter rotation")
	print("KITCHEN total=", offers, " yearly=", yearly, " distinct=", seen.size(), "/", f.Kitchen.RECIPES.size())

func guardians() -> void:
	for starter in Farm.GuardianPet.IDS:
		for route in ["care", "both", "activity"]:
			var f := Farm.new()
			var g := f.guardians
			g.choose(starter, f.day)
			for id in g.IDS:
				if id != starter: g.trial(id, f)
			for n in 18:
				if n > 0: f.sleep_until_morning()
				for repeat in 5:
					if route != "activity": g.care(f.day)
					for id in g.IDS:
						if route != "care": g.record(id, f.day)
				if n == 2:
					for id in g.IDS:
						if id != starter: g.trial(id, f)
					check(g.pet_count() == (1 if route == "care" else 4), "distinct trial days")
				var per_day := 2 if route == "care" else 1 if route == "activity" else 3
				check(g.xp(starter) == mini(18, (n + 1) * per_day), "daily XP caps")
				if g.stage(starter) == 2: break
			check(g.stage(starter) == 2 and g.bonus(starter) == 3, "adult strength")
			check(f.day == {"care":9, "both":6, "activity":18}[route], "adulthood")
			check(Farm.new().restore(f.snapshot()), "pet checkpoint")

func _initialize() -> void:
	for i in Farm.FamilyLife.PEOPLE.size():
		for route in ["daily", "gifts", "occasional"]:
			var report := run_household(i, route)
			print("HOUSEHOLD ", JSON.stringify(report))
			check(report.wedding == {"daily":77, "gifts":65, "occasional":118}[route], "wedding pace")
	guardians()
	kitchen()
	print("HOUSEHOLD ", checks, " checks, ", failures, " failures")
	quit(int(failures > 0))
