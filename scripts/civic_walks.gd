extends RefCounted
## Duty rounds use the same fractional game minute inside and outside the
## village. A round begins and ends on the doorstep of its home station.
const District=preload("res://scripts/district.gd")
const Street=preload("res://scripts/street_people.gd")
const Sun=preload("res://scripts/seasonal_light.gd")
const STAFF:=[
	["courier","집배원 수빈",0,40.7,"우편 배달","오늘은 손으로 꾹꾹 눌러 쓴 편지가 많네요."],
	["constable","경찰관 태호",3,35.15,"골목 순찰","이 골목을 한 바퀴 돌면 다들 얼굴부터 알아봐요."],
	["firefighter","소방관 지후",8,33.3,"안전 점검","소방서 앞부터 골목 끝까지 천천히 살펴보고 있어요."]
]
# Bends use only x,y. Work stops add a duration in game minutes and a place.
# Take the northeast side of the gas station, then the alley between
# the pump forecourt and the tiled house. Its mailbox faces the south yard.
const NORTH_MAIL:=[
	[564,-734],[644,-652],[879,-593],[932,-547],[940,-492],[1043,-475,10,"기와집"],
	[1138,-432],[1210,-477],[1166,-702],[753,-686],
	[111,-623],[100,-416],[218,-405,9,"돌담집"],[178,-36],[329,113],[1395,137],[1928,124],
	[2057,-33],[2031,-373],[1939,-423,9,"빨간 지붕집"],[2324,-286],[2324,-669],[1998,-641],
	[1502,-776,7,"면사무소"],[1036,-684],[648,-699]
]
const SOUTH_MAIL:=[
	[622,-680],[579,-542],[579,-394],[758,-362],[758,86],[986,302],[992,561],[801,988],
	[723,1288],[723,1575],[973,1575,12,"감나무집"],[1317,1538],[1789,1505,9,"돌계단집"],
	[2090,1530],[2096,1299],[1935,894],[1935,674],[1880,585],[1410,594],[1016,550],[995,284],
	[751,86],[758,-362],[579,-394],[579,-542],[622,-680]
]
const STATION_BEAT:=[
	[1998,-641],[1665,-773],[1528,-758,6,"면사무소 앞길"],
	[1519,-662],[2037,-601]
]
const MARKET_BEAT:=[
	[2268,-645],[2264,-33],[2116,165],[1891,247],
	[1848,382,9,"시장"],[1824,561],[1421,559],[1193,530],[1197,348],
	[1197,269,7,"통학로"],[1289,124],[2013,132],[2264,-33],[2268,-645]
]
const BRIDGE_BEAT:=[
	[2268,-638],[2268,58],[2705,176],[3097,137],[3517,184],
	[3798,180,8,"다리"],[4081,180],[4259,145,7,"식당가"],
	[4040,202],[3674,202],[3082,228],[2279,180],[2268,-636]
]
const SAFETY:=[
	[2022,937],[1965,672],[1891,552],[1587,493,10,"시장 소화기"],
	[1417,476],[1424,195],[1994,174],[2235,106],[2682,75,8,"식당"],
	[2984,228],[3164,439],[3102,763],[2954,900],[2486,842]
]
const HOMES:=[
	[2105,909],[1785,1120],[1393,1101,9,"병원"],[882,1127],[579,1081,7,"농협"],
	[823,1218],[1151,1101],[1735,1114],[2052,1301,10,"마을 소화전"],[2066,1011]
]
const BRIEFS:={
	"면사무소 앞길":["골목 살피기","어르신들이 자주 지나는 길이라 통행에 불편은 없는지 보려고요."],
	"시장":["장터 순찰","사람이 몰리는 곳에서는 지갑을 잘 챙기세요."],
	"통학로":["통학로 살피기","아이들이 뛰어나오는 길이라 한 번 더 둘러봐요."],
	"다리":["다리 순찰","개울 쪽 가로등 하나가 깜빡여서 살펴봤어요."],
	"식당가":["식당가 순찰","늦게 문 닫는 가게까지 한 바퀴 돌고 갑니다."],
	"시장 소화기":["소화기 점검","옥분 어르신이 소화기 자리를 비워 두셨네요."],
	"식당":["주방 점검","불 앞에 서는 분들께 안부도 묻고 왔어요."],
	"병원":["비상구 점검","비상구까지 가는 길에 물건이 쌓인 곳은 없네요."],
	"농협":["창고 점검","올해는 창고 문턱을 낮춰서 수레도 잘 다녀요."],
	"마을 소화전":["소화전 점검","골목 끝 소화전까지 물이 잘 나오는지 봐야죠."]
}

static func _stop(person:Dictionary,spot:String,elapsed:float,weather:String) -> void:
	person.spot=spot
	person.activity="inspect"
	person.facing=Vector2.LEFT if spot in ["돌담집","기와집","감나무집","농협","통학로"] else Vector2.RIGHT
	if person.id=="courier":
		person.label=spot+" 우편 배달"
		person.line="처마 밑에 넣어 두면 비가 와도 안 젖어요." if weather=="Rain" else "여기까지 오면 집 안에서 강아지가 먼저 알아봐요."
		person.activity="deliver"
		# The envelope slips into the box once, then the lid closes.
		person["drop"]=clampf(elapsed/3.5,0,1)
		if elapsed<3.5: person["remark"]="편지 왔어요!"
	else:
		person.label=BRIEFS[spot][0]
		person.line=BRIEFS[spot][1]
		if spot=="다리" and weather=="Rain":
			person.line="개울물이 불어서 다리 양쪽을 살피고 있어요."
		if elapsed<2.8: person["remark"]=person.label+" 중"

static func _sample(farm,role:int,path:Array,elapsed:float,minute:float) -> Dictionary:
	var who:Array=STAFF[role]
	var weather:String=farm.weather_name()
	var speed:float=who[3]*Street.PACES.get(weather,1.0)
	var house:Array=District.VILLAS[who[2]]
	var door:=District.entrance(Vector2(house[1],house[2]))
	var p:=Street._person(who[0],who[1],"neighbors" if role==2 else "village_life",2 if role==2 else 12,minute,speed,elapsed+0.5)
	p.pos=door
	p.label=who[4]
	p.line=who[5]
	p.activity="walk"
	p.covered=role==2
	p["night"]=minute>=Sun.sun_times(farm.day).y
	if role==0 and weather in ["Rain","Snow"]:
		p.line="오늘은 우편물이 젖을까 봐 가방에 덮개를 씌웠어요."
	if role==1 and p.night:
		p.label="야간 순찰"
		p.line="밤길은 가로등 켜진 큰길로 돌아가세요."
	if role==2:
		if weather=="Wind": p.line="오늘은 바람이 세네요. 산 아래 밭둑도 둘러봐야겠어요."
		elif weather=="Snow": p.line="소화전 위에 쌓인 눈부터 털어 내려고요."
		elif farm.season_name()=="Summer": p.line="장마철이 오기 전에 배수로를 점검하고 있어요."
	if elapsed<4:
		p.activity="inspect"
		p.label=["편지 분류","순찰 준비","장비 확인"][role]
		return p
	elapsed-=4
	for i in range(path.size()+1):
		var stop:Array=path[i] if i<path.size() else []
		var target:=Vector2(stop[0],stop[1]) if not stop.is_empty() else door
		var distance:float=p.pos.distance_to(target)
		if elapsed*speed<distance:
			p.facing=p.pos.direction_to(target)
			p.pos=p.pos.move_toward(target,elapsed*speed)
			p.walking=true
			return p
		elapsed-=distance/speed
		p.pos=target
		if stop.size()>2:
			if elapsed<stop[2]:
				_stop(p,stop[3],elapsed,weather)
				return p
			elapsed-=stop[2]
	if elapsed>=3: return {}
	p.activity="inspect"
	p.label=["배달 기록","순찰 기록","점검 기록"][role]
	p.opacity=minf(1,3-elapsed)
	return p

static func _rounds(day:int) -> Array:
	# The bridge gets a dusk visit even in the short days of winter.
	var late:=maxi(1110,Sun.sun_times(day).y-45)
	return [
		[[480,NORTH_MAIL],[840,SOUTH_MAIL]],
		[[390,STATION_BEAT],[483,MARKET_BEAT],[678,BRIDGE_BEAT],[915,MARKET_BEAT],[late,BRIDGE_BEAT],[1363,STATION_BEAT]],
		[[486,SAFETY],[688,HOMES],[888,SAFETY],[1100,HOMES]]
	]

static func people(farm) -> Array:
	var result:=[]
	if farm==null: return result
	var minute:=float(farm.minute_of_day)+float(farm._clock_fraction)
	if minute<360 or minute>=1440: return result
	var rounds:=_rounds(farm.day)
	for role in rounds.size():
		# Only the latest departure can be active. Let each worker reach the
		# station even on the longer snow-day routes.
		for index in range(rounds[role].size()-1,-1,-1):
			var duty:Array=rounds[role][index]
			var elapsed:float=minute-duty[0]
			if elapsed<0: continue
			var p:=_sample(farm,role,duty[1],elapsed,minute)
			if not p.is_empty(): result.append(p)
			break
	return result

# Read the same people and schedule the scene uses. The map pauses the clock.
# A person's marker is informational. The walking route stays pinned to the door.
static func bulletin(farm,office:int) -> Dictionary:
	if office<0 or office>=District.PUBLIC.size(): return {}
	for role in STAFF.size():
		var who:Array=STAFF[role]
		if who[2]!=District.PUBLIC[office]: continue
		for p in people(farm):
			if p.id==who[0]:
				return {"text":p.name+" · "+p.label,"pos":p.pos}
		var minute:int=farm.minute_of_day
		var shifts:Array=_rounds(farm.day)[role]
		if minute>=360:
			for shift in shifts:
				if shift[0]>minute:
					return {"text":"다음 "+who[4]+"  "+Sun.format_time(shift[0])}
		return {"text":"다음 날 "+who[4]+"  "+Sun.format_time(shifts[0][0])}
	return {}

static func accessory(c,person:Dictionary) -> void:
	if person.id not in ["courier","constable","firefighter"] or person.opacity<=0.0: return
	var side:float=-1 if person.facing.x<0 else 1
	var lift:=1.15*absf(sin(person.phase)) if person.walking else 0.0
	var origin:Vector2=c.view.position-c.PLAY.position
	var p:Vector2=(person.pos-origin-Vector2(0,lift)).round()
	_pose_xform(c,p,0,Vector2(side,1))
	var tint:=Color(1,1,1,person.opacity)
	var ink:=Color("#352d30")*tint
	var gold:=Color("#ffde72")*tint
	var red:=Color("#cc4530")*tint
	if person.id=="courier":
		c.draw_rect(Rect2(-12,-16,11,7),ink)
		c.draw_rect(Rect2(-11,-15,9,5),red)
		c.draw_rect(Rect2(-10,-14,6,1),Color.WHITE*tint)
		c.draw_rect(Rect2(-8,-13,2,2),gold)
		if person.has("drop"):
			var drop:float=person.drop
			c.draw_rect(Rect2(21,-17,3,18),ink)
			c.draw_rect(Rect2(16,-22,13,12),ink)
			c.draw_rect(Rect2(17,-21,11,10),red)
			c.draw_rect(Rect2(17,-21,11,2),Color("#fc8757"))
			c.draw_rect(Rect2(18,-19,9,2),ink)
			if drop<1.0:
				var pos:=Vector2(8,-15).lerp(Vector2(22,-17),drop)+Vector2(0,-7*sin(PI*drop))
				c.draw_rect(Rect2(pos-Vector2(6,4),Vector2(12,8)),ink)
				c.draw_rect(Rect2(pos-Vector2(5,3),Vector2(10,6)),Color("#fff4d6"))
				for x in [-4,4]: c.draw_line(pos+Vector2(x,-2),pos+Vector2(0,1),Color("#b98c54"),1)
			else: c.draw_rect(Rect2(19,-18,7,1),Color("#fff4d6"))
	elif person.id=="constable":
		c.draw_rect(Rect2(-9,-35,19,2),ink)
		c.draw_rect(Rect2(-7,-35,15,1),gold)
		c.draw_rect(Rect2(2,-38,5,4),ink)
		c.draw_rect(Rect2(3,-37,3,3),gold)
		c.draw_rect(Rect2(-12,-20,9,11),ink)
		c.draw_rect(Rect2(-11,-19,7,9),Color("#35495e")*tint)
		c.draw_rect(Rect2(-11,-24,1,5),ink)
		c.draw_rect(Rect2(-10,-18,5,2),Color("#92ced7")*tint)
		for y in [-15,-13]: c.draw_rect(Rect2(-10,y,5,1),ink)
		if person.night:
			c.draw_rect(Rect2(7,-15,8,4),ink)
			c.draw_rect(Rect2(14,-15,2,4),gold)
			c.draw_colored_polygon(PackedVector2Array([Vector2(16,-15),Vector2(42,-7),Vector2(37,2),Vector2(16,-11)]),Color("#ffeb8c42")*tint)
	else:
		for layer in [[-9,-39,17,5],[-10,-37,21,6],[-12,-33,26,3]]:
			var r:=Rect2(layer[0],layer[1],layer[2],layer[3])
			c.draw_rect(r.grow(1),ink)
			c.draw_rect(r,Color("#ed631e")*tint)
		c.draw_rect(Rect2(-7,-37,15,2),gold)
		c.draw_rect(Rect2(-12,-33,26,1),gold)
		c.draw_rect(Rect2(2,-39,6,7),ink)
		c.draw_rect(Rect2(3,-38,4,5),gold)
		c.draw_rect(Rect2(-4,-16,12,2),gold)
	_pose_xform(c,Vector2.ZERO)

static func _pose_xform(c,at:Vector2,angle:float=0.0,factor:=Vector2.ONE)->void:
	if c.has_method("scene_transform"): c.scene_transform(at,angle,factor)
	else: c.draw_set_transform(at,angle,factor)
