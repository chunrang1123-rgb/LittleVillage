extends SceneTree

const TV = preload("res://scripts/home_tv.gd")
const State = preload("res://scripts/game_state.gd")
const Rates = preload("res://scripts/market_rates.gd")
const Light = preload("res://scripts/seasonal_light.gd")
var checks := 0
var failures := 0
var returns := 0

func _initialize() -> void:
	run.call_deferred()

func check(pass_:bool,note:String) -> void:
	checks += 1
	if not pass_:
		failures += 1
		printerr("FAIL ",note)

func run() -> void:
	var f := State.new()
	f.start_farm()
	var tv := TV.new()
	root.add_child(tv)
	tv.returned.connect(func():returns+=1)
	check(not tv.visible, "Off by default")
	tv.watch(f)
	check(tv.visible and tv.channel==0 and tv.page==0, "First channel opens on today")
	check(tv.programs[1][0].title=="첫날 마중", "Opening-day lesson is not a five-day market")
	var before := f.snapshot()
	tv.handle(KEY_UP)
	check(tv.page==1 and tv.programs[0][1].sky=="Rain", "Previous wraps to tomorrow")
	tv.handle(KEY_DOWN)
	check(tv.page==0, "Next wraps to today")
	tv.handle(KEY_LEFT)
	check(tv.channel==2 and tv.page==0, "Channel wraps and item resets")
	tv.handle(KEY_ENTER)
	check(tv.page==1, "Second demand bulletin")
	tv.handle(KEY_2)
	check(tv.page==0 and tv.channel==1, "Direct channel tuning")
	await process_frame
	tv.handle(KEY_1)
	if DisplayServer.get_name()=="headless":
		tv.handle(KEY_V)
		check(tv._unavailable and tv.visible, "Speech remains optional when TTS is unavailable")
	tv.handle(KEY_ESCAPE)
	tv.handle(KEY_ESCAPE)
	check(not tv.visible and tv._voice=="" and returns==1 and tv.programs.is_empty(), "One return, no speech")
	check(f.snapshot()==before, "Changing channels never spends resources, consumes mail or advances time")
	tv.watch(f)
	tv.close()
	check(returns==1, "Parent teardown is silent")
	for d in range(1,State.DAYS_PER_YEAR*2+1):
		f.day = d
		tv.watch(f)
		var current:Dictionary = tv.programs[0][0]
		var next:Dictionary = tv.programs[0][1]
		check(current.sky==f.weather_name() and next.sky==State.weather_for_day(d+1), "Weather at %d" % d)
		var special := f._special_crop_id()
		if special!="":
			var label:String = {"rainroot":"빗물 당근","sunfruit":"햇살 당근","amber_carrot":"황금 당근","frost_carrot":"서리 당근"}[special]
			check(current.body.contains(label), "Special crop and weather agree")
		else: check(not current.body.contains("당근"), "No carrot bonus on ordinary days")
		if current.sky=="Snow": check(current.body.contains("대신하지 않아요"), "Snow never waters crops")
		var sun := Light.sun_times(d+1)
		check(next.caption.contains(Light.format_time(sun.x)) and next.caption.contains(Light.format_time(sun.y)), "Daylight at %d" % d)
		if d%28==0:
			check(next.tag.contains(TV.Seasons[(d/28)%4]+" 1일"), "Rolls over into a new season")
		var prices := f.mart_prices()
		for i in 2:
			var p:Dictionary = tv.programs[2][i]
			var bulletin := Rates.news(f,d,i==1)
			check(p.product==bulletin.id and p.extra==bulletin.phase and p.body==bulletin.text, "No premature contract resolution")
			check(p.caption.contains("%d원" % prices[p.product]), "Local mart quotes")
	f.day=28
	tv.watch(f)
	check(tv.programs[1][0].title=="여름 2일", "Next fair crosses into summer")
	f.day=5
	for m in [360,479,480,1079,1080,1439,0,119]:
		f.minute_of_day=m
		tv.watch(f)
		var fair:Dictionary=tv.programs[1][0]
		check(fair.body.contains("열렸어요")==f.market_class_open(), "Class hours %d" % m)
		check(fair.body.contains("끝났어요")== (m>=1080 or m<360), "After midnight uses same farm day")
	f.day=98
	tv.watch(f)
	check(tv.programs[1][0].title=="동지팥죽" and tv.programs[0][0].tag.contains("동지") and f.letter.last_claim==0, "Solstice feature never claims the gift")
	var garden := State.new()
	garden.start_farm()
	for crop in ["carrot","tomato","lettuce","corn"]:
		garden.crop_ids[0] = crop
		garden.crop_states[0] = State.CropState.RIPE
		tv.watch(garden)
		var article:Dictionary = tv.programs[1].back()
		var tool:String = {"carrot":"삽","tomato":"채집 바구니","lettuce":"수확칼","corn":"손낫"}[crop]
		check(article.body.contains(tool) and article.body.contains(garden.CROPS[crop].label), "Ripe plot recommends correct tool for "+crop)
	for d in [2,85]:
		garden.day = d
		garden.crop_ids[0] = "carrot"
		garden._begin_growth(0)
		tv.watch(garden)
		var garden_report:Dictionary = tv.programs[1].back()
		if d==2: check(tv.programs[0][0].sky=="Rain" and garden_report.caption.ends_with("0칸"), "Rain waters the planted carrot")
		else: check(tv.programs[0][0].sky=="Snow" and garden_report.caption.ends_with("1칸"), "Snow leaves the planted carrot dry")
	f.day=State.MAX_DAY
	tv.watch(f)
	tv.handle(KEY_DOWN)
	check(tv.page==0 and tv.programs[0].size()==1, "No fictional day beyond the save limit")
	tv.queue_free()
	await process_frame
	print("HOME TV ",checks," checks, ",failures," failures")
	quit(1 if failures>0 else 0)
