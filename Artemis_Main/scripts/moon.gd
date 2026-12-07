extends MeshInstance3D

@export var displacement_strength: float = 0.05

func _ready():
	# Ensure the sphere has enough subdivisions for displacement
	var sphere_mesh = SphereMesh.new()
	sphere_mesh.radius = 4.0
	sphere_mesh.height = 8.0
	sphere_mesh.radial_segments = 128
	sphere_mesh.rings = 64
	mesh = sphere_mesh

	# Create and assign the shader material
	var shader = load("res://shaders/moon_material.gdshader")
	var material = ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("moon_texture", load("res://textures/moon_diffuse.jpg"))
	material.set_shader_parameter("displacement_map", load("res://textures/moon_displacement.jpg"))
	material.set_shader_parameter("displacement_strength", displacement_strength)
	set_surface_override_material(0, material)
