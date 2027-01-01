extends RefCounted
## One reusable jar per physical place. Row numbers persist when a jar is
## emptied, so finding last year's batch never depends on sort order.
const START_COUNT := 4
const MAX_COUNT := 1000
const UNIT_PRICE := 240
const EMPTY := 0
const MEJU := 1
const BRINE := 2
const AGING := 3
const BOTH := 0
const SOY := 1
const PASTE := 2
const NAMES := ["빈 독", "", "된장", "간장", "고추장", "당근주"]
const DAY_YEAR := 112

var slots: Array = []

static func _blank() -> Dictionary:
	return {"k":0, "stage":EMPTY, "start":0, "last":0, "care":0}

func _init() -> void:
	for i in START_COUNT:
		slots.append(_blank())

func _valid(i:int) -> bool:
	return i >= 0 and i < slots.size()

func label(i:int) -> String:
	if not _valid(i):return ""
	match slots[i].stage:
		MEJU:return "메주"
		BRINE:return "장물"
	return NAMES[slots[i].k]

func age(f, i:int) -> int:
	if not _valid(i) or slots[i].stage == EMPTY:return 0
	return maxi(0, f.day - slots[i].start)

func target(i:int) -> int:
	if not _valid(i):return 0
	match slots[i].stage:
		MEJU:return 14
		BRINE:return 28
		AGING:return 2 * DAY_YEAR if slots[i].k == 5 else DAY_YEAR
	return 0

func ready(f, i:int) -> bool:
	return _valid(i) and slots[i].stage != EMPTY and age(f, i) >= target(i)

func quote(f, i:int) -> int:
	if not ready(f, i) or slots[i].stage != AGING:return 0
	var k:int = slots[i].k
	var h = f.heirloom
	var t := clampf(float(age(f,i) - h.FIRST[k]) / (h.PEAK[k] - h.FIRST[k]), 0, 1)
	return roundi(lerpf(h.PRICE[k], h.FINE[k], t) * (1.0 + slots[i].care * 0.025))

func empty_count() -> int:
	var n := 0
	for jar in slots:
		if jar.stage == EMPTY:n += 1
	return n

func price(n:int) -> int:
	return UNIT_PRICE * n if n > 0 and n <= MAX_COUNT else 0

func expand(f, n:int) -> String:
	if n < 1 or n > MAX_COUNT - slots.size():
		return "장독은 모두 %d독까지 둘 수 있어요." % MAX_COUNT
	var fee := price(n)
	if f.coins < fee:return "옹기 %d독에 %d원이 필요해요." % [n, fee]
	f.coins -= fee
	for j in n:slots.append(_blank())
	return "마을 옹기집에서 %d독이 왔어요. 모두 %d독이에요." % [n, slots.size()]

# Partial fulfilment would silently spend ingredients on the wrong jars.
# Walk forward once, wrapping at the end, then commit the whole request.
func _empties(index:int, n:int) -> Array:
	var found := []
	for offset in slots.size():
		var i := (index + offset) % slots.size()
		if slots[i].stage == EMPTY:
			found.append(i)
			if found.size() == n:break
	return found

func fill(f, index:int, k:int, n:int=1) -> String:
	if not _valid(index) or slots[index].stage != EMPTY:return "먼저 빈 독을 골라 주세요."
	if k not in [2,4,5]:return "간장은 메주를 담갔다가 장을 가를 때 얻어요."
	if n < 1 or n > slots.size():return "담글 수량을 확인해 주세요."
	var chosen := _empties(index, n)
	if chosen.size() != n:return "빈 독이 %d개 부족해요." % (n - chosen.size())
	var h = f.heirloom
	var fee:int = h.COST[k] * n
	var need:int = h.NEED[k] * n
	if f.coins < fee:return "재료비 %d원이 필요해요." % fee
	if not f.vitals.can_spend(5*n):return "%d독을 담그기 전에 기력을 %d까지 채워 주세요." % [n, 5*n]
	if not f.remove_item(h.INGREDIENTS[k], need):
		return "가방에 %s %d개가 필요해요." % [h.LABELS[k], need]
	f.coins -= fee
	f.vitals.spend(5*n)
	for i in chosen:
		slots[i] = {"k":k, "stage":MEJU if k == 2 else AGING, "start":f.day, "last":f.day, "care":0}
	if k == 2:return "메주 %d독을 띄웠어요. 14일 뒤 소금물에 담가요." % n
	return "%s %d독을 담갔어요. %d년 뒤 꺼낼 수 있어요." % [label(index), n, target(index)/DAY_YEAR]

func matched(f, i:int) -> Array:
	var result := []
	if not ready(f, i):return result
	var selected:Dictionary = slots[i]
	for offset in slots.size():
		var j := (i + offset) % slots.size()
		if slots[j].k == selected.k and slots[j].stage == selected.stage and ready(f,j):
			result.append(j)
	return result

func potentials(f, i:int, n:int) -> int:
	if n < 1 or not _valid(i) or slots[i].stage != AGING:return 0
	var group := matched(f, i)
	if group.size() < n:return 0
	var total := 0
	for j in n:total += quote(f, group[j])
	return total

func work(f, index:int, mode:int=0, n:int=1) -> String:
	if not _valid(index) or slots[index].stage == EMPTY:return "재료를 담을 빈 독이에요."
	if mode not in [BOTH,SOY,PASTE] or n <= 0 or n > slots.size():return "작업과 수량을 확인해 주세요."
	if not ready(f, index):return "아직 %d일 더 기다려야 해요." % (target(index) - age(f,index))
	var group := matched(f, index)
	if group.size() < n:return "지금 같은 작업을 할 수 있는 독은 %d개예요." % group.size()
	var chosen := group.slice(0, n)
	match slots[index].stage:
		MEJU:
			for i in chosen:
				slots[i].stage = BRINE
				slots[i].start = f.day
			return "메주 %d독에 소금물을 부었어요. 28일 뒤 장을 갈라요." % n
		BRINE:
			var extra := _empties(index, n) if mode == BOTH else []
			if mode == BOTH and extra.size() < n:
				return "둘 다 묵히려면 빈 독이 %d개 더 필요해요." % (n - extra.size())
			for j in n:
				var jar:Dictionary = slots[chosen[j]]
				jar.k = 3 if mode == SOY else 2
				jar.stage = AGING
				jar.start = f.day
				if mode == BOTH:
					var second := jar.duplicate()
					second.k = 3
					slots[extra[j]] = second
			if mode == BOTH:return "된장과 간장을 %d독씩 갈랐어요." % n
			return "%s %d독을 남기고 %s은 이웃과 나눴어요." % [label(index), n, "된장" if mode == SOY else "간장"]
		AGING:
			var total := 0
			var longest := 0
			var k:int = slots[index].k
			for i in chosen:
				total += quote(f,i)
				longest = maxi(longest, age(f,i))
			if not f.heirloom.deposit(k, n, total, longest):return "곳간을 먼저 비워 주세요."
			for i in chosen:slots[i] = _blank()
			f.train_class("farm", 4*n)
			return "%s %d독을 곳간에 들였어요. 출하가 %d원" % [NAMES[k], n, total]
	return ""

func tend(f, index:int) -> String:
	if not _valid(index) or slots[index].stage == EMPTY:return "아직 빈 독이에요."
	var jar:Dictionary = slots[index]
	if (int(jar.last)-1)/28 == (int(f.day)-1)/28:return "이번 철에는 이미 손봤어요."
	if jar.care >= 12:return "열두 철의 정성이 가득 찼어요."
	if not f.vitals.spend(3):return "기력을 3 이상 채워 주세요."
	jar.last = f.day
	jar.care += 1
	f.train_class("farm", 1)
	return "%d번 독을 닦았어요. 정성 보너스 %.1f%%" % [index+1, jar.care*2.5]

# Only occupied jar rows need space in the save.
func snapshot() -> Dictionary:
	var rows := []
	for i in slots.size():
		var j:Dictionary = slots[i]
		if j.stage != EMPTY:rows.append([i, j.k, j.stage, j.start, j.last, j.care])
	if slots.size() == START_COUNT and rows.is_empty():return {}
	return {"size":slots.size(), "rows":rows}

static func _integer(value:Variant, hi:int) -> bool:
	return (value is int or value is float) and is_finite(value) and value >= 0 and value <= hi and value == floorf(value)

func restore(data:Variant, day:int) -> bool:
	if not data is Dictionary:return false
	var count := START_COUNT
	if not data.is_empty():
		if data.size() != 2 or not _integer(data.get("size"),MAX_COUNT) or not data.get("rows") is Array:return false
		count = int(data["size"])
		if count < START_COUNT or data.rows.size() > count:return false
	var next := []
	for i in count:next.append(_blank())
	for row in data.get("rows",[]):
		if not row is Array or row.size() != 6:return false
		for j in 6:
			if not _integer(row[j], [count-1,5,AGING,day,day,12][j]):return false
		var i := int(row[0])
		var k := int(row[1])
		var stage := int(row[2])
		var start := int(row[3])
		var last := int(row[4])
		var care := int(row[5])
		if next[i].stage != EMPTY or k < 2 or stage == EMPTY or start == 0 or last == 0:return false
		if stage != AGING and k != 2:return false
		if stage == BRINE and start < 15:return false
		if stage == AGING and k <= 3 and start < 43:return false
		# Meju and brine pass their care along to both new jars. A previous
		# stage may have been tended before the current start day.
		if care > (last-1)/28 or (care == 0 and last > start):return false
		if stage == MEJU or k >= 4:
			if last < start or care > (last-1)/28 - (start-1)/28:return false
		next[i] = {"k":k, "stage":stage, "start":start, "last":last, "care":care}
	slots = next
	return true

# The caller has already validated a 0.3.8 save. Old rows 2–5 become jars
# 1–4 in the same order, even if just one side of the split remains.
func migrate(old) -> bool:
	var next := []
	for k in range(2,6):
		if not old.start[k]:
			next.append(_blank())
			continue
		var stage := AGING
		if k == 2 and not old.split:
			stage = BRINE if old.brine else MEJU
		next.append({"k":k, "stage":stage, "start":int(old.start[k]), "last":int(old.last[k]), "care":int(old.care[k])})
	slots = next
	return true
