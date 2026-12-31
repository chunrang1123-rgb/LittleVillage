extends SceneTree
const Play = preload("res://scripts/orchard_play.gd")
var checks := 0
var failures := 0

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func _initialize() -> void:
	var p := Play.new()
	p.reset(0)
	check(p.spring and p.hint().contains("A/D") and p.attraction==0.0,"spring starts on a quiet walk")
	p.advance(0.2,-1.0)
	check(p.walking and p.facing<0 and p.x==277.0,"turn left")
	p.act()
	check(p.origin.x < p.x and p.breeze<0 and p.hint().contains("꽃잎"),"petals follow the pinwheel")
	p.advance(0.1,1.0)
	p.act()
	check(p.elapsed == 0.1 and p.spin>1.0 and p.slow_spin<p.spin,"ignore key bounce, provide gentle motion")
	p.advance(1.2,0.0)
	check(p.attraction==1.0 and p.hint().contains("나비"),"butterfly lands")
	p.act()
	p.advance(0.4,0.0)
	check(p.attraction==1.0 and p.breeze==1.0,"second gust keeps butterflies near")
	p.advance(7.0,-1.0)
	check(p.attraction==0.0 and p.x==Play.LEFT,"butterflies leave, left boundary")
	p.reset(2)
	check(not p.spring and p.spin==0.0 and not p.walking and p.hint().contains("A/D"),"autumn resets spring")
	var start := p.x
	p.act()
	p.advance(0.18,1.0)
	check(p.x==start and not p.walking and p.hint().contains("모았다"),"crouch in place")
	p.act()
	p.advance(0.32,1.0)
	check(p.elapsed==0.5 and p.x==start and p.hint().contains("뛰어"),"one scoop per throw")
	p.advance(0.5,1.0)
	check(is_equal_approx(p.x,start+17.0) and p.walking,"resume movement after throw")
	p.advance(0.8,0.0)
	check(is_equal_approx(p._chip_x(),p.chip_end) and p.hint().contains("도토리"),"chipmunk reaches pile")
	var previous := p._chip_x()
	p.act()
	check(is_equal_approx(previous,p._chip_x()),"second toss starts from current spot")
	p.advance(8.0,1.0)
	check(p.x==Play.RIGHT and p._chip_x()>640 and p.hint().contains("A/D"),"right boundary and departure")
	for season in [0,2]:
		var expected := Play.new()
		expected.reset(season)
		expected.act()
		expected.advance(1.0,-1.0)
		for fps in [24,60,120]:
			p.reset(season)
			p.act()
			var short_line := true
			for i in range(fps):
				p.advance(1.0/fps,-1.0)
				short_line = short_line and p.hint().length()<=40
			check(short_line and is_equal_approx(p.x,expected.x) and is_equal_approx(p.spin,expected.spin) and is_equal_approx(p.attraction,expected.attraction),"frame independence %d %d" % [season,fps])
	print("ORCHARD PLAY ",checks," checks, ",failures," failures")
	quit(int(failures>0))
