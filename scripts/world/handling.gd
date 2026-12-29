extends RefCounted

static func pose(gun,weapon,t,kick=0.0):
	var mag = gun.get_node("Magazine")
	var support = gun.get_node("Support")
	var reach = smoothstep(.02,.29,t)*(1-smoothstep(.72,.99,t))
	var dip = smoothstep(.29,.49,t)*(1-smoothstep(.52,.72,t))
	var arc = sin(reach*PI)
	mag.position = Vector3(-.052*dip,-.245*dip,.025*dip)
	var grip = Vector3(.0,-.164,.124) if weapon==0 else Vector3(.024,-.056,.012)
	support.position = grip*reach+mag.position+Vector3(-.054,-.057,0)*arc
	support.rotation.z = -.13*arc
	if weapon==1: gun.get_node("Slide").position.z = .048*pow(kick,2)
