extends Skeleton3D

# Rigid binding. The rest coordinates match the pivots in tools/models.py.
var nodes = []
var offsets = []
var items = []
var gloves = []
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
		var shoulder = joint(model,"Upper"+suffix,spine,Vector3(.209*d,1.35,0))
		joint(model,"Fore"+suffix,shoulder,Vector3(.254*d,1.1,-.13))
	for key in ["Rifle","Pistol","Baton"]:
		items.append(model.get_node(key))
		items.back().visible = key=="Rifle"
	for pair in [["RailHand","GripHand"],["BraceHand","SideHand"],["FreeHand","StickHand"]]:
		gloves.append([model.get_node(pair[0]),model.get_node(pair[1])])
		for glove in gloves.back(): glove.visible = gloves.size()==1

func rotate_joint(i,x,y=0.0,z=0.0):
	set_bone_pose_rotation(i,Quaternion.from_euler(Vector3(x,y,z)))

var direction = Vector3.FORWARD
var speed = 0.0

# Match the contact phase to distance travelled. The other leg swings back
# to the front with a smooth lift. Solve knee position from both bone lengths.
func leg(j,cycle,hip_shift,run):
	var contact = lerpf(.53,.285,run)
	var travel = .54*pace
	var swing = clampf((cycle-contact)/(1.0-contact),0.0,1.0)
	var stride = .5-cycle/contact if cycle<contact else smoothstep(0,1,swing)-.5
	var lift = sin(PI*swing)*pace
	var side = -1.0 if j==2 else 1.0
	var hip = offsets[j]+hip_shift
	var upper = offsets[j+1]-offsets[j]
	var lower = offsets[j+2]-offsets[j+1]
	var ankle = offsets[j+2]+direction*travel*stride+Vector3.UP*(.108+.12*run)*lift
	var delta = ankle-hip
	var reach = clampf(delta.length(),.2,upper.length()+lower.length()-.001)
	var axis = delta.normalized()
	var pole = Vector3(side*.24,0,-1).slide(axis).normalized()
	var along = (upper.length_squared()-lower.length_squared()+reach*reach)/(2*reach)
	var knee = hip+axis*along+pole*sqrt(maxf(0,upper.length_squared()-along*along))
	var thigh = Quaternion(upper.normalized(),(knee-hip).normalized())
	var shin = Quaternion(lower.normalized(),(hip+axis*reach-knee).normalized())
	var sole = Quaternion(Vector3.RIGHT,.32*lift*direction.z*cos(PI*swing))
	set_bone_pose_rotation(j,thigh)
	set_bone_pose_rotation(j+1,thigh.inverse()*shin)
	set_bone_pose_rotation(j+2,shin.inverse()*sole)

func animate_pose(actor,s,dt):
	if previous_life!=s.life:
		previous = actor.position
		previous_life = s.life
		last_shots = s.shots
		pace = 0.0
		speed = 0.0
		phase = 0.0
	var motion = actor.basis.inverse()*(actor.position-previous)
	previous = actor.position
	var dist = Vector2(motion.x,motion.z).length()
	if dist>.95:
		dist = 0.0
		pace = 0.0
		speed = 0.0
	if dist>.001:
		var target = Vector3(motion.x,0,motion.z)/dist
		direction = target if pace<.02 else direction.lerp(target,1-exp(-dt*17)).normalized()
	speed = lerpf(speed,dist/maxf(dt,.001),1-exp(-dt*11))
	var run = smoothstep(2.4,5.6,speed)
	pace = minf(1.0,speed/1.26)
	phase = fposmod(phase+dist*lerpf(.53,.285,run)/maxf(.54*pace,.21),1.0)
	timer += dt
	var step_angle = phase*TAU
	var breath = sin(timer*2.35)
	var shift = Vector3(-.022*sin(step_angle)*pace,-(.078+.017*cos(2*step_angle))*pace-.012,0)
	var pitch = clampf(s.angle.y,-.65,.65)
	var reload_ratio = s.reload/maxf(.1,preload("res://scripts/combat/arsenal.gd").ITEMS[s.weapon].time)
	var reload_motion = sin(PI*reload_ratio)
	if s.shots!=last_shots:
		recoil = 1.0
		last_shots = s.shots
	if equipped!=s.weapon:
		switch_time = .24
		equipped = s.weapon
		for i in 3:
			items[i].visible = i==equipped
			for glove in gloves[i]: glove.visible = i==equipped
	switch_time = maxf(0,switch_time-dt)
	recoil = maxf(0,recoil-dt*(4 if equipped==2 else 8))
	var lowering = .54*switch_time/.24+.22*reload_motion
	var kick = -.92*sin(recoil*PI) if equipped==2 else .072*recoil
	rotate_joint(0,pitch*.45-.09*pace+.009*breath,.058*pace*sin(step_angle),.027*pace*cos(step_angle)-direction.x*.055*pace)
	rotate_joint(1,pitch*.55-.006*breath,-.04*pace*sin(step_angle))
	for i in 2:
		var j = 2+5*i
		leg(j,fposmod(phase+i*.5,1.0),shift,run)
		var support = i==0
		var relaxed = support and equipped==2
		rotate_joint(j+3,-.25 if relaxed else (pitch*.22-lowering*.6+kick*.5),0,0)
		rotate_joint(j+4,-.78 if relaxed else pitch*.33-lowering*.4+kick*.5-reload_motion*(.72 if support else .0),-.35 if support and equipped==1 else 0)
	for i in nodes.size():
		var tr = get_bone_global_pose(i)
		tr.origin += shift-tr.basis*offsets[i]
		if i in [0,1,5,6,10,11]: tr.origin.y += .004*breath
		nodes[i].transform = tr
	var hand = Vector3(-.033,1.261,-.199)
	var arm = nodes[11].transform
	var extra = Basis(Vector3.RIGHT,-reload_motion*.17)
	items[equipped].transform = arm*Transform3D(extra,hand-extra*hand)
	var weapon_pose = items[equipped].transform
	gloves[equipped][1].transform = weapon_pose
	var right = Vector3(-.024,1.233,-.16)
	var grip = [right,Vector3(.00054,1.237,-.155),Vector3(-.002,1.223,-.16)][equipped]
	fit_arm(10,right,weapon_pose*grip)
	if equipped==2:
		gloves[2][0].transform = nodes[6].transform
	else:
		var rest = Vector3(-.112,1.271,-.386)
		var wrist = rest if equipped==0 else Vector3(-.082,1.23,-.19)
		var reach = Vector3(0,-.12,.096) if equipped==0 else Vector3(-.04,-.08,0)
		var support = weapon_pose*Transform3D(Basis.IDENTITY,reach*reload_motion)
		gloves[equipped][0].transform = support
		fit_arm(5,rest,support*wrist)

# Keep the wrist registered to the grip while the elbow follows the animated pole.
func fit_arm(j,rest_wrist,target):
	var a = nodes[j].transform*offsets[j]
	var e = nodes[j+1].transform*offsets[j+1]
	var v = target-a
	var n = v.normalized()
	var u = offsets[j+1]-offsets[j]
	var l = rest_wrist-offsets[j+1]
	var d = clampf(v.length(),absf(u.length()-l.length())+.001,u.length()+l.length()-.001)
	var q = (u.length_squared()-l.length_squared()+d*d)/(2*d)
	var pole = (e-a).slide(n).normalized()
	var elbow = a+n*q+pole*sqrt(maxf(0,u.length_squared()-q*q))
	var upper = Basis(Quaternion(u.normalized(),(elbow-a).normalized()))
	var lower = Basis(Quaternion(l.normalized(),(target-elbow).normalized()))
	nodes[j].transform = Transform3D(upper,a-upper*offsets[j])
	nodes[j+1].transform = Transform3D(lower,elbow-lower*offsets[j+1])
