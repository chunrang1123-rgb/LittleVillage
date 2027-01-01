extends RefCounted
## Read the visible course and send ordinary input events at 15 fps.
const KEYS:=[KEY_LEFT,KEY_RIGHT,KEY_SPACE]
func controls(s)->Array:
	if s.done:return []
	match s.kind:
		0:
			if s.idx>=s.GATES.size():return []
			var delta:float=s.GATES[s.idx]-s.x-s.speed*.10
			if absf(delta)>13:return [KEY_LEFT if delta<0 else KEY_RIGHT]
		1:
			if s.airtime>0:
				if absf(s.pitch)<TAU-.18:return [KEY_LEFT if s.idx%2 else KEY_RIGHT]
			elif s.idx<4 and s.ramp_gap()<.93 and s.ramp_gap()>.06:return [KEY_SPACE]
		2:
			if s.distance>=s.MARK:return [KEY_SPACE]
			if s.idx<s.STARS.size() and s.distance>s.star_at(s.idx)-105:
				var delta:int=s.STARS[s.idx]-s.lane
				if delta and not s.left and not s.right:return [KEY_LEFT if delta<0 else KEY_RIGHT]
	return []

func play(r,i:int)->void:
	var s=r.world.winter.sport
	var held:=[]
	for frame in 330:
		if s.done or s.kind!=i:break
		var needed:=controls(s)
		for k in KEYS:
			if held.has(k)!=needed.has(k):r.key(k,needed.has(k))
		held=needed
		await r.wait_frames(1)
	for k in held:r.key(k,false)
