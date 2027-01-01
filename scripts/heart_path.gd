extends RefCounted
## Optional friendship projects. Choice 0 trades a particular skill, supply
## or appointment for time. Choice 1 only costs time. Both leave a memory.
const GAP := 7
const NEED := [0,20,40]
const VALUE := [[6,4],[8,5],[10,6]]
const TITLES := ["통학길 지도","양말 인형극","간판 사진첩","목장의 소리","솔숲 책갈피","못난이 빵집"]
# Prompt, activity, condition, response, alternative, response.
const ENTRIES := [
	[
		["전학 온 아이가 아침마다 길을 잃는대요.","등굣길 함께 걷기","early","네 번째 모퉁이에서야 학교가 보여요. 여기 분홍 동그라미를 그려요.","길 이름 받아 적기","솔바람길, 물소리길… 소리 내 읽으니 벌써 한 바퀴 돈 것 같아요."],
		["지도에 우리 마을만의 표식을 넣고 싶어요.","수업에서 본 텃밭 그리기","school","텃밭 수업 때 본 작은 팻말을 그렸어요. 이걸 보면 길을 찾겠죠?","빈 지도에 수채화 칠하기","연둣빛 밭 너머엔 짙푸른 산. 물감이 마를 때까지 앉아 있어요."],
		["이제 함께 그린 지도를 어디에 걸까요?","나무 안내판 달기","wood","첫 등굣길, 저 담장 앞에서 발을 동동 굴렀던 내가 떠올라요. 다음 아이는 웃으며 오겠죠.","지도 접어 나눠 주기","다들 주머니에 쏙 넣고 가네요. 우리도 한 장씩 나눠 가져요."]
	],[
		["토끼 인형이 자꾸 한쪽 귀를 숙여요.","양털로 귀 채우기","wool","보세요. 두 귀가 쫑긋 섰어요! 꼭 당신이 하는 얘길 듣는 것 같아요.","외짝 양말 다시 꿰매기","한 땀씩 천천히. 짧은 귀를 만지면 토끼가 고개를 꾸벅 숙여요."],
		["토끼가 무대에서 찾을 보물은 뭘까요?","자연물 놀이 소품 고르기","kinder","유치원에서 아이들이 모은 조약돌이요! 아끼는 걸 빌려준대요.","당근 모양 종이 접기","두 번 접고 돌리면 길쭉한 당근. 자꾸 반으로 접혀서 더 웃겨요."],
		["커튼 뒤에 숨으니 목소리도 숨어 버렸어요.","주말 낮에 야외 공연","weekend","토끼가 오늘 처음으로 노래했어요. 옆에서 박자를 맞춰 주니 겁이 안 났어요.","둘이 대본 바꿔 읽기","제 목소리는 당신이 낼 때 더 씩씩하네요. 마지막 대사를 같이 읽어요."]
	],[
		["이발소 간판이 이번 주에 내려간대요.","해 질 무렵 셔터 누르기","dusk","한 글자씩 불이 들어오네요. 불 켜지는 순서도 사진 뒤에 적어 둬요.","페인트 글씨 본뜨기","주인어른이 아들 돌잔칫날 칠한 색이래요. 다 번진 자리까지 따라 그려요."],
		["사진 속 골목의 옛 주소를 아세요?","귀농 안내 자료 찾아보기","office","면사무소에서 보셨군요. 생활 지도를 두 장 포개니 시장의 옛 이름을 찾았어요.","동네 어르신께 여쭙기","옛날에는 여기까지 강이 흘렀대요. 배가 닿던 자리가 이발소였어요."],
		["골목 사진을 이웃과 나누고 싶어요.","오일장에 전시하기","market","다들 사진 앞에서 자기 얘기를 시작하네요. 이 소리도 사진에 담고 싶어요.","사진첩에 손글씨 쓰기","골목이 생긴 날은 몰라도 함께 걸었던 날은 알아요. 날짜 아래 둘의 이름을 썼어요."]
	],[
		["처음 듣는 발소리에 동물들이 놀라요.","반려동물의 신호 들려주기","pet","꼬리 끝만 흔드는 게 반갑다는 뜻이군요. 당신만 아는 소리가 부러워요.","멀찍이 앉아 기다리기","한참 뒤에 고양이가 먼저 다가왔어요. 기다려 줄 줄 아시는군요."],
		["작은 소리부터 차곡차곡 모으고 있어요.","달걀 깨는 소리 녹음","egg","톡, 톡. 달걀을 깨는 소리도 이렇게 다르네요. 오늘 간식은 달걀찜이에요.","울타리 곁에서 귀 기울이기","발굽이 볏짚을 문지르는 소리예요. 이 소리를 들으면 다들 잘 잔다는 걸 알아요."],
		["가장 좋아하는 소리 하나만 남길까요?","이른 아침 새소리 담기","early","첫 새가 울 때 녹음기에 당신의 작은 하품도 섞였어요. 그대로 간직할래요.","녹음 끄고 함께 쉬기","저는 늘 돌보는 쪽이었거든요. 오늘은 당신 덕분에 한숨 돌려요."]
	],[
		["오늘 산기슭에서 뭘 만났나요?","오늘의 채집 길 공유하기","forage","그 길 끝에 씨앗이 익어 가요. 다음 봄에도 둘이 그 길을 걸어요.","떨어진 잎 모양 그리기","잎 가장자리에 작은 이빨이 있네요. 돋보기를 나눠 들고 세어 봐요."],
		["잎맥을 뜨려면 종이가 바싹 말라야 해요.","맑은 날 햇볕에 말리기","sun","손바닥만 한 잎사귀 그림자가 당신 소매에 앉았어요. 그 옆에 제 손을 놓아 봐요.","책 사이에 끼워 누르기","묵은 책 냄새에 풀 향기가 배었어요. 처음 넘길 때마다 이 계절이겠죠."],
		["책갈피 한 쌍에 작은 주인공을 그려요.","황금 다람쥐 이야기 적기","squirrel","잣나무에서 만났다니! 작은 꼬리를 금빛으로 칠해 둘게요. 둘이 나란히 놓으면 숲이 돼요.","둘이 고른 나무 그리기","당신은 소나무, 저는 단풍나무. 책을 덮으면 나뭇가지가 서로 닿아요."]
	],[
		["못생겨서 남은 감자로 뭘 만들까요?","감자 하나로 반죽하기","potato","이렇게 휜 감자가 더 잘 으깨져요. 좋은 재료를 알아보셨네요.","남은 재료 골라 다듬기","검은 점을 살짝 깎아 내니 속은 보송보송해요. 한 바구니를 다 살렸어요."],
		["이른 빵집에는 어떤 냄새가 어울릴까요?","우유 한 병으로 반죽 빚기","milk","폭신한 반죽에 우유 향이 배었어요. 손가락 자국이 천천히 돌아오죠?","손으로 오래 치대기","손이 뜨끈해요. 반죽을 주고받는 동안 느리게 부풀었어요."],
		["첫 빵이 나왔어요. 누구와 나눠 먹을까요?","아침 일꾼에게 나눠 주기","early","새벽부터 일한 분들이 웃었어요. 마지막 빵은 당신 몫이니까 꼭 드세요.","빵 두 조각에 쪽지 쓰기","당신 쪽지에 밀가루가 묻었어요. 털면 글씨까지 지워질까 봐 살며시 접어 넣었어요."]
	]
]
# A small callback on the next day and on the anniversary. Only the
# selected ending is remembered. These lines award no extra points.
const ECHOES := [
	["아침에 어린 친구가 그 안내판을 따라왔대요. 분필로 별표까지 그려 놓았던걸요.", "한 아이가 손때 묻은 지도를 펼쳐 보여 줬어요. 우리가 접은 모서리가 닳았더라고요."],
	["길에서 만난 아이가 토끼 노래를 불러 줬어요. 한 소절 같이 부를까요?", "당신이 읽어 줬던 토끼 대사 있죠? 제가 하면 자꾸 웃음이 나요."],
	["이발소 어르신이 장날에 본 사진 한 장을 부탁하시네요. 그때 찍어 두길 잘했어요.", "사진첩 마지막 장을 한 장 더 붙였어요. 거긴 앞으로 함께 걸을 길을 적어요."],
	["오늘도 첫 새가 울 때 그 하품이 생각났어요. 푹 주무셨어요?", "그날 녹음하지 않은 소리가 가장 또렷해요. 옆에서 조용히 쉬던 숨소리."],
	["금빛 꼬리를 그렸던 책갈피, 바람이 들 때마다 책 밖으로 달아나려 해요.", "책장을 펴자마자 우리 나무들이 서로 마주 보고 있더라고요."],
	["아침마다 빵을 나눠 드렸던 분들이 먼저 손을 흔들어 주세요. 오늘은 답례로 대파를 받았어요.", "밀가루 묻은 그 쪽지, 제 앞치마 주머니에 있어요. 손을 넣을 때마다 바스락해요."]
]
static func echo_line(i:int,entries:Array,day:int,year:int)->String:
	if entries.size()!=3: return ""
	var elapsed:int=day-entries[2][0]
	if elapsed!=1 and (elapsed<=0 or elapsed%year!=0): return ""
	return ECHOES[i][entries[2][1]]

const ITEMS := {"wood":"장작","wool":"양털","egg":"달걀","potato":"감자","milk":"우유"}
const REQUIREMENTS := {
	"early":"아침 7시부터 10시 사이","dusk":"오후 5시부터 8시 사이","weekend":"주말 오전 10시부터 오후 5시 사이",
	"market":"장날 오전 8시부터 오후 6시 사이","sun":"맑은 날","pet":"반려견이나 반려묘와 생활",
	"forage":"오늘 산기슭 채집","squirrel":"황금 다람쥐와 첫 만남",
	"school":"초등학교 텃밭 수업 알바 경험","kinder":"유치원 자연물 놀이 알바 경험","office":"면사무소 귀농 안내 알바 경험"
}
const SHIFTS := {"school":15,"kinder":16,"office":0}

static func total(entries:Array)->int:
	var n:=0
	for j in entries.size(): n+=VALUE[j][entries[j][1]]
	return n

static func load_entries(raw:Variant,day:int,row:Dictionary)->Array:
	if not raw is Array or raw.is_empty() or raw.size()>3 or row.talks==0: return []
	var clean:=[]
	var first:=1
	for pair in raw:
		if not pair is Array or pair.size()!=2: return []
		for x in pair:
			if not (x is int or x is float) or not is_finite(float(x)) or floorf(float(x))!=x: return []
		if pair[0]<first or pair[0]>day or pair[0]==row.gift or pair[1]<0 or pair[1]>1: return []
		if row.talks*2+row.gifts*3+row.dates*4+total(clean)<NEED[clean.size()]: return []
		clean.append([int(pair[0]),int(pair[1])])
		first=int(pair[0])+GAP
	if row.gifts>row.gift-clean.filter(func(p):return p[0]<=row.gift).size(): return []
	return clean

static func minutes(pick:int)->int:
	return 20 if pick==0 else 45

static func condition(farm,key:String)->bool:
	if key in ITEMS: return farm.item_count(key)>0
	if key in SHIFTS: return farm.jobs.offer(farm,SHIFTS[key]).visits>0
	var now:int=farm.minute_of_day
	match key:
		"early": return now>=420 and now<600
		"dusk": return now>=1020 and now<1200
		"weekend": return farm.day%7 in [0,6] and now>=600 and now<1020
		"market": return farm.day%5==0 and farm.market_class_open()
		"sun": return farm.weather_name()=="Clear"
		"pet": return farm.companion.kind in ["dog","cat"]
		"forage": return not farm.hillside_ready()
		"squirrel": return farm.squirrel.stage>0
	return false

static func offer(farm,i:int,stage:int,pick:int)->Dictionary:
	var row:Array=ENTRIES[i][stage]
	var key:String=row[2] if pick==0 else ""
	var item:String=key if key in ITEMS else ""
	var need:String=ITEMS[item]+" 1개 사용" if item!="" else REQUIREMENTS.get(key,"준비물 없음")
	var ok:bool=pick==1 or condition(farm,key)
	return {"action":row[1] if pick==0 else row[4],"text":row[3] if pick==0 else row[5],
		"need":need,"item":item,"ready":ok,"time":minutes(pick),"value":VALUE[stage][pick]}

static func reason(farm,row:Dictionary,i:int,pick:int,points:int)->String:
	var entries:Array=row.get("journal",[])
	var n:=entries.size()
	if pick not in [0,1] or n>=3: return "세 장을 모두 채웠어요. 함께한 날을 다시 읽어 보세요."
	if row.talks<1: return "먼저 안부를 물어 서로 인사해요."
	if row.gift==farm.day: return "오늘은 선물을 건넸어요. 내일 함께해요."
	if n>0 and farm.day<entries[-1][0]+GAP: return "%d일 뒤에 다음 장을 시작해요."%(entries[-1][0]+GAP-farm.day)
	if points<NEED[n]: return "호감도 %d가 되면 다음 장을 시작해요."%NEED[n]
	var o:=offer(farm,i,n,pick)
	if not o.ready: return "함께하려면  ·  "+o.need
	if farm.minute_of_day<360 or farm.minute_of_day+o.time>1260: return "밤 9시 전까지 마칠 수 있게 조금 일찍 만나요."
	return ""
