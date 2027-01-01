extends RefCounted
## Record via the game's own keys. Read the rotating marker, next curve and
## previous pole as cues, never writing a clock, result or score.
func play(r,i:int)->void:
	var ice=r.world.winter.sport
	var held:=0
	for frame in 191:
		if ice.done:break
		if i==0 and frame%7==5:
			await r.press(KEY_LEFT if ice.pole!=-1 else KEY_RIGHT,1)
		elif i==1 and absf(ice.angle)<.20 and ice.elapsed-ice.last_action>.6:
			await r.press(KEY_SPACE,1)
		else:
			if i==2:
				var y:float=ice.point((ice.elapsed+.06)/ice.LIMIT).y-ice.skater.y
				var direction:=KEY_UP if y< -3 else KEY_DOWN if y>3 else 0
				if held!=direction:
					if held:r.key(held,false)
					held=direction
					if held:r.key(held,true)
			await r.wait_frames(1)
	if held:r.key(held,false)
