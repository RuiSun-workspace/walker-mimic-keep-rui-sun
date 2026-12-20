extends SceneTree
## Bake this handcrafted battlefield once. It has no per-frame cost during the game.
## Run with --path godot --script tools/meadow.gd -- <destination>
class Meadow extends Node2D:
	var rand := RandomNumberGenerator.new()
	var lawn := """
shader_type canvas_item;
render_mode unshaded;
float hashp(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float cloud(vec2 p){
	vec2 i=floor(p), w=fract(p);
	w=w*w*(3.-2.*w);
	return mix(mix(hashp(i),hashp(i+vec2(1,0)),w.x),mix(hashp(i+vec2(0,1)),hashp(i+1.),w.x),w.y);
}
void fragment(){
	vec2 p=UV*vec2(1280.,600.);
	vec2 q=p*vec2(.85,1.32);
	float broad=cloud(q/180.+14.7);
	float dots=cloud(q/20.);
	float clusters=cloud(q/66.+broad*1.6);
	float blades=cloud(q*vec2(.4,.29));
	float edge=clamp((abs(UV.x-.5)*2.-.58)*2.4,0.,1.);
	float vign=edge*edge*.87+smoothstep(.31,.535,abs(UV.y-.47))*.42;
	float luma=.42*broad+.34*clusters+.145*dots+.055*blades+.11;
	float foot=abs(p.x-640.-42.*sin(p.y*.008-1.45)-18.*sin(p.y*.023));
	float wear=(1.-smoothstep(20.,130.,foot+88.*(dots-.5)+66.*(clusters-.5)))*(.20+.55*smoothstep(75.,550.,p.y));
	vec3 rgb=mix(vec3(.196,.449,.337),vec3(.661,.786,.348),smoothstep(.09,1.03,luma));
	rgb=mix(rgb,vec3(.72,.707,.408),wear*.75);
	rgb=mix(rgb,vec3(.078,.32,.274),clamp(.5*vign+.18*(1.-broad)*edge,0.,.72));
	float shaft=cloud(vec2(p.x-p.y*.56,p.y*.25)/176.);
	rgb+=vec3(1.,.85,.26)*.046*smoothstep(.43,.88,shaft);
	rgb+=.037*(hashp(floor(p))-.5);
	float merlon=1.-smoothstep(13.,19.,abs(mod(p.x+p.y*.24,51.2)-25.6));
	float fortress=smoothstep(518.-merlon*17.,555.-merlon*17.,p.y);
	rgb=mix(rgb,vec3(.051,.186,.21),fortress*.49);
	COLOR=vec4(rgb,1.);
}
"""
	func _ready():
		rand.seed=870907
		var turf=ColorRect.new()
		turf.size=Vector2(1280,600)
		var m=ShaderMaterial.new()
		m.shader=Shader.new()
		m.shader.code=lawn
		turf.material=m
		turf.show_behind_parent=true
		add_child(turf)
	func r(a,b):
		return rand.randf_range(a,b)
	func poly(points, c):
		draw_colored_polygon(PackedVector2Array(points),c)
	func oval(p,rx,ry,c):
		var a=PackedVector2Array()
		for i in 14:
			var t=TAU*i/14.0
			a.append(p+Vector2(rx*cos(t),ry*sin(t)))
		draw_colored_polygon(a,c)
	func blade(p,d,w,c):
		var n=d.normalized().orthogonal()*w
		poly([p-n*.56,p+d*.43-n,p+d,p+d*.39+n*.55,p+n*.45],c)
	func grass(p,q,k):
		var color=Color("366c41").lerp(Color("518541"),r(0,1))
		color.a=k
		oval(p+Vector2(1,0),q*6,q*1.7,Color(.05,.22,.15,.16*k))
		for j in range(-1,2):
			var d=Vector2(4.1*j+r(-1.5,1.5),r(-9,-4))*q
			var root=p+Vector2(j*1.45,0)*q
			blade(root,d,q*1.56,color)
			if j==0 or rand.randf()<.52:blade(root+Vector2(-1,-.25)*q,d*.84,q*.7,Color(.81,.91,.39,.78*k))
	func stone(p,w,h,road):
		var ring=[]
		var top=[]
		var depth=(2.6 if road else h*.44)
		var n=rand.randi_range(6,8)
		for j in n:
			var a=TAU*j/n+.33
			var t=Vector2(cos(a)*w,sin(a)*h)*r(.78,1.08)
			ring.append(p+t)
			top.append(p+Vector2(-1,-depth)+t*.92)
		var shadow=Color(.09,.21,.13,.1 if road else .23)
		oval(p+Vector2(3,2),w*1.08,h*.93,shadow)
		poly(ring,Color("878e58") if road else Color("395451"))
		poly(top,Color("bfbe81").lerp(Color("9eac65"),r(0,1)) if road else Color("779181").lerp(Color("8fa98d"),r(0,1)))
		draw_polyline(PackedVector2Array(top.slice(int(n*.52),n)),Color(.86,.92,.66,.47),1.0,true)
	func rosette(p,q):
		oval(p+Vector2(1,2),q*10,q*4,Color(.06,.19,.16,.29))
		var cols=[Color("235c48"),Color("327b4a"),Color("549842"),Color("79b141")]
		for j in 7:
			var a=j*TAU/7.0+.4
			var d=Vector2(11*cos(a),8*sin(a)-5)*r(.7,1.3)*q
			var norm=d.normalized().orthogonal()*q
			var light=cols[2 if j%3==1 else 3]
			blade(p,d,3.1*q,cols[0 if j%2==0 else 1])
			poly([p,p+d*.44-norm*3.1,p+d],light)
	func blossom(p,q,col):
		oval(p+Vector2(1,1),3.8*q,2.45*q,Color(.17,.25,.14,.46))
		for j in 5:
			var d=Vector2(2*cos(j*TAU/5),1.66*sin(j*TAU/5))*q
			draw_circle(p+d,1.58*q,col,true,-1,true)
		draw_circle(p,1.48*q,Color("ffb33e"),true,-1,true)
	func _draw():
		for j in 1100:
			var p=Vector2(r(0,1280),r(0,551))
			var bright=j%3==0
			oval(p,r(1,3.5),r(.52,1.05),Color(.92,.94,.53,r(.07,.25)) if bright else Color(.11,.31,.14,r(.08,.21)))
		for j in 145:
			var p=Vector2(r(0,1280),r(0,538))
			grass(p,r(.43,1.01),r(.34,.74))
			if j%3==0:grass(p+Vector2(8,4),r(.3,.78),.55)
		for j in range(9):
			var y=531-j*27.5
			if j in [4,7]:continue
			for k in range(-1,2):
				if rand.randf()<.25:continue
				var p=Vector2(640+36*sin(.008*y-1.45)+k*41+r(-6,7),y+r(-4,4))
				stone(p,r(13,23),r(7,14),true)
				if k==1:grass(p+Vector2(11,4),.73,.67)
		for j in 32:
			var p=Vector2(r(0,1280),r(0,542))
			for k in rand.randi_range(2,4):
				var m=p+Vector2(r(-9,9),r(-6,6))
				blossom(m,r(.48,.83),Color("f8edac") if j%3 else Color("ffbf4a"))
		for side in [0,1]:
			for j in range(13):
				var y=j*49+r(-16,16)
				var margin=rand.randf_range(6,35)
				var root=Vector2(margin if not side else 1280-margin,y)
				if j%2==0:stone(root+Vector2(0,-3),r(13,27),r(11,19),false)
				for k in 9:
					var p=root+Vector2(r(-27,27),r(-17,22))
					rosette(p,r(.65,1.73))
					if k%4==0:blossom(p+Vector2(1,-5),r(.8,1.36),Color("ffce45") if j%2==0 else Color("ffe9ae"))
				for k in 5:grass(root+Vector2(r(-54,54),r(-22,27)),r(.6,1.25),.82)
		for j in 43:
			var p=Vector2(r(0,1280),r(522,553))
			grass(p,r(.75,1.47),.9)

func _initialize():
	bake.call_deferred()
func bake():
	root.content_scale_size=Vector2i(1280,600)
	root.size=Vector2i(1280,600)
	root.add_child(Meadow.new())
	for j in 3:await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	print("meadow ",image.get_size())
	var err=image.save_png(OS.get_cmdline_user_args()[0])
	quit(err)

