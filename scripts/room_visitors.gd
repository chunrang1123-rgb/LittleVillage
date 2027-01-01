extends RefCounted
## A guest faces the approach. Hands move independently of the fixed,
## path-tested footpoint so the bubble and contact area stay in sync.
const Art=preload("res://scripts/minhwa_art.gd")
const Decor=preload("res://scripts/interior_decor.gd")
const Ink:=Color("422b28")
const Paper:=Color("fff6dc")
const Red:=Color("cc4638")
const Green:=Color("3f8150")
const Amber:=Color("eba657")
enum { FORM, MAIL, SEEDLING, TORCH, UMBRELLA, NUMBER, BOX, CUP, BASKET, HAMMER, LEAF }
const PROPS:=[FORM,MAIL,SEEDLING,TORCH,UMBRELLA,NUMBER,BOX,CUP,CUP,CUP,BASKET,CUP,BASKET,HAMMER,BOX,SEEDLING,LEAF,FORM,NUMBER,CUP]

static func draw(c,index:int,face:int,guest:Vector2,p:Vector2)->void:
	var t:=Decor._time(c)+index*.77
	var left:=p.x<guest.x if absf(p.x-guest.x)>15 else guest.x>320
	var pulse:=smoothstep(.4,.9,sin(t*1.65))
	var h:=52+roundi(sin(t*2.3))
	c.draw_set_transform(guest,0,Vector2(1,.23))
	c.draw_circle(Vector2.ZERO,16,Color("442d3052"))
	c.draw_set_transform(Vector2.ZERO)
	Art.sprite(c,"neighbors",face,Rect2(guest.x-21,guest.y-h,42,h),Color.WHITE,true,left)
	var pos:=guest+Vector2(-11 if left else 11,-16)
	var prop:int=PROPS[index]
	pos.y-=roundi(pulse*(12 if prop==CUP else 3))
	c.draw_set_transform(pos,0,Vector2(-1 if left else 1,1))
	match prop:
		FORM,NUMBER,MAIL:
			var w:=7 if prop==NUMBER else 13
			var base:=Red if prop==MAIL else Color("426678")
			Decor._rect(c,-5,-10,w+2,12,base)
			Decor._rect(c,-4,-9,w,10,Paper)
			Decor._rect(c,-3,-7,w-2,1,base)
			Decor._rect(c,-3,-4,w-4,1,base)
			Decor._rect(c,-3,-2,3,1,Red)
		CUP:
			Decor._rect(c,2,-4,7,6,Ink)
			Decor._rect(c,3,-3,5,4,Paper)
			Decor._rect(c,-5,-6,11,10,Ink)
			Decor._rect(c,-4,-5,9,8,Paper)
			Decor._rect(c,-3,-5,7,2,Color("915039"))
			Decor._rect(c,-4,0,9,2,Green)
			Decor._steam(c,1,-7)
		SEEDLING,LEAF:
			Decor._rect(c,1,-12,2,12,Green)
			c.draw_circle(Vector2(-1,-11),4,Green)
			c.draw_circle(Vector2(5,-14),4,Color("8dad36"))
			Decor._rect(c,2,-14,3,2,Color("e1e675"))
			if prop==SEEDLING:
				Decor._rect(c,-4,-6,11,10,Ink)
				Decor._rect(c,-3,-5,9,8,Color("b45135"))
				Decor._rect(c,-5,-5,13,3,Amber)
		BOX,BASKET:
			if prop==BASKET:
				c.draw_arc(Vector2(0,-3),7,PI,TAU,8,Ink,2)
				for k in 3:c.draw_circle(Vector2(-5+k*5,-4-k%2*2),3,[Green,Red,Amber][k])
			Decor._rect(c,-10,-5,22,12,Ink)
			Decor._rect(c,-9,-4,20,10,Amber if prop==BASKET else Paper)
			Decor._rect(c,-9,-3,20,3,Red)
			if prop==BOX:Decor._rect(c,-1,-4,4,10,Red)
			else:
				for i in 5:Decor._rect(c,-8+i*4,1,2,4,Ink)
		UMBRELLA:
			Decor._rect(c,3,-9,2,27,Ink)
			Decor._rect(c,1,-6,6,21,Color("273344"))
			Decor._rect(c,1,6,6,3,Red)
			c.draw_arc(Vector2(1,-8),3,PI,TAU,8,Ink,2)
		HAMMER,TORCH:
			Decor._rect(c,0,-9,4,15,Ink)
			Decor._rect(c,1,-9,2,14,Amber)
			Decor._rect(c,-4,-13,13,7,Ink)
			Decor._rect(c,-3,-12,11,4,Color("a3bacc") if prop==HAMMER else Red)
			if prop==TORCH:Decor._rect(c,-2,-14,9,3,Color("ffda60"))
	c.draw_set_transform(Vector2.ZERO)
