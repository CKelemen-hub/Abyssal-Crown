// Vefects - SH_Vefects_Impact_Frame_Advanced_01_Always: alpha blended, back faces culled, drawn on top of everything (no depth test), regular meshes (MeshInstance3D).
shader_type spatial;
render_mode unshaded, skip_vertex_transform, depth_draw_never, depth_test_disabled, blend_mix, cull_back;

#define VFX_STATIC_MESH
#include "res://Vefects/Easy Impact Frames/Shared/Shaders/SH_Vefects_Impact_Frame_Advanced_01_Always.gdshaderinc"
