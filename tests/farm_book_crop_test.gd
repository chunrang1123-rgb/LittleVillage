extends SceneTree
## UI-level crop choice, guarded seed purchases, inventory/sale labels, skill
## progression display, and tab geometry. Does not touch any user's save.
const State = preload("res://scripts/game_state.gd")
const Book = preload("res://scripts/farm_book.gd")
const Vitals = preload("res://scripts/player_vitals.gd")
var failures := 0
var toast := ""

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var state := State.new()
	var host := Control.new()
	root.add_child(host)
	host.size = Vector2(640, 360)
	var book := Book.new()
	host.add_child(book)
	book.toast_requested.connect(func(message): toast = message)
	state.coins = 1200
	book.open_book(state, 7)
	await process_frame
	await process_frame
	var content: VBoxContainer = book.get("_content")
	check(book.get("_tab_buttons").size() == 9, "nine tabs")
	_check_tab_geometry(book)
	_check_width(book)
	var tomato := _card(content, "방울토마토")
	check(_contains(tomato, "제철 봄·여름") and _contains(tomato, "첫 수확 4일 · 이후 3일마다 · 최대 3회"), "repeat crop seasons and harvest cycle")
	check(_contains(tomato, "310원") and _contains(tomato, "420원/개") and _contains(tomato, "방울토마토달걀볶음"), "seed price, produce price and related dish")
	check(_contains(_card(content, "애호박"), "애호박국수") and _contains(_card(content, "상추"), "최대 4회"), "seasonal noodles and finite lettuce yield")
	var spring_card := _card(content, "냉이")
	check(spring_card != null, "spring crop card shown")
	check(_button(content, "구매") == null, "remote catalog cannot purchase")
	if spring_card:
		var choose := _button(spring_card, "선택")
		check(choose != null, "remote crop selection exists")
		if choose:
			choose.pressed.emit()
	check(state.selected_crop == "springbell" and state.coins == 1200, "remote crop selection doesn't charge")
	check(not toast.is_empty(), "selection emits feedback")
	var out_of_season := _card(content, "풋콩")
	check(out_of_season != null and _contains(out_of_season, "파종 불가"), "out-of-season seed clearly marked")
	book.set_seed_shop_allowed(true)
	await process_frame
	await process_frame
	_check_width(book)
	spring_card = _card(content, "냉이")
	check(_button(spring_card, "구매") == null and _spin(spring_card) == null and _contains(spring_card, "채집 전용"), "wild seed has no shop purchase controls")
	check(_card(content, "감자") != null and _card(content, "찰옥수수") != null and _card(content, "메밀") != null, "Gangwon specialty seed cards shown")
	check(_contains(spring_card, "기본 3일") and _contains(spring_card, "380원/개"), "wild crop's day and premium price shown")
	var rare_card := _card(content, "산더덕")
	check(_button(rare_card, "구매") == null and _spin(rare_card) == null and _contains(rare_card, "희귀 채집 전용"), "rare seed unavailable in shop")
	check(_contains(rare_card, "기본 5일") and _contains(rare_card, "750원/개") and _contains(rare_card, "1·4·7일"), "rare crop's day, price and seed window shown")
	var shop_card := _card(content, "당근")
	var buy := _button(shop_card, "구매")
	var amount := _spin(shop_card)
	var stock_before := state.item_count("carrot_seed")
	var seed_cost: int = int(State.CROPS["carrot"].seed_price)
	check(buy != null and amount != null and _contains(shop_card, "상점 씨앗"), "on-site purchase controls for store seed")
	check(_contains(shop_card, "기본 3일") and _contains(shop_card, "300원/개"), "basic crop price and real in-game days")
	if amount and buy:
		amount.value = 2
		buy.pressed.emit()
	check(state.item_count("carrot_seed") == stock_before + 2 and state.coins == 1200 - 2 * seed_cost, "actual UI buys exact amount")
	shop_card = _card(content, "당근")
	var stale_buy := _button(shop_card, "구매")
	book.set_seed_shop_allowed(false)
	if stale_buy:
		stale_buy.pressed.emit()
	check(state.item_count("carrot_seed") == stock_before + 2 and state.coins == 1200 - 2 * seed_cost, "stale purchase callback guarded after departure")
	state.add_item("springbell_seed", 2)
	book.open_book(state, 1)
	await process_frame
	await process_frame
	_check_width(book)
	check(_contains(content, "냉이 씨앗  ×2"), "inventory shows Korean seed label/count")
	# Food card calls real state transaction. Full stats disable consumption.
	var ration_card := _card(content, State.FOODS["rice_ball"].label)
	check(_button(ration_card, "먹기") == null and _contains(ration_card, "회복 불필요"), "food disabled when all recoverable stats are full")
	var rations := state.item_count("rice_ball")
	state.vitals.spend(25, 5)
	state.vitals.damage(5)
	book.refresh()
	await process_frame
	await process_frame
	_check_width(book)
	ration_card = _card(content, State.FOODS["rice_ball"].label)
	var eat := _button(ration_card, "먹기")
	check(eat != null, "depleted stats enable food use")
	var old_stamina: int = state.vitals.stamina
	var old_health: int = state.vitals.health
	var old_mana: int = state.vitals.mana
	if eat:
		eat.pressed.emit()
		check(state.item_count("rice_ball") == rations - 1, "eating via actual UI consumes one ration")
		check(state.vitals.stamina == mini(Vitals.MAX_STAMINA, old_stamina + int(State.FOODS["rice_ball"].stamina)), "food applies stamina gain with cap")
		check(state.vitals.health == mini(Vitals.MAX_HEALTH, old_health + int(State.FOODS["rice_ball"].health)), "food applies health gain with cap")
		check(state.vitals.mana == mini(Vitals.MAX_MANA, old_mana + int(State.FOODS["rice_ball"].mana)), "food applies mana gain with cap")
		eat.pressed.emit()
		check(state.item_count("rice_ball") == rations - 1, "detached old food button cannot double-consume")
	state.add_item("silkie_egg", 2)
	state.add_item("pheasant_egg", 1)
	book.open_book(state, 1)
	await process_frame
	await process_frame
	check(_contains(content, "가금류 생산물") and _contains(content, "오골계 알  ×2") and _contains(content, "꿩 알  ×1"), "new poultry products appear with Korean counts")
	book.open_book(state, 2)
	await process_frame
	await process_frame
	_check_width(book)
	check(_contains(content, "가금류 · 토종닭, 오리, 오골계, 꿩"), "four poultry species grouped")
	check(_card(content, "오골계") != null and _contains(_card(content, "오골계"), "입식 %d원/마리" % state.housing_price(32)), "silkie purchase cost displayed")
	check(_card(content, "꿩") != null and _contains(_card(content, "꿩"), "입식 %d원/마리" % state.housing_price(33)), "pheasant purchase cost displayed")
	check(_contains(content, "닭장") and _contains(content, "Lv.1 · 1 / %d마리" % state.housing_capacity("coop")), "one shared starter coop and capacity visible")
	check(_contains(_card(content, "토종닭"), "먹이 필요 1 · 생산 중 0 · 수확 가능 0"), "headcounts by condition")
	check(_contains(content, "방목 축사") and _contains(content, "건설 전"), "unbuilt shared facility visible")
	# A separate test farm confirms the ledger actually counts multiple heads
	# within the same building, rather than listing duplicated single pens.
	var flock := State.new()
	flock.coins = 10000
	flock.housing_buy(12)
	flock.housing_buy(15)
	flock.add_item("feed", 2)
	flock.housing_feed(12)
	book.open_book(flock, 2)
	await process_frame
	await process_frame
	_check_width(book)
	check(_contains(content, "Lv.1 · 3 / %d마리" % flock.housing_capacity("coop")), "mixed multi-animal building count")
	check(_contains(_card(content, "토종닭"), "2마리") and _contains(_card(content, "토종닭"), "먹이 필요 0 · 생산 중 2 · 수확 가능 0"), "per-head processing aggregate")
	state.add_item("springbell", 3)
	book.set_market_allowed(true)
	book.open_book(state, 5)
	await process_frame
	await process_frame
	var sale := _button(_card(content, "냉이"), "판매")
	check(sale != null, "Korean wild produce can be sold via actual market UI")
	var sale_before := state.coins
	if sale:
		sale.pressed.emit()
	check(state.item_count("springbell") == 2 and state.coins == sale_before + int(State.CROPS["springbell"].price), "market price/quantity correct")
	var egg_sale := _button(_card(content, "오골계 알"), "판매")
	check(egg_sale != null and _card(content, "꿩 알") != null, "new poultry products sellable")
	var egg_sale_before := state.coins
	if egg_sale:
		egg_sale.pressed.emit()
	check(state.item_count("silkie_egg") == 1 and state.coins == egg_sale_before + int(state.sale_prices()["silkie_egg"]), "new poultry product actual sale")
	state.progress.record("farm", 60)
	state.progress.record("explore", 120)
	book.open_book(state, 0)
	await process_frame
	await process_frame
	_check_width(book)
	check(_contains(content, "10종 가축") and _contains(content, "2 / 10"), "overview shows ten livestock species and correct starter ownership")
	check(_contains(content, "농업  Lv.3"), "farm mastery reflected")
	check(_contains(content, "기력  %d / %d" % [state.vitals.stamina, Vitals.MAX_STAMINA]), "stamina shown")
	check(_contains(content, "체력  %d / %d" % [state.vitals.health, Vitals.MAX_HEALTH]), "health shown")
	check(_contains(content, "마나  %d / %d" % [state.vitals.mana, Vitals.MAX_MANA]), "mana shown")
	check(_contains(content, "06:00 기상") and _contains(content, "02:00 자동 취침"), "daily rhythm shown")
	check(_contains(content, "탐험  Lv.4"), "explore mastery reflected")
	check(_contains(content, "광물 +1 · 기본 공격력 +2"), "explore bonuses displayed")
	check(_contains(content, "추가 수확 +1 · 준비 시간 85%"), "farm bonuses displayed")
	# The seasonal contracts are actual UI transactions, not the persistent
	# one-time orders. Use the first seasonal spec supplied by game state.
	var seasonal: Array = state.seasonal_orders()
	check(seasonal.size() == 2, "two seasonal order cards available")
	var contract: Dictionary = seasonal[0]
	for id in contract.needs:
		var missing: int = int(contract.needs[id]) - state.item_count(id)
		if missing > 0:
			state.add_item(id, missing)
	book.open_book(state, 3)
	await process_frame
	await process_frame
	_check_width(book)
	check(_contains(content, "이번 계절 주문 · 봄"), "seasonal order header")
	var contract_card := _card(content, str(contract.title))
	var fulfill := _button(contract_card, "계절 납품")
	check(fulfill != null, "seasonal order actual UI button")
	var coins_before := state.coins
	var item_before := {}
	for id in contract.needs:
		item_before[id] = state.item_count(id)
	if fulfill:
		fulfill.pressed.emit()
		check(state.seasonal_order_completed(0), "seasonal UI marks first order complete")
		check(state.coins == coins_before + int(contract.reward), "seasonal order reward credited")
		for id in contract.needs:
			check(state.item_count(id) == int(item_before[id]) - int(contract.needs[id]), "seasonal order consumes exact input")
		fulfill.pressed.emit()
		check(state.coins == coins_before + int(contract.reward), "repeat click does not award again")
	check(_contains(content, "이번 계절 완료"), "seasonal order completion shown")
	state.day += State.DAYS_PER_SEASON
	if fulfill:
		fulfill.pressed.emit()
	check(not state.seasonal_order_completed(0), "old-season button cannot claim new order")
	book.open_book(state, 3)
	await process_frame
	await process_frame
	_check_width(book)
	check(_contains(content, "이번 계절 주문 · 여름"), "seasonal orders rotate on new season")

	var garden := State.new()
	garden.day = 29
	garden.buy_seeds("zucchini",1)
	garden.select_crop("zucchini")
	garden.use_tool("seed",0)
	garden.use_tool("water",0)
	for i in range(3):
		garden.sleep_until_morning()
	book.open_book(garden, 0)
	await process_frame
	await process_frame
	_check_width(book)
	check(_contains(content,"애호박 · 수확 1/3회차") and _contains(content,"기본 2일 뒤"), "ripe crop previews next cycle")
	garden.perform_action(0)
	book.refresh()
	check(_contains(content,"애호박 · 수확 2/3회차"), "new crop cycle reflected in overview")
	garden.add_item("buckwheat",1)
	book.set_kitchen_allowed(true)
	book.open_book(garden, 8)
	await process_frame
	await process_frame
	_check_width(book)
	var noodles := _card(content,"애호박국수")
	var cook := _button(noodles,"요리하기")
	check(cook != null and _contains(noodles,"메밀 1/1"),"summer noodles show actual ingredients")
	if cook:
		cook.pressed.emit()
		check(garden.item_count("cook_zucchini_noodles") == 1 and _contains(content,"요리 발견 기록  1 / %d"%State.Kitchen.RECIPES.size()),"cook and discover seasonal recipe")
	check(_contains(content,"S 느리게") and _contains(content,"맑음·눈"),"fishing keys and habitats")
	garden.add_item("old_ginseng",1)
	book.refresh()
	var rare := _button(_card(content,"백년산삼차"),"차 우리기")
	check(rare!=null,"brew button requires the old ginseng")
	if rare:
		rare.pressed.emit()
		rare.pressed.emit()
		var accept := _button(_card(content,"백년산삼차"),"한 번 더 확인")
		check(accept!=null and garden.item_count("old_ginseng")==1,"old click signal and confirmation are free")
		book.open_book(garden, 4)
		if accept: accept.pressed.emit()
		book.open_book(garden, 8)
		rare=_button(_card(content,"백년산삼차"),"차 우리기")
		check(rare!=null and garden.item_count("old_ginseng")==1,"page switch cancels home brewing")
		if rare: rare.pressed.emit()
		accept=_button(_card(content,"백년산삼차"),"한 번 더 확인")
		if accept:
			accept.pressed.emit()
			accept.pressed.emit()
		check(garden.item_count("old_ginseng")==0 and garden.item_count("cook_ginseng_tea")==1,"confirmed home brewing consumes precisely one root")
	book.open_book(garden, 4)
	await process_frame
	await process_frame
	_check_width(book)
	check(_contains(content,"G 지도") and _contains(content,"북쪽 채집지에서 Q") and _contains(content,"아침 자동 저장") and _contains(content,"Esc 취소"),"map, squirrel, auto-save and fishing hints")

	if failures == 0:
		print("FARM BOOK CROP TEST PASS: nine tabs, guarded catalog/purchase/sale and food transactions, Korean crop labels, shared livestock facility occupancy/condition counts and poultry sales, vitals, seasonal orders, mastery and layout.")
		quit(0)
	else:
		quit(1)

func _card(content: Node, title: String) -> Node:
	for child in content.get_children():
		if child is PanelContainer and _contains(child, title):
			return child
	return null

func _contains(node: Node, value: String) -> bool:
	if node == null:
		return false
	if (node is Label or node is Button) and node.text.contains(value):
		return true
	for child in node.get_children():
		if _contains(child, value):
			return true
	return false

func _button(node: Node, caption: String) -> Button:
	if node == null:
		return null
	if node is Button and node.text == caption and not node.disabled:
		return node
	for child in node.get_children():
		var button := _button(child, caption)
		if button:
			return button
	return null

func _spin(node: Node) -> SpinBox:
	if node == null:
		return null
	if node is SpinBox:
		return node
	for child in node.get_children():
		var spin := _spin(child)
		if spin:
			return spin
	return null

func _check_tab_geometry(book: Control) -> void:
	var tabs: Array = book.get("_tab_buttons")
	var left: float = tabs[0].position.x
	var right: float = tabs[-1].position.x + tabs[-1].size.x
	check(right - left <= 573, "all nine tabs fit horizontally: %.1f" % (right - left))

func _check_width(book: Control) -> void:
	var content: VBoxContainer = book.get("_content")
	var scroll: ScrollContainer = book.get("_scroll")
	check(content.size.x <= scroll.size.x + 1.0, "page %d fits: %.1f / %.1f" % [book.get("_page"), content.size.x, scroll.size.x])
	_check_labels(book)

func _check_labels(node: Node) -> void:
	if node is Label and node.visible and not node.text.is_empty() and node.autowrap_mode == TextServer.AUTOWRAP_OFF and not node.clip_text:
		var font: Font = node.get_theme_font("font")
		var size: int = node.get_theme_font_size("font_size")
		check(font.get_string_size(node.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= node.size.x + 2.0, "label fits: " + node.text)
	for child in node.get_children():
		_check_labels(child)

func check(condition: bool, detail: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", detail)
