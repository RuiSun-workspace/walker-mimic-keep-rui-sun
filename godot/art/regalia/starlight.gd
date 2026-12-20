extends Node2D
## Separate from the baked-looking landscape to avoid rebuilding the terrain on each frame.
const FX := preload("res://art/siege/impact.gd")
const POINTS := [Vector2(245,331),Vector2(508,512),Vector2(376,545),Vector2(182,458),Vector2(573,315),Vector2(126,180),Vector2(477,80),Vector2(201,573),Vector2(534,570)]
var t := 0.0

func _process(delta:float) -> void:
	t = fmod(t+delta,80)
	queue_redraw()

func _draw() -> void:
	for i in POINTS.size():
		var p:Vector2=POINTS[i]
		var light := pow(maxf(0.0,sin(t*2.0+i*2.17)),6.0)
		if light<.03:
			continue
		var r := light*(10.0 if i<3 else 6.0)
		draw_circle(p,r*1.3,Color(1,.76,.26,.15*light),true,-1,true)
		FX.glint(self,p,r,r*1.5,Color("fff9d3",light))
