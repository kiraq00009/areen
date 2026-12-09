extends Node3D
# الساحة: سماء مرسومة + أرض حجر بعروق حمم + إضاءة غروب + توهّج
var cam: Camera3D

func _ready() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = load("res://assets/env/sky.jpg")
	pm.energy_multiplier = 1.1
	sky.sky_material = pm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.sky_rotation = Vector3(0, deg_to_rad(-30), 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.15
	env.glow_hdr_threshold = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color(0.45, 0.25, 0.4)
	env.fog_density = 0.006
	env.fog_sky_affect = 0.0
	env.fog_light_color = Color(0.5, 0.32, 0.4)
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.82, 0.62)
	sun.light_energy = 2.2
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	sun.rotation_degrees = Vector3(-48, 35, 0)
	add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.55, 0.6, 1.0)
	rim.light_energy = 0.9
	rim.rotation_degrees = Vector3(-25, 200, 0)
	add_child(rim)

	# الأرض
	var floor_tex: Texture2D = load("res://assets/env/floor.jpg")
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = floor_tex
	mat.uv1_scale = Vector3(3, 3, 3)
	mat.roughness = 0.85
	mat.emission_enabled = true
	mat.emission_texture = floor_tex
	mat.emission = Color(1.0, 0.45, 0.1)
	mat.emission_energy_multiplier = 0.22
	mat.albedo_color = Color(0.62, 0.58, 0.62)
	mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 7.5; cyl.bottom_radius = 7.9; cyl.height = 0.5; cyl.radial_segments = 64
	disc.mesh = cyl
	disc.material_override = mat
	disc.position.y = -0.25
	add_child(disc)
	var outer := MeshInstance3D.new()
	var pl := PlaneMesh.new(); pl.size = Vector2(120, 120)
	outer.mesh = pl
	var om := StandardMaterial3D.new(); om.albedo_texture = floor_tex; om.uv1_scale = Vector3(24, 24, 24); om.albedo_color = Color(0.35, 0.3, 0.35)
	outer.material_override = om
	outer.position.y = -0.5
	add_child(outer)
	# حلقة رموز متوهّجة على حافّة الساحة
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 6.9; tm.outer_radius = 7.1; tm.rings = 96
	ring.mesh = tm
	var rm := StandardMaterial3D.new(); rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; rm.albedo_color = Color(1.0, 0.6, 0.2); rm.emission_enabled = true; rm.emission = Color(1, 0.5, 0.1); rm.emission_energy_multiplier = 3.0
	ring.material_override = rm
	ring.scale.y = 0.05
	ring.position.y = 0.02
	add_child(ring)
	# مشاعل
	for k in 6:
		var a := TAU * float(k) / 6.0 + 0.5
		var p := Vector3(sin(a) * 8.6, 0, cos(a) * 8.6)
		var pillar := MeshInstance3D.new()
		var pc := CylinderMesh.new(); pc.top_radius = 0.35; pc.bottom_radius = 0.5; pc.height = 3.4
		pillar.mesh = pc
		var pmat := StandardMaterial3D.new(); pmat.albedo_texture = floor_tex; pmat.albedo_color = Color(0.6, 0.55, 0.6)
		pillar.material_override = pmat
		pillar.position = p + Vector3(0, 1.4, 0)
		add_child(pillar)
		var fire := OmniLight3D.new()
		fire.light_color = Color(1, 0.55, 0.2); fire.light_energy = 3.0; fire.omni_range = 7.0
		fire.position = p + Vector3(0, 3.4, 0)
		add_child(fire)
		var flame := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.25; sm.height = 0.5; flame.mesh = sm
		var fm := StandardMaterial3D.new(); fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; fm.albedo_color = Color(1, 0.6, 0.2); fm.emission_enabled = true; fm.emission = Color(1, 0.5, 0.1); fm.emission_energy_multiplier = 4.0
		flame.material_override = fm; flame.position = fire.position
		add_child(flame)

	cam = Camera3D.new()
	cam.fov = 46
	add_child(cam)
	set_camera(Vector3(3.6, 4.2, 7.6), Vector3(0, 1.0, -0.2))

func set_camera(pos: Vector3, look: Vector3) -> void:
	cam.position = pos
	cam.look_at(look)
