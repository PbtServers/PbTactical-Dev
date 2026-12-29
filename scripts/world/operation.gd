extends RefCounted

const POINTS = [Vector3(11,0,13),Vector3(4,0,5),Vector3(-11,0,-13),Vector3(0,0,-27.5)]
const NAMES = ["Taller este","Muelle central","Taller oeste","Extracción"]
const GUARDS = [Vector3(8,0,19),Vector3(12,0,9),Vector3(5,0,7),Vector3(-2,0,-5),Vector3(-11,0,-8),Vector3(-7,0,-18),Vector3(3,0,-26)]
const LIMITS = [240.0,180.0,135.0]
const LEVELS = ["Exploración","Normal","Experto"]
var level = 1
var stage = 0
var hold = 0.0
var result = ""
var duration = 0.0
var notice = 0.0
var warning = 0.0
var source = Vector3.ZERO
var grid = AStarGrid2D.new()
var minds = {}
var marker
var time_best = 0.0
var cue
var fire

func setup(g,difficulty):
	level = difficulty
	g.clock = LIMITS[level]
	time_best = float(g.settings.get_value("rele",str(level),0))
	build_grid(g.yard)
	for i in GUARDS.size():
		var id = -1-i
		g.spawn(id)
		var pos = GUARDS[i]+Vector3.UP*.02
		g.state[id].pos = pos
		g.actors[id].position = pos
		minds[id] = {"blind":0.0,"origin":pos,"goal":pos,"path":[],"seen":false,"alert":0.0,"wait":.08*i,"lock":0.0,"cool":0.0,"patrol":false}
	g.yard.sunset(true)
	marker = Node3D.new()
	g.yard.add_child(marker)
	var ring = MeshInstance3D.new()
	ring.mesh = TorusMesh.new()
	ring.mesh.inner_radius = 1.57
	ring.mesh.outer_radius = 1.64
	ring.mesh.rings = 48
	ring.scale.y = .3
	ring.position.y = .05
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("69ebcb")
	ring.material_override = mat
	marker.add_child(ring)
	marker.position = POINTS[0]
	fire = AudioStreamPlayer3D.new()
	fire.stream = g.tone.stream
	fire.volume_db = -10
	fire.unit_size = 6
	fire.max_polyphony = 3
	marker.add_child(fire)
	cue = AudioStreamPlayer.new()
	cue.stream = ping()
	cue.volume_db = -17
	marker.add_child(cue)

func ping():
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var samples = PackedByteArray()
	samples.resize(7500)
	for i in 3750:
		var t = i/22050.0
		samples.encode_s16(i*2,int(16900*sin(TAU*t*(730+280*t))*minf(1,t*1200)*exp(-27*t)))
	wav.data = samples
	return wav

func build_grid(yard):
	grid.region = Rect2i(-25,-30,51,61)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for obj in yard.get_children():
		if not obj is StaticBody3D or obj.position.y<0: continue
		var shape = obj.get_child(0).shape
		var bounds = Vector3(1.5,.55,.64)
		if shape is BoxShape3D: bounds = shape.size*.5
		if shape is CylinderShape3D: bounds = Vector3(shape.radius,shape.height*.5,shape.radius)
		if obj.position.y-bounds.y>1.86: continue
		var corner = Vector2(obj.position.x,obj.position.z)
		var pad = Vector2(bounds.x,bounds.z)+Vector2.ONE*.49
		for x in range(ceili(corner.x-pad.x),floori(corner.x+pad.x)+1):
			for z in range(ceili(corner.y-pad.y),floori(corner.y+pad.y)+1):
				if grid.is_in_bounds(x,z): grid.set_point_solid(Vector2i(x,z))

func cell(pos):
	var base = Vector2i(roundi(pos.x),roundi(pos.z))
	for d in 5:
		for x in range(base.x-d,base.x+d+1):
			for z in range(base.y-d,base.y+d+1):
				var c = Vector2i(x,z)
				if grid.is_in_boundsv(c) and not grid.is_point_solid(c): return c
	return Vector2i.ZERO

func visible_to(g,id):
	var actor = g.actors[id]
	if g.kit.blocks(actor.position+g.EYE,g.actors[1].position+Vector3.UP*1.22): return false
	var ray = PhysicsRayQueryParameters3D.create(actor.position+g.EYE,g.actors[1].position+Vector3.UP*1.22,1,[actor.get_rid()])
	var hit = actor.get_world_3d().direct_space_state.intersect_ray(ray)
	return not hit.is_empty() and hit.collider==g.actors[1]

func investigate(g,point,radius):
	for id in minds:
		var m = minds[id]
		if m.seen or g.state[id].hp<=0 or g.state[id].pos.distance_to(point)>radius: continue
		m.alert = 3.2
		m.goal = point
		m.wait = 0.0

func think(g,id,dt):
	var mind = minds[id]
	var actor = g.actors[id]
	var s = g.state[id]
	var player = g.actors[1].position
	var delta = player-actor.position
	var dist = delta.length()
	if mind.blind>0:
		mind.blind = maxf(0,mind.blind-dt)
		mind.wait = 0.0
		actor.velocity = Vector3.ZERO
		return
	mind.wait -= dt
	mind.cool -= dt
	mind.alert = maxf(0,mind.alert-dt)
	if mind.wait<=0:
		mind.wait = .28+.021*abs(id)
		mind.seen = dist<18+level*3 and visible_to(g,id)
		if mind.seen:
			mind.alert = 4
			mind.goal = player
		elif mind.alert<=0:
			mind.patrol = not mind.patrol if actor.position.distance_to(mind.goal)<.83 else mind.patrol
			mind.goal = mind.origin+Vector3(0,0,2 if id%2==0 else -2) if mind.patrol else mind.origin
		mind.path = grid.get_id_path(cell(actor.position),cell(mind.goal))
	var move = Vector3.ZERO
	if not mind.seen or dist>12:
		while not mind.path.is_empty():
			var p = mind.path[0]
			move = Vector3(p.x,actor.position.y,p.y)-actor.position
			if move.length()>.32: break
			mind.path.remove_at(0)
			move = Vector3.ZERO
	for field in g.kit.fields:
		if field.kind!=1: continue
		var away = actor.position-field.node.position
		away.y = 0
		if away.length()<3.35:
			move = away if away.length()>.05 else Vector3.RIGHT
			mind.alert = 2.0
			break
	# Maintain separation when several guards enter the same lane.
	var velocity = move.normalized()*(2.45 if mind.alert>0 else 1.18)
	for other in minds:
		if other==id or g.state[other].hp<=0: continue
		var gap = actor.position-g.actors[other].position
		if gap.length()<1.25: velocity += gap.normalized()*(1.25-gap.length())*2.5
	actor.velocity = Vector3(velocity.x,actor.velocity.y-19*dt,velocity.z)
	actor.move_and_slide()
	s.pos = actor.position
	var facing = delta if mind.seen else velocity
	if facing.length()>.1:
		actor.rotation.y = lerp_angle(actor.rotation.y,atan2(-facing.x,-facing.z),minf(1,dt*9))
	mind.lock = mind.lock+dt if mind.seen else 0.0
	if mind.lock<.72-.13*level or mind.cool>0 or not visible_to(g,id): return
	mind.cool = [1.32,.93,.67][level]
	var target = player+Vector3.UP*1.15-(actor.position+g.EYE)
	var err = [.084,.056,.037][level]
	s.angle = Vector2(atan2(-target.x,-target.z)+randf_range(-err,err),asin(clampf(target.normalized().y,-1,1))+randf_range(-err,err))
	fire.global_position = actor.position+g.EYE
	fire.pitch_scale = .81+randf()*.12
	if DisplayServer.get_name()!="headless": fire.play()
	g.shoot(id,false)
	if s.ammo<=0:
		s.ammo = 30
		mind.cool = 2.1

func tick(g,dt,interact):
	if result!="": return
	g.clock = maxf(0,g.clock-dt)
	notice = maxf(0,notice-dt)
	warning = maxf(0,warning-dt)
	var player = g.state[1]
	if player.hp<=0: result = "Has caído"
	elif g.clock<=0: result = "Tiempo agotado"
	else:
		var in_zone = player.pos.distance_to(POINTS[stage])< (2.43 if stage==3 else 1.6)
		if in_zone and (interact or stage==3):
			hold = minf(1,hold+dt/(2.0 if stage==3 else 1.3))
		else: hold = 0
		if hold>=1:
			stage += 1
			hold = 0
			cue.pitch_scale = 1.0+.12*stage
			if DisplayServer.get_name()!="headless": cue.play()
			if stage==4:
				result = "Extracción completa"
			else:
				player.hp = mini(100,player.hp+30)
				marker.position = POINTS[stage]
				marker.get_child(0).scale = Vector3(1.5,.3,1.5) if stage==3 else Vector3(1,.3,1)
				notice = 1.6
	if result!="":
		duration = LIMITS[level]-g.clock
		if stage==4 and (time_best==0 or duration<time_best):
			time_best = duration
			g.settings.set_value("rele",str(level),duration)
			g.settings.save("user://settings.cfg")
		g.clock = 0
		g.ui.finish(player)
