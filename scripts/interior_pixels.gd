extends RefCounted
## Native pixel units, inclusive endpoints for segments. Draw into a sprite
## once, then use the nearest-neighbour canvas even on the overview floor.
var im:Image
var rng:=RandomNumberGenerator.new()
const DARK:=0x38272b
const INK:=0x4b3330
const GOLD:=0xd99a46
const BRASS:=0xffda8d
const PEARL:=0xffefd1

func new_image(w:int,h:int,key:int)->void:
	im=Image.create(w,h,false,Image.FORMAT_RGBA8)
	rng.seed=key

func col(t:int,a:int=255)->Color:return Color.hex((t<<8)|a)

func r(x:int,y:int,w:int,h:int,t:int,a:int=255)->void:
	if w>0 and h>0:im.fill_rect(Rect2i(x,y,w,h),col(t,a))

func panel(x:int,y:int,w:int,h:int,edge:int,t:int)->void:
	r(x,y,w,h,edge)
	r(x+1,y+1,w-2,h-2,t)

func bevel(x:int,y:int,w:int,h:int,t:int)->void:
	r(x+2,y,w-4,h,t)
	r(x,y+2,w,h-4,t)
	r(x+1,y+1,w-2,h-2,t)

func line(x:int,y:int,u:int,v:int,t:int,k:int=1)->void:
	var d:=maxi(absi(x-u),absi(y-v))
	if d==0:r(x,y,k,k,t);return
	for j in range(d+1):
		r(x+roundi(float((u-x)*j)/d),y+roundi(float((v-y)*j)/d),k,k,t)

func oval(cx:int,cy:int,rx:int,ry:int,t:int,a:int=255)->void:
	for y in range(-ry,ry+1):
		var dx:=roundi(rx*sqrt(maxf(0.0,1.0-pow(float(y)/(ry+0.28),2))))
		r(cx-dx,cy+y,dx*2+1,1,t,a)

func flower(x:int,y:int,t:int)->void:
	r(x-2,y-1,5,3,t)
	r(x-1,y-2,3,5,t)
	r(x,y,1,1,GOLD)

func jar(x:int,y:int,h:int,f:int=0xe4dcc7,s:int=0xaa9382)->void:
	var w:=maxi(3,roundi(h*.36))
	oval(x,y-w,w+1,w,DARK)
	r(x-w/2-1,y-h,w+3,h-w,DARK)
	oval(x,y-w-1,w,w,s)
	r(x-w/2,y-h+1,w+1,h-w-1,s)
	r(x-w/2,y-h+1,w,1,f)
	oval(x-1,y-w-2,w-1,w-1,f)
	r(x-2,y-w-3,1,2,0xfffaed)
	r(x-w+2,y-1,w*2-3,1,s)
