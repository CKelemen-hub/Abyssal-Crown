// Vefects - SH_Vefects_Candle_Wax_VC_01: opaque lit, back faces culled, regular meshes (MeshInstance3D).
shader_type spatial;
render_mode skip_vertex_transform, depth_draw_opaque, cull_back;

#define VFX_LIT
#define VFX_STATIC_MESH
#include "res://Vefects/Candle VFX/Shared/Shaders/SH_Vefects_Candle_Wax_VC_01.gdshaderinc"
