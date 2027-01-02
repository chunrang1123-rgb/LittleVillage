extends RefCounted
## A deck, or a short walk from the landing to the lunar inlet. No secondary inventory.
const Art=preload("res://scripts/minhwa_art.gd")
const Waters=preload("res://scripts/stream_fishing.gd")
const Actor=preload("res://scripts/rural_actor.gd")
const ROCKS:=Vector2(418,109)
const PORT:=Vector2(383,260)
const MOOR:=Vector2(88,225)
const COVE:=Vector2(484,186)
const GOLD:=Color("#ffdf99")
const PAPER:=Color("#fff6da")
const INK:=Color("#243936")
const GUIDE:=["그물","통발","낚싯대 교체","고급 미끼","미끼 선택"]
var mode:=""
var selected:=0
var destination:=""
var elapsed:=0.0
var feet:=MOOR
var facing:=Vector2.RIGHT
var moving:=false
var notice:=""
var catch_list:Dictionary={}
var timer:=0.0

func clear()->void:
	mode=""
	selected=0
	destination=""
	elapsed=0
	timer=0
	feet=MOOR
	notice=""
	catch_list.clear()
	moving=false
	facing=Vector2.RIGHT

func start(c,which:String)->void:
	clear()
	c._keys.clear()
	mode=which
	c.walking=false
	c.message=""
	c.queue_redraw()

func close(c)->void:
	var msg:=notice if mode=="gear" else "바닷바람을 타고 솔내 포구에 닿았어요." if mode in ["island","boat"] else ""
	clear()
	c.message=msg
	c._keys.clear()
	c.queue_redraw()

func advance(c,dt:float)->void:
	elapsed+=dt
	timer=maxf(timer-dt,0)
	if mode=="sail" and elapsed>=3.0:
		mode=destination
		elapsed=0
		c._keys.clear()
		c.message=""
	if mode=="island":
		var d:=Vector2(int(c._held([KEY_D,KEY_RIGHT]))-int(c._held([KEY_A,KEY_LEFT])),int(c._held([KEY_S,KEY_DOWN]))-int(c._held([KEY_W,KEY_UP])))
		moving=d!=Vector2.ZERO
		if moving:
			facing=d.normalized()
			feet+=facing*(130 if c._held([KEY_SHIFT]) else 82)*dt
			feet.x=clampf(feet.x,77,510)
			var mid:=_ridge(feet.x)
			feet.y=clampf(feet.y,mid-28,mid+28)
			c.message=""
	c.queue_redraw()

func _ridge(x:float)->float:
	return 225-(x-88)*0.090+11*sin((x-88)*0.0165)

func _gear_action(c)->void:
	var farm=c._farm
	var water=farm.fishing
	catch_list.clear()
	if selected<2:
		var kind:String=["net","pot"][selected]
		var row:Dictionary=water.status(farm,kind)
		var report:Dictionary=water.deploy(farm,c.id,kind) if row.site=="" else water.haul(farm,c.id,kind)
		notice=report.message
		catch_list=report.get("items",{})
	elif selected==2: notice=water.upgrade(farm)
	elif selected==3: notice=water.buy_bait(farm)
	else: notice=water.toggle_bait()
	timer=5.0

func key(c,k:int)->void:
	if k==KEY_ESCAPE or k==KEY_R and mode=="gear":
		close(c)
		return
	var farm=c._farm
	var accept:=k in [KEY_ENTER,KEY_KP_ENTER,KEY_E,KEY_SPACE]
	if mode=="choose" or mode=="gear":
		var count:=5 if mode=="gear" else 2
		if k in [KEY_DOWN,KEY_RIGHT,KEY_S,KEY_D,KEY_TAB]: selected=posmod(selected+1,count)
		elif k in [KEY_UP,KEY_LEFT,KEY_W,KEY_A]: selected=posmod(selected-1,count)
		elif k>=KEY_1 and k<KEY_1+count: selected=k-KEY_1
		elif accept:
			if mode=="gear": _gear_action(c)
			elif selected==1 and not Waters.island_day(farm.day): notice="달숨섬으로 가는 물길은 매 계절 7일과 21일에 열려요."
			else:
				destination="boat" if selected==0 else "island"
				mode="sail"
				elapsed=0
				farm.rider.dismount()
				c._keys.clear()
	elif mode=="boat" and accept:
		c.fishing_requested.emit("boat")
	elif mode=="island" and accept:
		if feet.distance_to(MOOR)<36: close(c)
		elif feet.distance_to(COVE)<40: c.fishing_requested.emit("island")
		else: c.message="동쪽 푸른 바위에서 달빛을 따라 찌를 흘려 보세요."
	c.queue_redraw()

func click(c,p:Vector2)->void:
	if Rect2(548,5,90,42).has_point(p): close(c)
	elif mode=="gear" and Rect2(55,68,530,183).has_point(p):
		var idx:=clampi(floori((p.y-68)/37),0,4)
		if idx==selected: key(c,KEY_ENTER)
		else: selected=idx
	elif mode=="choose" and Rect2(44,92,552,155).has_point(p):
		var idx:=int(p.x>320)
		if idx==selected: key(c,KEY_ENTER)
		else: selected=idx
	elif p.y>296: key(c,KEY_ENTER)
	c.queue_redraw()

func _print(c,s:String,x:int,y:int,w:int,size:=12,ink:=PAPER)->void:
	c._t(s,Vector2(x,y),w,size,ink,HORIZONTAL_ALIGNMENT_CENTER)

func draw_markers(c)->void:
	if c.id=="coast":
		for i in 5:
			c.draw_circle(Vector2(451+8*i,122-i%2*12),12+i%3,Color("#465862"))
			c.draw_circle(Vector2(449+8*i,117-i%2*12),9+i%3,Color("#839499"))
		c._tag(ROCKS+Vector2(28,-10),"갯바위",60,c._near(ROCKS))
		Art.sprite(c,"bluebay",6,Rect2(427,229+sin(c._clock*2),108,60))
		c._tag(PORT-Vector2(0,18),"승선 · 달숨섬" if Waters.island_day(c._farm.day) else "내일 달숨섬" if Waters.island_day(c._farm.day+1) else "선착장",84,c._near(PORT))
		if Waters.island_day(c._farm.day): Art.sprite(c,"bluebay",7,Rect2(539,63,63,58))
	if not c.FISHING.has(c.id): return
	var anchor:Vector2=c.FISHING[c.id]
	for i in 2:
		var status:Dictionary=c._farm.fishing.status(c._farm,["net","pot"][i])
		if status.site!=c.id: continue
		var p:=anchor+(Vector2(85+i*68,-54) if c.id=="coast" else Vector2(43+i*66,38))
		p.y+=sin(c._clock*3+i)*1.9
		c.draw_line(anchor+Vector2(6,11),p,Color("#e4dbada0"),1.2)
		c.draw_arc(p,8.0+sin(c._clock*4+i),0,TAU,14,Color("#dcffed"),1.1)
		Art.sprite(c,"wildlife",5,Rect2(p.x-5,p.y-12,10,17))
		c._tag(p+Vector2(0,-14),("그물" if i==0 else "통발")+(" ✓" if status.ready else " "+str(status.remaining)+"분"),52,status.ready)

func _gear(c)->void:
	var farm=c._farm
	var w=farm.fishing
	c._box(Rect2(38,18,564,319),"#172f30","#cfb376")
	c._t(Waters.SITE_NAMES[c.id]+" 어구 보관소",Vector2(57,48),220,20,PAPER)
	c._t("기력 %d   ·   %d원    Esc 닫기"%[farm.vitals.stamina,farm.coins],Vector2(304,46),275,12,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 5:
		var y:=68+i*37
		var chosen:=i==selected
		var detail:=""
		var action:=""
		if i<2:
			var kind:String=["net","pot"][i]
			var row:Dictionary=w.status(farm,kind)
			detail="%d시간 뒤 회수  ·  기력 %d  ·  하루 한 번"%[Waters.HOURS[kind],Waters.COST[kind]]
			action="설치" if row.can_place else "대기"
			if row.site!="":
				detail=Waters.SITE_NAMES[row.site]+("  ·  어획물 확인 가능" if row.ready else "  ·  %d시간 %02d분 남음"%[int(row.remaining/60),row.remaining%60])
				action="거두기" if row.site==c.id and row.ready else "설치 중"
			elif not row.can_place: detail=row.reason
		elif i==2:
			var grade:int=w.rod_grade
			detail="명인 낚싯대  ·  최고 등급" if grade==3 else "%s → %s  ·  정착 %d일째부터"%[Waters.ROD_NAMES[grade-1],Waters.ROD_NAMES[grade],Waters.SINCE[grade-1]]
			action="완료" if grade==3 else "%d원"%Waters.UPGRADE[grade-1]
		elif i==3:
			detail="고급 미끼 3개  ·  루어에는 유인제 사용"
			action="%d원"%Waters.BAIT_PRICE
		else:
			detail="기본 무제한  ·  고급 %d개 남음"%w.bait
			action="고급 사용 중" if w.use_bait else "기본 사용 중"
		c._box(Rect2(55,y,530,34),"#f9e9c2" if chosen else "#284642","#f0c36d" if chosen else "#416359")
		var color:Color=INK if chosen else PAPER
		Art.sprite(c,"wildlife" if i<3 else "wildfoods",[3,4,5,14,15][i],Rect2(65,y+3,28,27))
		c._t("%d  %s"%[i+1,GUIDE[i]],Vector2(103,y+22),107,13,color)
		c._t(detail,Vector2(211,y+22),269,11,color)
		c._t(action,Vector2(479,y+22),90,12,color,HORIZONTAL_ALIGNMENT_RIGHT)
	var msg:=notice if notice!="" else "그물에는 떼 지은 물고기가, 통발에는 귀한 어종이 잘 들어와요."
	_print(c,msg,58,278,523,12,GOLD)
	if not catch_list.is_empty():
		var j:=0
		for item in catch_list:
			Art.catch_sprite(c,item,Rect2(226+j*67,287,54,29))
			j+=1
	else:
		_print(c,"↑ ↓ 선택   ·   Enter 실행   ·   고급 미끼는 낚시 한 번에 1개가 들어요.",55,310,530,11)

func draw(c)->void:
	if mode=="gear":
		c.draw_rect(Rect2(0,0,640,360),Color("#0b181fa0"))
		_gear(c)
		return
	var farm=c._farm
	var special:=Waters.island_day(farm.day)
	var moon:=mode=="island" or mode=="sail" and destination=="island"
	c._r(Rect2(0,0,640,360),"#112731")
	Art.backdrop(c,"moonsea" if moon else "blueboat" if mode=="boat" else "seafront",Rect2(0,43,640,257))
	var title:="솔내 포구  ·  승선 안내"
	var prompt:=""
	var line:String=c.message
	if mode=="choose":
		c.draw_rect(Rect2(0,43,640,257),Color("#101c297c"))
		for i in 2:
			var x:=53+277*i
			c._box(Rect2(x,77,257,180),"#18353afa","#fdcc76" if selected==i else "#617c76")
			if i==0 or special: Art.sprite(c,"bluebay",6+i,Rect2(x+61,90,135,78))
			else: _print(c,"?",x,146,257,42,Color("#acc7c0"))
			_print(c,("▶  " if i==selected else "")+["앞바다 배낚시","달숨섬" if special else "안개에 가린 섬"][i],x,195,257,17,GOLD if i==selected else PAPER)
			_print(c,["참돔 · 방어  /  첫 투척 시 720원","달비늘치 · 별꽃비단어" if special else "매 계절 7일 · 21일 개방"][i],x,229,257,12)
		prompt="← → 항로 선택    ·    Enter 승선    ·    Esc 취소"
		line=notice if notice!="" else ("오늘은 안개가 걷혔어요. 달빛이 비치는 섬으로 갈 수 있어요." if special else "영수 아저씨  ·  낚싯대만 챙겨. 내가 태워다 줄게.")
	elif mode=="sail":
		title="달숨섬으로" if moon else "동해 앞바다로"
		var p:=Vector2(56+elapsed*144,206+sin(elapsed*5)*2)
		Art.sprite(c,"bluebay",6,Rect2(p-Vector2(78,80),Vector2(156,86)))
		for i in 19:
			var t:=fposmod(elapsed*2.1+i*0.29,1.0)
			c.draw_line(p+Vector2(-35-105*t,i%5),p+Vector2(-14-105*t,i%5),Color(1,1,1,1-t),1.3)
		prompt="잠시 후 도착합니다."
	elif mode=="boat":
		title="영수네 배  ·  동해 앞바다"
		var lift:=sin(elapsed*2)*2.0
		for i in 6: c._box(Rect2(-2,243+lift+11*i,644,11),"#c99a66","#895e3a")
		c._box(Rect2(-2,233+lift,644,12),"#e2ece9","#305972")
		for x in [12,80,160,476,560,628]: c._box(Rect2(x,191+lift,6,45),"#d1e9f2","#346576")
		c.draw_line(Vector2(0,192+lift),Vector2(640,192+lift),Color("#f0f4ec"),3)
		Actor.draw_actor(c,Vector2(319,252+lift),Vector2.UP,false,0,false,false,farm.wardrobe.look() if farm!=null and "wardrobe" in farm else {})
		Art.sprite(c,"wildlife",3,Rect2(99,212+lift,78,53))
		prompt="E  배낚시    ·    720원 · 36초    고패질, 릴찌, 루어    ·    Esc 포구로"
		if line=="": line="선장 영수  ·  고기가 배 밑에 붙었어. 미끼를 내려서 천천히 들어 봐."
	else:
		title="달숨섬  ·  달빛 물목"
		_shore(c)
		for i in 18:
			var a:=i*2.4+elapsed*0.35
			c.draw_circle(COVE+Vector2(cos(a)*20,sin(a)*6),1.3,Color("#ffeca8"))
		Actor.draw_actor(c,feet,facing,moving,elapsed*9,false,false,farm.wardrobe.look() if farm!=null and "wardrobe" in farm else {})
		prompt="E  포구로 돌아가기" if feet.distance_to(MOOR)<36 else "E  달빛 낚시" if feet.distance_to(COVE)<40 else "동쪽의 금빛 물결까지 걸어가세요."
		prompt+="     ·     WASD 이동    ·    Esc 귀항"
		if line=="": line="별꽃비단어는 탄소 이상의 낚싯대에 고급 미끼를 달아야 모습을 드러냅니다."
	c._t(title,Vector2(19,29),330,18,PAPER)
	c._t("낚시 %d회 남음    ·    Esc 돌아가기"%farm.fishing.remaining(farm.day),Vector2(353,27),263,12,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	_print(c,prompt,14,323,610,13,GOLD)
	_print(c,line,14,344,610,11)

# Shared ridge profile keeps the playable strip and the visible beach aligned.
# The geometry is fixed. Only the wash along its edge moves.
var _strand_parts:Array=[]
var _foam:=PackedVector2Array()

func _strand() -> void:
	var tex:=Art.world_texture("terrain")
	if tex==null or not _strand_parts.is_empty(): return
	# Each layer shares x samples. Mirror alternate patches to avoid tile seams.
	for layer in 4:
		var tile:int=[6,6,5,5][layer]
		var tint:Color=[Color("#488bad"),Color("#7578b0"),Color("#9595bc"),Color("#bfc0dc")][layer]
		var edge:=Art.world_source_box("terrain",tile).grow(-1)
		for col in 4:
			var top:=PackedVector2Array()
			var bottom:=PackedVector2Array()
			var uvs:=PackedVector2Array()
			var uvb:=PackedVector2Array()
			for i in 26:
				var x:=float(41+125*col+i*5)
				x+=layer*3.0*(1.0-2.0*(x-41.0)/500.0)
				var end_fade:=smoothstep(0,32,minf(x-41,541-x)-layer*3)
				var curl:float=(1-end_fade)*[45,42,36,32][layer]
				var mid:=_ridge(x)
				var spread:float=[51,47,40,34][layer]-curl
				var up:=roundf(mid-spread+sin(x*0.047)*4+cos(x*0.137+layer)*2)
				var low:=roundf(mid+spread+cos(x*0.063)*4+sin(x*0.199+layer)*2)
				if layer==3:
					up=minf(up,low-3)
				var u:=float(i if col%2==0 else 25-i)/25
				top.append(Vector2(x,up))
				bottom.append(Vector2(x,low))
				uvs.append((edge.position+Vector2(u,0)*edge.size)/tex.get_size())
				uvb.append((edge.position+Vector2(u,1)*edge.size)/tex.get_size())
				if layer==0 and i<25: _foam.append(Vector2(x,low))
			bottom.reverse()
			uvb.reverse()
			top.append_array(bottom)
			uvs.append_array(uvb)
			_strand_parts.append([top,uvs,tint])

func _shore(c)->void:
	_strand()
	var tex:=Art.world_texture("terrain")
	for patch in _strand_parts:
		c.draw_polygon(patch[0],PackedColorArray([patch[2]]),patch[1],tex)
	for i in _foam.size():
		var t:=elapsed*2.4+i*0.32
		var p:=_foam[i]+Vector2(0,sin(t)*1.8)
		c.draw_line(p,p+Vector2(5.5,cos(t)),Color(0.70,1.0,0.98,0.49+0.32*sin(t)),1.5)
		if i%4==0:
			c.draw_line(p+Vector2(-2,4),p+Vector2(6,4),Color(0.80,1,1,0.3),1)
	var blue:=Color("#8b96c4")
	Art.sprite(c,"world_objects",7,Rect2(507,164,45,37),blue)
	Art.sprite(c,"world_objects",7,Rect2(531,194,26,19),blue)
	for i in 10:
		var x:=65+i*49
		var y:=_ridge(x)-32+sin(i*3.45)*5.5
		if i in [1,3,4,7,8]:
			var size:=27+posmod(i*17,26)
			Art.sprite(c,"world_objects",7,Rect2(x-size/2,y-size*0.72,size,size*0.82),blue)
		Art.sprite(c,"world_objects",12+i%2,Rect2(x-7,y-12,24+i%4*4,22),blue)
	Art.sprite(c,"courtyard",8,Rect2(95,83,137,117),Color("#9caac2"))
	for i in 18:
		var x:=53+i*28
		var size:=17+posmod(13*i,21)
		var y:=_ridge(x)+37+cos(i*1.6)*4
		if i%5!=1: Art.sprite(c,"world_objects",7,Rect2(x-size/2,y-size*0.4,size+3,size*0.76),blue)
		if i%4==1: Art.sprite(c,"world_objects",13,Rect2(x-16,y-15,25,20),blue)
	for i in 7:
		Art.sprite(c,"courtyard",15,Rect2(105+i*53,_ridge(107+i*53)+sin(i*1.7)*9-6,26,15),Color("#c3cbe6bc"))
	Art.sprite(c,"bluebay",6,Rect2(0,197+sin(elapsed*2)*1.5,81,50))
