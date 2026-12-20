"""Batch-convert 4K Poly Haven / AmbientCG PBR textures (including .exr NormalGL/Roughness)
into crisp, game-ready 1024x1024 PNG/JPG sets in assets/environment/pbr/ for all 3 regions:
  - blossom_pond/ (grass_ground, marble_rock)
  - hollow_abyss/ (dark_rock, rock_wall, ruin_stone)
  - frozen_alps/  (ice_03, ice_04, snow_14)

Run via Blender 5.3:
    blender --background --factory-startup --python tools/convert_pbr_textures.py
"""
import os
import bpy

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SRC = os.path.join(ROOT, "art", "environment", "textures")
SRC_SUB = os.path.join(SRC, "textures")
OUT = os.path.join(ROOT, "assets", "environment", "pbr")
SIZE = 1024

JOBS = [
    # Blossom Pond
    (os.path.join(SRC_SUB, "grass_ground_diff_4k.jpg"), "blossom_pond/grass_albedo.jpg", "JPEG", False),
    (os.path.join(SRC_SUB, "grass_ground_nor_gl_4k.exr"), "blossom_pond/grass_normal.png", "PNG", True),
    (os.path.join(SRC_SUB, "grass_ground_rough_4k.exr"), "blossom_pond/grass_roughness.png", "PNG", True),
    (os.path.join(SRC_SUB, "marble_rock_01_diff_4k.jpg"), "blossom_pond/stone_albedo.jpg", "JPEG", False),
    (os.path.join(SRC_SUB, "marble_rock_01_nor_gl_4k.exr"), "blossom_pond/stone_normal.png", "PNG", True),
    (os.path.join(SRC_SUB, "marble_rock_01_rough_4k.exr"), "blossom_pond/stone_roughness.png", "PNG", True),
    # Hollow Abyss (ready for L-4!)
    (os.path.join(SRC_SUB, "dark_rock_02_diff_4k.jpg"), "hollow_abyss/dark_rock_albedo.jpg", "JPEG", False),
    (os.path.join(SRC_SUB, "dark_rock_02_nor_gl_4k.exr"), "hollow_abyss/dark_rock_normal.png", "PNG", True),
    (os.path.join(SRC_SUB, "dark_rock_02_rough_4k.exr"), "hollow_abyss/dark_rock_roughness.png", "PNG", True),
    (os.path.join(SRC_SUB, "rock_wall_10_diff_4k.jpg"), "hollow_abyss/rock_wall_albedo.jpg", "JPEG", False),
    (os.path.join(SRC_SUB, "rock_wall_10_nor_gl_4k.exr"), "hollow_abyss/rock_wall_normal.png", "PNG", True),
    (os.path.join(SRC_SUB, "rock_wall_10_rough_4k.exr"), "hollow_abyss/rock_wall_roughness.png", "PNG", True),
    # Frozen Alps (ready for Region 2!)
    (os.path.join(SRC, "Ice003_4K-JPG_Color.jpg"), "frozen_alps/ice_albedo.jpg", "JPEG", False),
    (os.path.join(SRC, "Ice003_4K-JPG_NormalGL.jpg"), "frozen_alps/ice_normal.png", "PNG", True),
    (os.path.join(SRC, "Ice003_4K-JPG_Roughness.jpg"), "frozen_alps/ice_roughness.png", "PNG", True),
    (os.path.join(SRC, "Snow014_4K-JPG_Color.jpg"), "frozen_alps/snow_albedo.jpg", "JPEG", False),
    (os.path.join(SRC, "Snow014_4K-JPG_NormalGL.jpg"), "frozen_alps/snow_normal.png", "PNG", True),
    (os.path.join(SRC, "Snow014_4K-JPG_Roughness.jpg"), "frozen_alps/snow_roughness.png", "PNG", True),
]


def main() -> None:
    scene = bpy.context.scene
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    for src_path, rel_dst, fmt, non_color in JOBS:
        if not os.path.exists(src_path):
            print(f"SKIP missing: {src_path}")
            continue
        dst_path = os.path.join(OUT, rel_dst)
        os.makedirs(os.path.dirname(dst_path), exist_ok=True)
        img = bpy.data.images.load(src_path, check_existing=False)
        if non_color:
            img.colorspace_settings.name = "Non-Color"
        img.scale(SIZE, SIZE)
        img.filepath_raw = dst_path
        img.file_format = fmt
        img.save()
        bpy.data.images.remove(img)
        print(f"OK {rel_dst} ({os.path.getsize(dst_path)} bytes)")


if __name__ == "__main__":
    main()
