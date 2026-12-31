extends SceneTree
const Creek = preload("res://scripts/creek_play.gd")
var errors := 0
var checks := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		errors += 1
		printerr("FAIL ",message)

func _initialize() -> void:
	var play := Creek.new()
	play.reset()
	check(not play.game and not play.flying and not play.skip_window(), "sitting at first")
	var first := play.hint()
	play.act()
	play.advance(0.10)
	play.act()
	play.advance(0.06)
	check(play.hint()!=first and play._splashes.size()==1,"kick lands once despite repeated key")
	check(play._splashes[0].at==Creek.TOES,"kick splash originates at the feet")
	play.advance(0.51)
	play.act()
	play.advance(0.15)
	check(play._splashes.size()==2,"next kick can overlap the previous ripple")
	play.advance(20.0)
	check(play.hint()==first and play._splashes.is_empty(),"all ripples decay")
	play.toggle()
	check(play.game and not play.flying and play.skips==0,"quiet stream before the throw")
	play.act()
	play.act()
	play.advance(3.0)
	check(not play.flying and play.skips==2,"early taps do not extend or block an easy two-skip throw")
	var restart := play.hint()
	play.act()
	check(play.flying and play.skips==0 and play.hint()!=restart,"unlimited retries")
	play.advance(0.76)
	check(play.skip_window(),"landing cue before impact")
	for i in range(8): play.act()
	play.advance(6.0)
	check(not play.flying and play.skips==3 and not play.skip_window(),"one extension per landing")
	for hz in [12,24,60,144]:
		play.act()
		var taps := 0
		var in_pool := true
		var forward := true
		var last_position := Creek.HAND
		var concise := true
		for i in range(8*hz):
			if not play.flying: break
			var stone := play.stone_at(play._elapsed)
			in_pool = in_pool and Rect2(8,43,622,265).has_point(stone)
			forward = forward and stone.x>=last_position.x
			last_position = stone
			concise = concise and play.hint().length()<=42
			if play.skip_window():
				taps += 1
				play.act()
				check(not play.skip_window(),"cue closes immediately")
			play.advance(1.0/hz)
		check(not play.flying and taps==4 and play.skips==6,"six contacts at %d Hz" % hz)
		check(in_pool and forward and concise,"visible path and hints at %d Hz" % hz)
		play.advance(15)
		check(play._splashes.is_empty(),"old splash expires at %d Hz" % hz)
	play.act()
	play.advance(1.1)
	check(play.flying and play.skips==1,"first rebound")
	play.toggle()
	check(not play.flying and not play.game and play._splashes.is_empty(),"changing mode clears midair stone")
	play.act()
	play.reset()
	check(not play.game and play.skips==0 and play.hint()==first and play._kick==0.0,"reopening resets all transients")
	print("CREEK PLAY %d checks, %d failures" % [checks,errors])
	quit(int(errors>0))
