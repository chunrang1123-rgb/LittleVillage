extends RefCounted
## Optional skirmish on the outdoor map. A strike is explicit, NPCs are not
## combatants, and only a completed encounter is remembered by GameState.
const Art=preload("res://scripts/minhwa_art.gd")
const REGIONS:=["backmountain","range"]
const TITLE:=["어둑시니","타락한 호랑이"]
const HEALTH:=[22,34]
const LOOT:=["shiitake","quartz"]
const REWARDS:=["표고버섯 1개","석영 2개"]
const HOME:=Vector2(430,194)
const MELEE:=54.0
const SPELL:=120.0
const HIT_RADIUS:=17.0
const DASH_TIME:=0.32
const WINDUP:=[0.92,0.78]
const REST:=[1.0,0.85]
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
var _spell:=false
var _origin:=Vector2.ZERO
var _impact:=HOME
var _feedback:=""
var _feedback_time:=0.0
var _facing_left:=true
var gaze:=0.0

func reset(region:String)->void:
	gaze=0.0
	index=REGIONS.find(region)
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

func available(area)->bool:
	return index>=0 and area._farm.wild_days[index]!=area._farm.day

func _notice(text:String)->void:
	_feedback=text
	_feedback_time=1.1

func _room(farm)->bool:
	var held:int=farm.item_count(LOOT[index])
	return held<=farm.MAX_ITEM_COUNT-(index+1) and (held>0 or farm._inventory.size()<farm.MAX_ITEM_TYPES)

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
	var end:=pos+aim.normalized()*minf(aim.length()+32,132.0)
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
	if distance>(SPELL if spell else MELEE) or not _ray(area,player,pos).is_equal_approx(pos):
		if active: _notice("조금 더 가까이 다가가세요.")
		else: area.message="동쪽의 %s 가까이에서 Space를 누르세요."%TITLE[index]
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
	if spell and not farm.vitals.spend(0,MANA):
		_notice("마나 8이 필요해요. Space로 공격하세요.")
		return
	if distance>0.01: area.facing=player.direction_to(pos)
	_origin=player-Vector2(0,19)
	_impact=pos-Vector2(0,14)
	_flash=0.22
	_spell=spell
	cooldown=0.58 if spell else 0.42
	var damage:int=(10 if spell else 5)+farm.guardians.attack_bonus()+farm.career.bonus("hunt")
	if phase=="rest": damage+=2
	hp=maxi(0,hp-damage)
	_hit_effect(area,pos,"water" if spell else "pickaxe",damage)
	_notice(("산울림" if spell else "베기")+(" · 빈틈 공격 +2" if phase=="rest" else "")+"   −%d"%damage)
	if hp>0: return
	active=false
	phase="won"
	if not farm.add_item(LOOT[index],index+1):
		reset(area.id)
		area.message="보상을 보관할 자리가 없어 다시 도전할 수 있어요."
		return
	farm.wild_days[index]=farm.day
	farm.progress.record("explore")
	farm.train_class("hunt",2)
	area.message="%s가 숲으로 돌아갔어요.  %s 획득  ·  탐험 경험 +1"%[TITLE[index],REWARDS[index]]
	fx.pickup(pos,REWARDS[index])

func retreat(area)->void:
	reset(area.id)
	area.message="산길을 벗어나 숨을 돌렸어요. 오늘 다시 도전할 수 있어요."

func _rush(area)->bool:
	# Swept capsule test so even a low frame rate cannot skip a crossing.
	var old:=pos
	pos=_start.lerp(_target,clampf(1.0-remaining/DASH_TIME,0,1))
	if _damaged: return false
	var nearest:=old if old==pos else Geometry2D.get_closest_point_to_segment(area.avatar,old,pos)
	if nearest.distance_to(area.avatar)>HIT_RADIUS: return false
	_damaged=true
	_hurt=0.25
	var vitals=area._farm.vitals
	var lost:int=vitals.damage(4+index*2+(3 if gaze>=0.95 else 0))
	_hit_effect(area,area.avatar,"axe",lost)
	_notice("돌진에 맞았어요. 체력 −%d"%lost)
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
	if index==0:
		# Facing away shrinks the shadow twice as quickly as it grows.
		var watching:bool=area.facing.normalized().dot(area.avatar.direction_to(pos))>0.72
		gaze=clampf(gaze+minf(delta,1.0)*(1.2 if watching else -2.4),0.0,1.0)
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
				remaining=DASH_TIME
			"dash":
				phase="rest"
				remaining=REST[index]
			"rest": _warn(area)
			_: break
	return false

func hint()->String:
	return "이동  돌진 피하기    Space  베기    Q  산울림 (마나 8)    X  물러나기    O  기술    Esc  귀가"

func note()->String:
	var turn:="고개를 돌려 그림자를 줄이세요!  ·  응시하면 피해 +3" if index==0 else "범의 도약! 붉은 길 옆으로 비키세요."
	if phase=="dash": turn="돌진 중!"
	elif phase=="rest": turn="빈틈! 지금 공격하면 피해 +2"
	return turn+("   ·   "+_feedback if _feedback_time>0 else "")

func draw_ground(area)->void:
	if not available(area): return
	var size:=(48.0+gaze*19.0) if index==0 else 58.0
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
	elif phase=="rest": lift=-3.0
	area._ellipse_shadow(pos,size*0.86,10)
	var at:Vector2=pos+Vector2(sin(_flash*89)*_flash*13,-lift)
	var frame:=0 if index==0 else 2
	if index==0:
		area.draw_circle(at-Vector2(0,size*0.49),size*0.47,Color(0.22,0.08,0.36,0.20+gaze*0.38))
	elif phase=="warn":
		for j in 7:
			var v:=fposmod(area._clock*1.45+j*0.31,1.0)
			area.draw_circle(at+Vector2(cos(j*2.7)*20,-14-39*v),3.5-2*v,Color(0.83,0.43,0.97,1-v))
	var color:=Color(1.5,1.3,1.1) if _flash>0.08 else Color.WHITE
	Art.sprite(area,"legends",frame,Rect2(at-Vector2(size/2,size),Vector2.ONE*size),color,true,not _facing_left)
	if not active:
		area._tag(pos-Vector2(0,size+3),"Space  "+TITLE[index],88.0,area.avatar.distance_to(pos)<=MELEE)
	else:
		var p:=Vector2(clampf(pos.x-25,26,564),maxf(56,pos.y-size-6))
		area._r(Rect2(p,Vector2(50,5)),"#382e27")
		area._r(Rect2(p+Vector2.ONE,Vector2(48.0*hp/HEALTH[index],3)),"#facd67" if phase=="rest" else "#fa785e")

func draw_feedback(area)->void:
	if index<0: return
	if _flash>0:
		var u:=1.0-_flash/0.22
		var dir:=_origin.direction_to(_impact)
		if _spell:
			area.draw_line(_origin,_impact,Color(0.38,0.98,0.92,(1.0-u)*0.8),5.0)
			area.draw_line(_origin,_impact,Color.WHITE,1.0)
			area.draw_arc(_impact,7+u*29,0,TAU,24,Color(TEAL,1.0-u),2)
		else:
			var theta:=dir.angle()-0.76+u*1.5
			area.draw_arc(_origin,19+u*7,theta-1.1,theta+0.2,12,Color(GOLD,1.0-u),4.0)
			area.draw_line(_origin+Vector2.from_angle(theta)*11,_origin+Vector2.from_angle(theta)*32,Color.WHITE,2.0)
	if _hurt>0:
		area.draw_rect(area.PLAY,Color(1,0.4,0.3,_hurt*0.8),false,4.0)

func draw_hud(area)->void:
	var pools=area._farm.vitals
	area._t("%s   %d / %d"%[TITLE[index],hp,HEALTH[index]],Vector2(158,29),175,13,GOLD)
	area._t("체력 %d"%pools.health,Vector2(343,29),68,12,Color("#ffa89b"))
	area._t("마나 %d"%pools.mana,Vector2(419,29),70,12,TEAL)
	area._t("공격 준비" if cooldown==0 else "다음 공격 %.1f초"%cooldown,Vector2(487,29),129,11,area.CREAM,HORIZONTAL_ALIGNMENT_RIGHT)
