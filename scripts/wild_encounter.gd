extends RefCounted
const Tuning=preload("res://scripts/gear_tuning.gd")
## Optional skirmish on the outdoor map. A strike is explicit, NPCs are not
## combatants, and only a completed encounter is remembered by GameState.
const Art=preload("res://scripts/minhwa_art.gd")
const Arms=preload("res://scripts/combat_arms.gd")
const REGIONS:=["backmountain","range"]
# The daily claim is attached to the trail. Species must never index saves.
const TITLE:=["난폭한 멧돼지","배고픈 호랑이","난폭한 독사"]
const TELEGRAPH:=["앞발로 땅을 긁어요! 붉은 길 옆으로 피하세요.","몸을 웅크렸어요! 범의 뜀길에서 비켜나세요.","독사가 몸을 감아요! 짧고 빠른 공격에 주의하세요."]
const MOVE:=["돌진","도약","물기"]
const POWER:=[4,6,3]
const WIDTH:=[52.0,58.0,41.0]
const HEALTH:=[22,34,18]
const LOOT:=["shiitake","quartz","shiitake"]
const COUNT:=[1,2,1]
const REWARDS:=["표고버섯 1개","석영 2개","표고버섯 1개"]
const HOME:=Vector2(430,194)
const SPELL:=120.0
const HIT_RADIUS:=17.0
const DASH_TIME:=[0.32,0.32,0.20]
const WINDUP:=[0.92,0.78,0.62]
const REST:=[1.0,0.85,1.22]
const MANA:=8
const TEAL:=Color("#a2fff1")
const GOLD:=Color("#ffde88")
var fx:=preload("res://scripts/impact_fx.gd").new()
var index:=-1
var pos:=HOME
var hp:=0
var active:=false
var phase:="idle"
var remaining:=0.0
var cooldown:=0.0
var _start:=HOME
var _target:=HOME
var _damaged:=false
var _flash:=0.0
var _hurt:=0.0
var _joint:=false
var _covered:=false
var _spell:=false
var _origin:=Vector2.ZERO
var _impact:=HOME
var _feedback:=""
var _feedback_time:=0.0
var _facing_left:=true
var _zone:=-1
var _weapon:=0
const SWING_TIME:=0.32

func reset(region:String,day:int=1)->void:
	_zone=REGIONS.find(region)
	index=2 if _zone==0 and day%2==0 else _zone
	pos=HOME
	active=false
	hp=HEALTH[index] if index>=0 else 0
	phase="idle"
	remaining=0.0
	cooldown=0.0
	_flash=0.0
	_hurt=0.0
	_feedback_time=0.0
	_facing_left=true
	fx.advance(2.0)
	fx.visible=index>=0

func reach(area)->float:
	return Arms.REACH[area._farm.weapon]

func available(area)->bool:
	return _zone>=0 and area._farm.wild_days[_zone]!=area._farm.day

func _notice(text:String)->void:
	_feedback=text
	_feedback_time=1.1

func _room(farm)->bool:
	var held:int=farm.item_count(LOOT[index])
	return held<=farm.MAX_ITEM_COUNT-COUNT[index] and (held>0 or farm._inventory.size()<farm.MAX_ITEM_TYPES)

# Outgoing and incoming attacks both respect the exact outdoor collision map.
func _ray(area,from:Vector2,to:Vector2)->Vector2:
	var steps:=maxi(1,ceili(from.distance_to(to)/2.5))
	var end:=from
	for i in range(1,steps+1):
		var p:=from.lerp(to,float(i)/steps)
		if area.blocked(p): break
		end=p
	return end

func _warn(area)->void:
	_start=pos
	var aim:Vector2=area.avatar-pos
	if aim.length()<0.01: aim=Vector2.LEFT
	var end:=pos+aim.normalized()*minf(aim.length()+32,82.0 if index==2 else 132.0)
	_target=_ray(area,pos,end)
	_facing_left=aim.x<=0
	_damaged=false
	phase="warn"
	remaining=WINDUP[index]

func _hit_effect(area,p:Vector2,kind:String,amount:int)->void:
	if fx._sound!=null: fx._sound.volume_db=-12 if area.listening else -80
	fx.strike(p,kind)
	fx.pickup(Vector2(p.x,maxf(97,p.y-14)),"−%d"%amount)

func strike(area,spell:bool)->void:
	if not available(area) or cooldown>0.0 or (spell and not active): return
	var farm=area._farm
	var player:Vector2=area.avatar
	var distance:=player.distance_to(pos)
	if distance>(SPELL if spell else reach(area)) or not _ray(area,player,pos).is_equal_approx(pos):
		if active: _notice("조금 더 가까이 다가가세요.")
		else: area.message="%s 가까이에서 Space를 누르세요."%TITLE[index]
		return
	if not active:
		if farm.vitals.health<=1:
			area.message="먼저 체력을 회복하고 도전하세요."
			return
		if not _room(farm):
			area.message="보상을 받을 수 있게 가방에 자리를 비워 주세요."
			return
		active=true
		area._speech_left=0.0
		area.message=""
		_warn(area)
	if spell and not farm.vitals.spend(0,Tuning.mana(farm,MANA)):
		_notice("마나 %d이 필요해요. Space로 공격하세요."%Tuning.mana(farm,MANA))
		return
	if distance>0.01: area.facing=player.direction_to(pos)
	_origin=player-Vector2(0,19)
	_impact=pos-Vector2(0,14)
	_flash=SWING_TIME
	_weapon=farm.weapon
	_spell=spell
	cooldown=maxf(0.58,Arms.DELAY[_weapon]) if spell else Arms.DELAY[_weapon]
	var damage:int=(10 if spell else 5)+Tuning.tier(farm,"arms")+Arms.BONUS[_weapon]+farm.guardians.attack_bonus()+farm.career.bonus("hunt")+farm.pathways.rank_for("hunt")
	if phase=="rest": damage+=2
	var support:int=farm.party.assist(farm)
	_joint=support>0
	if _joint:
		# A well-timed attack after a rush creates a stronger opening for both.
		if phase=="rest": support+=2
		damage+=support
	hp=maxi(0,hp-damage)
	_hit_effect(area,pos,"water" if spell else "pickaxe",damage)
	if _joint:
		var ally:String=farm.family.children[farm.party.member].name
		_notice("%s %s +%d   ·   합계 −%d"%[ally,"협공" if phase=="rest" else "지원",support,damage])
	else:
		_notice((Arms.SKILLS[_weapon] if spell else Arms.STRIKES[_weapon])+(" · 빈틈 공격 +2" if phase=="rest" else "")+"   −%d"%damage)
	if hp>0: return
	active=false
	phase="won"
	if not farm.add_item(LOOT[index],COUNT[index]):
		reset(area.id,area._farm.day)
		area.message="보상을 보관할 자리가 없어 다시 도전할 수 있어요."
		return
	farm.wild_days[_zone]=farm.day
	farm.progress.record("explore")
	farm.train_class("hunt",2)
	area.message="%s가 숲으로 돌아갔어요.  %s 획득  ·  탐험 경험 +1"%[TITLE[index],REWARDS[index]]
	area.message+=farm.party.victory(farm)
	fx.pickup(pos,REWARDS[index])

func retreat(area)->void:
	reset(area.id,area._farm.day)
	area.message="산길을 벗어나 숨을 돌렸어요. 오늘 다시 도전할 수 있어요."

func _rush(area)->bool:
	# Swept capsule test so even a low frame rate cannot skip a crossing.
	var old:=pos
	pos=_start.lerp(_target,clampf(1.0-remaining/DASH_TIME[index],0,1))
	if _damaged: return false
	var nearest:=old if old==pos else Geometry2D.get_closest_point_to_segment(area.avatar,old,pos)
	if nearest.distance_to(area.avatar)>HIT_RADIUS: return false
	_damaged=true
	_hurt=0.25
	var vitals=area._farm.vitals
	var block:int=area._farm.party.guard(area._farm)
	_covered=block>0
	var lost:int=vitals.damage(POWER[index]-block)
	_hit_effect(area,area.avatar,"axe",lost)
	_notice("%s 피해 · 체력 −%d"%[MOVE[index],lost]+(" · 엄호 %d"%block if _covered else ""))
	if vitals.health>0: return false
	vitals.recover(0,1,0)
	area._farm.rider.dismount()
	return true

func advance(area,delta:float)->bool:
	if index<0 or not is_finite(delta) or delta<=0.0: return false
	fx.advance(delta)
	cooldown=maxf(0.0,cooldown-delta)
	_flash=maxf(0.0,_flash-delta)
	_hurt=maxf(0.0,_hurt-delta)
	_feedback_time=maxf(0.0,_feedback_time-delta)
	if not active: return false
	if HOME.distance_to(area.avatar)>212.0:
		retreat(area)
		return false
	# No surprise chains of dashes after a single long stall or a window drag.
	var dt:=minf(delta,2.0)
	while dt>0.000001:
		var step:=minf(dt,remaining)
		remaining=maxf(0.0,remaining-step)
		dt-=step
		if phase=="dash" and _rush(area): return true
		if remaining>0.0: break
		match phase:
			"warn":
				phase="dash"
				remaining=DASH_TIME[index]
			"dash":
				phase="rest"
				remaining=REST[index]
			"rest": _warn(area)
			_: break
	return false

func hint(area)->String:
	var weapon:int=area._farm.weapon
	return "%s  ·  Space %s    Q %s (마나 %d)    이동 회피    X 물러나기    Esc 귀가"%[Arms.NAMES[weapon],Arms.STRIKES[weapon],Arms.SKILLS[weapon],Tuning.mana(area._farm,MANA)]

func note()->String:
	var turn:String=TELEGRAPH[index]
	if phase=="dash": turn=MOVE[index]+"!"
	elif phase=="rest": turn="빈틈! 지금 공격하면 피해 +2"
	return turn+("   ·   "+_feedback if _feedback_time>0 else "")

func draw_ground(area)->void:
	if not available(area): return
	var size:float=WIDTH[index]
	var height:=size*(0.76 if index==2 else 0.69)
	var lift:=sin(area._clock*3.1)*1.6
	if phase=="warn":
		var scale:float=1.0-remaining/WINDUP[index]
		var tint:=Color("#dc5036")
		tint.a=0.30+scale*0.30
		area.draw_line(pos,_target,tint,HIT_RADIUS*2)
		area.draw_circle(pos,HIT_RADIUS,tint)
		area.draw_circle(_target,HIT_RADIUS,tint)
		area.draw_line(pos,_target,Color("#ffdcb0"),1.0)
		area.draw_arc(_target,HIT_RADIUS,0,TAU,28,Color("#ffdf98"),2.0)
		area.draw_arc(_target,HIT_RADIUS+3,-PI/2,-PI/2+TAU*scale,28,Color("#ff553a"),3.0)
		area._t("!",_target+Vector2(-8,5),16,16,Color.WHITE,HORIZONTAL_ALIGNMENT_CENTER)
	elif phase=="dash":
		area.draw_line(_start,pos,Color("#ffd89cb8"),15.0)
		if index==1: lift+=sin(remaining/DASH_TIME[index]*PI)*12.0
	elif phase=="rest": lift=-3.0
	area._ellipse_shadow(pos,size*0.86,10)
	var at:Vector2=pos+Vector2(sin(_flash*89)*_flash*13,-lift)
	if phase=="warn":
		# Dirt kicked from hooves, a crouch, and the viper coiling are
		# intentionally mundane cues. The supernatural signs belong to the seal.
		var wind:=1.0-remaining/float(WINDUP[index])
		if index==0:
			for j in 5:
				var t:=fposmod(area._clock*2.8+j*0.2,1.0)
				var dirt:=Vector2((size*0.22+19*t)*(1 if _facing_left else -1),-11*sin(t*PI))
				area.draw_circle(at+dirt,1+2*t,Color(0.96,0.78,0.46,0.8-t*0.8))
		elif index==1: at.y+=wind*5.0
		else: at.x+=sin(22*wind)*3.0
	var color:=Color(1.5,1.3,1.1) if _flash>0.16 else Color.WHITE
	Art.sprite(area,"wildlife",index,Rect2(at-Vector2(size/2,size),Vector2.ONE*size),color,true,not _facing_left)
	if not active:
		var tag_pos:=pos-Vector2(0,height+6)
		# Keep the ski kiosk and wildlife labels readable on the winter trail.
		if _zone==0 and area._farm.frontier and area._farm.season_name()=="Winter":
			tag_pos+=Vector2(30,-22)
		area._tag(tag_pos,"Space  "+TITLE[index],113.0,area.avatar.distance_to(pos)<=reach(area))
	else:
		var p:=Vector2(maxf(26,pos.x-25),maxf(56,pos.y-height-8-lift))
		area._r(Rect2(p,Vector2(50,5)),"#382e27")
		area._r(Rect2(p+Vector2.ONE,Vector2(48.0*hp/HEALTH[index],3)),"#facd67" if phase=="rest" else "#fa785e")

func draw_feedback(area)->void:
	if index<0: return
	if _flash>0:
		var hand:Vector2=area.avatar-Vector2(0,19)
		Arms.draw_attack(area,_weapon,(hand if _weapon!=2 else _origin),_impact,1.0-_flash/SWING_TIME,_spell,1.0,Tuning.tier(area._farm,"arms"))
	elif active or (available(area) and area.avatar.distance_to(pos)<=86.0 and not area._farm.rider.mounted):
		Arms.draw_idle(area,area._farm.weapon,area.avatar-Vector2(0,16),area.facing,1.0,Tuning.tier(area._farm,"arms"))
	if _flash>0 and _joint and not area.hiker.is_empty():
		var aim:Vector2=area.hiker.pos-Vector2(0,20)
		var t:=1.0-_flash/SWING_TIME
		var dart:=aim.lerp(_impact,t)-Vector2(0,18*sin(t*PI))
		area.draw_line(dart,dart+dart.direction_to(aim)*9,TEAL,2.5)
		area.draw_circle(dart,2.2,GOLD)
	if _hurt>0:
		if _covered:
			var point:Vector2=area.avatar-Vector2(0,18)
			area.draw_circle(point,23,Color(0.30,0.87,0.88,_hurt))
			area.draw_arc(point,25-_hurt*13,0,TAU,24,TEAL,2)
		area.draw_rect(area.PLAY,Color(1,0.4,0.3,_hurt*0.8),false,4.0)

func draw_hud(area)->void:
	var pools=area._farm.vitals
	area._t("%s   %d / %d"%[TITLE[index],hp,HEALTH[index]],Vector2(158,29),175,13,GOLD)
	area._t("체력 %d"%pools.health,Vector2(343,29),68,12,Color("#ffa89b"))
	area._t("마나 %d"%pools.mana,Vector2(419,29),70,12,TEAL)
	area._t("공격 준비" if cooldown==0 else "다음 공격 %.1f초"%cooldown,Vector2(487,29),129,11,area.CREAM,HORIZONTAL_ALIGNMENT_RIGHT)
