extends RefCounted
## Four neighbours along the old rail line. One game minute is one real second.
## Sample a deterministic journey, including stops, so a save resumes mid-stride.
const Street=preload("res://scripts/street_people.gd")
const ROUTES:=[
	[Vector2(1019,-2333),Vector2(888,-2420),Vector2(1288,-2480),Vector2(1696,-2583)],
	[Vector2(2276,-2625),Vector2(2720,-2720),Vector2(3065,-2664),Vector2(3293,-2620)],
	[Vector2(3959,-2590),Vector2(4048,-2590),Vector2(4458,-2448),Vector2(4773,-2390)],
	[Vector2(5716,-2556),Vector2(6198,-2710),Vector2(6790,-2730),Vector2(7178,-2685)]
]
const NAMES:=["역전집 순덕","메밀밭 두진","물새를 보는 나래","숲지기 강우"]
const FRAMES:=[5,4,2,6]
const LABELS:=["역 앞 쓸기","메밀밭 살피기","물새 세기","숲길 손질"]
const WORK:=["sweep","gather","wave","repair"]
const WEATHER:=[
	["비 올 땐 역 대합실에 앉아 지붕 소리 듣는 게 좋아.","첫차 자국처럼 눈에 발자국이 두 줄이네."],
	["오늘은 맷돌 있는 데에 메밀 자루를 들여놨지.","방앗간에 가면 지난가을에 갈무리한 씨가 있어요."],
	["저기 물살 잔잔한 데, 날개를 접고 비를 피해 있네요.","바위 뒤 얼지 않은 물에 발자국이 총총해요."],
	["저 찻집에서 물 떨어지는 자작나무를 보는 맛이 있지요.","눈 얹힌 가지 밑에 서면 모자에 눈이 한가득 쏟아져요."]]
const SEASON:=[
	["저 벚나무 아래서 처음으로 기차를 기다렸어.","아침에 옹달샘부터 들러 봐. 물조리개도 채울 수 있어.","역 창가에 앉아 있으면 메밀밭이 흰 파도 같아.","겨울 역에는 기차 대신 발 구르는 소리가 나지."],
	["날 풀리면 밭둑부터 한 바퀴 돌아봐요.","장맛비 지나고 물길 낼 때가 제일 바빠요.","방앗간에 들러 직접 맷돌을 돌리면 메밀 씨도 좀 나눠 줘요.","갓 빻은 메밀로 부친 전 한 장이면 속이 든든하죠."],
	["여울다리 옆에 서면 물새가 날개 펴는 게 잘 보여요.","얕은 물가에서 작은 새들이 목욕을 해요.","서두르지 마세요. 날아가도 금세 돌아오는 녀석들이에요.","흰 눈 사이로 보면 물새 부리가 더 노랗게 보여요."],
	["평상까지 올라가면 연둣빛이 발밑까지 번져요.","오래 걸었다면 자작나무 아래 평상에서 잠깐 쉬어요.","이 길 낙엽은 다 쓸기 아까울 정도예요.","하얀 나무 사이에선 길을 잃기 쉬워요. 지도를 펼쳐 봐요."]]

static func people(farm)->Array:
	var result:=[]
	var minute:=float(farm.minute_of_day)+float(farm._clock_fraction)
	if minute<390 or minute>=1190:return result
	var season:int=farm._season_index()
	var weather:String=farm.weather_name()
	for i in ROUTES.size():
		var start:=390+23*i
		var end:=1190-i*19-35*int(season==3)
		if minute<start or minute>=end:continue
		var pace:float=(21.0+i*2.0)*Street.PACES.get(weather,1.0)
		var p:=Street._person("hill_"+str(i),NAMES[i],"neighbors",FRAMES[i],minute,pace,minf(minute-start,end-minute))
		var path:Array=ROUTES[i]
		var length:=0.0
		for j in range(1,path.size()):length+=path[j-1].distance_to(path[j])
		var pause:=13.0+i
		var leg:=length/pace+pause*2
		var elapsed:=fposmod(minute-start+3*farm.day,leg*2.0)
		var direction:=1 if elapsed<leg else -1
		elapsed=fposmod(elapsed,leg)
		var idx:=0 if direction>0 else path.size()-1
		p.pos=path[idx]
		p.facing=Vector2(direction,0)
		for n in path.size()-1:
			if n==0 or n==2:
				if elapsed<pause: break
				elapsed-=pause
			var dest:Vector2=path[idx+direction]
			var travel:float=p.pos.distance_to(dest)/pace
			p.facing=p.pos.direction_to(dest)
			if elapsed<travel:
				p.pos=p.pos.lerp(dest,elapsed/travel)
				p.walking=true
				break
			elapsed-=travel
			idx+=direction
			p.pos=dest
		var line:String=SEASON[i][season]
		if weather in ["Rain","Snow"]:line=WEATHER[i][int(weather=="Snow")]
		elif minute>=1050:line=["해 저물기 전에 역 시계 한 번 맞추고 가야지.","해 질 때 맷돌 씻는 물소리가 멀리까지 들려요.","오늘은 다리에서 물새 세 마리가 같이 날아갔어요.","찻집에 불 들어왔네요. 손 좀 녹이고 가요."][i]
		Street._job(p,"walk" if p.walking else WORK[i],"웃마을 산책" if p.walking else LABELS[i],line)
		result.append(p)
	return result
