extends RefCounted
## 샘물마당 두레. Only four construction histories and their latest seasonal
## top-ups survive. No wall clock, absence penalty, forced daily task or coin mint.
const Fish=preload("res://scripts/stream_fishing.gd")
const Titles:=["들녘 씨앗장","산골 장작쉼터","개울 생태수조","돌담 등불"]
const Names:=["만식","순덕","마을 선생님","태경"]
const Faces:=["farmer","grandma","teacher","smith"]
const Bonus:=["작물 손길 +2점","야외 휴식 기력 +1","챔질 여유 +0.1초","채광 기력 소모 −1"]
const Needs:=[
	["carrot","egg","potato","lettuce","tomato","cucumber","milk","onion","pepper","corn","buckwheat","frostleaf","honeybean","zucchini","ember_pumpkin","duck_egg"],
	["wood","shiitake","springbell","moonroot","sapling"],
	["fish_minnow","fish_pale_chub","fish_crucian","fish_dark_chub","fish_carp","fish_gudgeon","fish_shiner","fish_mountain_trout","fish_mandarin","fish_catfish"],
	["copper","iron","quartz"]]
const Local:={"milk":"우유","egg":"달걀","duck_egg":"오리알","wood":"목재","shiitake":"표고버섯","sapling":"묘목","copper":"구리","iron":"철","quartz":"석영"}
const Invitations:=[
	["올해 첫 씨앗장을 짜고 있어요. 같이 일하는 분들 새참을 부탁해요.","서랍을 달았어요. 오늘은 씨앗 봉투에 이름을 적는 날이에요.","이제 처마만 얹으면 빗물에 씨앗이 젖을 일도 없겠죠?"],
	["장에서 돌아오는 길, 잠깐 쉬어 갈 자리가 있었으면 해.","장작이 비를 맞지 않게 뒤쪽부터 막으려는 참이야.","한숨 돌릴 평상까지 놓으면 지게를 내려놓기 좋겠지?"],
	["개울에서 만난 물고기 한 마리, 아이들에게도 소개해 주실래요?","수조에 자갈을 깔았어요. 어떤 물고기가 사이에 숨을까요?","작은 물풀도 심었어요. 마지막으로 한 마리 더 맡아 볼게요."],
	["샘가 돌담이 밤엔 잘 안 보이죠? 등 하나 달아 보려 해요.","받침돌은 얼추 맞췄어요. 이제 등을 매달 차례예요.","손잡이를 달고 덮개를 씌우면 바람이 불어도 환할 거예요."]]
const Memories:=[
	["%s 덕에 새참상이 찼어요. 막내가 씨앗 봉투에 그림도 그렸죠.","%s 나눠 먹고 씨앗 봉투를 서랍에 넣었어요. 키 작은 아이들 건 맨 밑 칸에요.","%s 덕에 힘을 내서 씨앗을 나눴어요. 벌써 싹이 났다는 집도 있어요."],
	["%s 들고 오던 날 기억나지? 그날 우체부가 장작 나르는 걸 도와줬어.","%s 보태던 날 뒤쪽을 막았어. 솔잎이 덜 들어오더라.","%s 보탠 날, 산에서 내려온 어르신이 여기서 한참 쉬다 가셨어."],
	["%s 보러 온 아이들이 집에 갈 생각을 안 하네요.","%s 숨으라고 물풀을 더 심었어요. 아이들이 이름도 붙였대요.","%s 그림이 벌써 교실 한쪽 벽을 다 채웠어요."],
	["%s 보태 주신 날 다 같이 받침돌을 맞췄어요.","%s 받아서 등을 달았어요. 바람막이만 씌우면 불을 켤 수 있어요.","%s 덕분에 저녁 장을 보고도 계단이 훤히 보여요."]]
const Seasons:=[
	["모판 나르는 분들과 봄 새참을 나눠요.","그늘에서 씨앗을 말려요. 참을 나눠 드실래요?","햇곡식 종자를 갈무리하는 날이에요.","따뜻한 방에서 묵은 씨앗을 골라요."],
	["겨우내 비워진 장작칸을 함께 채울까?","장마 전에 쉼터를 손볼 참이야.","낙엽을 쓸고 긴 겨울을 준비해야지.","눈을 털고 들어와. 장작불 옆에 자리가 있어."],
	["새 학기 한살이 관찰을 시작했어요.","방학을 맞아 개울 생태 교실을 열어요.","물고기 도감을 완성할 계절이에요.","개울이 얼었어요. 수조 앞이 아이들 놀이터네요."],
	["해빙기에 흔들린 등잔을 바로잡아요.","장맛비가 스미지 않게 덮개를 고쳐요.","장날이 끝나면 돌담을 따라 등불을 걸어요.","눈 덮인 귀갓길에 불빛을 보태요."]]
# Planting material is keyed to the collection season, not the season left
# behind. Waiting across a boundary never gives a seed that can't be planted.
const Gifts:=[
	[["lettuce_seed","상추 씨앗"],["cucumber_seed","오이 씨앗"],["buckwheat_seed","메밀 씨앗"],["frostleaf_seed","겨울배추 씨앗"]],
	[["rice_ball","보리주먹밥"],["feed","사료"],["compost","퇴비"],["rice_ball","보리주먹밥"]],
	[["feed","사료"],["rice_ball","보리주먹밥"],["feed","사료"],["rice_ball","보리주먹밥"]],
	[["compost","퇴비"],["feed","사료"],["rice_ball","보리주먹밥"],["compost","퇴비"]]]
var _records:=[[],[],[],[]]
var _pending:=-1

func level(i:int)->int:
	return mini(3,_records[i].size()) if i>=0 and i<4 else 0

func built(i:int)->bool:
	return level(i)==3

func pending()->int:
	return _pending

func last(i:int)->int:
	return int(_records[i].back()[0]) if level(i)>0 else 0

func latest()->int:
	var k:=-1
	for i in 4:
		if last(i)>last(k):k=i
	return k

func ready(day:int)->bool:
	return _pending>=0 and day>last(_pending)

static func season(day:int)->int:
	return (day-1)/28

static func label(f,id:String)->String:
	if id in f.CROPS:return f.CROPS[id].label
	if id in Fish.FISH:return Fish.FISH[id].label
	return Local.get(id,"")

func memory(f,i:int)->String:
	if level(i)==0:return ""
	var what:=label(f,_records[i].back()[1])
	return Memories[i][level(i)-1]%what

func info(f,i:int,town:bool)->Dictionary:
	var stage:=level(i)
	var cycle:=season(f.day)
	var options:=[]
	for id in Needs[i]:
		options.append({"id":id,"label":label(f,id),"count":f.item_count(id)})
	var story:String=Seasons[i][cycle%4] if built(i) else Invitations[i][stage]
	var phase:String=["첫 손길","터 잡기","마무리","완성"][stage]
	var action:="give" if town else "visit"
	var reason:="" if town else "솔내마을에서 M → J로 샘물마당에 가세요."
	var gift:=""
	if built(i) and season(last(i))==cycle:
		action="done"
		reason="다음 계절에 다시 보태도 좋아요."
		story=memory(f,i)
	if _pending==i:
		story=memory(f,i)
		if not ready(f.day):
			action="wait"
			reason="내일 아침부터 농장에서 답례를 받을 수 있어요."
		else:
			action="wait" if town else "claim"
			reason="농장에서 End로 답례를 받아 주세요." if town else ""
			gift=Gifts[i][cycle%4][1]
	elif _pending>=0 and action!="done":
		action="wait"
		reason=Titles[_pending]+(" 답례가 농장에 왔어요." if ready(f.day) else "에 보탰어요. 내일 또 만나요.")
	if f.day>=f.MAX_DAY and action=="give":
		action="done"
		reason="오늘은 새 나눔을 맡길 수 없어요."
	return {"title":Titles[i],"who":Names[i],"face":Faces[i],"phase":phase,"story":story,"action":action,
		"reason":reason,"options":options,"gift":gift,"bonus":Bonus[i],
		"memory":label(f,_records[i].back()[1]) if stage else ""}

func act(f,i:int,id:String,town:bool)->String:
	if i<0 or i>=4 or f.dure!=self or not f.frontier:return "두레 자리를 다시 확인해 주세요."
	var row:=info(f,i,town)
	if row.action=="claim" and id=="":
		var gift:Array=Gifts[i][season(f.day)%4]
		if not f.add_item(gift[0],1):return "가방에 자리를 비워 주세요. 답례는 보관할게요."
		_pending=-1
		return "%s의 답례 · %s 1개"%[Names[i],gift[1]]
	if row.action!="give":return row.reason
	if id not in Needs[i] or not f.remove_item(id,1):return "보탤 물건이 가방에 없어요."
	var repeat:=built(i)
	if _records[i].size()==4:_records[i].pop_back()
	_records[i].append([f.day,id])
	_pending=i
	f.neighborhood.neighbor(f.day)
	if not repeat and built(i):return "%s 완성 · %s"%[Titles[i],Bonus[i]]
	return "%s 한 개를 보탰어요. 내일 농장에 답례가 와요."%label(f,id)

func snapshot()->Dictionary:
	if latest()<0:return {}
	return {"records":_records.duplicate(true),"pending":_pending}

static func _whole(value:Variant,lo:int,hi:int)->bool:
	return (value is int or value is float) and is_finite(value) and value>=lo and value<=hi and floorf(value)==value

func restore(data:Variant,day:int)->bool:
	if not data is Dictionary or data.size()!=2 or not _whole(data.get("pending"),-1,3):return false
	var rows=data.get("records")
	if not rows is Array or rows.size()!=4:return false
	var seen:={}
	var newest:=-1
	var stamp:=0
	var clean:=[[],[],[],[]]
	for i in 4:
		if not rows[i] is Array or rows[i].size()>4:return false
		var previous:=0
		for r in rows[i]:
			if not r is Array or r.size()!=2 or not _whole(r[0],previous+1,day) or not r[1] is String or r[1] not in Needs[i]:return false
			var d:=int(r[0])
			if seen.has(d) or (clean[i].size()==3 and season(d)<=season(previous)):return false
			seen[d]=true
			if d>stamp:
				newest=i
				stamp=d
			previous=d
			clean[i].append([d,r[1]])
	if newest<0 or int(data.pending) not in [-1,newest] or (stamp==day and data.pending==-1):return false
	_records=clean
	_pending=int(data.pending)
	return true
