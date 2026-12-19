class_name Toon
## Makes cel-shaded materials with an ink outline: the shared look of every
## character and enemy, so models from different sources still match.

const SHADER := preload("res://core/feel/shaders/toon.gdshader")
const OUTLINE_SHADER := preload("res://core/feel/shaders/outline.gdshader")

static var _outline: ShaderMaterial


static func material(color: Color, rim_color: Color, rim_strength: float = 0.8, outline: bool = true) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("albedo", color)
	mat.set_shader_parameter("rim_color", rim_color)
	mat.set_shader_parameter("rim_strength", rim_strength)
	if outline:
		mat.next_pass = outline_material()
	return mat


## Adds a steady glow (for energy limbs, gems, trims).
static func glowing(color: Color, glow: Color, energy: float, rim_color: Color = Color.WHITE, outline: bool = true) -> ShaderMaterial:
	var mat := material(color, rim_color, 0.5, outline)
	mat.set_shader_parameter("emission_color", glow)
	mat.set_shader_parameter("emission_energy", energy)
	return mat


static func outline_material() -> ShaderMaterial:
	if _outline == null:
		_outline = ShaderMaterial.new()
		_outline.shader = OUTLINE_SHADER
	return _outline
