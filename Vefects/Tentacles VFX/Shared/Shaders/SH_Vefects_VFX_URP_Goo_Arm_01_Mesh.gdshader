// Vefects - SH_Vefects_VFX_URP_Goo_Arm_01: opaque, back faces culled, regular meshes (MeshInstance3D).
// The Unity Forward pass hard-codes Blend One Zero, ZWrite On and Cull Back. Lit by the scene lights, casts and
// receives shadows (the shadow pass uses the same vertex offset).
shader_type spatial;
render_mode skip_vertex_transform, depth_draw_opaque, cull_back;

#define VFX_STATIC_MESH
#define VFX_LIT
#define VFX_NO_SCENE_DEPTH
#include "res://Vefects/Tentacles VFX/Shared/Shaders/SH_Vefects_VFX_URP_Goo_Arm_01.gdshaderinc"
