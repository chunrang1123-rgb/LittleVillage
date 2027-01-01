extends AudioStreamPlayer
## Boulder riffles occupy only the already impassable bed between the two
## bridges. Both bridge decks and the old bank planting sites stay passable.
static func riffles(c,trail,forest:bool,snow:bool)->void:
	var top:=263 if forest else 378
	var bank:=828 if forest else 1518
	var reach:=127 if forest else 213
	if not c.view.intersects(Rect2(bank-100,top-30,200,reach+60)):return
	var t:float=c._clock
	for n in range(0,reach,3):
		var y:=top+n
		var x:=int(trail._stream(y,forest))
		var alpha:=minf(1.,minf(n,reach-n)/15.)
		for j in 3:
			var half:=roundi(20.-j*5+sin(y*.21+j)*1.6)
			var shift:=roundi(sin(.073*y+t)*j)
			c.draw_rect(Rect2(x-half+shift,y,2*half,3),Color(["3cb6ab","187e92","156381"][j],alpha*.66))
	for n in (4 if forest else 7):
		var y:=top+n*31+12
		var x:=int(trail._stream(y,forest))
		var sign_:=1 if n%2==0 else -1
		for k in 4:
			var rx:=x+sign_*(17-k*5)
			var ry:=y-4+k*3
			var h:=7+n*k%6
			c.draw_rect(Rect2(rx-5,ry-h,10,h+1),Color("283d43"))
			c.draw_rect(Rect2(rx-4,ry-h-2,8,h),Color("526867"))
			c.draw_rect(Rect2(rx-4,ry-h-2,6,3),Color("e8ffff" if snow else "a7ac8b"))
			c.draw_rect(Rect2(rx-2,ry,6,2),Color("b3f6ef"))
		for k in 13:
			var phase:=fposmod(t*(1.38+.085*(k%3))+k*.43,1.)
			var rx:=x+sign_*(13-k*1.67)-3*phase
			var ry:=y+7+phase*phase*17
			c.draw_rect(Rect2(round(rx),round(ry),2,2+round(4*phase)),Color(.83,1,.99,.89-.74*phase))
		for k in 4:
			var phase:=fposmod(k*.24+t*1.68,1.)
			c.draw_rect(Rect2(x+sign_*(k*4)-2,y+5-round(sin(PI*phase)*6),2,2),Color("d7fff5"))

func _rush()->AudioStreamWAV:
	var audio:=AudioStreamWAV.new()
	var rate:=16000
	var length:=rate*3
	var tone:=PackedByteArray()
	tone.resize(length*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=4700
	var smooth:=0.
	var deep:=0.
	for i in length:
		var x:=rng.randf_range(-1.,1.)
		smooth+=(x-smooth)*.29
		deep+=(smooth-deep)*.052
		var drift:=1.+.09*sin(4*PI*i/length)+.033*sin(14*PI*i/length)
		var v:float=(smooth*.38+deep*1.78+x*.063)*drift
		tone.encode_s16(i*2,clampi(roundi(v*29000*minf(1.,minf(i,length-1-i)/48.)),-32767,32767))
	audio.format=AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate=rate
	audio.data=tone
	audio.loop_end=length
	audio.loop_mode=AudioStreamWAV.LOOP_FORWARD
	return audio

func follow(c,delta:float)->void:
	if DisplayServer.get_name()=="headless":return
	var forest:bool=c.id=="backmountain"
	var dist:float=absf(c.avatar.x-c.District.Trail._stream(c.avatar.y,forest))
	var water:=clampf(1.-dist/152.,0,1)
	var falls:=0. if forest else clampf(1.-c.avatar.distance_to(Vector2(1518,883))/337.,0.,1.)
	var level:=maxf(falls*.64,water*.20)
	if c.id=="village":
		level=.21*clampf(1.-c.avatar.distance_to(c.Square.CENTER)/180.,0.,1.)
		falls=0.
	if not c.listening or level<.002:
		if playing:stop()
		return
	if stream==null:stream=_rush()
	if not playing:
		volume_db=-54.
		play()
	volume_db=move_toward(volume_db,linear_to_db(level),delta*56)
	pitch_scale=1.55 if c.id=="village" else 1.07-.28*falls
