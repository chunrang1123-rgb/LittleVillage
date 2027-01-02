extends RefCounted
## Indoor coordinates are feet positions. Each prop owns its walk-blocking base.
const EmergencyLife=preload("res://scripts/emergency_life.gd")
const ClinicLife=preload("res://scripts/clinic_life.gd")
const VisitorArt=preload("res://scripts/room_visitors.gd")
const ShopLife=preload("res://scripts/shop_life.gd")
const Decor=preload("res://scripts/interior_decor.gd")
const Art=preload("res://scripts/minhwa_art.gd")
const Cue=preload("res://scripts/npc_cue.gd")
const Actor=preload("res://scripts/rural_actor.gd")
const DARK:=Color("382f30")
const PALE:=Color("fff7de")
const PLANS:=[
	["서류 작성대","문서실",97,13,2,11,"작성대에 이장님이 써 둔 전입신고 견본이 있다.","갓 복사한 지적도에서 따뜻한 종이 냄새가 난다."],
	["편지 분류실","소포 보관실",10,11,13,10,"산 너머 작은 집에도 손편지가 한 통 간다.","감자 상자에 ‘우리 딸에게’라고 쓰여 있다."],
	["육묘실","농산물 창고",14,15,24,11,"햇빛을 따라 고개를 돌린 어린 고추 모종들이다.","올해 첫 수매를 기다리는 쌀자루가 포개져 있다."],
	["방화복 보관실","장비 차고",6,7,7,6,"소매 끝에 숯가루가 묻은 방화복이 마르고 있다.","다음 출동을 위해 소방 호스를 가지런히 감아 뒀다."],
	["분실물 보관실","교통안전 교실",8,9,13,2,"주인 잃은 우산마다 발견한 장소가 적혀 있다.","버튼을 누르자 모형 신호등에 초록불이 켜진다."],
	["외래 대기실","진료실",2,4,2,5,"첫 버스로 내려온 어르신들이 서로 안부를 묻는다.","새로 세탁한 이불에서 보송한 햇볕 냄새가 난다."],
	["포장 준비","손님 자리",51,17,26,17,"갓 담근 치킨무와 포장 상자가 나란히 놓였다.","막 튀긴 닭과 새콤한 치킨무가 한 상이다."],
	["음료 창고","창가 자리",19,17,26,17,"동네에서 만든 과실 음료도 놓여 있다.","이 자리에선 강물에 비친 달이 잘 보인다."],
	["꼬치 주방","포차 좌석",20,17,26,17,"어묵 냄비에서 무를 푹 끓인 냄새가 난다.","빨간 천막 위로 빗소리가 나면 여기가 제일 인기다."],
	["장독 선반","밥상 자리",21,17,24,17,"묵힌 된장 항아리마다 담근 달이 적혀 있다.","뚝배기에서 아직도 찌개가 보글거린다."],
	["중화 주방","식사 자리",22,17,24,11,"센 불에 볶은 양파 냄새가 입맛을 돋운다.","농번기에는 밭까지 배달하느라 다들 분주하다."],
	["커피 바","책 읽는 곳",23,29,26,17,"커피 향 사이로 알싸한 생강차 향이 퍼진다.","창가에 강원도 산꽃 도감이 펼쳐져 있다."],
	["제철 채소","생활 잡화",24,27,15,26,"상자마다 채소를 길러 낸 이웃의 이름이 적혀 있다.","뚝배기와 수세미 너머로 새 학기 공책과 색연필이 보인다."],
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
var late_shift:=false
var guest:=Vector2.ZERO
var talked:=false
var site:=0
var left:=0
var right:=0
var shapes:Array[Rect2]=[]
var furniture:Array=[]
var paths:=AStarGrid2D.new()
var ready:=false

# Coordinates are in the same 640×360 cutaway as the entrance and stairs.
# Each line places one specific business. Leave the central route free for E.
# 96+ are small purpose-built fixtures drawn by InteriorDecor.
const FITTINGS:=[
	# The first six counters are fitted to the public function of each room.
	# Left circular filing desk, writing table by the stair, waiting on the right.
	[[13,553,141,76],[83,602,162,40],[1,348,134,46],
	 [97,105,274,133],[98,408,288,55],[2,498,189,94],[2,553,280,94]],
	# Sort letters at the back left and roll parcels up to the right counter.
	[[10,82,148,94],[10,171,148,84],[11,267,168,82],[1,599,219,39],
	 [2,96,286,99],[99,463,284,132],[11,567,281,72]],
	# Nursery, grain desk, sacks and scale.
	[[14,78,145,88],[14,158,163,77],[46,465,145,84],[15,549,146,89],
	 [106,92,280,115],[51,209,276,53],[46,425,286,78],[108,543,275,94]],
	# Turnout gear and hoses flank the right side of a clear dispatch aisle.
	[[6,443,150,82],[6,521,150,82],[6,590,153,60],[7,474,235,81],[7,558,234,86],
	 [2,101,286,102],[100,542,293,69]],
	# Left traffic practice mat, lost property cabinet and a separate interview desk.
	[[9,97,153,105],[8,267,159,88],[13,352,148,65],
	 [100,65,282,61],[100,180,295,55],[0,514,285,108],[2,413,269,74]],
	# Clinic on the right, registration beside the curtain. Keep the stairs open.
	[[2,91,157,110],[2,92,198,109],[5,574,143,57],[4,493,160,90],
	 [2,96,284,112],[101,460,283,49],[4,550,279,111]],
	# 치킨집 · 재료 손질과 포장 상자, 손님상
	[[51,63,148,54],[38,304,141,75],[11,374,159,58],[26,455,136,72],[17,563,164,97],
	 [99,87,274,121],[51,235,289,53],[103,393,289,41],[53,511,279,92],[103,581,293,36]],
	# 동네 주점 · 긴 바와 둥근 등받이 없는 걸상
	[[19,62,143,85],[19,147,143,85],[19,231,143,85],[81,323,143,67],[17,576,164,73],
	 [102,144,272,223],[103,72,293,36],[103,134,293,36],[103,198,293,36],[53,418,284,76],[52,556,288,75]],
	# 포차 · 어묵 가판, 길다란 입식 탁자와 빨간 의자
	[[20,74,151,77],[20,154,151,77],[26,504,146,86],[19,583,137,72],
	 [52,71,283,80],[103,199,288,40],[102,478,264,245],[103,400,288,38],[103,476,288,38],[103,555,288,38]],
	# 찌개집 · 장류 선반, 채소와 반찬대, 건너편은 좌식
	[[21,278,151,82],[51,351,146,62],[38,413,163,50],[17,476,155,81],[53,567,169,90],
	 [104,112,284,157],[83,238,284,45],[53,421,289,79],[17,547,273,87]],
	# 중국집 · 채소 손질, 볶음팬, 철가방 짐칸, 원탁
	[[22,69,144,90],[38,153,146,87],[51,228,150,44],[26,288,144,65],[53,363,154,74],
	 [11,66,286,83],[99,166,274,103],[52,415,277,80],[53,538,283,92],[103,600,268,35]],
	# 카페 · 원두 분쇄와 음료 받는 곳, 창가의 작은 서가
	[[23,76,154,91],[77,338,143,69],[26,404,133,52],[29,465,137,87],[29,545,137,87],[79,603,159,42],
	 [102,121,272,175],[103,72,293,38],[103,162,293,38],[79,255,288,51],[81,430,285,65],[81,559,273,75]],
	# 마트 · 생산자 표찰이 붙은 채소 섬, 긴 건식품 진열대, 냉장벽
	[[44,72,151,92],[45,156,149,86],[24,216,165,55],[26,447,144,76],[26,521,144,76],[26,594,144,70],
	 [106,88,273,127],[106,223,291,111],[105,440,269,139],[105,558,295,119]],
	# 철물점 · 걸이형 공구판과 작업대, 길이별 목재
	[[25,74,152,95],[25,160,152,95],[25,234,140,64],[11,314,144,80],[107,381,152,63],
	 [107,95,284,121],[43,212,267,68],[25,399,274,67],[11,544,285,84]],
	# 편의점 · 냉장벽, 창가의 취식대, 엇갈린 과자 진열대
	[[26,65,148,63],[26,297,148,78],[26,384,148,80],[27,492,140,78],[27,569,140,78],
	 [102,96,279,135],[103,77,296,35],[103,137,296,35],[105,410,292,108],[105,544,262,133]],
	# 초등학교 · 실습대와 책상, 교실 뒤 학급문고
	[[28,92,147,104],[14,174,145,64],[29,476,142,68],[29,546,142,68],[1,596,161,46],
	 [96,68,264,71],[96,158,264,71],[96,245,264,71],[96,413,264,71],[96,501,264,71],[96,588,264,71]],
	# 유치원 · 놀이 매트, 낮은 장난감장, 물감이 놓인 미술 책상
	[[30,72,152,98],[30,159,152,92],[83,219,144,48],[28,508,150,68],[31,579,166,81],
	 [31,75,279,92],[42,220,289,63],[31,412,280,87],[31,550,276,104]]]
# A customer stops at a place with a reason to stand there: sample form,
# parcel roll, seed tray, fire hose, lost property, waiting room.
const VISITORS:=[
	Vector2(117,227),Vector2(421,229),Vector2(142,218),Vector2(424,251),
	Vector2(270,216),Vector2(159,249),Vector2(205,226),Vector2(503,223),
	Vector2(156,207),Vector2(473,224),Vector2(227,197),Vector2(467,236),
	Vector2(158,227),Vector2(461,221),Vector2(249,212),Vector2(503,212),Vector2(163,234)
]
# A second stop within the same room. Resolve the shift once at entry so
# the floor plan stays stable while walking or returning down the stairs.
const LATE_VISITORS:=[
	Vector2(402,221),Vector2(213,194),Vector2(493,207),Vector2(220,196),
	Vector2(119,242),Vector2(362,217),Vector2(260,198),Vector2(219,227),
	Vector2(413,209),Vector2(236,186),Vector2(520,221),Vector2(377,192),
	Vector2(113,191),Vector2(150,204),Vector2(323,187),Vector2(158,222),Vector2(490,201)
]

func desk_rect()->Rect2:
	if site<6:return Decor.CIVIC_DESKS[site]
	return Decor.STORE_DESKS[site-6]

func clerk_position()->Vector2:
	return Vector2(Decor.clerk(site),desk_rect().position.y+(9 if site<6 else 11))

func service_point()->Vector2:
	var front:=desk_rect().end.y+(18 if site<6 else 11)
	return Vector2(Decor.clerk(site),front).snapped(Vector2(4,4))

func service_hit(point:Vector2)->bool:
	var face:=Rect2(clerk_position()-Vector2(25,52),Vector2(50,53))
	return desk_rect().grow(3).has_point(point) or face.has_point(point)

func configure(i:int)->void:
	site=i
	left=int(desk_rect().position.x)
	right=int(desk_rect().end.x)
	shapes.clear()
	furniture.clear()
	ready=false
	guest=LATE_VISITORS[site] if late_shift else VISITORS[site]
	talked=false
	shapes.append(Rect2(guest.x-13,guest.y-7,26,14))
	# The curtain really separates the consultation area.
	if site==3:shapes.append(Rect2(490,231,28,20))
	if site==4:shapes.append(Rect2(364,256,23,19))
	if site==5:shapes.append(Rect2(532,153,22,16))
	if site==5:shapes.append(Rect2(424,70,16,114))
	for obj in FITTINGS[i]:
		# Allow a continuous pass behind the displays even at both end walls.
		var inset:=ceili(39+obj[3]*.44)
		_add(obj[0],clampi(obj[1],inset,640-inset),obj[2],obj[3])
	furniture.sort_custom(func(a,b):return a[2]<b[2])

func _add(id:int,x:int,y:int,w:int)->void:
	furniture.append([id,x,y,w])
	shapes.append(Rect2(x-w*0.44-6,y-20,w*0.88+12,26))

func free_at(p:Vector2)->bool:
	if p.x>left and p.x<right and p.y<desk_rect().end.y+3: return false
	if p.x<22 or p.x>618 or p.y<93 or p.y>305: return false
	for r in shapes:
		if r.has_point(p): return false
	return true

func route(start:Vector2,desk:Vector2)->Array[Vector2]:
	var way:Array[Vector2]=[]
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
	if site==0 and p.distance_to(Vector2(408,288))<42:return "무인민원발급기 옆에 돋보기가 걸려 있어요."
	if site==1 and p.distance_to(Vector2(463,284))<48:return "포장대에 편지가 있네요. ‘감자 싹 나기 전에 다 먹어라.’"
	if site==9 and p.distance_to(Vector2(112,284))<48:return "들기름 향이 나요. 오늘은 취나물을 무쳤대요."
	if site==12 and p.distance_to(Vector2(88,273))<51:return "복례네 채소예요. 오늘 아침에 들어왔어요."
	if guest.distance_to(p)<77: return "T   "+GUESTS[site][1]+"에게 말 걸기"
	if p.distance_to(service_point())<35:return "담당자 앞이에요. E로 오늘 할 일을 물어보세요."
	if site<6:
		if site==0 and p.x<215 and p.y>181:return PLANS[site][6]
		if site==3 and p.x>410:return PLANS[site][6 if p.y<183 else 7]
		if site==4 and p.x<370:return PLANS[site][7 if p.x<224 else 6]
		if site==4 and p.x>380:return "분실 신고와 상담을 받는 자리예요."
		if p.x<215:return PLANS[site][6]
		if p.x>410:return PLANS[site][7]
	else:
		if p.x<left:return PLANS[site][6]
		if p.x>right:return PLANS[site][7]
	if p.y>285 and absf(p.x-320)<30: return "아래로 걸으면 밖으로 나가요."
	return "방향키로 걷고 V로 실내 안내를 보세요."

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
	var at:=clerk_position()
	var lean:=roundi(sin(Decor._time(c)*1.5+site)*1.1)
	portrait(c,int(at.x)+lean,int(at.y)-(6 if site>=6 else 0),48)
	Decor.counter(c,site,tone,left,right)

func _person(c,p:Vector2,d:Vector2,m:bool,f:float)->void:
	c.draw_set_transform(p.round(),0,Vector2(1.45,1.45))
	Actor.draw_actor(c,Vector2.ZERO,d,m,f,false,false,c._farm.wardrobe.look() if c._farm!=null and "wardrobe" in c._farm else {})
	c.draw_set_transform(Vector2.ZERO)

func draw(c,p:Vector2,d:Vector2,m:bool,f:float,labels:bool,tone:Color)->void:
	_floor(c,tone)
	_staff(c,tone)
	var cue:=clerk_position()-Vector2(0,64 if site>=6 else 60)
	cue.y=maxf(cue.y,46)
	Cue.draw(c,cue,"!" if c.can_work() else "...")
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
			VisitorArt.draw(c,site,GUESTS[site][0],guest,p)
			Cue.draw(c,guest-Vector2(0,62),"..." if talked else "?")
			seen=true
		if not placed and p.y<y-4:
			_person(c,p,d,m,f)
			placed=true
		Decor.prop(c,obj[0],x,y,w,p)
		if (site==3 and obj[0]==7 and x==474) or (site==4 and obj[0]==2 and x==413):
			EmergencyLife.draw(c,site,p)
	if site==5:ClinicLife.draw(c,false,p)
	if site>=6 and site<=14:ShopLife.draw(c,site,p)
	if not placed: _person(c,p,d,m,f)
	if labels:
		if site<6:
			var positions:Array=[
				[[101,247],[542,118]],[[128,124],[502,249]],[[110,123],[535,122]],
				[[516,126],[513,208]],[[283,124],[124,185]],[[91,176],[532,122]]
			]
			for j in 2:
				var a:Array=positions[site][j]
				c._panel(Rect2(a[0]-60,a[1]-15,120,21),tone.darkened(0.27))
				c.line(PLANS[site][j],a[0]-59,a[1],118,12,PALE,HORIZONTAL_ALIGNMENT_CENTER)
			return
		var names:Array=[PLANS[site][0],Decor.SIGNS[site],PLANS[site][1]]
		for i in 3:
			if i==1 and p.y<255: continue
			var x:int=[maxi(70,left/2),Decor.clerk(site),mini(569,(640+right)/2)][i]
			c._panel(Rect2(x-61,136 if i!=1 else 185,122,21),tone.darkened(0.23))
			c.line(names[i],x-59,151 if i!=1 else 200,118,13,PALE,HORIZONTAL_ALIGNMENT_CENTER)
