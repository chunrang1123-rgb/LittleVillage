extends RefCounted
## One press is one short break in world time, regardless of frame rate.
const MINUTES:=10
static func home_stamina(bonus:int)->int:
	return 6+roundi(bonus/5.0)

static func take(farm,place:String)->String:
	if farm._active_offset()+MINUTES>=farm.ACTIVE_MINUTES:
		farm.tick(maxf(0.0,farm.ACTIVE_MINUTES-farm._active_offset())/farm.GAME_MINUTES_PER_SECOND)
		return "새벽 2시가 되어 집으로 돌아왔어요."
	var gain:=Vector3i(4,1,2)
	if place=="home":gain=Vector3i(home_stamina(farm.home_offer().rest_bonus),2,3)
	elif place in ["bench","shelter","flowers"]:gain=Vector3i(6+2*farm.council.levels[2],1,2)
	if place=="flowers":gain.x+=2
	if place=="home" and farm.frontier:gain.x+=farm.interior.comfort()
	if place!="home":
		if "dure" in farm and farm.dure.built(1):gain.x+=1
		var lv:int=farm.improvements.level("canteen")
		gain.x+=2*lv
		gain.z+=maxi(0,lv-1)
	var v=farm.vitals
	var before:=Vector3i(v.stamina,v.health,v.mana)
	farm.tick(float(MINUTES)/farm.GAME_MINUTES_PER_SECOND)
	v.recover(gain.x,gain.y,gain.z)
	var diff:=Vector3i(v.stamina,v.health,v.mana)-before
	var amount:="기력 +%d   체력 +%d   마나 +%d"%[diff.x,diff.y,diff.z] if diff!=Vector3i.ZERO else "기력·체력·마나가 가득 찼어요."
	var where:String={"home":"집","outside":"야외","shelter":"정류장","bench":"벤치","flowers":"꽃쉼터"}.get(place,"마을")
	return "%s  ·  게임 시간 %d분 휴식  ·  "%[where,MINUTES]+amount
