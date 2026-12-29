extends Node3D

var materials = {}
func box(parent, pos, size, tint, solid=false):
	var base = parent
	if solid:
		base = StaticBody3D.new()
		parent.add_child(base)
		base.position = pos
		pos = Vector3.ZERO
		var collider = CollisionShape3D.new()
		collider.shape = BoxShape3D.new()
		collider.shape.size = size
		base.add_child(collider)
	var mesh = MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = size
	if not materials.has(tint):
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(tint)
		mat.roughness = 0.85
		materials[tint] = mat
	mesh.material_override = materials[tint]
	base.add_child(mesh)
	mesh.position = pos
	return mesh

func _ready():
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("beddeb")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("d6e6f4")
	env.environment.ambient_light_energy = 0.55
	add_child(env)
	sun = DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-52,-34,0)
	sun.light_energy = 1.55
	sun.light_color = Color("ffe1bb")
	sun.directional_shadow_max_distance = 55
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	decorate(env.environment)
	box(self,Vector3(0,-0.5,0),Vector3(34,1,44),"56636c",true)
	for i in [-1,1]:
		var color = "286673" if i==1 else "ab5133"
		box(self,Vector3(0,3,i*22),Vector3(35,6,1),"c2beb0",true)
		box(self,Vector3(0,3,i*21.44),Vector3(34,1.3,0.1),color)
		box(self,Vector3(i*17,3,0),Vector3(1,6,44),"839198",true)
		box(self,Vector3(i*16.45,4,0),Vector3(0.1,0.4,44),"ffb340")
		for x in [-12,-6,0,6,12]:
			box(self,Vector3(x,3.4,i*21.3),Vector3(0.35,6.8,0.35),"324651")
			box(self,Vector3(i*16.3,3,x),Vector3(0.4,6,0.4),"324651")
		for x in [-9,9]:
			box(self,Vector3(x,0.008,i*11),Vector3(0.12,0.01,21),"ffbe55")
		for p in [Vector3(-6,1.4,10),Vector3(11,1.4,5),Vector3(4,1.4,2)]:
			p.x *= i
			p.z *= i
			box(self,p,Vector3(5,2.8,3),color,true)
			for k in range(-4,5):
				box(self,p+Vector3(k*0.55,0,0),Vector3(0.085,2.78,3.12),"344650")
			box(self,p+Vector3.UP*1.41,Vector3(5.1,0.12,3.15),"263842")
		for p in [Vector3(6,0.55,13),Vector3(-12,0.55,1),Vector3(-2,0.55,6)]:
			p.x *= i
			p.z *= i
			box(self,p,Vector3(3,1.1,1.3),"a8a398",true)
			box(self,p+Vector3.UP*0.4,Vector3(3.02,0.12,1.32),"ffb73c")
		var sign = Label3D.new()
		sign.text = "DIQUE    /    07"
		sign.font_size = 100
		sign.pixel_size = 0.009
		sign.position = Vector3(3,3,i*21.34)
		sign.rotation.y = PI if i==1 else 0
		add_child(sign)

func fighter(id,team):
	var actor = CharacterBody3D.new()
	add_child(actor)
	actor.floor_snap_length = 0.18
	actor.set_meta("player",id)
	var shape = CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = 0.36
	shape.shape.height = 1.84
	shape.position.y = 0.92
	actor.add_child(shape)
	if not dedicated:
		var model = acquire("operator")
		actor.add_child(model)
		actor.set_meta("rig",model)
		for mesh in model.find_children("*","MeshInstance3D",true,false):
			for i in mesh.mesh.get_surface_count():
				var mat = mesh.mesh.surface_get_material(i)
				if mat and mat.resource_name.begins_with("team"):
					var patch = mat.duplicate()
					patch.albedo_color = Color("fa742e" if team else "00c5d5")
					mesh.set_surface_override_material(i,patch)
	return actor

var sun
var cache = {}
var dedicated = "--server" in OS.get_cmdline_user_args()
var light_mode = false
var marks = []
var particles = []

func acquire(key):
	if not cache.has(key):
		var doc = GLTFDocument.new()
		var data = GLTFState.new()
		var err = doc.append_from_file("res://art/"+key+".glb",data)
		if err!=OK:
			push_error("Error cargando "+key)
			return Node3D.new()
		var root = doc.generate_scene(data)
		var packed = PackedScene.new()
		packed.pack(root)
		cache[key] = packed
		root.free()
	return cache[key].instantiate()

func equip(camera,key):
	var model = acquire(key)
	camera.add_child(model)
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return model

func animate(actor,s,dt):
	if not actor.has_meta("rig"): return
	var model = actor.get_meta("rig")
	var delta_pos = actor.position-actor.get_meta("prev",actor.position)
	actor.set_meta("prev",actor.position)
	var dist = Vector2(delta_pos.x,delta_pos.z).length()
	var phase = actor.get_meta("step",0.0)+dist*4.6
	actor.set_meta("step",phase)
	var amount = lerpf(actor.get_meta("motion",0.0),minf(dist/maxf(dt,0.001)/4,1),minf(dt*12,1))
	actor.set_meta("motion",amount)
	for leg in [-1,1]:
		var mesh = model.get_node_or_null("Left" if leg<0 else "Right")
		if not mesh: continue
		mesh.rotation.x = sin(phase)*amount*leg*0.41
		mesh.position = Vector3.UP*0.91-mesh.basis*Vector3.UP*0.91
	var torso = model.get_node_or_null("Body")
	if torso:
		torso.rotation.x = clampf(-s.angle.y,-0.36,0.36)
		torso.position = Vector3.UP*1.12-torso.basis*Vector3.UP*1.12
		torso.position.y += abs(sin(phase))*amount*0.027

func decorate(env):
	if dedicated: return
	var sky = ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("326397")
	sky.sky_horizon_color = Color("dce8f1")
	sky.sky_curve = 0.26
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.background_mode = Environment.BG_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.18
	env.fog_enabled = true
	env.fog_density = 0.003
	env.fog_light_color = Color("cfdbdf")
	for side in [-1,1]:
		for z in [-16,0,16]:
			box(self,Vector3(16*side,5.1,z),Vector3(.88,.16,1.46),"202831")
			box(self,Vector3(16*side,5.01,z),Vector3(.8,.05,1.36),"ffedc5")
		# Grúas y estructuras exteriores sin colisión en la zona jugable.
		var x = 10*side
		var z = 29*side
		for off in [-1,1]:
			box(self,Vector3(x+off,8,z),Vector3(.42,16,.55),"b56931")
			box(self,Vector3(x,15+off*.65,z),Vector3(24,.23,.55),"cd8233")
		for i in range(-10,11):
			var beam = box(self,Vector3(x+i,15,z),Vector3(.14,1.72,.34),"995327")
			beam.rotation.z = .66 if i%2 else -.66
		box(self,Vector3(x,13.3,z),Vector3(3,2,2),"394552")
		box(self,Vector3(x-8*side,10.7,z),Vector3(.07,7,.07),"282933")
		box(self,Vector3(x-8*side,7.3,z),Vector3(.65,.55,.5),"bd6733")
		for k in range(-4,5):
			box(self,Vector3(k*3.4,.009,side*16),Vector3(1.7,.01,.085),"edc569")
		for k in [-1,1]:
			box(self,Vector3(7*k,1.9,21.4*side),Vector3(4.5,3.8,.12),"44525b")
			for j in 9:
				box(self,Vector3(7*k,.3+j*.39,21.3*side),Vector3(4.4,.05,.1),"303940")

func quality(low):
	light_mode = low
	sun.shadow_enabled = not low
	if dedicated or materials.is_empty(): return
	if not materials["56636c"].albedo_texture:
		var noise = FastNoiseLite.new()
		noise.frequency = 0.11
		noise.fractal_octaves = 5
		var img = noise.get_seamless_image(256,256)
		img.convert(Image.FORMAT_RGBA8)
		for x in 256:
			for y in 256:
				var v = 0.55+img.get_pixel(x,y).r*0.45
				img.set_pixel(x,y,Color(v,v,v))
		img.generate_mipmaps()
		var tex = ImageTexture.create_from_image(img)
		for key in ["56636c","c2beb0","839198","a8a398","286673","ab5133"]:
			var mat = materials[key]
			mat.albedo_texture = tex
			mat.uv1_triplanar = true
			mat.uv1_world_triplanar = true
			mat.uv1_scale = Vector3.ONE*0.25
			mat.metallic = 0.26 if key in ["286673","ab5133"] else 0.02
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if low else Viewport.MSAA_2X

func impact(point,normal):
	var mark = box(self,point+normal*0.006,Vector3(.05,.05,.008),"252329")
	mark.look_at(mark.global_position+normal,Vector3.RIGHT if absf(normal.y)>.95 else Vector3.UP)
	mark.rotate_object_local(Vector3.BACK,randf()*PI)
	marks.append(mark)
	if marks.size()>(14 if light_mode else 48): marks.pop_front().queue_free()
	for i in (3 if light_mode else 8):
		var v = (normal+Vector3(randf_range(-.7,.7),randf_range(-.7,.7),randf_range(-.7,.7))).normalized()
		var spark = box(self,point+normal*.02,Vector3(.012,.012,.074),"ffae42" if i%2 else "b09c88")
		spark.look_at(spark.position+v,Vector3.RIGHT if absf(v.y)>.95 else Vector3.UP)
		particles.append([spark,v*randf_range(1.4,4.7),.24])

func _process(dt):
	for i in range(particles.size()-1,-1,-1):
		var p = particles[i]
		p[2] -= dt
		p[1].y -= dt*9.8
		p[0].position += p[1]*dt
		if p.size()>3:
			p[0].rotate_x(dt*17)
			p[0].rotate_z(dt*12)
		else: p[0].scale = Vector3.ONE*maxf(.01,p[2]*4)
		if p[2]<=0:
			p[0].queue_free()
			particles.remove_at(i)

func eject(p,direction):
	if light_mode: return
	var casing = MeshInstance3D.new()
	var brass = CylinderMesh.new()
	brass.top_radius = .006
	brass.bottom_radius = .006
	brass.height = .034
	brass.radial_segments = 8
	var m = StandardMaterial3D.new()
	m.albedo_color = Color("d3a454")
	m.metallic = .66
	m.roughness = .3
	casing.mesh = brass
	casing.material_override = m
	add_child(casing)
	casing.position = p
	var vel = direction*randf_range(1.3,1.8)+Vector3.UP*randf_range(.85,1.2)
	particles.append([casing,vel,.55,true])
