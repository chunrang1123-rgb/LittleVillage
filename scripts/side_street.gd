extends RefCounted
## 시내는 공공시설 일자리나 퀘스트에 등록하지 않는다.
## 같은 시각에 다시 들어오면 지나가던 사람도 같은 자리에 있다.
const Street=preload("res://scripts/street_people.gd")
const ACT:=["감자버거 한 끼","산길 신발 고르기","제철 빵 한 조각","경양식 돈가스","들깨 순살 반 마리","마을 사진전","방송반 점심 사연","시장 셈 놀이","한 소절 연주"]
const START:=[9,10,7,11,15,8,8,14,13]
const END:=[21,20,20,21,23,18,18,21,20]
const CLOSED:=["철판 위에 종이 한 장. 내일도 아홉 시에 만나요.","신상품 운동화가 유리창에 한 줄로 놓였어요.","가게 안쪽에서 고소한 빵 냄새가 새어 나와요.","빈 의자를 탁자 위에 뒤집어 두었어요.","포장 상자를 가지런히 접어 두었어요.","운동장 한쪽에서 참새들만 모래 목욕을 해요.","방송실의 빨간 불이 꺼져 있어요.","시간표 옆에 잃어버린 필통이 걸렸어요.","오늘은 건반 위에 덮개를 씌워 두었어요."]
# [등장, 퇴장, 요일 0 상시 1 평일 2 주말, 이름, 도감 시트, 인덱스, 양 끝, 정지 동작, 상태, 대사]
const FOLKS:=[
	[395,625,0,"빵 배달 온 준식","neighbors",7,Vector2(1409,707),Vector2(1277,712),"carry","빈 빵판 싣기","여긴 첫차 시간에 맞춰 감자빵부터 나와요."],
	[535,890,0,"장바구니 든 복례","neighbors",5,Vector2(1477,711),Vector2(1108,727),"wave","가게 구경","손주 오면 꼭 저 집에 가. 수프에 빵 찍어 먹는 재미가 있대."],
	[625,1040,0,"산악회 막내","neighbors",4,Vector2(1197,706),Vector2(1051,715),"talk","등산화 신어 보기","산에서 내려오니까 발이 한 뼘은 더 큰 것 같네요."],
	[680,825,0,"점심 나온 영택","neighbors",9,Vector2(1717,727),Vector2(1545,707),"talk","점심 줄 서기","사장님이 아까부터 고기를 두드려요. 조금만 더 기다려 볼까요?"],
	[955,1280,0,"치킨집 윤아","neighbors",10,Vector2(1627,708),Vector2(1709,705),"sweep","가게 앞 쓸기","아버지가 들깨를 볶으면 이 골목 끝에서도 냄새가 나요."],
	[1040,1215,0,"퇴근길 대호","neighbors",11,Vector2(1113,712),Vector2(1593,729),"carry","저녁 포장 기다리기","버스 타기 전에 반 마리만 사 갈까 하고요."],
	[421,517,1,"등굣길 수인","yeon_folk",6,Vector2(2116,1233),Vector2(2243,1222),"wave","친구 기다리기","같이 가기로 했는데 또 신발 끈을 묶나 봐요."],
	[443,523,1,"자전거부 민호","yeon_folk",7,Vector2(2300,1237),Vector2(2493,1220),"wave","등교","학교까지 오르막이라 오늘도 자전거는 끌고 왔어요."],
	[704,788,1,"급식실 선생님","yeon_folk",1,Vector2(2157,1225),Vector2(2376,1235),"carry","식판 정리","텃밭에서 뜯은 상추를 오늘 급식에 냈어요."],
	[887,1029,1,"하굣길 은찬","yeon_folk",7,Vector2(2423,1220),Vector2(2147,1235),"wave","하교","저기 빵집 소보로, 오늘은 남아 있을까요?"],
	[930,1120,1,"피아노반 소리","yeon_folk",6,Vector2(1929,1423),Vector2(2177,1406),"talk","연습 순서 기다리기","오늘은 왼손 반주까지 쳐 볼 거예요!"],
	[1015,1210,1,"마중 나온 경미","yeon_folk",2,Vector2(2256,1423),Vector2(2030,1406),"wave","아이 마중","저 곡만 끝나면 나올 텐데, 한 번 더 치나 보네요."],
	[570,1040,2,"주말 조깅 동호회원","neighbors",4,Vector2(2130,1227),Vector2(2491,1237),"wave","한 바퀴 더","주말엔 이 길이 조용해서 뛰기 좋아요."],
	[640,998,2,"나들이 온 지우","yeon_folk",7,Vector2(1423,727),Vector2(1260,709),"talk","빵 고르기","아빠랑 반씩 나눠 먹을 건데, 큰 쪽은 저한테 주시겠죠?"]
]

static func closed_day(f,i:int)->bool:
	return (i in [5,6] and f.day%7 in [0,6]) or (i>=7 and f.day%7==0)

static func open(f,i:int)->bool:
	return not closed_day(f,i) and f.minute_of_day>=START[i]*60 and f.minute_of_day<END[i]*60

static func short_hours(f,i:int)->String:
	if closed_day(f,i):return "주말 휴교" if i<7 else "일요일 휴무"
	return "%02d~%02d시"%[START[i],END[i]]

static func hours(f,i:int)->String:
	return ("둘러보기  " if open(f,i) else "문 닫힘  ")+short_hours(f,i)

static func shutter(_f,i:int)->String:
	return CLOSED[i]

static func people(f)->Array:
	var list:=[]
	var now:=float(f.minute_of_day)+float(f._clock_fraction)
	var weekend:bool=f.day%7 in [0,6]
	var weather:String=f.weather_name()
	for i in FOLKS.size():
		var a:Array=FOLKS[i]
		if now<a[0] or now>=a[1] or (a[2]==1 and weekend) or (a[2]==2 and not weekend):continue
		if i==12 and weather!="Clear":continue
		var speed:float=(17+i%5)*Street.PACES.get(weather,1.0)
		var p:=Street._person("lane_"+str(i),a[3],a[4],a[5],now,speed,minf(now-a[0],a[1]-now))
		var step:=Street._round(p,a[6],a[7],now-a[0]+f.day%6,speed,4+i%6,8+i%4)
		var line:String=a[10]
		if weather=="Snow" and i in [2,6,7,9]:line="누가 교문 앞에 조그만 눈오리를 줄 세워 놨어요."
		elif weather=="Rain" and i in [5,6,10,11]:line="우산을 한 개만 들고 와서, 같이 가려고 기다려요."
		elif f.day%5==0 and i==1:line="오일장에 장 보러 왔는데 제일 먼저 빵부터 샀다니까."
		elif f.season_name()=="Summer" and i==4:line="계곡 놀러 온 손님들이 저녁마다 포장해 가세요."
		Street._job(p,"walk" if step==2 else a[8],a[9],line)
		list.append(p)
	return list
