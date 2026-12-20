// Vefects - SH_Vefects_VFX_Glass_01: alpha blended lit, back faces culled.
shader_type spatial;
render_mode skip_vertex_transform, depth_draw_never, blend_mix, cull_back;

#define VFX_LIT
#include "res://Vefects/Candle VFX/Shared/Shaders/SH_Vefects_VFX_Glass_01.gdshaderinc"
