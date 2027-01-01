extends RefCounted
## First birthday keepsake. The effects are rules of Solnae, not predictions.
const FIRST_BIRTHDAY:=112
const ITEMS:=["rice","thread","book","bow"]
const OPTIONS:={
	"rice":["쌀","논밭지기","함께 물 주기 +1칸","견습생부터 아침 일손 +1회","쌀 한 줌을 쥐고 손을 폈어요. 흰 쌀알이 돌상 위로 톡톡 튀었지요."],
	"thread":["실타래","살림지기","나란히 쉬기 기력 +8","견습생부터 마나도 +5","실 끝을 꼭 쥔 채 웃었어요. 그 실로 온 가족의 베개에 꽃을 수놓았지요."],
	"book":["책","산나물 박사","들나물 찾기 +1개","견습생부터 총 +2개","책 속에 끼워 둔 잎새를 한참 만졌어요. 가족의 첫 식물도감이 됐지요."],
	"bow":["활","산길지기","나란히 쉬기 체력 +4","성인부터 동행 공격 +1","나무 활을 들어 올리며 옹알이를 했어요. 할아버지는 산새를 부르는 소리랬지요."]}

const VOICES:={
	"rice":["“물조리개 가득 채웠어. 끝에 있는 한 줄은 내가 맡을래.”","“해 뜨기 전에 우물가로 나갈게. 오늘은 내가 한 번 더 다녀올 수 있어.”","“저랑 같이 볍씨를 고를래요? 돌상에서 쥐었다던 그 쌀 생각이 나요.”"],
	"thread":["“마루에서 쉬자. 내가 만든 방석, 한번 앉아 볼래?”","“여기 한 땀 더 뜨니까 매듭이 안 풀려. 마음도 차분해져.”","“돌상에 있던 실 한 자락을 아직 간직하고 있어요. 이불 모서리에 꿰매 볼까요?”"],
	"book":["“한번 봐. 아까 지나친 풀잎, 내가 그려 둔 거랑 똑같잖아!”","“그늘에 숨은 나물도 이제 찾을 수 있어. 오늘은 바구니가 두둑하겠지?”","“우리가 만든 도감 첫 장 기억나요? 이젠 잎사귀만 보고도 구별할 수 있어요.”"],
	"bow":["“무릎에 생채기가 났네. 마루에 앉아 봐. 내가 약 바를게.”","“아직 사냥은 안 돼도 집에서 활시위 매는 연습은 할 수 있지?”","“돌잡이 때 쥐었던 건 나무 활이었죠. 이젠 든든한 사냥 짝꿍이 될게요.”"]}

static func picked(family,i:int)->String:
	if i<0 or i>=family.children.size(): return ""
	return family.children[i].get("dol","")

static func ready(family,i:int,day:int)->bool:
	return i>=0 and i<family.children.size() and day>=family.children[i].born+FIRST_BIRTHDAY and picked(family,i)==""

static func available(family,day:int)->bool:
	for i in family.children.size():
		if ready(family,i,day):return true
	return false

static func choose(family,i:int,day:int,item:String)->bool:
	if not ready(family,i,day) or item not in ITEMS or day>family.MAX_DAY: return false
	family.children[i].dol=item
	family.children[i].dol_day=day
	return true

static func effect(item:String)->String:
	if not OPTIONS.has(item):return ""
	var entry:Array=OPTIONS[item]
	return entry[2]+"  ·  "+entry[3]

static func total(family,able:Array[int],item:String,day:int,minimum:int=FIRST_BIRTHDAY)->int:
	var n:=0
	for i in able:
		if picked(family,i)==item and day>=family.children[i].born+minimum:n+=1
	return n
