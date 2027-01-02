extends SceneTree
const Art=preload("res://scripts/dure_art.gd")

class Project:
	var stages:=[0,0,0,0]
	func level(i:int)->int:return stages[i]

class Farm:
	var dure:=Project.new()
	var day:=1
	var minute_of_day:=700
	func _season_index()->int:return 0

class Brush:
	var _farm:=Farm.new()
	var reduced:=false
	var _clock:=0.9
	var calls:=[]
	func draw_texture_rect(tex:Texture2D,r:Rect2,_tile:bool,tint:=Color.WHITE)->void:
		calls.append([r,tint,tex.get_instance_id()])
	func draw_rect(r:Rect2,col:Color)->void:calls.append([r,col])
	func draw_circle(p:Vector2,r:float,col:Color)->void:
		calls.append([Rect2(p-Vector2.ONE*r,Vector2.ONE*2*r),col])

func _initialize()->void:
	var b:=Brush.new()
	Art.square(b,Rect2())
	assert(b.calls.is_empty())
	Art.square(b,Art.Spring.BOUNDS)
	assert(b.calls.size()==1)
	b._farm.dure.stages.fill(3)
	b.calls.clear()
	Art.square(b,Art.Spring.BOUNDS)
	var first:=b.calls.duplicate()
	assert(first.size()>4)
	b.calls.clear()
	b._clock+=2
	Art.square(b,Art.Spring.BOUNDS)
	assert(first!=b.calls)
	b.reduced=true
	b.calls.clear()
	Art.square(b,Art.Spring.BOUNDS)
	first=b.calls.duplicate()
	b._clock+=2
	b.calls.clear()
	Art.square(b,Art.Spring.BOUNDS)
	assert(first==b.calls)
	var frame:=Rect2(-46,-68,92,68)
	for season in 4:
		for night in [false,true]:
			for site in 4:
				var seen:=[]
				for stage in 4:
					b.calls.clear()
					Art.icon(b,Vector2.ZERO,site,stage,season,b._clock,night)
					assert(not b.calls.is_empty() and not seen.has(b.calls))
					for call in b.calls:assert(frame.encloses(call[0]))
					seen.append(b.calls.duplicate())
	print("PASS dure art: plaza visibility, reduced motion, stage and icon bounds")
	quit()
