extends RefCounted
## Indoor coordinates are feet positions. Each prop owns its walk-blocking base.
const Decor=preload("res://scripts/interior_decor.gd")
const Art=preload("res://scripts/minhwa_art.gd")
const Cue=preload("res://scripts/npc_cue.gd")
const Actor=preload("res://scripts/rural_actor.gd")
const DARK:=Color("382f30")
const PALE:=Color("fff7de")
const PLANS:=[
	["마을 게시판","문서실",12,13,2,11,"이장님이 귀농 설명회 날짜에 동그라미를 쳐 두셨다.","갓 복사한 지적도에서 따뜻한 종이 냄새가 난다."],
	["편지 분류실","소포 보관실",10,11,13,10,"산 너머 작은 집에도 손편지가 한 통 간다.","감자 상자에 ‘우리 딸에게’라고 쓰여 있다."],
	["육묘실","농산물 창고",14,15,24,11,"햇빛을 따라 고개를 돌린 어린 고추 모종들이다.","올해 첫 수매를 기다리는 쌀자루가 포개져 있다."],
	["방화복 보관실","장비 차고",6,7,7,6,"소매 끝에 숯가루가 묻은 방화복이 마르고 있다.","다음 출동을 위해 소방 호스를 가지런히 감아 뒀다."],
	["분실물 보관실","교통안전 교실",8,9,13,2,"주인 잃은 우산마다 발견한 장소가 적혀 있다.","버튼을 누르자 모형 신호등에 초록불이 켜진다."],
	["외래 대기실","진료실",2,4,2,5,"첫 버스로 내려온 어르신들이 서로 안부를 묻는다.","새로 세탁한 이불에서 보송한 햇볕 냄새가 난다."],
	["튀김 주방","손님 자리",18,17,26,17,"기름이 보글거린다. 저녁 주문이 벌써 밀려 있다.","막 튀긴 닭과 새콤한 치킨무가 한 상이다."],
	["음료 창고","창가 자리",19,17,26,17,"동네에서 만든 과실 음료도 놓여 있다.","이 자리에선 강물에 비친 달이 잘 보인다."],
	["꼬치 주방","포차 좌석",20,17,26,17,"어묵 냄비에서 무를 푹 끓인 냄새가 난다.","빨간 천막 위로 빗소리가 나면 여기가 제일 인기다."],
	["장독 선반","밥상 자리",21,17,24,17,"묵힌 된장 항아리마다 담근 달이 적혀 있다.","뚝배기에서 아직도 찌개가 보글거린다."],
	["화덕 주방","식사 자리",22,17,24,11,"센 불에 볶은 양파 냄새가 입맛을 돋운다.","농번기에는 밭까지 배달하느라 다들 분주하다."],
	["커피 바","책 읽는 곳",23,29,26,17,"커피 향 사이로 알싸한 생강차 향이 퍼진다.","창가에 강원도 산꽃 도감이 펼쳐져 있다."],
	["제철 채소","가공식품",24,27,15,26,"상자마다 채소를 길러 낸 이웃의 이름이 적혀 있다.","마을 아이들이 고른 과자가 눈높이에 놓여 있다."],
	["수리 작업대","자재 창고",25,11,13,25,"닳아 버린 호미에 새 자루를 끼우고 있다.","모종삽부터 긴 톱까지 크기순으로 정돈되어 있다."],
	["냉장 코너","주전부리",26,27,23,27,"유리문에 맺힌 물방울이 주르륵 흘러내린다.","막차를 기다릴 때 하나씩 사 먹던 과자다."],
	["텃밭 교실","작은 도서실",28,29,14,31,"오늘 칠판에는 감자 싹이 그려져 있다.","아이들이 직접 그린 텃밭 관찰 일지가 있다."],
	["자연 놀이방","그림 교실",30,31,14,29,"솔방울과 도토리로 만든 동물 가족이 모여 있다.","크레파스로 그린 동네 산에는 무지개가 떠 있다."]
]
const STAFF:=[4,6,5,10,8,9,7,11,12]
# Each side-room encounter gives a local's perspective before the shift.
const GUESTS:=[
	[5,"이장님 이웃","처음 내려오던 날, 흙보다 서류가 더 낯설더라고.","처음 오는 분께는 어디부터 가면 좋을지 알려 줘요."],
	[1,"산골 어르신","주소 끝의 작은 마을 이름이 참 중요해요.","산 하나만 넘으면 이름이 비슷한 마을이 또 있거든요."],
	[8,"밭 주인","모종은 키가 큰 것보다 줄기가 단단한 게 좋아요.","우리 밭에 심을 몫은 이웃하고 나눠 가려고요."],
	[4,"의용소방대원","지난가을엔 집집마다 들러 소화기를 살펴봤지요.","점검할 땐 혼자 처리하지 말고 담당자에게 알려 주세요."],
	[5,"장터 상인","오일장만 끝나면 여기에 들러요. 두고 간 짐이 한가득이죠.","물건 색깔만 듣고 내주면 큰일 나요. 무늬도 꼭 물어봐요."],
	[1,"진료를 기다리는 어르신","진료표를 받아도 글씨가 작아 잘 안 보여요.","어느 쪽으로 가면 될지 천천히 일러 주면 고맙겠어요."],
	[12,"포장 손님","할머니께 드릴 반 마리는 맵지 않게 부탁했어요.","종이봉투에 작게 표시해 주면 집에서도 헷갈리지 않겠죠?"],
	[6,"단골손님","농번기 끝날 때마다 저 창가에 모여 앉아요.","오늘은 친구들이 늦어서 먼저 감자전을 시켰어요."],
	[3,"낚시꾼","해가 지면 물가엔 금세 찬 기운이 돌아요.","그래서 낚시를 마치면 여기서 뜨거운 어묵 국물 한 잔을 마시죠."],
	[9,"옆집 아주머니","볕 드는 창에 장독을 줄 세워 둔 거 봤어요?","해마다 조금씩 맛이 달라져서 일부러 찾아와요."],
	[8,"배달 온 농부","고추 한 상자 내려놓고 짜장면 한 그릇 먹고 가려고요.","점심이 되면 밭에서 전화가 몰려와요. 배달지를 꼭 확인해요."],
	[12,"찻집 손님","할머니는 쌍화차, 저는 얼음 동동 띄운 커피예요.","가끔은 똑같은 잔을 놓고 도란도란 얘기해 보고 싶네요."],
	[15,"장 보러 온 이웃","모양이 삐뚤어도 아침에 딴 오이가 아삭하지요.","오늘 들어온 채소는 상자 옆에 날짜가 적혀 있어요."],
	[11,"목수","도구를 빌리러 오면 우선 어디 쓸 건지 물어봐요.","같은 나무라도 가지칠 때와 장작을 팰 때가 다르니까."],
	[7,"막차를 기다리는 손님","정류장엔 불빛이 하나뿐이라 이곳이 더 반가워요.","버스에서 먹을 거라 국물 안 새게 잘 싸 주면 좋겠어요."],
	[5,"학교 텃밭지기","아이들이 직접 감자에 이름표를 달아 줬어요.","다음 주가 되면 제일 먼저 싹 튼 감자를 찾자고 했죠."],
	[9,"산책 도우미","그림 그리는 날이라 산에서 주운 잎을 가져왔어요.","아이들에게 줄 때는 가시가 없는지 한 번 더 살펴요."]
]
var guest:=Vector2.ZERO
var talked:=false
var site:=0
var left:=0
var right:=0
var shapes:Array[Rect2]=[]
var furniture:Array=[]
var paths:=AStarGrid2D.new()
var ready:=false

func configure(i:int)->void:
	site=i
	left=184+16*((site*5)%3)
	right=440+16*((site+1)%3)
	shapes.clear()
	furniture.clear()
	ready=false
	var row:Array=PLANS[i]
	# Keep the central north-south lane and the shared east-west hall open.
	for wall in [left,right]:
		shapes.append(Rect2(wall-16,70,32,117))
		shapes.append(Rect2(wall-16,239,32,82))
	shapes.append(Rect2(258,78,124,58))
	guest=Vector2(left-39 if i%2==0 else right+39,236)
	talked=false
	shapes.append(Rect2(guest.x-13,guest.y-7,26,14))
	var x1:int=left/2
	var x2:int=(640+right)/2
	# The outer shelves are high. The side rooms lead past low, staggered
	# tables and displays. Leave the space next to the conversational NPC free.
	var diner:=site>=6 and site<=11
	var stagger:int=[-20,9,17,-12,21][site%5]
	_add(row[2],x1+stagger/2,140,91)
	_add(row[3],x2-stagger/2,155 if diner and site!=11 else 141,92)
	_add(83 if site in [0,2,5,9,11,16] else 1,40,161,43)
	_add(79 if diner else 1,599,157,46)
	# Small props use additional painted atlases in groups of sixteen.
	# homely starts at 32, bapsang at 48, cafe at 64, porch_objects at 80.
	const DETAIL:=[
		[29,13,2,1,2,11],[10,11,11,2,10,11],[44,46,14,15,45,51],
		[7,6,11,2,6,7],[13,8,2,2,12,11],[2,5,1,13,83,4],
		[38,37,19,17,49,53],[19,81,26,29,81,42],[39,17,19,26,20,37],
		[36,53,39,38,49,81],[38,53,26,17,39,37],[77,81,79,1,79,42],
		[44,46,45,26,51,24],[25,11,15,11,43,25],[26,27,23,27,24,26],
		[14,29,28,31,31,42],[30,31,28,29,42,30]]
	var goods:Array=DETAIL[site]
	var lower_left:=x1-22 if site%2==0 else x1+26
	var lower_right:=x2-24 if site%2==0 else x2+24
	_add(goods[0],lower_left,281,72)
	_add(goods[1],lower_right,288,72)
	_add(goods[4],lower_left+65 if site%2==0 else lower_left-64,295,50)
	_add(goods[5],lower_right+65 if site%2==0 else lower_right-65,284,47)
	_add(goods[2],left+39,135,55)
	_add(goods[3],right-38,143,58)
	if diner:
		_add(81 if site==11 else 53,249,182,55)
		_add(42 if site==11 else 37,388,178,49)
	furniture.sort_custom(func(a,b):return a[2]<b[2])

func _add(id:int,x:int,y:int,w:int)->void:
	furniture.append([id,x,y,w])
	shapes.append(Rect2(x-w*0.44-6,y-20,w*0.88+12,26))

func free_at(p:Vector2)->bool:
	if p.x>left and p.x<right and p.y<136: return false
	if p.x<22 or p.x>618 or p.y<93 or p.y>305: return false
	for r in shapes:
		if r.has_point(p): return false
	return true

func route(start:Vector2,desk:Vector2)->Array[Vector2]:
	var way:Array[Vector2]=[]
	if desk==Vector2(320,144) and absf(start.x-320)<20 and start.y>=140:
		way.append(desk)
		return way
	if not ready:
		paths.region=Rect2i(5,23,151,54)
		paths.cell_size=Vector2(4,4)
		paths.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		paths.update()
		for x in range(5,156):
			for y in range(23,77):
				paths.set_point_solid(Vector2i(x,y),not free_at(Vector2(x*4,y*4)))
		ready=true
	var origin:=Vector2i((start/4).round())
	if paths.is_point_solid(origin):
		var distance:=INF
		for dx in range(-1,2):
			for dy in range(-1,2):
				var p:=Vector2i((start/4).round())+Vector2i(dx,dy)
				var length:=start.distance_to(Vector2(p*4))
				if paths.region.has_point(p) and not paths.is_point_solid(p) and length<distance:
					origin=p
					distance=length
	var points:=paths.get_point_path(origin,Vector2i(desk/4))
	for k in points.size():
		if k==0 and start.distance_to(points[k])<0.5: continue
		if k>0 and k<points.size()-1 and points[k]-points[k-1]==points[k+1]-points[k]: continue
		way.append(points[k])
	return way

func hint(p:Vector2)->String:
	if guest.distance_to(p)<77: return "T   "+GUESTS[site][1]+"에게 말 걸기"
	if p.x<left: return PLANS[site][6]
	if p.x>right: return PLANS[site][7]
	if p.y<165: return "담당자 앞이에요. 오늘 할 일을 물어보세요."
	if p.y>285 and absf(p.x-320)<30: return "아래로 걸으면 밖으로 나가요."
	return "방향키로 양옆 방도 둘러보세요."

func portrait(c,x:int,y:int,h:int)->void:
	var sheet:="staff_public" if site<6 else "neighbors" if site<15 else "yeon_folk"
	var index:=site if site<6 else int(STAFF[site-6]) if site<15 else site-15
	var src:=Art.source_box(sheet,index)
	var tex:=Art.texture(sheet)
	if tex==null or not src.has_area(): return
	if site>=6: src.size.y*=0.64
	var w:=roundi(h*src.size.x/src.size.y)
	c.draw_texture_rect_region(tex,Rect2(x-w/2,y-h,w,h),src)

func _floor(c,tone:Color)->void:
	Decor.room(c,site,left,right,tone)

func _staff(c,tone:Color)->void:
	portrait(c,320,110,48)
	Decor.counter(c,site,tone)

func _person(c,p:Vector2,d:Vector2,m:bool,f:float)->void:
	c.draw_set_transform(p.round(),0,Vector2(1.45,1.45))
	Actor.draw_actor(c,Vector2.ZERO,d,m,f)
	c.draw_set_transform(Vector2.ZERO)

func draw(c,p:Vector2,d:Vector2,m:bool,f:float,labels:bool,tone:Color)->void:
	_floor(c,tone)
	_staff(c,tone)
	Cue.draw(c,Vector2(320,49),"!" if c.can_work() else "...")
	var placed:=false
	var seen:=false
	for obj in furniture:
		var w:int=obj[3]
		var x:int=obj[1]
		var y:int=obj[2]
		if not seen and y>guest.y:
			if not placed and p.y<guest.y:
				_person(c,p,d,m,f)
				placed=true
			Art.sprite(c,"neighbors",GUESTS[site][0],Rect2(guest.x-21,guest.y-52,42,52))
			Cue.draw(c,guest-Vector2(0,62),"..." if talked else "?")
			seen=true
		if not placed and p.y<y-4:
			_person(c,p,d,m,f)
			placed=true
		Decor.prop(c,obj[0],x,y,w,p)
	if not placed: _person(c,p,d,m,f)
	if labels:
		var names:Array=[PLANS[site][0],"안내 창구",PLANS[site][1]]
		for i in 3:
			if i==1 and p.y<255: continue
			var x:int=[left/2,320,(640+right)/2][i]
			c._panel(Rect2(x-61,136 if i!=1 else 185,122,21),tone.darkened(0.23))
			c.line(names[i],x-59,151 if i!=1 else 200,118,13,PALE,HORIZONTAL_ALIGNMENT_CENTER)
