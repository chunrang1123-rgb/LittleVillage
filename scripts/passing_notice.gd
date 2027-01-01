extends RefCounted
## No modal, reward or input focus. A runner can finish reading beyond the sign.
const Yard=preload("res://scripts/courtyard_life.gd")
const D=preload("res://scripts/district.gd")
const HOLD:=2.4
var board:=-1
var pot:=-1
var left:=0.0

func clear()->void:
	board=-1
	pot=-1
	left=0.0

func step(p:Vector2,delta:float)->void:
	var nearby:=Yard.near_board(p)
	var fire:=Yard.near_hearth(p)
	if nearby>=0 or fire>=0:
		board=nearby
		pot=fire
		left=HOLD
	elif left>0:
		left=maxf(0,left-delta)
		if left==0:clear()

func lines(farm)->Array:
	if board>=0:
		var info:Dictionary=farm.civic.status(farm,board)
		var heading:String=D.OFFICES[board]+" 게시판     ·     "+info.hours
		var story:String
		match board:
			0:
				var days:=5-int(farm.day%5)
				story="오늘은 오일장입니다. 중앙시장으로 오세요!" if days==5 else "다음 오일장까지 %d일 남았어요. 이번 장도 중앙시장에서 열려요."%days
			1:story="보리주먹밥 소포가 왔어요. 이번 주 몫은 창구나 집배원에게 받으세요." if info.enabled else info.line2
			2:story=info.line2 if info.enabled else "공동 구매  ·  "+info.line2
			3:story=info.line1+"  "+info.line2 if info.enabled else info.line2
			4:story="오늘 순찰은 밭에서 시작합니다. 멧돼지 발자국을 함께 살펴요." if info.enabled else info.line2
			5:story=("야간 진료 중  ·  " if info.title=="야간 진료" else "외래 진료 중  ·  ")+("상처와 몸살은 접수 창구로 와 주세요." if not info.enabled else info.line2)
		return [heading,story]
	if pot>=0:
		var place:String=["기와집","고갯마루 초가집","돌담찌개","장독대 옆집"][pot]
		var line:String=["떡시루에서 김이 새요. 방 안에선 할머니가 떡살을 찍고 계세요.",
			["쑥을 데치는 향이 담장을 넘어와요.","옥수수가 다 익었나 봐요. 단내가 나요.","햇감자를 찌는 중이에요. 포슬포슬하게 잘 익었겠어요.","팥죽이 눋지 않게 주걱으로 천천히 저어요."][farm._season_index()],
			"마당에서 육수를 우려요. 반찬은 안쪽에서 더 덜어 드세요.",
			"가마솥에서 콩 삶는 냄새가 나요. 장독 뚜껑도 볕에 말려 두었네요."][pot]
		if not Yard.lit(farm.minute_of_day):
			line="불을 끈 아궁이 옆에 다음 끼니에 쓸 장작이 쌓여 있어요."
		return [place+"    ·    마당 아궁이",line]
	return []
