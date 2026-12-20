// Vefects - SH_Vefects_URP_Candle_Flame_01: additive, back faces culled.
shader_type spatial;
render_mode unshaded, skip_vertex_transform, depth_draw_never, blend_add, cull_back;

#define VFX_BLEND_ADD
#include "res://Vefects/Candle VFX/Shared/Shaders/SH_Vefects_URP_Candle_Flame_01.gdshaderinc"
