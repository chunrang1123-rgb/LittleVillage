extends RefCounted
## A day in the snowy yard. Only the snowman's stage belongs to the farm.
## Snowballs, powder and friendly tallies never change vitals or inventory.
const Art = preload("res://scripts/minhwa_art.gd")
const BUILD_TIME := 0.85
const YARD := 269.0
const FRIEND_X := 487.0
const THROW_DELAY := 0.22
const WARNING_TIME := 0.75

class Ball:
	var ours: bool
	var start: Vector2
	var aim: Vector2
	var age := 0.0
	var flight: float
	var checked := false
	var feint := false

	func _init(player: bool, from: Vector2, to: Vector2) -> void:
		ours = player
		start = from
		aim = to
		flight = clampf(absf(aim.x - start.x) / 373.0, 0.72, 1.02)

	func at(seconds: float) -> Vector2:
		# Constant horizontal velocity. Gravity = 590 px/s², including misses.
		return start.lerp(aim, seconds / flight) + Vector2.UP * (295.0 * seconds * (flight - seconds))

var stage := 0
var duel := false
var hits := 0
var dodges := 0
var received := 0
var player_x := 124.0
var balls: Array[Ball] = []
var _shown := 0
var _step := 0.0
var _pat := 0.0
var _powder: Array[Dictionary] = []
var _feedback := ""
var _notice_left := 0.0
var _crouch := false
var _moving := false
var _windup := 0.0
var _release := 0.0
var _friend_release := 0.0
var _incoming := 0.0
var _aim := 0.0
var _throws := 0
var _turn := 0
var _clock := 0.0
var _our_splash := 0.0
var _their_splash := 0.0
var _trail := preload("res://scripts/boot_trail.gd").new()

func reset(saved_stage: int) -> void:
	stage = clampi(saved_stage, 0, 3)
	duel = false
	hits = 0
	dodges = 0
	received = 0
	_reset_action()

func toggle() -> void:
	duel = not duel
	_reset_action()

func _reset_action() -> void:
	# Switching modes settles any accepted packing taps and clears flying snow.
	_shown = stage
	_step = 0.0
	_pat = 0.0
	_powder.clear()
	_feedback = ""
	_notice_left = 0.0
	player_x = 124.0
	_crouch = false
	_moving = false
	_windup = 0.0
	_release = 0.0
	_friend_release = 0.0
	_incoming = 1.95
	_aim = player_x
	_throws = 0
	_turn = 0
	_clock = 0.0
	_our_splash = 0.0
	_their_splash = 0.0
	_trail.clear()
	balls.clear()

func act() -> void:
	if duel:
		if not _crouch and _windup <= 0.0 and _release <= 0.0:
			_windup = THROW_DELAY
	elif stage < 3:
		stage += 1
	elif _shown == 3 and _pat <= 0.0:
		_pat = 0.65
		_burst(Vector2(312,178),true)

func advance(delta: float, direction: float, duck: bool) -> void:
	# Split long frames so both ends of a windup and a hit cannot be skipped.
	if delta <= 0.0 or not is_finite(delta): return
	while delta > 0.000001:
		var dt := minf(delta, 1.0 / 60.0)
		delta -= dt
		_clock += dt
		_notice_left = maxf(0.0, _notice_left-dt)
		for i in range(_powder.size()-1,-1,-1):
			_powder[i].age += dt
			if _powder[i].age >= 0.59: _powder.remove_at(i)
		if duel: _advance_duel(dt, direction, duck)
		else: _advance_build(dt)

func _advance_build(dt: float) -> void:
	_pat = maxf(0.0, _pat-dt)
	if _shown == stage: return
	_step += dt / BUILD_TIME
	if _step < 0.999999: return
	_shown += 1
	_step = 0.0
	_burst(Vector2(329, [0,256,206,163][_shown]), _shown==3)

func _burst(at: Vector2, shine := false) -> void:
	_powder.append({"at":at, "age":0.0, "shine":shine})

func _advance_duel(dt: float, direction: float, duck: bool) -> void:
	_crouch = duck
	_our_splash = maxf(0.0,_our_splash-dt)
	_their_splash = maxf(0.0,_their_splash-dt)
	if duck: _windup = 0.0
	var before := player_x
	player_x = clampf(player_x + clampf(direction,-1,1) * (62.0 if duck else 142.0) * dt, 74.0, 234.0)
	_moving = not is_equal_approx(before,player_x)
	_trail.advance(1,true,Vector2(before,YARD),Vector2(player_x,YARD),false,dt)
	_release = maxf(0.0, _release-dt)
	_friend_release = maxf(0.0, _friend_release-dt)
	if _windup > 0.0:
		_windup = maxf(0.0,_windup-dt)
		if _windup <= 0.0:
			_throws += 1
			var ball := Ball.new(true,Vector2(player_x+31,YARD-49),Vector2(FRIEND_X,YARD-59))
			ball.feint = _throws % 3 == 0
			balls.append(ball)
			_release = 0.40
	# The neighbor aims once, before throwing. The landing spot stays put.
	if _incoming > WARNING_TIME and _incoming-dt <= WARNING_TIME:
		_aim = player_x
	_incoming -= dt
	if _incoming <= 0.0:
		balls.append(Ball.new(false,Vector2(FRIEND_X-31,YARD-49),Vector2(_aim,YARD-59)))
		_friend_release = 0.24
		_incoming += float([3.55,3.05,3.90][_turn % 3])
		_turn += 1
	for i in range(balls.size()-1,-1,-1):
		var ball := balls[i]
		ball.age += dt
		if not ball.checked and ball.age >= ball.flight:
			ball.checked = true
			if _resolve(ball):
				_burst(ball.aim)
				balls.remove_at(i)
				continue
		var p := ball.at(ball.age)
		if p.y >= YARD or p.x < 0 or p.x > 640:
			if p.y >= YARD: _burst(Vector2(p.x,YARD))
			balls.remove_at(i)

func _friend_ducks() -> bool:
	for ball in balls:
		if ball.feint and absf(ball.age-ball.flight)<0.22: return true
	return false

func _resolve(ball: Ball) -> bool:
	_notice_left = 1.05
	if ball.ours:
		if _friend_ducks():
			_feedback = "앗, 이웃이 쏙 피했다!"
			return false
		hits += 1
		_their_splash = 0.65
		_feedback = "폭신! 이웃 목도리에 눈이 묻었다."
		return true
	if _crouch or absf(player_x-ball.aim.x) > 24.0:
		dodges += 1
		_feedback = "머리 위로 휙!" if _crouch else "한 발 비켰더니 눈뭉치가 휙!"
		return false
	received += 1
	_our_splash = 0.65
	_feedback = "앗, 내 옷에도 눈이 묻었다!"
	return true

func hint() -> String:
	if not duel:
		if _pat>0.0: return "어깨에 내려앉은 눈을 톡톡 털어 줬다."
		if _shown < stage: return ["데굴데굴, 발자국을 따라 커지는 눈덩이.","하나, 둘, 영차!","마지막은 옛날 양은 냄비 모자!"][_shown]
		return ["장갑 사이로 눈이 뽀드득거린다.","작은 눈덩이 하나를 더 올려 볼까?","귀가 시리지 않게 모자도 씌워 주자.","마당에 겨울 손님이 생겼다."][_shown]
	if _incoming <= WARNING_TIME: return "눈이 날아온다!   A·D 이동   S 숙이기"
	if _notice_left > 0.0: return _feedback
	return "A·D 이동   S 숙이기      맞힘 %d   피함 %d" % [hits, dodges]

func draw(c: CanvasItem, t: float, gentle: bool) -> void:
	if duel: _draw_duel(c,t,gentle)
	else: _draw_build(c,t,gentle)
	for puff in _powder:
		_draw_powder(c,puff,gentle)

func _shadow(c: CanvasItem, p: Vector2, radius: float) -> void:
	c.draw_set_transform(p,0,Vector2(1,0.21))
	c.draw_circle(Vector2.ZERO,radius,Color("#34547944"))
	c.draw_circle(Vector2.ZERO,radius*0.7,Color("#34497939"))
	c.draw_set_transform(Vector2.ZERO)

func _actor(c: CanvasItem, p: Vector2, frame: int, t: float, gentle: bool, lift := 0.0) -> void:
	_shadow(c,p,32)
	var crouched := frame%4==1
	var h := 56.0 if crouched else 82.0
	if not gentle: h += sin(t*2.5+frame)*0.8
	var splash := _our_splash if frame<4 else _their_splash
	var face := 1.0 if frame<4 else -1.0
	var flinch := sin(PI*clampf((0.65-splash)*2.8,0.0,1.0)) if not gentle else 0.0
	var feet := p - Vector2(5*flinch*face,lift+flinch*3)
	Art.sprite(c,"snow_friends",frame,Rect2(feet.x-48,feet.y-h,96,h))
	if splash>0.0 and not crouched:
		for i in range(4):
			var speck := feet + Vector2(face*(9+sin(i*1.8)*6), -42+4*i+(0.65-splash)*12)
			c.draw_circle(speck,3.4-0.44*i,Color(0.94,0.98,1.0,minf(1,splash*4)))
	if gentle or crouched: return
	var breath := fposmod(t*0.39+0.28*face,1.0)
	if breath < 0.35:
		var f := breath / 0.35
		var cloud := feet + Vector2(face*(18+17*f),-45-12*f)
		c.draw_circle(cloud,2+5*f,Color(0.96,0.99,1.0,0.56*sin(PI*f)))

func _man(c: CanvasItem, level: int, p: Vector2, scale: float) -> void:
	if level<1: return
	var h := float([0,69,110,132][level]) * scale
	_shadow(c,p,46*scale)
	Art.sprite(c,"snow_friends",7+level,Rect2(p.x-70*scale,p.y-h,140*scale,h))

func _draw_build(c: CanvasItem, t: float, gentle: bool) -> void:
	var q := smoothstep(0.0,1.0,_step)
	var hop := 0.0 if gentle else sin(q*PI)*6
	# The sled rests on the snow. The cat looks up at each new snowball.
	_shadow(c,Vector2(543,253),49)
	Art.sprite(c,"snow_friends",15,Rect2(492,184,102,70))
	Art.sprite(c,"snow_friends",12,Rect2(526,163-hop,52,48),Color.WHITE,true,true)
	_shadow(c,Vector2(92,280),33)
	Art.sprite(c,"snow_friends",11,Rect2(55,220,74,60))
	Art.sprite(c,"snow_friends",14,Rect2(93,253,38,37))
	_man(c,_shown,Vector2(329,YARD),1.0)
	_actor(c,Vector2(420,YARD-6),4,t,gentle,hop)
	var player := Vector2(264,YARD)
	if _shown==0:
		var radius := 8.0+q*26.0
		var ball := Vector2(194+135*q,YARD-radius)
		player.x = ball.x-radius-14
		_actor(c,player,1 if stage>0 else 0,t,gentle)
		_shadow(c,Vector2(ball.x,YARD),radius)
		c.draw_set_transform(ball,0.0 if gentle else q*TAU)
		Art.sprite(c,"snow_friends",8,Rect2(-radius,-radius,2*radius,2*radius),Color.WHITE,false)
		c.draw_set_transform(Vector2.ZERO)
	elif _shown==1 and stage>=2:
		_actor(c,player,1 if q<0.30 else 3,t,gentle,hop)
		var ball := Vector2(290+39*q,250-70*q-34*sin(q*PI))
		Art.sprite(c,"snow_friends",8,Rect2(ball.x-24,ball.y-24,48,48),Color.WHITE,false)
	elif _shown==2 and stage==3:
		player.x -= smoothstep(0.60,1.0,q)*22.0
		_actor(c,player,1 if q<0.16 else 3,t,gentle,hop)
		# An upturned kitchen pot swings gently into place.
		var hat := Vector2(294+35*q,232-76*q-33*sin(q*PI))
		c.draw_set_transform(hat,-0.45*(1.0-q))
		c.draw_rect(Rect2(-18,-14,36,15),Color("#3c3640"))
		c.draw_rect(Rect2(-15,-16,30,3),Color("#292638"))
		c.draw_rect(Rect2(-13,-13,5,11),Color("#827c8b"))
		c.draw_rect(Rect2(-21,-2,42,5),Color("#241f2d"))
		c.draw_rect(Rect2(-19,-2,38,2),Color("#665d69"))
		c.draw_set_transform(Vector2.ZERO)
	else:
		if _shown==3: player.x -= 22.0
		if _pat>0.0 and not gentle: player.x += sin(PI*_pat/0.65)*9
		_actor(c,player,3 if _pat>0.0 else 0,t,gentle)

func _draw_duel(c: CanvasItem, t: float, gentle: bool) -> void:
	_man(c,stage,Vector2(323,207),0.70)
	_trail.draw_underfoot(c)
	for x in [51,564]:
		_shadow(c,Vector2(x,287),20)
		Art.sprite(c,"snow_friends",11,Rect2(x-23,252,46,36))
	if _incoming <= WARNING_TIME:
		var alert := 1.0-_incoming/WARNING_TIME
		var top := Vector2(FRIEND_X,150.0)
		c.draw_circle(top,12,Color("#813623"))
		c.draw_rect(Rect2(top.x-1.5,top.y-7,3,8),Color("#fff2a5"))
		c.draw_circle(top+Vector2(0,5),1.8,Color("#fff2a5"))
		c.draw_set_transform(Vector2(_aim,YARD),0,Vector2(1,0.36))
		c.draw_arc(Vector2.ZERO,26+10*(1-alert),0,TAU,36,Color("#cc6236"),3.0)
		c.draw_set_transform(Vector2.ZERO)
	var pose := 1 if _crouch else (2 if _windup>0.0 else (3 if _release>0.18 else 0))
	var other := 5 if _friend_ducks() else (6 if _incoming<=WARNING_TIME else (7 if _friend_release>0 else 4))
	var hop := 3*absf(sin(_clock*11)) if _moving and not gentle else 0.0
	_actor(c,Vector2(player_x,YARD),pose,t,gentle,hop)
	_actor(c,Vector2(FRIEND_X,YARD),other,t,gentle)
	for ball in balls:
		var p := ball.at(ball.age)
		_shadow(c,Vector2(p.x,YARD),8)
		if not gentle:
			for j in range(1,4):
				c.draw_circle(ball.at(maxf(0,ball.age-0.023*j)),5-j,Color(1,1,1,0.78-0.16*j))
		c.draw_circle(p,9,Color("#557599"))
		Art.sprite(c,"snow_friends",8,Rect2(p.x-8,p.y-8,16,16),Color.WHITE,false)

func _draw_powder(c: CanvasItem, puff: Dictionary, gentle: bool) -> void:
	var k := float(puff.age) / 0.59
	var count := 5 if gentle else 15
	for i in range(count):
		var angle := 0.46+i*2.19
		var speed := 12.0 if gentle else 26.0+float(i%5)*6
		var p: Vector2 = puff.at + Vector2(cos(angle),sin(angle))*speed*k
		p.y += (31*k*k-53*k) * (0.30 if gentle else 1.0)
		var tint := Color("#ffe486") if puff.shine and i%2==0 else Color.WHITE
		tint.a = 1.0-k
		if puff.shine and i%2==0:
			c.draw_rect(Rect2(p-Vector2(4,1),Vector2(8,2)),tint)
			c.draw_rect(Rect2(p-Vector2(1,4),Vector2(2,8)),tint)
		else:
			c.draw_circle(p,2+i%3,tint)
