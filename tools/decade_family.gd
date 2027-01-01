extends RefCounted
## One family through ten harvests. The daily loop only calls regular game
## actions. Relationship milestones and harvests are played through F2/F10.
const HILL:=Vector2(670,210)
const HEADINGS:=["","","서윤 씨와 지도를 그리던 여름","학교 앞 청혼과 혼례","첫째 하늘이가 온 날",
	"두 번째 아기, 나래","두 아이가 나른 바구니","씨간장을 남기는 날","여섯 해 키운 인삼",
	"첫 덧장과 가족사진","오래전 표시한 산양삼 자리"]

func routine(f)->void:
	# Meet on different days. No gifts, affection assignments or instant dates.
	if f.day<113:return
	var kin=f.family
	if f.day<162:
		if f.day%2==1 and kin.points(0)<40:kin.talk(f,0)
	elif kin.partner==0 and kin.proposed<0:
		if f.day%7==3 and kin.dates(0)<2:kin.date(f,0)
		if f.day%3==1 and kin.points(0)<80:kin.talk(f,0)
	var h=f.heirloom
	var land=h.land
	var pots=h.onggi
	if f.day>=123 and f.day<=140 and land.available()>0 and f.coins>=800:
		print("FAMILY ROOT ",f.day," ",land.sow(f,"farm",Vector2.ZERO,1))
	if f.day==187:
		print("FAMILY HILL ",f.day," ",land.sow(f,"backmountain",HILL,1))
	# Leave the second summer's care for the visible player.
	if f.day%28==11 and f.day>162:
		for i in land.fields.size():
			var row:Dictionary=land.fields[i]
			if row.care<12:land.tend(f,i,row.zone,Vector2(row.x,row.y))
		for i in pots.slots.size():
			var jar:Dictionary=pots.slots[i]
			if jar.k>0 and jar.care<12:pots.tend(f,i)
	# Brine the beans after 14 days, leave the actual split to the player.
	for i in [0,3]:
		if pots.slots[i].stage==pots.MEJU and pots.ready(f,i):pots.work(f,i)
	if f.day==282 and pots.slots[0].k==2 and f.item_count("honeybean")>=2:
		print("FAMILY MEJU ",f.day," ",pots.fill(f,3,2))

func _open(r,tab:int=1)->void:
	await r.press(KEY_F10,11 if tab==1 else 3)
	if tab>1:await r.press(KEY_1+tab-1,14)
	r.verify(r.world.heirloom_view.visible and r.world.heirloom_view.tab==tab-1,"살림 수첩 "+str(tab))

func _close(r)->void:
	if r.world.heirloom_view.visible:await r.press(KEY_F10,3)
	if r.world.hearts.visible:await r.press(KEY_F2,4)
	if r.area.visible:await r.press(KEY_ESCAPE,3)
	r.place(r.world.START_POSITION)
	r.verify(not r.world._modal_open(),"가족의 마당으로 돌아오기")

func _choose_jar(r,i:int)->void:
	var at:int=r.world.heirloom_view.jar
	for j in absi(i-at):await r.press(KEY_LEFT if i<at else KEY_RIGHT,5)
	r.verify(r.world.heirloom_view.jar==i,"장독 "+str(i+1))

func _double(r,key:int=KEY_SPACE,hold:int=25)->void:
	await r.press(key,10)
	await r.press(key,hold)

func _at_school(r)->void:
	var f=r.farm
	if f.minute_of_day>655:r.next_day()
	r.date(f.day,600)
	r.area.open_region(f,"village")
	r.area.lens=1.04
	var at:Vector2=r.area.heart_location(f,0).pos
	r.place(at+Vector2(-54,5))
	await r.walk(KEY_RIGHT,5)
	await r.wait_frames(9)
	r.verify(r.area.heart_near(0),"서윤 씨 곁에 도착")
	await r.press(KEY_F2,10)
	r.verify(r.world.hearts.page=="person" and r.world.hearts.who==0,"학교 앞에서 만난 서윤 씨")

func _scene(r,action:String)->void:
	var b=r.world.hearts
	r.verify(b.page=="scene" and b._choice==action,action+" "+str(b._line))

func _consent(r,key:int,action:String,hold:int=39)->void:
	await r.press(key,12)
	await r.press(KEY_Y,hold)
	_scene(r,action)

func _home(r)->void:
	r.date(r.farm.day,1050)
	await r.wait_frames(10)
	await r.press(KEY_F2,14)
	r.verify(r.world.hearts.page=="home","배우자와 가족 수첩")

func _promise(r)->void:
	await _at_school(r)
	await r.press(KEY_3,40)
	_scene(r,"story")
	await r.press(KEY_ENTER,4)
	await _consent(r,KEY_4,"confess")
	await _close(r)
	var f=r.farm
	var jars=f.heirloom.onggi
	await _open(r)
	await r.press(KEY_SPACE,22)
	r.verify(jars.slots[0].stage==jars.MEJU,"직접 키운 풋콩으로 첫 메주")
	if f.item_count("carrot")>=2:
		await _choose_jar(r,2)
		await r.press(KEY_Q,3)
		await r.press(KEY_Q,6)
		await r.press(KEY_SPACE,17)
		r.verify(jars.slots[2].k==5,"당근주 한 독")
	await r.press(KEY_2,9)
	await r.press(KEY_C,19)
	r.verify(f.heirloom.land.fields.size()>0 and f.heirloom.land.fields[0].care>0,"인삼밭 해가림 손질")

func _wedding(r)->void:
	await _at_school(r)
	await r.press(KEY_5,30)
	_scene(r,"date")
	await r.press(KEY_ENTER,3)
	await r.press(KEY_3,35)
	_scene(r,"story")
	await r.press(KEY_ENTER,4)
	await _consent(r,KEY_4,"propose")
	await _close(r)
	r.next_day()
	await _at_school(r)
	await _consent(r,KEY_4,"wedding",58)
	r.verify(r.farm.family.spouse==0,"한서윤과 혼례")
	await _close(r)
	await _open(r)
	await _choose_jar(r,0)
	await _double(r)
	var jars=r.farm.heirloom.onggi
	r.verify(jars.slots[0].k==2 and jars.slots[1].k==3,"첫 장 가르기")

func _newborn(r,first:bool)->void:
	var jars=r.farm.heirloom.onggi
	if first and jars.slots[3].stage==jars.BRINE:
		await _open(r)
		await _choose_jar(r,3)
		await r.press(KEY_Q,9)
		await _double(r)
		r.verify(jars.slots[3].k==3,"이듬해 새 간장")
		await _close(r)
	await _home(r)
	await r.press(KEY_4,10)
	await _consent(r,KEY_1 if first else KEY_3,"welcome",38)
	r.verify(r.farm.family.children.size()==(1 if first else 2),"아이가 있는 집")

func _family_walk(r)->void:
	var h=r.farm.heirloom
	if h.onggi.slots[2].k==5:
		await _open(r)
		await _choose_jar(r,2)
		await _double(r)
		r.verify(h.pantry[5]==1,"묵은 당근주 꺼내기")
		await _close(r)
	await _home(r)
	await r.press(KEY_5,9)
	await r.press(KEY_2,31)
	_scene(r,"child")
	await r.press(KEY_ENTER,3)
	await r.press(KEY_ESCAPE,4)
	await r.press(KEY_2,33)
	_scene(r,"help_farm")
	r.verify(r.farm.family.helpers(r.farm)==2 and r.farm.family.help_day==r.farm.day,"두 아이와 들나물 찾기")

func _vintage(r,first:bool)->void:
	var h=r.farm.heirloom
	if not first:
		await _home(r)
		await r.press(KEY_7,32)
		_scene(r,"photo")
		await _close(r)
	await _open(r)
	await _choose_jar(r,1 if first else 3)
	await _double(r,KEY_D,30)
	r.verify(h.seed_day>0 if first else h.blends==1,"씨간장 남기기" if first else "첫 덧장 완성")

func _harvest(r,wild:bool)->void:
	var h=r.farm.heirloom
	if wild:
		r.area.open_region(r.farm,"backmountain")
		r.area.lens=1.04
		r.place(HILL+Vector2(0,40))
		await r.walk(KEY_UP,6)
		await r.wait_frames(10)
		await r.press(KEY_F10,18)
		r.verify(r.world.heirloom_view.tab==2 and r.world.heirloom_view.field>=0,"산양삼 자리에 돌아오기")
	else:await _open(r,2)
	await _double(r,KEY_SPACE,27)
	var kind:=1 if wild else 0
	r.verify(h.pantry[kind]>0 and h.record[kind]>=h.FIRST[kind],"산양삼 채취" if wild else "밭 인삼 수확")
	if wild:
		await _close(r)
		await _open(r,4)
	else:await r.press(KEY_4,11)
	var at:int=r.world.heirloom_view.item
	for i in absi(kind-at):await r.press(KEY_LEFT if kind<at else KEY_RIGHT,4)
	var before:int=r.farm.coins
	await _double(r,KEY_P,24)
	r.verify(r.farm.coins>before and not h.pantry[kind],"장터 위탁 판매")

func play(r,year:int)->void:
	print("MARK ",Engine.get_process_frames()," ",year,"년 차  ·  ",HEADINGS[year])
	match year:
		2:await _promise(r)
		3:await _wedding(r)
		4,5:await _newborn(r,year==4)
		6:await _family_walk(r)
		7,9:await _vintage(r,year==7)
		8,10:await _harvest(r,year==10)
	await _close(r)
