"""Generate 2K (2048x1024) painterly Eastern Storm Dragon textures:
  - storm_dragon_albedo.png   (deep ocean-teal -> vibrant turquoise -> sapphire ridge + ink crevices)
  - storm_dragon_normal.png   (tangent-space normal map from overlapping sculpted scale heightfield)
  - storm_dragon_emission.png (glowing cyan scale rims + flowing spirit energy veins)

Run via Blender 5.3 Python (uses NumPy):
    blender --background --factory-startup --python tools/gen_dragon_textures.py
"""
import os
import bpy
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT_DIR = os.path.join(ROOT, "assets", "vfx", "textures")
os.makedirs(OUT_DIR, exist_ok=True)


def save_png(arr_rgba: np.ndarray, path: str, name: str) -> None:
    h, w, _ = arr_rgba.shape
    img = bpy.data.images.new(name, width=w, height=h, alpha=False)
    img.pixels.foreach_set(arr_rgba.astype(np.float32).ravel())
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)
    print(f"Saved {path} ({os.path.getsize(path)} bytes)")


def main() -> None:
    w, h = 2048, 1024
    # UV.x = 0..1 (head -> tail), UV.y = 0..1 (around circumference).
    u = np.linspace(0.0, 1.0, w, endpoint=False, dtype=np.float32)[None, :]
    v = np.linspace(0.0, 1.0, h, endpoint=False, dtype=np.float32)[:, None]

    # Overlapping scalloped Eastern dragon scale grid (46 scales long x 12 scales around).
    sx = u * 46.0
    sy = v * 12.0
    row_idx = np.floor(sy)
    sx_stagger = sx + (row_idx % 2.0) * 0.5
    fx = np.mod(sx_stagger, 1.0) - 0.5
    fy = np.mod(sy, 1.0)

    # Distance from each scale's rounded leading arc.
    d = np.sqrt((fx * 1.12) ** 2 + (fy * 0.92) ** 2)
    # Sculpted domed scale height: rises smoothly from root, sharp drop at outer lip.
    scale_body = np.clip(1.0 - (d / 0.56) ** 2.2, 0.0, 1.0)
    # Center keel ridge running down each individual scale (classic Eastern dragon detail!).
    keel = np.exp(-((fx / 0.14) ** 2)) * (1.0 - np.clip(fy / 0.65, 0.0, 1.0)) * 0.35
    # Crisp crevice groove right at the overlapping lip.
    lip_line = np.exp(-(((d - 0.52) / 0.045) ** 2))
    crevice = np.exp(-(((d - 0.56) / 0.032) ** 2))

    # Painterly brush-stroke micro-grain along the dragon's flow axis.
    grain = (
        np.sin(u * 280.0 + np.sin(v * 48.0) * 1.8) * 0.04
        + np.sin(u * 610.0 - v * 95.0) * 0.025
    )

    height = np.clip(scale_body * 0.78 + keel - crevice * 0.45 + grain, 0.0, 1.0)

    # Tangent-space normal map from heightfield via wrapped finite differences (seamless!).
    dh_dx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * 7.5
    dh_dy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * 7.5
    nx = -dh_dx
    ny = -dh_dy
    nz = np.ones_like(height)
    inv_len = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz)
    nx *= inv_len
    ny *= inv_len
    nz *= inv_len

    normal_rgba = np.ones((h, w, 4), dtype=np.float32)
    normal_rgba[:, :, 0] = nx * 0.5 + 0.5
    normal_rgba[:, :, 1] = ny * 0.5 + 0.5
    normal_rgba[:, :, 2] = nz * 0.5 + 0.5

    # Dorsal spine (near v=0.5) is deep electric sapphire-indigo; flanks are rich jade-turquoise;
    # belly (near v=0 or v=1) is luminous pale seafoam-cyan.
    spine_mask = np.exp(-(((v - 0.5) / 0.16) ** 2))
    belly_mask = np.clip(1.0 - np.abs(v - 0.5) * 2.0, 0.0, 1.0)
    belly_mask = (1.0 - belly_mask) ** 2.4

    # Base painterly colours (matching storm_r_dragon_ref.jpg!).
    deep_teal = np.array([0.02, 0.24, 0.34], dtype=np.float32)
    jade_cyan = np.array([0.04, 0.74, 0.80], dtype=np.float32)
    sapphire = np.array([0.08, 0.22, 0.72], dtype=np.float32)
    seafoam = np.array([0.52, 0.96, 0.98], dtype=np.float32)
    ink_dark = np.array([0.01, 0.06, 0.12], dtype=np.float32)

    albedo = deep_teal[None, None, :] + (jade_cyan - deep_teal)[None, None, :] * (0.25 + 0.75 * scale_body[:, :, None])
    albedo = albedo * (1.0 - spine_mask[:, :, None] * 0.65) + sapphire[None, None, :] * (spine_mask[:, :, None] * 0.65)
    albedo = albedo * (1.0 - belly_mask[:, :, None] * 0.55) + seafoam[None, None, :] * (belly_mask[:, :, None] * 0.55)
    # Dark painterly ink occlusion in every scale crevice!
    albedo = albedo * (1.0 - crevice[:, :, None] * 0.78) + ink_dark[None, None, :] * (crevice[:, :, None] * 0.78)
    # Bright cyan rim highlight on each scale lip & keel.
    albedo = np.clip(albedo + seafoam[None, None, :] * (lip_line[:, :, None] * 0.32 + keel[:, :, None] * 0.28), 0.0, 1.0)

    albedo_rgba = np.ones((h, w, 4), dtype=np.float32)
    albedo_rgba[:, :, :3] = albedo

    # Emission mask: glowing scale lips + electric energy veins coursing along flanks + hotter head (u->0).
    vein_wave = np.sin(u * 26.0 + np.sin(v * 14.0) * 1.4)
    vein = np.clip(1.0 - np.abs(vein_wave) / 0.12, 0.0, 1.0) ** 2.2
    head_heat = np.clip(1.25 - u * 0.65, 0.45, 1.25)
    em_strength = np.clip((lip_line * 0.85 + keel * 0.45 + vein * 0.55) * head_heat, 0.0, 1.0)

    em_rgba = np.ones((h, w, 4), dtype=np.float32)
    em_rgba[:, :, 0] = np.clip(em_strength * 0.38, 0.0, 1.0)
    em_rgba[:, :, 1] = np.clip(em_strength * 0.94, 0.0, 1.0)
    em_rgba[:, :, 2] = np.clip(em_strength * 1.00, 0.0, 1.0)

    save_png(albedo_rgba, os.path.join(OUT_DIR, "storm_dragon_albedo.png"), "storm_dragon_albedo")
    save_png(normal_rgba, os.path.join(OUT_DIR, "storm_dragon_normal.png"), "storm_dragon_normal")
    save_png(em_rgba, os.path.join(OUT_DIR, "storm_dragon_emission.png"), "storm_dragon_emission")


if __name__ == "__main__":
    main()
