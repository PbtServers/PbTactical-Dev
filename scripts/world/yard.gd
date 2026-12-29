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
	env.environment.ambient_light_energy = 0.65
	add_child(env)
	var sun = DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-52,-34,0)
	sun.light_energy = 1.15
	box(self,Vector3(0,-0.5,0),Vector3(34,1,44),"56636c",true)
	for i in [-1,1]:
		var color = "087988" if i==1 else "cf5624"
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
	box(actor,Vector3(0,1.12,0),Vector3(0.66,0.8,0.48),"e85427" if team else "04acb4")
	box(actor,Vector3(0,1.66,0),Vector3(0.44,0.36,0.43),"273744")
	box(actor,Vector3(0,1.68,-0.22),Vector3(0.37,0.11,0.04),"ffb731")
	for i in [-1,1]:
		box(actor,Vector3(i*0.17,0.38,0),Vector3(0.25,0.76,0.32),"273744")
	return actor

func rifle(camera):
	var gun = Node3D.new()
	camera.add_child(gun)
	box(gun,Vector3.ZERO,Vector3(0.12,0.14,0.48),"253440")
	box(gun,Vector3(0,0.02,-0.35),Vector3(0.095,0.1,0.3),"405764")
	box(gun,Vector3(0,0.02,-0.56),Vector3(0.05,0.05,0.17),"1c2933")
	box(gun,Vector3(0,-0.11,-0.07),Vector3(0.08,0.24,0.11),"14202b")
	box(gun,Vector3(0,0.08,0),Vector3(0.08,0.03,0.45),"111f29")
	box(gun,Vector3(0,0.11,-0.45),Vector3(0.014,0.06,0.02),"ff8232")
	box(gun,Vector3(0,0,0.145),Vector3(0.123,0.143,0.032),"f98a41")
	return gun

func secondary(camera,baton):
	var model = Node3D.new()
	camera.add_child(model)
	if baton:
		box(model,Vector3(0,0.1,0),Vector3(0.065,0.61,0.065),"26394a")
		box(model,Vector3(0,0.38,0),Vector3(0.07,0.04,0.07),"ffb340")
		box(model,Vector3(0,-0.02,0),Vector3(0.12,0.04,0.12),"0f1d2b")
	else:
		box(model,Vector3(0,0,0.06),Vector3(0.085,0.105,0.34),"253441")
		box(model,Vector3(0,0.05,0.06),Vector3(0.094,0.045,0.35),"637888")
		box(model,Vector3(0,-0.1,0.16),Vector3(0.085,0.18,0.12),"172536")
		box(model,Vector3(0,0.085,-0.08),Vector3(0.012,0.028,0.025),"70f5d2")
	return model
