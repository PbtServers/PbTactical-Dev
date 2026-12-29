extends Node3D

var materials = {}
var dock
var probe
var environment
var weather = []

func collision(pos,size,barrier=false):
	var base = StaticBody3D.new()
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
	collision(Vector3(0,-.5,0),Vector3(34,1,44))
	for side in [-1,1]:
		collision(Vector3(0,3,22*side),Vector3(35,6,1))
		collision(Vector3(17*side,3,0),Vector3(1,6,44))
		for p in [Vector3(-6,1.4,10),Vector3(11,1.4,5),Vector3(4,1.4,2)]:
			collision(Vector3(p.x*side,p.y,p.z*side),Vector3(5,2.8,3))
		for p in [Vector3(6,.55,13),Vector3(-12,.55,1),Vector3(-2,.55,6)]:
			collision(Vector3(p.x*side,p.y,p.z*side),Vector3.ZERO,true)
	if dedicated: return
	dock = acquire("dock")
	add_child(dock)
	lighting()
	finish_surfaces()
	for side in [-1,1]:
		var sign = Label3D.new()
		sign.text = "DIQUE    /    07"
		sign.font_size = 100
		sign.pixel_size = .008
		sign.modulate = Color("293c48")
		sign.position = Vector3(3,3,side*21.46)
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
	sun.light_energy = 2.45
	sun.light_color = Color("ffdfab")
	sun.light_angular_distance = 1.15
	sun.directional_shadow_max_distance = 54
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_bias = .035
	sun.shadow_normal_bias = 1.1
	var sky = ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("2665a4")
	sky.sky_horizon_color = Color("ffead3")
	sky.ground_horizon_color = Color("e6d9cd")
	sky.ground_bottom_color = Color("525960")
	sky.sky_curve = .29
	sky.sun_angle_max = 12.0
	sky.sun_curve = .075
	environment.sky = Sky.new()
	environment.sky.sky_material = sky
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = .83
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.04
	environment.fog_enabled = true
	environment.fog_density = .004
	environment.fog_light_color = Color("e7e1d7")
	environment.fog_sun_scatter = .45
	probe = ReflectionProbe.new()
	probe.size = Vector3(36,16,46)
	probe.position = Vector3(0,4,0)
	probe.origin_offset = Vector3(0,-2,0)
	probe.box_projection = true
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.enable_shadows = true
	probe.cull_mask = 1
	add_child(probe)

func finish_surfaces():
	var noise = FastNoiseLite.new()
	noise.frequency = .067
	noise.fractal_octaves = 5
	var img = noise.get_seamless_image(256,256)
	img.generate_mipmaps()
	var grain = ImageTexture.create_from_image(img)
	var normal = noise.get_seamless_image(256,256)
	normal.bump_map_to_normal_map(1.2)
	normal.generate_mipmaps()
	var relief = ImageTexture.create_from_image(normal)
	for piece in dock.find_children("*","MeshInstance3D",true,false):
		for idx in piece.mesh.get_surface_count():
			var mat = piece.mesh.surface_get_material(idx)
			if not mat: continue
			if mat.resource_name in ["concrete","wall","rust","teal","iron","roof","silo"]:
				mat.normal_texture = relief
				mat.normal_scale = .68 if mat.resource_name in ["concrete","wall"] else .14
				mat.roughness_texture = grain
				mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
				mat.roughness = .95 if mat.resource_name in ["concrete","wall"] else .78
				mat.uv1_triplanar = true
				mat.uv1_world_triplanar = true
				mat.uv1_scale = Vector3.ONE*.48
			if mat.normal_texture: weather.append(mat)

func quality(low):
	light_mode = low
	if dedicated: return
	sun.shadow_enabled = not low
	probe.visible = not low
	for mat in weather: mat.normal_enabled = not low
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if low else Viewport.MSAA_2X

func impact(point,normal):
	var mark = fragment(point+normal*0.006,Vector3(.05,.05,.008),"252329")
	mark.look_at(mark.global_position+normal,Vector3.RIGHT if absf(normal.y)>.95 else Vector3.UP)
	mark.rotate_object_local(Vector3.RIGHT,PI/2)
	marks.append(mark)
	if marks.size()>(14 if light_mode else 48): marks.pop_front().queue_free()
	for i in (3 if light_mode else 8):
		var v = (normal+Vector3(randf_range(-.7,.7),randf_range(-.7,.7),randf_range(-.7,.7))).normalized()
		var spark = fragment(point+normal*.02,Vector3(.012,.012,.074),"ffae42" if i%2 else "b09c88")
		spark.look_at(spark.position+v,Vector3.RIGHT if absf(v.y)>.95 else Vector3.UP)
		spark.rotate_object_local(Vector3.RIGHT,PI/2)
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
