extends Skeleton3D

# Rigid binding. The rest coordinates match the pivots in tools/models.py.
var nodes = []
var offsets = []
var items = []
var previous = Vector3.ZERO
var phase = 0.0
var pace = 0.0
var last_shots = 0
var recoil = 0.0
var previous_life = -1
var timer = 0.0
var switch_time = 0.0
var equipped = -1

func joint(model,key,parent,pivot):
	var i = get_bone_count()
	add_bone(key)
	if parent>=0: set_bone_parent(i,parent)
	var relative = pivot if parent<0 else pivot-offsets[parent]
	set_bone_rest(i,Transform3D(Basis.IDENTITY,relative))
	set_bone_pose_position(i,relative)
	nodes.append(model.get_node(key))
	offsets.append(pivot)
	return i

func setup(model):
	var spine = joint(model,"Body",-1,Vector3(0,1.04,0))
	joint(model,"Head",spine,Vector3(0,1.47,-.02))
	for d in [-1,1]:
		var suffix = "L" if d<0 else "R"
		var hip = joint(model,"Left" if d<0 else "Right",-1,Vector3(.115*d,.93,0))
		var knee = joint(model,"Shin"+suffix,hip,Vector3(.144*d,.51,-.088*d))
		joint(model,"Boot"+suffix,knee,Vector3(.18*d,.15,-.088*d+.035))
		var shoulder = joint(model,"Upper"+suffix,spine,Vector3(.222*d,1.342,0))
		joint(model,"Fore"+suffix,shoulder,Vector3(.284*d,1.092,-.105))
	for key in ["Rifle","Pistol","Baton"]:
		items.append(model.get_node(key))
		items.back().visible = key=="Rifle"

func rotate_joint(i,x,y=0.0,z=0.0):
	set_bone_pose_rotation(i,Quaternion.from_euler(Vector3(x,y,z)))

func animate_pose(actor,s,dt):
	if previous_life!=s.life:
		previous = actor.position
		previous_life = s.life
		last_shots = s.shots
		pace = 0.0
	var motion = actor.basis.inverse()*(actor.position-previous)
	previous = actor.position
	var dist = Vector2(motion.x,motion.z).length()
	phase += minf(dist,.5)*4.65
	timer += dt
	pace = lerpf(pace,minf(dist/maxf(dt,.001)/4,1),minf(dt*14,1))
	var bob = .004*sin(timer*2.7)-.034*pace*absf(sin(phase))
	var pitch = clampf(s.angle.y,-.65,.65)
	var reload_ratio = s.reload/maxf(.1,preload("res://scripts/combat/arsenal.gd").ITEMS[s.weapon].time)
	var reload_motion = sin(PI*reload_ratio)
	if s.shots!=last_shots:
		recoil = 1.0
		last_shots = s.shots
	if equipped!=s.weapon:
		switch_time = .24
		equipped = s.weapon
		for i in 3: items[i].visible = i==equipped
	switch_time = maxf(0,switch_time-dt)
	recoil = maxf(0,recoil-dt*(4 if equipped==2 else 8))
	var lowering = .54*switch_time/.24+.22*reload_motion
	var kick = -.92*sin(recoil*PI) if equipped==2 else .072*recoil
	rotate_joint(0,pitch*.45-.06*pace,.075*pace*sin(phase),.025*pace*cos(phase))
	rotate_joint(1,pitch*.55)
	for i in 2:
		var j = 2+5*i
		var cycle = phase+i*PI
		var bend = maxf(0,cos(cycle))*pace
		var swing = sin(cycle)*pace
		rotate_joint(j,.41*swing+.26*bend,0,.074*swing)
		rotate_joint(j+1,-.79*bend)
		rotate_joint(j+2,.28*bend-.26*swing)
		var support = i==0
		var relaxed = support and equipped==2
		rotate_joint(j+3,-.25 if relaxed else (pitch*.22-lowering*.6+kick*.5),0,0)
		rotate_joint(j+4,-.78 if relaxed else pitch*.33-lowering*.4+kick*.5-reload_motion*(.72 if support else .0),-.35 if support and equipped==1 else 0)
	for i in nodes.size():
		var tr = get_bone_global_pose(i)
		tr.origin += Vector3.UP*bob-tr.basis*offsets[i]
		nodes[i].transform = tr
	var hand = Vector3(-.033,1.261,-.199)
	var arm = nodes[11].transform
	var extra = Basis(Vector3.RIGHT,-reload_motion*.17)
	items[equipped].transform = arm*Transform3D(extra,hand-extra*hand)
