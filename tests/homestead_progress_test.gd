extends SceneTree

const Progress := preload("res://scripts/homestead_progress.gd")
var failures := 0

func _initialize() -> void:
	var p := Progress.new()
	check(p.total_level() == 4 and p.rank_name() == "새내기 개척자", "initial rank")
	for skill in Progress.SKILL_IDS:
		check(p.xp(skill) == 0 and p.level(skill) == 1, "initial XP and level: " + skill)
		check(p.next_threshold(skill) == 20 and p.yield_bonus(skill) == 0, "initial multiplier: " + skill)
		check(is_equal_approx(p.speed_multiplier(skill), 1.0), "initial production duration: " + skill)

	check(p.record("farm", 19) and p.level("farm") == 1, "first threshold boundary")
	check(p.record("farm") and p.level("farm") == 2 and p.next_threshold("farm") == 60, "level 2")
	check(is_equal_approx(p.speed_multiplier("farm"), 0.85) and p.yield_bonus("farm") == 0, "level 2 unlock")
	check(p.record("farm", 40) and p.level("farm") == 3 and p.yield_bonus("farm") == 1, "level 3 unlock")
	check(p.record("farm", 60) and p.level("farm") == 4 and is_equal_approx(p.speed_multiplier("farm"), 0.70), "level 4 unlock")
	check(p.record("farm", 80) and p.level("farm") == 5 and p.next_threshold("farm") == 0 and p.yield_bonus("farm") == 2, "level 5 unlock")
	check(not p.record("farm") and p.xp("farm") == Progress.MAX_XP, "max capped")
	check(p.rank_name() == "든든한 일꾼", "overall rank milestone")
	check(p.xp("ranch") == 0 and p.xp("forest") == 0 and p.xp("explore") == 0, "skills independent")

	var before := p.snapshot()
	check(not p.record("farm", -1) and not p.record("forest", 0), "invalid amount denied")
	check(not p.record("invented", 1), "unknown skill denied")
	check(p.level("invented") == 0 and p.xp("invented") == 0 and p.next_threshold("invented") == 0, "safe unknown-skill queries")
	check(p.snapshot() == before, "invalid records do not mutate")
	check(p.record("ranch", 9_223_372_036_854_775_807) and p.xp("ranch") == Progress.MAX_XP, "extreme increment capped safely")
	check(p.rank_name() == "숙련된 개척자", "second rank milestone")

	var detached := p.snapshot()
	detached.farm = 0
	check(p.xp("farm") == 200, "detached snapshot")
	before = p.snapshot()
	var saved: Variant = JSON.parse_string(JSON.stringify(before))
	var restored := Progress.new()
	check(restored.restore(saved) and restored.snapshot() == before, "JSON round-trip")
	for invalid_value in [-1, 201, 20.25, "20", true, null, INF, NAN]:
		var malformed := before.duplicate()
		malformed["forest"] = invalid_value
		check(not restored.restore(malformed) and restored.snapshot() == before, "bad counter is rejected atomically")
	var malformed := before.duplicate()
	malformed.erase("forest")
	check(not restored.restore(malformed) and restored.snapshot() == before, "missing key rejected atomically")
	malformed["invented"] = 20
	check(not restored.restore(malformed) and restored.snapshot() == before, "unknown key rejected atomically")
	malformed = before.duplicate()
	malformed["invented"] = 0
	check(not restored.restore(malformed) and restored.snapshot() == before, "extra key rejected atomically")
	check(not restored.restore([]) and not restored.restore(null) and restored.snapshot() == before, "malformed root rejected atomically")

	for skill in Progress.SKILL_IDS:
		p.record(skill, 200)
	check(p.total_level() == 20 and p.rank_name() == "마을의 달인", "final rank")
	if failures == 0:
		print("HOMESTEAD PROGRESS TEST PASS: four independent skills, all thresholds, automatic perks, safe XP award, rank milestones, strict atomic save validation.")
		quit(0)
	else:
		printerr("HOMESTEAD PROGRESS TEST FAIL: ", failures)
		quit(1)

func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", description)
