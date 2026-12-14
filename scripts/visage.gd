extends RefCounted
## Tete avec une vraie photo de visage collee sur le devant.
## La photo (ovale, fond transparent) est projetee sur l'avant de la sphere,
## le reste de la tete prend la couleur de la peau et des cheveux.

const SHADER_CODE := """
shader_type spatial;
render_mode cull_back;

uniform sampler2D face : source_color, filter_linear_mipmap;
uniform vec3 skin : source_color = vec3(0.72, 0.55, 0.42);
uniform vec3 hair : source_color = vec3(0.1, 0.09, 0.08);
uniform float half_w = 0.13;
uniform float half_h = 0.15;

varying vec3 lp;
varying vec3 ln;

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}

void fragment() {
	vec2 uv = vec2(0.5 + lp.x / (half_w * 2.0), 0.5 - lp.y / (half_h * 2.0));
	vec4 f = texture(face, uv);
	float front = smoothstep(0.05, 0.45, -ln.z);
	float hair_w = clamp(smoothstep(0.1, 0.7, lp.y / half_h) + smoothstep(0.15, 0.7, ln.z) * 0.9, 0.0, 1.0);
	vec3 base = mix(skin, hair, hair_w);
	ALBEDO = mix(base, f.rgb, f.a * front);
	ROUGHNESS = 0.85;
}
"""

static var _shader: Shader

## Fabrique une tete (ellipsoide) avec la photo du visage tournee vers -Z.
static func make_head(tex: Texture2D, radius: float, height: float, skin: Color, hair: Color) -> MeshInstance3D:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 32
	mesh.rings = 20
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("face", tex)
	mat.set_shader_parameter("skin", skin)
	mat.set_shader_parameter("hair", hair)
	mat.set_shader_parameter("half_w", radius)
	mat.set_shader_parameter("half_h", height * 0.5)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	return mi
