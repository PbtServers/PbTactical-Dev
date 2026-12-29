extends Node3D

var materials = {}
var dock
var probe
var environment
const BASE_EXPOSURE = .91
var ev_steps = 0

func set_exposure(steps):
	ev_steps = clampi(steps,-6,6)
	environment.tonemap_exposure = BASE_EXPOSURE*pow(2.0,ev_steps/6.0)

var weather = []
var contacts
var work_lights = []

func collision(pos,size,barrier=false,finish="concrete"):
	var base = StaticBody3D.new()
	base.set_meta("finish",finish)
	add_child(base)
	base.position = pos
	var collider = CollisionShape3D.new()
	if barrier:
		var points = PackedVector3Array()
		for profile in [Vector2(0,.64),Vector2(.18,.64),Vector2(1.1,.37)]:
			for a in [-1,1]:
				for b in [-1,1]: points.append(Vector3(1.5*a,profile.x-.55,b*profile.y))
		var hull = ConvexPolygonShape3D.new()
		hull.points = points
		collider.shape = hull
	else:
		collider.shape = BoxShape3D.new()
		collider.shape.size = size
	base.add_child(collider)

func fragment(pos,size,tint):
	var mesh = MeshInstance3D.new()
	var shape = CylinderMesh.new()
	shape.top_radius = size.x*.5
	shape.bottom_radius = size.x*.48
	shape.height = size.z
	shape.radial_segments = 9
	mesh.mesh = shape
	if not materials.has(tint):
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(tint)
		if tint=="ffae42":
			mat.emission_enabled = true
			mat.emission = Color(tint)
			mat.emission_energy_multiplier = 2.8
		materials[tint] = mat
	mesh.material_override = materials[tint]
	mesh.layers = 2
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	mesh.position = pos
	return mesh

func _ready():
	var halls = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/world/halls.json"))
	for entry in halls:
		var p = entry[0]
		var size = entry[1]
		collision(Vector3(p[0],p[1],p[2]),Vector3(size[0],size[1],size[2]),false,entry[2])
	collision(Vector3(4,.86,3.65),Vector3(.84,1.72,.35),false,"metal")
	for direction in [-1,1]:
		collision(Vector3(12.49*direction,1.32,13.59*direction),Vector3(.38,.84,.84),false,"metal")
	collision(Vector3(0,-.5,0),Vector3(54,1,64),false,"pavement")
	for side in [-1,1]:
		for p in [Vector2(18,1.45),Vector2(-8,16)]:
			var spool = StaticBody3D.new()
			add_child(spool)
			spool.position = Vector3(p.x*side,.665,p.y*side)
			spool.set_meta("finish","wood")
			var shape = CollisionShape3D.new()
			shape.shape = CylinderShape3D.new()
			shape.shape.radius = .862
			shape.shape.height = 1.33
			spool.add_child(shape)
		for p in [Vector2(20,1.45),Vector2(-10,16)]:
			collision(Vector3(p.x*side,.57,p.y*side),Vector3(1.45,1.14,1.45),false,"metal")
		collision(Vector3(0,3,32*side),Vector3(55,6,1))
		collision(Vector3(27*side,3,0),Vector3(1,6,64))
		for p in [Vector3(-6,1.4,10),Vector3(11,1.4,5),Vector3(4,1.4,2)]:
			collision(Vector3(p.x*side,p.y,p.z*side),Vector3(5,2.8,3),false,"metal")
		for p in [Vector3(6,.55,13),Vector3(-12,.55,1),Vector3(-2,.55,6)]:
			collision(Vector3(p.x*side,p.y,p.z*side),Vector3.ZERO,true)
		for p in [Vector2(19,14),Vector2(13,-20),Vector2(-7,-23),Vector2(17,-7),Vector2(-21,-24)]:
			collision(Vector3(p.x*side,1.4,p.y*side),Vector3(5,2.8,3),false,"metal")
		for p in [Vector2(14,18),Vector2(-15,12),Vector2(3,-21),Vector2(21,-17),Vector2(-17,-2)]:
			collision(Vector3(p.x*side,.55,p.y*side),Vector3.ZERO,true)
		collision(Vector3(19*side,4.73,0),Vector3(7.5,.4,20),false,"metal")
		for dx in [-3.1,3.1]:
			for z in [-9,-3,3,9]:
				collision(Vector3(19*side+dx,2.36,z),Vector3(.28,4.72,.29),false,"metal")
		for p in [Vector2(22,20),Vector2(16,23),Vector2(-3,25)]:
			var tank = StaticBody3D.new()
			tank.set_meta("finish","metal")
			add_child(tank)
			tank.position = Vector3(p.x*side,3,p.y*side)
			var body = CollisionShape3D.new()
			body.shape = CylinderShape3D.new()
			body.shape.radius = 2.09
			body.shape.height = 6
			tank.add_child(body)
	collision(Vector3(-10,.57,5.7),Vector3(1.68,1.14,2.7),false,"metal")
	collision(Vector3(-10,1.37,6.91),Vector3(1.18,2.68,.22),false,"metal")
	collision(Vector3(-10,2.2,5.7),Vector3(1.25,.12,1.55),false,"metal")
	for side in [-1,1]:
		collision(Vector3(-10+.375*side,.07,7.66),Vector3(.132,.12,1.224),false,"metal")
	if dedicated: return
	dock = acquire("dock")
	add_child(dock)
	lighting()
	finish_surfaces()
	contacts = preload("res://scripts/world/contact.gd").build(self)
	for side in [-1,1]:
		for offset in [-1.65,1.65]:
			var bulb = OmniLight3D.new()
			bulb.position = Vector3(11*side,2.95,13*side+offset)
			bulb.light_color = Color("ffe4ba")
			bulb.light_energy = 1.85
			bulb.omni_range = 4.25
			bulb.distance_fade_enabled = true
			bulb.distance_fade_begin = 12.0
			bulb.distance_fade_length = 8.0
			bulb.shadow_enabled = false
			add_child(bulb)
			work_lights.append(bulb)
		for end in [-1,1]:
			var tag = Label3D.new()
			tag.text = "TALLER   /   01" if side==1 else "TALLER   /   02"
			tag.position = Vector3(11*side,3.44,13*side+end*3.643)
			tag.rotation.y = PI if end<0 else 0
			tag.font_size = 72
			tag.pixel_size = .004
			add_child(tag)
		var sign = Label3D.new()
		sign.text = "DIQUE    /    07"
		sign.font_size = 100
		sign.pixel_size = .008
		sign.modulate = Color("293c48")
		sign.position = Vector3(3,3,side*31.46)
		sign.rotation.y = PI if side==1 else 0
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
		var skeleton = preload("res://scripts/world/operator.gd").new()
		model.add_child(skeleton)
		skeleton.setup(model)
		actor.set_meta("skeleton",skeleton)
		for mesh in model.find_children("*","MeshInstance3D",true,false):
			mesh.layers = 2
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
		mesh.layers = 2
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return model

func animate(actor,s,dt):
	if actor.has_meta("skeleton"): actor.get_meta("skeleton").animate_pose(actor,s,dt)

func lighting():
	var env = WorldEnvironment.new()
	environment = Environment.new()
	env.environment = environment
	add_child(env)
	sun = DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-26,164,0)
	sun.light_energy = 1.77
	sun.light_color = Color("ffdfab")
	sun.light_angular_distance = 1.15
	sun.directional_shadow_max_distance = 54
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_bias = .035
	sun.shadow_normal_bias = 1.1
	var sky = ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("2665a4")
	sky.sky_horizon_color = Color("cdd5da")
	var clouds = Image.load_from_file("res://art/clouds.png")
	if clouds and not clouds.is_empty():
		clouds.generate_mipmaps()
		sky.sky_cover = ImageTexture.create_from_image(clouds)
	sky.ground_horizon_color = Color("beb5ad")
	sky.ground_bottom_color = Color("525960")
	sky.sky_curve = .29
	sky.sun_angle_max = 5.0
	sky.sun_curve = .075
	environment.sky = Sky.new()
	environment.sky.sky_material = sky
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = .74
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	set_exposure(0)
	environment.fog_enabled = true
	environment.fog_density = .004
	environment.fog_light_color = Color("e7e1d7")
	environment.fog_sun_scatter = .22
	probe = ReflectionProbe.new()
	probe.size = Vector3(56,16,66)
	probe.position = Vector3(0,4,0)
	probe.origin_offset = Vector3(0,-2,0)
	probe.box_projection = true
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.enable_shadows = true
	probe.intensity = .72
	probe.cull_mask = 1
	add_child(probe)

func finish_surfaces():
	var noise = FastNoiseLite.new()
	noise.frequency = .067
	noise.fractal_octaves = 5
	# Keep variation subtle even at the darkest texel.
	var img = noise.get_seamless_image(256,256)
	var values = img.get_data()
	for i in values.size(): values[i] = 217+int(values[i]*.148)
	img = Image.create_from_data(256,256,false,Image.FORMAT_L8,values)
	img.generate_mipmaps()
	var grain = ImageTexture.create_from_image(img)
	# Keep fine aggregate separate from the broader weathering on steel.
	noise.frequency = .16
	var normal = noise.get_seamless_image(512,512)
	normal.bump_map_to_normal_map(1.2)
	normal.generate_mipmaps()
	var relief = ImageTexture.create_from_image(normal)
	noise.frequency = .027
	noise.fractal_octaves = 3
	var patina = noise.get_seamless_image(256,256)
	patina.bump_map_to_normal_map(.74)
	patina.generate_mipmaps()
	var steel = ImageTexture.create_from_image(patina)
	for piece in dock.find_children("*","MeshInstance3D",true,false):
		for idx in piece.mesh.get_surface_count():
			var mat = piece.mesh.surface_get_material(idx)
			if not mat: continue
			if mat.resource_name in ["concrete","wall","rust","teal","iron","roof","silo","tile","enamel"]:
				mat.normal_texture = relief if mat.resource_name in ["concrete","wall","tile"] else steel
				mat.normal_scale = .68 if mat.resource_name in ["concrete","wall"] else .14
				mat.roughness_texture = grain
				mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
				match mat.resource_name:
					"concrete","wall","tile":
						mat.roughness = .99
						mat.metallic_specular = .17
					"enamel","rust","teal","roof":
						mat.roughness = .79
						mat.metallic = .21
						mat.metallic_specular = .32
					_:
						mat.roughness = .62
						mat.metallic_specular = .4
				mat.uv1_triplanar = true
				mat.uv1_world_triplanar = true
				mat.uv1_scale = Vector3.ONE*.48
			if mat.normal_texture: weather.append(mat)

var dusk = false

func sunset(enabled):
	if dusk==enabled: return
	dusk = enabled
	sun.rotation_degrees = Vector3(-16,128,0) if enabled else Vector3(-26,164,0)
	sun.light_energy = 1.48 if enabled else 1.77
	sun.light_color = Color("ffc08a") if enabled else Color("ffdfab")
	var sky = environment.sky.sky_material
	sky.sky_top_color = Color("385478") if enabled else Color("2665a4")
	sky.sky_horizon_color = Color("efb598") if enabled else Color("cdd5da")
	environment.fog_light_color = Color("d2a994") if enabled else Color("e7e1d7")
	environment.fog_density = .006 if enabled else .004
	environment.ambient_light_energy = .84 if enabled else .74
	for bulb in work_lights: bulb.light_energy = 2.23 if enabled else 1.85
	if not light_mode:
		probe.intensity = .57 if enabled else .72

func quality(low):
	light_mode = low
	if dedicated: return
	sun.shadow_enabled = not low
	contacts.visible = not low
	for bulb in work_lights: bulb.visible = not low
	probe.visible = not low
	probe.intensity = .57 if dusk else .72
	for mat in weather: mat.normal_enabled = not low
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if low else Viewport.MSAA_2X

var haze = []
var plume_texture

func puff(point,velocity,tint):
	if light_mode or haze.size()>=16: return
	if plume_texture==null:
		plume_texture = GradientTexture2D.new()
		plume_texture.width = 64
		plume_texture.height = 64
		plume_texture.fill = GradientTexture2D.FILL_RADIAL
		plume_texture.fill_from = Vector2(.5,.5)
		plume_texture.fill_to = Vector2(1,.5)
		var gradient = Gradient.new()
		gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
		plume_texture.gradient = gradient
	var mist = Sprite3D.new()
	mist.texture = plume_texture
	mist.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mist.modulate = Color(tint)
	mist.layers = 2
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mist)
	mist.position = point
	mist.scale = Vector3.ONE*.15
	haze.append([mist,velocity,.57])

func impact(point,normal,finish="concrete"):
	var metal = finish=="metal"
	puff(point+normal*.07,normal*.42+Vector3.UP*.38,"bfc5cb" if metal else ("b38c58" if finish=="wood" else "cfbfa7"))
	var mark = fragment(point+normal*0.006,Vector3(.05,.05,.008),"252329")
	mark.look_at(mark.global_position+normal,Vector3.RIGHT if absf(normal.y)>.95 else Vector3.UP)
	mark.rotate_object_local(Vector3.RIGHT,PI/2)
	marks.append(mark)
	if marks.size()>(14 if light_mode else 48): marks.pop_front().queue_free()
	for i in (3 if light_mode else 8):
		var v = (normal+Vector3(randf_range(-.7,.7),randf_range(-.7,.7),randf_range(-.7,.7))).normalized()
		var spark = fragment(point+normal*.02,Vector3(.012,.012,.074 if metal else .021),"ffae42" if metal and i%2 else ("666364" if finish=="pavement" else "b09c88"))
		spark.look_at(spark.position+v,Vector3.RIGHT if absf(v.y)>.95 else Vector3.UP)
		spark.rotate_object_local(Vector3.RIGHT,PI/2)
		particles.append([spark,v*randf_range(1.4,4.7),.24])

func _process(dt):
	for i in range(haze.size()-1,-1,-1):
		var h = haze[i]
		h[2] -= dt
		h[0].position += h[1]*dt
		h[0].scale += Vector3.ONE*dt*1.65
		h[0].modulate.a = maxf(h[2],0)
		if h[2]<=0:
			h[0].queue_free()
			haze.remove_at(i)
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
