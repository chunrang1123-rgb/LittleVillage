extends "res://tools/record_hills.gd"
## Real controls at both worktables. Calendar and travel shortened.
func run()->void:
	seed(3713)
	setup()
	farm.start_farm()
	farm.companion.adopt("dog")
	date(DAY,690)
	world._refresh_land()
	world.toolbelt_view.show()
	verify(area.open_region(farm,"village"),"솔내마을 방문")
	area.lens=LENS
	await indoors(1)
	verify(farm.item_count("buckwheat_seed")==1,"맷돌과 체를 거친 뒤 메밀 씨앗 받기")
	to_time(16)
	await indoors(3)
	verify(farm.hills.count_at(2)==2,"두 체험을 끝까지 마치고 도장 받기")
	await finish()
