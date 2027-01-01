extends Control
## Local station. Tuning in reads the same calendar, crops and demand notices as
## the rest of the game. It never resolves an order, claims a gift or rolls RNG.
signal returned

const Art = preload("res://scripts/minhwa_art.gd")
const Light = preload("res://scripts/seasonal_light.gd")
const Rates = preload("res://scripts/market_rates.gd")
const Tools = preload("res://scripts/work_tools.gd")
const Channels := ["날씨", "마을", "시세"]
const Seasons := ["봄","여름","가을","겨울"]
const Weather := {"Clear":"맑음", "Rain":"비", "Wind":"바람", "Snow":"눈"}
const Pine := Color("123336")
const Paper := Color("fff4d7")
const Gold := Color("ffda84")
const Mint := Color("a1e8cf")
const Speech := Rect2(526,221,84,33)
const Power := Rect2(526,262,84,33)
const Story := Rect2(33,59,478,245)

var channel := 0
var page := 0
var programs := []
var _farm
var _clock := 0.0
var _voice := ""
var _unavailable := false

func _ready() -> void:
	size = Vector2(640,360)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hide()

static func _date(f,d:int) -> String:
	return "%s %d일" % [Seasons[f._season_for_day(d)], posmod(d-1,f.DAYS_PER_SEASON)+1]

static func _forecast(f,d:int) -> Dictionary:
	var season:int = f._season_for_day(d)
	var sky:String = f.weather_for_day(d)
	var times := Light.sun_times(d)
	var lead := "오늘" if d == f.day else "내일"
	var sun := "일출 %s    일몰 %s" % [Light.format_time(times.x),Light.format_time(times.y)]
	var advice:String = {
		"Clear":"해가 잘 들어요. 물뿌리개를 채워 텃밭을 둘러보세요.",
		"Rain":"텃밭에 단비가 내려요. 물주기는 하늘에 맡겨 두세요.",
		"Snow":"눈은 물주기를 대신하지 않아요. 마른 밭이 있으면 물을 주세요.",
		"Wind":"바람이 불어요. 들일을 마치면 따뜻한 차를 한 잔 드세요."
	}[sky]
	if sky == ["Rain","Clear","Wind","Snow"][season]:
		advice = [
			"비가 텃밭에 물을 줘요. 잘 여문 당근을 뽑으면 빗물 당근도 나와요.",
			"햇살이 좋아요. 잘 여문 당근을 뽑으면 햇살 당근도 나와요.",
			"가을바람이 불어요. 잘 여문 당근을 뽑으면 황금 당근도 나와요.",
			"눈은 물주기를 대신하지 않아요. 잘 여문 당근을 뽑으면 서리 당근도 나와요."
		][season]
	var other := d+1 if d == f.day else d-1
	var sub := ""
	if other <= f.MAX_DAY:
		sub = "%s %s    %s" % ["내일" if other>d else "오늘",_date(f,other), Weather[f.weather_for_day(other)]]
	var term := Light.term(d)
	var header := lead+" "+_date(f,d)+("  ·  "+term if term!="" else "")
	return {"day":d, "sky":sky, "who":4, "tag":header, "title":Weather[sky],
		"caption":sun, "extra":sub, "headline":lead+"의 농사 날씨", "body":advice}

static func _town(f) -> Array:
	var news := []
	var goods:Array = f.mountain_goods()
	var pair := "%s · %s" % [f.TrailFood.ITEMS[goods[0]][0], f.TrailFood.ITEMS[goods[1]][0]]
	var term := Light.term(f.day)
	var letter:Dictionary = f.letter.details(f)
	if not letter.is_empty():
		news.append({"who":2, "tag":term+" 특집", "title":letter.label, "caption":_date(f,f.day), "extra":"절기 밥상",
			"headline":"마을이 함께 먹는 "+letter.label,
			"body":"오늘은 %s입니다. 가족과 이웃에게 안부를 전해 보세요." % term})
	var is_fair:bool = f.day%5 == 0
	var gap:int = 5-f.day%5
	var soon:bool = f.day+gap <= f.MAX_DAY
	var upcoming := _date(f,f.day+gap) if soon else ""
	var kitchen := "장터 부엌과 풍물마당이 열렸어요. 오후 6시 전까지 들러 보세요."
	if not f.market_class_open():
		kitchen = "장터 부엌과 풍물마당은 오전 8시부터 오후 6시 전까지 열려요." if f.minute_of_day>=360 and f.minute_of_day<480 else "오늘 장터 부엌 수업은 끝났어요. 다음 장날에 만나요."
	if f.day==1 or is_fair:
		news.append({"who":2, "tag":"중앙시장", "title":"오늘은 장날" if is_fair else "첫날 마중",
			"caption":"장터 부엌   08:00 ~ 18:00", "extra":("다음 오일장   "+upcoming) if soon else "",
			"headline":"솔내 오일장" if is_fair else "첫날 마중 수업", "body":kitchen})
	elif soon:
		news.append({"who":2, "tag":"중앙시장", "title":upcoming, "caption":"다음 오일장까지 %d일" % gap,
			"extra":"장터 부엌   08:00 ~ 18:00", "headline":"다음 장날은 %s입니다" % upcoming,
			"body":"손수 키운 채소를 좌판에 올리고 장터 부엌에서 강원도 집밥도 배워 보세요."})
	news.append({"who":4, "tag":Seasons[f._season_index()]+" 산길 안내", "title":pair, "caption":"제철 채집물",
		"extra":"장날엔 좌판으로", "headline":"숲해설가 강솔의 산중 소식",
		"body":"요즘 산에서 눈여겨볼 건 %s, %s 두 가지예요. 오일장 좌판에 올리면 제철 값을 더 받아요." % [f.TrailFood.ITEMS[goods[0]][0],f.TrailFood.ITEMS[goods[1]][0]]})
	var ripe := 0
	var dry := 0
	var tip := ""
	for i in f.PLOT_COUNT:
		if f.crop_states[i] == f.CropState.RIPE:
			ripe += 1
			if tip.is_empty():
				var tool:String = f.tool_label(Tools.recommended(f,f.plot_target(i)))
				tip = "지금 수확할 작물은 %s입니다. 추천 도구는 %s입니다." % [f.CROPS[f.crop_ids[i]].label,tool]
		if f.crop_states[i] == f.CropState.PLANTED or f.crop_needs_care(i): dry += 1
	news.append({"who":2, "tag":"우리 집 텃밭", "title":"수확할 곳 %d칸" % ripe, "caption":"물을 줄 곳 %d칸" % dry,
		"extra":"오늘의 농사 수첩", "headline":"텃밭 돌봄 알리미",
		"body":tip if ripe else ("마른 밭에 물을 주세요. 우물에서 물을 길을 수 있어요." if dry else "지금은 수확이나 물주기가 급한 곳이 없어요. 잠시 쉬어 가세요.")})
	return news

static func _market(f) -> Array:
	var prices:Dictionary = f.mart_prices()
	var news := []
	for yearly in [false,true]:
		var note := Rates.news(f,f.day,yearly)
		var quote := "마트 매입가   %d원" % prices[note.id] if prices.has(note.id) else "매입가 미정"
		news.append({"who":5, "tag":"올해의 수요" if yearly else "제철 수요", "title":note.name,
			"caption":quote, "extra":note.phase, "headline":"%s  ·  %s" % [note.source,note.phase],
			"body":note.text, "product":note.id})
	return news

func watch(f) -> void:
	close()
	_farm = f
	channel = 0
	page = 0
	_clock = 0.0
	_unavailable = false
	var forecasts := [_forecast(f,f.day)]
	if f.day < f.MAX_DAY: forecasts.append(_forecast(f,f.day+1))
	programs = [forecasts,_town(f),_market(f)]
	show()
	queue_redraw()

func close() -> void:
	_mute()
	hide()
	_farm = null
	programs = []

func _mute() -> void:
	if _voice != "":
		DisplayServer.tts_stop()
		_voice = ""

func _notification(what:int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_EXIT_TREE] or (what==NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree()):
		_mute()

func _read() -> void:
	if _voice.is_empty(): return
	var p:Dictionary = programs[channel][page]
	var text := "%s. %s. %s. %s. %s. %s." % [p.tag,p.title,p.caption,p.extra,p.headline,p.body]
	DisplayServer.tts_speak(text,_voice,85,1.0,1.0,0,true)

func _toggle_reader() -> void:
	if not _voice.is_empty():
		_mute()
		return
	_unavailable = true
	# A Linux build may advertise TTS even when its optional speech daemon is absent.
	if not (OS.has_feature("windows") or OS.has_feature("macos")): return
	if ProjectSettings.get_setting_with_override("audio/general/text_to_speech") and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var voices := DisplayServer.tts_get_voices_for_language("ko")
		if not voices.is_empty():
			_voice = voices[0]
			_unavailable = false
			_read()

func handle(key:int) -> void:
	if not visible or _farm==null: return
	match key:
		KEY_ESCAPE:
			close()
			returned.emit()
			return
		KEY_V:
			_toggle_reader()
			queue_redraw()
			return
		KEY_1,KEY_2,KEY_3: channel = key-KEY_1; page = 0
		KEY_LEFT,KEY_A: channel = posmod(channel-1,programs.size()); page = 0
		KEY_TAB,KEY_RIGHT,KEY_D: channel = posmod(channel+1,programs.size()); page = 0
		KEY_UP,KEY_W: page = posmod(page-1,programs[channel].size())
		KEY_DOWN,KEY_S,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E: page = posmod(page+1,programs[channel].size())
		_: return
	_unavailable = false
	_read()
	queue_redraw()

func _button(i:int) -> Rect2:
	return Rect2(526,95+i*40,84,33)

func _gui_input(event:InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and visible):return
	accept_event()
	if event.button_index == MOUSE_BUTTON_WHEEL_UP: handle(KEY_UP)
	elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN: handle(KEY_DOWN)
	elif event.button_index == MOUSE_BUTTON_LEFT:
		for i in 3:
			if _button(i).has_point(event.position):handle(KEY_1+i);return
		if Power.has_point(event.position):handle(KEY_ESCAPE)
		elif Speech.has_point(event.position):handle(KEY_V)
		elif Story.has_point(event.position):handle(KEY_DOWN)

func _process(delta:float) -> void:
	if not visible or _farm==null:return
	var tick := int(_clock*12)
	_clock += delta
	if int(_clock*12) != tick:queue_redraw()

func _text(x:int,y:int,w:int,s:String,px:int,c:Color,align:=HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var font := get_theme_default_font()
	while px>10 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w: px-=1
	draw_string(font,Vector2(x,y),s,align,w,px,c)

func _bevel(rect:Rect2,c:Color,notch:=3) -> void:
	draw_rect(Rect2(rect.position+Vector2(notch,0),rect.size-Vector2(notch*2,0)),c)
	draw_rect(Rect2(rect.position+Vector2(0,notch),rect.size-Vector2(0,notch*2)),c)

func _weather(sky:String) -> void:
	if sky=="Clear":return
	draw_rect(Rect2(34,59,254,154),Color("29566f70") if sky=="Rain" else Color("547a8d38"))
	for i in 45:
		var x := 41+posmod(47*i,240)
		var y := 65+posmod(31*i,130)
		if sky=="Rain":
			y = 60+posmod(y+int(_clock*149),140)
			draw_line(Vector2(x,y),Vector2(x-4,y+10),Color("bcecf6bf"),1.3)
		elif sky=="Snow":
			y = 60+posmod(y+int(_clock*31),148)
			draw_rect(Rect2(x+roundf(4*sin(i+_clock*2.0)),y,3,3),Color.WHITE)
		elif i%3==0:
			x = 35+posmod(x+int(125*_clock),217)
			draw_rect(Rect2(x,y,13+i%19,1.5),Color("ffefd89d"))

func _draw() -> void:
	if not visible or _farm==null:return
	var p:Dictionary = programs[channel][page]
	draw_rect(Rect2(0,0,640,360),Color("0d181edd"))
	# Veneer, brass trim and a tuning dial that points at the current channel.
	_bevel(Rect2(9,7,622,314),Color("271c1b"),9)
	_bevel(Rect2(12,10,616,306),Color("d49a5a"),7)
	_bevel(Rect2(15,14,610,300),Color("834a30"),6)
	for i in 39:
		draw_rect(Rect2(18,17+i*7,604,2),Color("673a2b"))
	_bevel(Rect2(24,19,496,290),Color("34251e"),7)
	_bevel(Rect2(27,22,490,284),Color("c08b57"),5)
	_bevel(Rect2(29,24,486,280),Color("142629"),5)
	_bevel(Rect2(34,28,477,272),Pine)
	_text(48,49,120,"솔내방송",15,Paper)
	_text(142,49,148,"제%d채널   %s" % [channel+1, Channels[channel]],12,Gold)
	_text(297,49,198,"%d년 %s   %s" % [1+(_farm.day-1)/_farm.DAYS_PER_YEAR,_date(_farm,_farm.day),Light.format_time(_farm.minute_of_day)],12,Mint,HORIZONTAL_ALIGNMENT_RIGHT)
	var season:int = _farm._season_for_day(p.get("day",_farm.day))
	Art.sprite(self,"season_places",season,Rect2(34,59,254,154),Color.WHITE,false)
	if channel==0:_weather(p.sky)
	Art.sprite(self,"yeon_portraits",p.who,Rect2(104,66+roundf(sin(_clock*2.3)),148,148))
	draw_rect(Rect2(288,59,223,154),[Color("1c5359"),Color("326149"),Color("764733")][channel])
	draw_rect(Rect2(304,75,4,15),Gold)
	_text(317,88,186,p.tag,13,Gold)
	_text(304,128,196,p.title,26,Paper)
	draw_rect(Rect2(305,140,186,1),Color("fff5d952"))
	_text(304,162,198,p.caption,14,Paper)
	_text(304,192,198,p.extra,14,Mint if channel!=2 else Gold)
	draw_rect(Rect2(34,213,477,4),Gold)
	draw_rect(Rect2(34,217,477,81),Paper)
	_text(50,243,360,p.headline,16,Pine)
	_text(421,242,74,"%d / %d" % [page+1,programs[channel].size()],12,Color("7a5436"),HORIZONTAL_ALIGNMENT_RIGHT)
	var lines := str(p.body).split(". ",true,1)
	_text(50,266,446,lines[0]+("." if lines.size()>1 else ""),14,Pine)
	if lines.size()>1:_text(50,286,446,lines[1],14,Pine)
	var center := Vector2(568,55)
	draw_circle(center,31,Color("402822"))
	draw_circle(center,28,Gold)
	draw_circle(center,25,Pine)
	for i in 3:
		var point := Vector2.UP.rotated((i-1)*0.95)
		draw_line(center+point*16,center+point*23,Gold if i==channel else Color("658377"),4)
	_text(547,68,42,"%02d" % (channel+1),19,Paper,HORIZONTAL_ALIGNMENT_CENTER)
	for i in 3:
		_bevel(_button(i).grow(2),Color("422826"))
		_bevel(_button(i),Gold if i==channel else Pine)
		_text(528,117+i*40,80,"%d   %s" % [i+1,Channels[i]],14,Pine if i==channel else Paper,HORIZONTAL_ALIGNMENT_CENTER)
	_bevel(Speech,Mint if _voice!="" else Paper)
	_text(527,242,82,"V  음소거" if _voice!="" else "V  듣기",13,Pine,HORIZONTAL_ALIGNMENT_CENTER)
	_bevel(Power,Color("8c312d"))
	_text(527,283,82,"Esc  끄기",13,Paper,HORIZONTAL_ALIGNMENT_CENTER)
	var guide := "← →  채널 바꾸기       ↑ ↓  이전 · 다음 소식       V  음성 켜기 / 끄기"
	if _unavailable:guide="이 기기에서는 한국어 음성 대신 자막으로 방송을 볼 수 있어요."
	_text(15,344,610,guide,13,Paper,HORIZONTAL_ALIGNMENT_CENTER)
