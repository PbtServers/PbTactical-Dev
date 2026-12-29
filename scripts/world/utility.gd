extends Node3D
# Local-only visual and gameplay effects. Volumes are independent of frame rate.
var charges = [2,2,1,1]
var dazzle = 0.0
var bursts = []
var airborne = []
var fields = []
var cooldown = 0.0
var sprites = []
var low = false

func _ready():
	for kind in 2:
		var noise = FastNoiseLite.new()
		noise.seed = 473+kind
		noise.frequency = .075 if kind==0 else .13
		var img = Image.create(96,96,false,Image.FORMAT_RGBA8)
		for y in 96:
			for x in 96:
				var p = Vector2(x-48,y-48)/48
				var n = noise.get_noise_2d(x,y)
				var a = 1.0-smoothstep(.22,1.0,p.length()+.28*n)
				var c = Color("56606b").lerp(Color("bec4bd"),clampf(.55+n*.8-p.y*.27,0,1))
				if kind==1:
					var heat = p.y+.24+n*.38-absf(p.x)*.44
					a *= smoothstep(-.2,.25,heat)
					c = Color("eb3708").lerp(Color("ffe693"),smoothstep(-.12,.84,heat))
				c.a = a
				img.set_pixel(x,y,c)
		img.generate_mipmaps()
		sprites.append(ImageTexture.create_from_image(img))

func toss(camera,kind):
	if cooldown>0 or charges[kind]<=0: return
	cooldown = .75
	charges[kind] -= 1
	var obj = MeshInstance3D.new()
	var shape = CylinderMesh.new()
	shape.top_radius = .048
	shape.bottom_radius = .048
	shape.height = .16
	obj.mesh = shape
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(["5999ae","cc6336","848943","c5dbed"][kind])
	mat.metallic = .5
	obj.material_override = mat
	add_child(obj)
	obj.position = camera.global_transform*Vector3(-.14,-.17,-.37)
	var launch = PhysicsRayQueryParameters3D.create(camera.global_position,obj.position,1)
	if not get_world_3d().direct_space_state.intersect_ray(launch).is_empty(): obj.position = camera.global_position
	airborne.append([obj,-camera.global_basis.z*12+Vector3.UP*2.7,kind,0.0])

func burst(pos,kind,game=null):
	if game and game.operation: game.operation.investigate(game,pos,19 if kind>=2 else 8)
	if kind>=2:
		var center = pos+Vector3.UP*.34
		var root = Node3D.new()
		add_child(root)
		root.position = center
		for j in (7 if low else 14):
			var sprite = Sprite3D.new()
			sprite.texture = sprites[0]
			sprite.shaded = false
			sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sprite.layers = 2
			root.add_child(sprite)
		bursts.append({"node":root,"kind":kind,"age":0.0})
		if game: blast(game,center,kind)
		return
	for i in range(fields.size()-1,-1,-1):
		var other = fields[i]
		if other.kind==kind or other.node.position.distance_to(pos)>3.1: continue
		var wall = PhysicsRayQueryParameters3D.create(pos+Vector3.UP*.28,other.node.position+Vector3.UP*.28,1)
		if other.node.position.distance_to(pos)>.01 and not get_world_3d().direct_space_state.intersect_ray(wall).is_empty(): continue
		if kind==1: return
		other.node.queue_free()
		fields.remove_at(i)
	var root = Node3D.new()
	add_child(root)
	root.position = pos
	var count = (14 if low else 24) if kind==0 else (22 if low else 42)
	for i in count:
		var sprite = Sprite3D.new()
		sprite.texture = sprites[kind]
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sprite.layers = 2
		sprite.pixel_size = .037 if kind==0 else .01
		root.add_child(sprite)
		var a = i*2.4
		var r = sqrt(float(i)/count)*(1.7 if kind==0 else 2.43)
		sprite.position = Vector3(r*cos(a),.3,r*sin(a))
	var embers = []
	if kind==1 and not low:
		var mote = SphereMesh.new()
		mote.radius = .016
		mote.height = .067
		mote.radial_segments = 5
		mote.rings = 3
		var hot = StandardMaterial3D.new()
		hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hot.albedo_color = Color("ffb64d")
		for i in 18:
			var coal = MeshInstance3D.new()
			coal.mesh = mote
			coal.layers = 2
			coal.material_override = hot
			coal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(coal)
			embers.append(coal)
	var light
	if kind==1 and not low:
		light = OmniLight3D.new()
		root.add_child(light)
		light.position.y = .74
		light.light_color = Color("ff8426")
		light.omni_range = 5.3
	fields.append({"node":root,"kind":kind,"age":0.0,"duration":10.0 if kind==0 else 6.0,"tick":.25,"light":light,"count":count,"embers":embers})

func blocks(a,b):
	for field in fields:
		if field.kind!=0 or field.age<.35 or field.age>9.6: continue
		var c = field.node.position+Vector3.UP*1.25
		var nearest = Geometry3D.get_closest_point_to_segment(c,a,b)
		if nearest.distance_to(c)<2.57: return true
	return false

func advance(dt,game=null):
	cooldown = maxf(0,cooldown-dt)
	dazzle = maxf(0,dazzle-dt)
	for b in bursts.duplicate():
		b.age += dt
		var t = minf(1,b.age/(.85 if b.kind==2 else .39))
		if t>=1:
			b.node.queue_free()
			bursts.erase(b)
			continue
		for j in b.node.get_child_count():
			var sprite = b.node.get_child(j)
			var radius = sqrt(t)*(.55+.35*(j%5))
			sprite.position = Vector3(sin(2.4*j)*radius,t*(.32+j%3),cos(2.4*j)*radius)
			sprite.pixel_size = .008+.013*t
			sprite.modulate = Color("fff0d9").lerp(Color("776856"),minf(1,t*5)) if b.kind==2 else Color("deefff")
			sprite.modulate.a = .92*(1-t)*(1-t)
	for i in range(airborne.size()-1,-1,-1):
		var shot = airborne[i]
		var obj = shot[0]
		shot[3] += dt
		shot[1].y -= 17*dt
		var end = obj.position+shot[1]*dt
		var query = PhysicsRayQueryParameters3D.create(obj.position,end,1)
		if game: query.exclude = [game.actors[1].get_rid()]
		var hit = get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty() and shot[3]<3.0:
			obj.position = end
			obj.rotate_x(9*dt)
			continue
		var landing = obj.position
		if not hit.is_empty(): landing = hit.position+hit.normal*.09
		var floor_hit = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(landing,landing-Vector3.UP*9,1))
		if not floor_hit.is_empty(): landing = floor_hit.position
		burst(landing,shot[2],game)
		obj.queue_free()
		airborne.remove_at(i)
	for n in range(fields.size()-1,-1,-1):
		var f = fields[n]
		f.age += dt
		if f.age>=f.duration:
			f.node.queue_free()
			fields.remove_at(n)
			continue
		var fade = smoothstep(0,.51,f.age)*smoothstep(0,.84,f.duration-f.age)
		for j in f.count:
			var puff = f.node.get_child(j)
			if f.kind==0:
				puff.position.y = .72+.086*(j%12)+.28*sin(j*7+f.age*1.3)
				puff.scale = Vector3.ONE*(.36+.7*fade+.09*sin(f.age+j))
				puff.modulate.a = .84*fade
			else:
				var flicker = .5+.27*sin(f.age*12+j)+.21*cos(f.age*21+j*3)
				puff.scale = Vector3(.82+.6*flicker,.65+1.66*flicker,1)*fade
				puff.position.y = .255*puff.scale.y
		for j in f.embers.size():
			var age = fposmod(f.age*(.69+.07*(j%6))+j*.313,1.0)
			var radius = .32+.102*j
			f.embers[j].position = Vector3(sin(j*2.4)*radius+.54*age,age*1.95,cos(j*2.4)*radius)
			f.embers[j].scale = Vector3.ONE*maxf(.001,fade*(1-age))
		if f.light: f.light.light_energy = (2.18+.48*sin(f.age*21))*fade
		if f.kind==1 and game:
			f.tick -= dt
			if f.tick<=0:
				f.tick = .25
				burn(game,f.node.position)

func burn(game,pos):
	for id in game.state:
		if id==1 and not game.operation: continue
		var s = game.state[id]
		if s.hp<=0 or s.pos.distance_to(pos)>2.58: continue
		var ray = PhysicsRayQueryParameters3D.create(pos+Vector3.UP*.38,s.pos+Vector3.UP*.65,1)
		var hit = get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty() and hit.collider!=game.actors[id]: continue
		damage(game,id,7 if id==1 else 17)

func blast(game,center,kind):
	for id in game.state:
		var s = game.state[id]
		var eye = s.pos+Vector3.UP*(1.48 if kind==3 else .88)
		var dist = center.distance_to(eye)
		var radius = 6.0 if kind==2 else 13.0
		if s.hp<=0 or dist>=radius: continue
		var ray = PhysicsRayQueryParameters3D.create(center,eye,1)
		ray.exclude = [game.actors[id].get_rid()]
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): continue
		var strength = 1.0-dist/radius
		if kind==2:
			if id!=1 or game.operation: damage(game,id,ceili(130*strength))
		elif not blocks(center,eye):
			var forward = -game.camera.global_basis.z if id==1 else -game.actors[id].global_basis.z
			var facing = smoothstep(-.25,.78,forward.dot(eye.direction_to(center)))
			if id==1:
				dazzle = maxf(dazzle,1.42*strength*facing)
			elif game.operation and game.operation.minds.has(id):
				var m = game.operation.minds[id]
				m.blind = maxf(m.blind,strength*(.75+2.55*facing))
				m.lock = 0.0
				m.seen = false

func damage(game,id,amount):
	var s = game.state[id]
	s.hp = maxi(0,s.hp-amount)
	if s.hp==0:
		s.dead = 1.6
		game.actors[id].collision_layer = 0
		if id!=1: game.state[1].kills += 1
