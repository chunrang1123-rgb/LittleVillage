extends RefCounted
## One row represents a batch. Only the final score is handed to the farm.
## The aim/timing never reads the global RNG, clock or persistent state.
const KEYS:=[KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN]
var mode:=""
var elapsed:=0.0
var index:=0
var score:=0
var hold:=""
var pour:=0.0
var feedback:=0.0
var mark:=0
var start_dir:=0
var previous:=0

func begin(work:String,variation:int)->void:
	mode=work
	elapsed=0
	index=0
	score=0
	hold=""
	pour=0
	mark=0
	feedback=0
	start_dir=posmod(variation,4)

func stop()->void:
	mode=""
	hold=""

func steps()->int:
	return 3 if mode=="water" else 4

func done()->bool:
	return index>=steps()

func advance(delta:float)->void:
	elapsed+=delta
	feedback=maxf(0,feedback-delta)
	if hold!="":pour=minf(1.15,pour+delta)

func hole(i:int)->float:
	return 156.+164*i if mode=="water" else 128.+128*i

func cursor()->float:
	# A missed pass costs no seed. Let it circle back for a slower player.
	return 128.+128.*(fposmod(elapsed,4.1)-.7)/.9

func target()->int:
	return posmod(start_dir+[0,3,1,2][mini(index,3)],4)

func hit(grade:int)->void:
	mark=grade
	previous=index
	score+=grade*(3 if mode=="water" else 4)
	index+=1
	feedback=.46

func press(source:String)->void:
	if done():return
	if mode=="sow":
		var error:=absf(cursor()-hole(index))
		hit(2 if error<=24 else 1 if error<=49 else 0)
	elif mode=="water" and hold=="":
		hold=source
		pour=0

func release(source:String)->void:
	if mode!="water" or hold=="" or hold!=source or done():return
	hold=""
	var error:=absf(pour-.70)
	hit(2 if error<=.15 else 1 if error<=.31 else 0)
	pour=0

func pick(dir:int)->void:
	if mode=="harvest" and not done() and dir in [0,1,2,3]:
		hit(2 if dir==target() else 0)
