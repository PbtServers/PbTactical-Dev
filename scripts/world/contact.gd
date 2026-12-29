extends RefCounted

# Batch soft contact shadows on the deck. UV2 carries the footprint in metres.
static func build(yard):
	var surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for node in yard.get_children():
		if not node is StaticBody3D or node.position.y<0: continue
		var shape = node.get_child(0).shape
		var size = Vector2(3,1.28)
		if shape is BoxShape3D:
			if node.position.y-shape.size.y*.5>.1: continue
			size = Vector2(shape.size.x,shape.size.z)
		elif shape is CylinderShape3D:
			size = Vector2(-shape.radius*2,shape.radius*2)
		var extent = size.abs()*.5+Vector2.ONE*.52
		for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,-1),Vector2(1,1),Vector2(-1,1)]:
			var offset = corner*extent
			surface.set_uv(offset)
			surface.set_uv2(size*.5)
			surface.add_vertex(Vector3(node.position.x+offset.x,.014,node.position.z+offset.y))
	var mesh = MeshInstance3D.new()
	mesh.mesh = surface.commit()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material = ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment() {
	vec2 d = abs(UV) - abs(UV2);
	float edge = UV2.x < 0.0 ? length(UV)-UV2.y : length(max(d,vec2(0.0)));
	float shade = 1.0-smoothstep(0.0,0.51,edge);
	ALBEDO = vec3(0.012,0.015,0.019);
	ALPHA = 0.51*shade*shade;
}"""
	mesh.material_override = material
	yard.add_child(mesh)
	return mesh
