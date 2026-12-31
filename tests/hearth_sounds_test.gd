extends SceneTree
const Sounds := preload("res://scripts/hearth_sounds.gd")
var checks := 0
var failures := 0

func check(ok: bool, detail: String) -> void:
	checks+=1
	if not ok:
		printerr("FAIL ",detail)
		failures+=1

func _initialize() -> void:
	check(Sounds.sound("missing")==null and Sounds._bank.is_empty(),"unknown cue ignored")
	var marks := {}
	for id in ["fire","chop","boil","serve"]:
		var clip := Sounds.sound(id)
		check(clip!=null and clip==Sounds.sound(id),id+" caches a valid stream")
		if clip==null: continue
		check(clip.mix_rate==22050 and not clip.stereo and clip.format==AudioStreamWAV.FORMAT_16_BITS,id+" mono PCM")
		check(clip.loop_mode==AudioStreamWAV.LOOP_DISABLED and clip.get_length()>0.24 and clip.get_length()<0.8,id+" short one-shot")
		var data := clip.data
		check(data.decode_s16(0)==0 and data.decode_s16(data.size()-2)==0,id+" silent edges")
		var energy := 0.0
		var peak := 0
		var bias := 0.0
		for i in range(0,data.size(),2):
			var sample := data.decode_s16(i)
			energy+=float(sample*sample)
			bias+=sample
			peak=maxi(peak,absi(sample))
		var rms := sqrt(energy*2.0/data.size())/32768.0
		check(rms>0.02 and rms<0.2 and peak<16384,id+" audible with mixing headroom")
		check(absf(bias*2.0/data.size())<35.0,id+" negligible DC")
		var mark := hash(data)
		check(not marks.has(mark),id+" unique PCM")
		marks[mark]=true
		Sounds._bank.erase(id)
		check(Sounds.sound(id).data==data,id+" deterministic re-synthesis")
	Sounds._bank.clear()
	print("HEARTH SOUNDS ",checks," checks, ",failures," failures")
	quit(int(failures>0))
