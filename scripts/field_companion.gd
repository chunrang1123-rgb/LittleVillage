extends RefCounted
## Adoption persists. Footprints and moments of curiosity belong only to this walk.
const KINDS:=["dog","cat"]
const NAMES:=["진돗개","고양이"]
const YARD_STOPS:=[Vector2(320,223),Vector2(275,222),Vector2(371,232),Vector2(424,220),Vector2(398,240),Vector2(337,224)]
var kind:=""
var face:=1
var pose:=0
var phase:=0.0
var spirit_at:=Vector2(320,223)
var spirit_face:=-1
var _spirit_stop:=0
var _spirit_wait:=1.4
var _location:=""
var _trail:Array[Vector2]=[]
var _destination:=Vector2.ZERO
var _cycle:=0
var _rest:=0.0
var _chase:=false
var _stuck:=0.0
var _wander:=false

func display_name() -> String:
	return NAMES[KINDS.find(kind)] if not kind.is_empty() else ""

func adopt(id:Variant)->bool:
	if not kind.is_empty() or not id is String or not id in KINDS:return false
	kind=id
	return true

func home(delta:float,blocked:Callable)->void:
	_spirit_wait-=delta
	if _spirit_wait>0:return
	if _spirit_stop>=YARD_STOPS.size():_spirit_stop=0
	var dest:Vector2=YARD_STOPS[_spirit_stop]
	var p:=spirit_at.move_toward(dest,delta*16.0)
	if p==spirit_at or blocked.call(p):
		_spirit_wait=1.6+float(_spirit_stop%3)
		_spirit_stop=(_spirit_stop+1)%YARD_STOPS.size()
	else:
		spirit_face=1 if p.x>spirit_at.x else -1
		spirit_at=p

func _clear(a:Vector2,b:Vector2,blocked:Callable)->bool:
	var n:=maxi(1,ceili(a.distance_to(b)/5.0))
	for i in range(1,n+1):
		if blocked.call(a.lerp(b,float(i)/n)):return false
	return true

func _beside(owner:Vector2,ray:Vector2,distance:float,blocked:Callable)->Vector2:
	for r in [distance,distance*0.55,15.0]:
		for i in [0,1,-1,2,-2,3,-3,4]:
			var p:=owner+ray.rotated(float(i)*PI/4)*float(r)
			if _clear(owner,p,blocked):return p
	return owner

func _begin(owner:Vector2,zone:String,blocked:Callable)->Vector2:
	_location=zone
	_trail=[owner]
	_cycle=0
	_rest=1.4
	_chase=false
	_wander=false
	_stuck=0
	phase=0
	pose=0
	face=1
	_destination=_beside(owner,Vector2(-0.8,0.6),46 if kind=="dog" else 62,blocked)
	return _destination

func _rest_or_explore(at:Vector2,owner:Vector2,blocked:Callable)->void:
	_cycle=(_cycle+1)%8
	pose=[2,0,2,0,3,0,2,0][_cycle]
	_rest=(1.4 if kind=="dog" else 2.1)+0.2*(_cycle%3)
	if pose==3:_rest+=1.8
	_wander=(_cycle%2==1)
	if _wander:
		var theta:=float(_cycle)*2.33+(0.6 if kind=="dog" else 1.1)
		_destination=_beside(owner,Vector2.from_angle(theta),44 if kind=="dog" else 68,blocked)
		if not _clear(at,_destination,blocked):_wander=false

func follow(at:Vector2,owner:Vector2,zone:String,pace:float,delta:float,blocked:Callable)->Vector2:
	if kind.is_empty() or not is_finite(delta) or delta<=0:return at
	# Boarding and changing maps should not send a pet charging across the world.
	if zone!=_location or at.distance_to(owner)>290 or blocked.call(at):
		return _begin(owner,zone,blocked)
	var dt:=minf(0.14,delta)
	var distance:=at.distance_to(owner)
	var gap:=43.0 if kind=="dog" else 61.0
	if _trail.is_empty() or owner.distance_squared_to(_trail.back())>36.0:
		_trail.append(owner)
		if _trail.size()>55:_trail.pop_front()
	if distance>gap+31:
		_chase=true
		_wander=false
	elif _chase and distance<=gap:
		_chase=false
		_trail=[owner]
		pose=0
		_rest=0.7
		face=1 if at.x<owner.x else -1
	if not _chase:
		if distance<18:
			var ray:=(at-owner).normalized() if distance>0.1 else Vector2(-0.8,0.6)
			_destination=_beside(owner,ray,gap,blocked)
			_wander=true
			_rest=1.0
		elif _wander and at.distance_to(_destination)<1.5:
			_wander=false
			pose=2
			_rest=1.4
		if not _wander:
			_rest-=dt
			phase+=dt*2
			if _rest<=0:_rest_or_explore(at,owner,blocked)
			return at
	var target:=_destination
	var speed:=36.0 if kind=="cat" else 54.0
	if _chase:
		# Walk back along the farmer's route when a fence or wall blocks the shortcut.
		target=owner
		if not _clear(at,owner,blocked):
			for i in range(_trail.size()-1,-1,-1):
				if _clear(at,_trail[i],blocked):
					target=_trail[i]
					break
		speed=maxf(95,pace*1.24)+minf(80.0,distance*0.31)
	var p:=at.move_toward(target,speed*dt)
	if p==at or not _clear(at,p,blocked):
		if _chase:
			_stuck+=dt
			if _stuck>1.7:return _begin(owner,zone,blocked)
		else:
			_wander=false
			_rest=1.2
			pose=2
		return at
	_stuck=0
	if absf(p.x-at.x)>0.06:face=1 if p.x>at.x else -1
	pose=1
	phase+=at.distance_to(p)*0.16
	return p
