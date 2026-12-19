class_name Glow
## Shared look for magic effects: unshaded, see-through, additive, and brighter
## than white so the screen glow picks it up. Glow.material(color)


static func material(color: Color, intensity: float = 2.0, alpha: float = 1.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(color.r * intensity, color.g * intensity, color.b * intensity, alpha)
	return mat
