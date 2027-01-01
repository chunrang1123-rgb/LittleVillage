extends RefCounted
## Household presence in the starting courtyard. This layer reads only the
## farm clock and the family's actual progress. Rewards live in FamilyLife.
const Sun = preload("res://scripts/seasonal_light.gd")
const Resident = preload("res://scripts/resident_art.gd")
const Art = preload("res://scripts/minhwa_art.gd")
const Family = preload("res://scripts/family_life.gd")
# Separate lanes leave the door, the entry stones and the crops unobstructed.
# First point faces the garden. Child 1 takes the far edge of the beds.
const ROUTES := [
	[Vector2(426,248), Vector2(326,233), 24.0, 6.2],
	[Vector2(541,298), Vector2(541,250), 19.0, 4.7],
	[Vector2(426,286), Vector2(396,284), 20.0, 5.5],
	[Vector2(353,285), Vector2(329,276), 14.0, 5.0],
]
const MOODS := {"water":"물주기","gather":"나물 손질","sweep":"마당 쓸기","warm":"새참",
	"inspect":"관찰 일기","play":"공놀이","pinwheel":"바람개비","shovel":"눈길 정리"}

# Pause at both ends. A loop expressed in game minutes makes returning from
# town, a save reload and a paused game agree on everyone's position.
static func _sample(lane: int, time: float) -> Dictionary:
	var row: Array = ROUTES[lane]
	var a: Vector2 = row[0]
	var b: Vector2 = row[1]
	var speed: float = row[2]
	var wait: float = row[3]
	var travel := a.distance_to(b)/speed
	var half := wait + travel
	var at := fposmod(time+float(lane)*2.7,half*2.0)
	var garden := at < half
	var elapsed := fmod(at,half)
	var p := a if garden else b
	var q := b if garden else a
	var walking := elapsed > wait
	var side := Vector2.LEFT if lane==1 else Vector2.RIGHT
	var direction := p.direction_to(q) if walking else side
	var distance := maxf(elapsed-wait,0.0)*speed
	var point := p.move_toward(q,distance)
	return {"pos":point.round(),"facing":direction,"walking":walking,"garden":garden,
		"phase":distance*TAU/(17.0 if lane==0 else 13.0)}

static func _activity(lane: int, stop: Dictionary, period: String, minute: int, help: String) -> String:
	if stop.walking: return "walk"
	if lane==3: return "pinwheel"
	if help=="rest": return "warm"
	if help=="forage": return "gather"
	if help=="chores": return "gather" if stop.garden else "sweep"
	if help=="water" and (stop.garden or lane==1): return "water"
	if lane!=0:
		if period=="Winter" and minute>990: return "warm"
		return "inspect" if stop.garden else "play"
	if not stop.garden: return "shovel" if period=="Winter" else "sweep"
	if period=="Autumn": return "gather"
	if minute>=1020 or period=="Winter": return "warm"
	return "inspect"

static func _person(lane: int, frame: int, name_: String, time: float, season: String, help: String) -> Dictionary:
	var kin := _sample(lane,time)
	kin.id="family_%d"%frame
	kin.frame=frame
	kin.name=name_
	kin.sheet="yeon_folk"
	kin.activity=_activity(lane,kin,season,int(time),help)
	kin.small=lane==3
	kin.help=help
	kin.season=season
	kin.show_name=false
	return kin

static func queue(world, entities: Array) -> void:
	var farm=world.state
	var family=farm.family
	var i: int=family.spouse
	if i<0 or i>=Family.PEOPLE.size(): return
	var minute: int=farm.minute_of_day
	if minute<360 or minute>=1200: return
	var sky: String=farm.weather_name()
	if sky in ["Rain","Snow"]: return
	var light:=Sun.sun_times(farm.day)
	if minute<light.x-30 or minute>=light.y+30: return
	var time:=float(minute)+float(farm._clock_fraction)
	var season: String=farm.season_name()
	var at_home: bool=world.regions.heart_location(farm,i).home
	var help: String=family.help_kind if family.help_day==farm.day else ""
	var household: Array[Dictionary]=[]
	if at_home:
		household.append(_person(0,i,Family.PEOPLE[i].name,time,season,help))
	if minute>=420 and minute<1140:
		for j in family.children.size():
			var stage: String=family.child_stage(farm,j)
			if stage=="아기": continue
			if stage=="유아" and not at_home: continue
			if stage in ["어린이","청소년"] and farm.day%7 not in [6,0] and minute>=480 and minute<960: continue
			var task:=help
			if farm.party.busy(farm,j) or (help=="chores" and not farm.household.busy(farm,j)): task=""
			var child:=_person(3 if stage=="유아" else j+1,6+j,family.children[j].name,time,season,task)
			child.stage=stage
			if stage in ["견습생","성인"]:
				child.sheet="neighbors"
				child.frame=Family.Party.HIKERS[j]
				if not child.walking and task=="": child.activity="inspect" if child.garden else "watch"
			household.append(child)
	var closest: Dictionary={}
	var best:=64.0
	for kin in household:
		if farm.frontier and not farm.site_plan.placed.is_empty():kin.pos=world._open_spot(kin.pos)
		var feet: Vector2=kin.pos
		var gap: Vector2=feet-world.player
		var distance:=gap.length()
		if distance<best:
			closest=kin
			best=distance
		# A resident passing in front of the player becomes translucent. They
		# never introduce a moving collision box into the existing yard.
		kin.opacity=0.44 if gap.y>=0 and gap.y<32 and absf(gap.x)<17 else 1.0
		entities.append({"y":feet.y,"position":feet,"kin":kin,"player":false})
	if closest.is_empty(): return
	closest.show_name=true
	# Move a child's name sideways when it would cover a face. Below the
	# feet it would be hidden behind the foreground gate at the south end.
	var tag: Vector2=closest.pos-Vector2(0,40 if closest.small else 54)
	var half_width:=20.0 if closest.has("stage") else 58.0
	var bounds:=Rect2(tag-Vector2(half_width,0),Vector2(half_width*2,13))
	var covered:=bounds.intersects(Rect2(world.player-Vector2(14,46),Vector2(28,46)))
	for other in household:
		if other.id!=closest.id and bounds.intersects(Rect2(other.pos-Vector2(12,39),Vector2(24,39))):
			covered=true
	if covered:
		if closest.has("stage"):
			tag=closest.pos+Vector2(34 if world.player.x<closest.pos.x else -34,-15)
		else:
			tag.y=minf(tag.y,world.player.y-54)
	closest.tag=tag

static func _toddler(w,kin: Dictionary,t: float) -> void:
	var p: Vector2=kin.pos
	var side: float=-1.0 if kin.facing.x<0.0 else 1.0
	var bob:=absf(sin(kin.phase))*1.5 if kin.walking else 0.0
	var tint:=Color(1,1,1,kin.opacity)
	w._shadow(p,13.0,4.5,0.15*kin.opacity)
	Art.sprite(w,kin.sheet,kin.frame,Rect2(p-Vector2(10,29+bob),Vector2(20,29)),tint,true,side<0)
	if kin.opacity<0.6: return
	var handle:=p+Vector2(6*side,-9-bob)
	var hub:=handle+Vector2(6*side,-10)
	w.draw_line(handle,hub,Color("#875135"),1.2)
	for i in 4:
		var arm:=Vector2.from_angle(float(i)*PI/2.0+t*4.0)
		var blade:=PackedVector2Array([hub,hub+arm*5,hub+arm.rotated(0.78)*4])
		w.draw_colored_polygon(blade,Color(["#ffb74c","#ec6957","#47bdb7","#fff8ce"][i]))
	w.draw_circle(hub,1.0,Color("#723f35"))

static func draw(world,entity: Dictionary) -> void:
	var kin: Dictionary=entity.kin
	var t: float=world.ambience_phase
	if kin.small: _toddler(world,kin,t)
	else: Resident.draw(world,kin,t,world.state.weather_name(),kin.season)
	if kin.show_name:
		var activity: String=MOODS.get(kin.activity,"산책")
		var label: String=kin.name if kin.has("stage") else "%s · %s  F2"%[kin.name,activity]
		world._station_label(kin.tag,label,"#ffefb2" if kin.has("stage") else "#ffdbba",0.0)
