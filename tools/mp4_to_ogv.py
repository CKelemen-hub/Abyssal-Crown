"""Convert an MP4 video to Godot-native Ogg Theora (.ogv) using Blender's VSE.

Usage:
    blender --background --factory-startup --python tools/mp4_to_ogv.py -- <input.mp4> <output.ogv>
"""
import os
import sys
import bpy


def main() -> None:
    if "--" not in sys.argv:
        raise SystemExit("Usage: blender --background --factory-startup --python tools/mp4_to_ogv.py -- <in.mp4> <out.ogv>")
    args = sys.argv[sys.argv.index("--") + 1:]
    if len(args) < 2:
        raise SystemExit("Need <input.mp4> and <output.ogv>")
    src = os.path.abspath(args[0])
    dst = os.path.abspath(args[1])
    os.makedirs(os.path.dirname(dst), exist_ok=True)

    scene = bpy.context.scene
    scene.sequence_editor_create()
    se = scene.sequence_editor
    strips = se.strips if hasattr(se, "strips") else se.sequences

    movie = strips.new_movie("CutsceneVideo", src, channel=2, frame_start=1)
    has_audio = False
    try:
        strips.new_sound("CutsceneAudio", src, channel=1, frame_start=1)
        has_audio = True
    except Exception:
        has_audio = False

    # Match source resolution (capped at 1280x720 for snappy cut-in playback & small file size).
    elem = movie.elements[0] if movie.elements else None
    w = getattr(elem, "orig_width", 1280) or 1280
    h = getattr(elem, "orig_height", 720) or 720
    if w > 1280:
        scale = 1280.0 / w
        w = 1280
        h = int(round(h * scale / 2.0) * 2)

    fps = getattr(movie, "fps", 24.0) or 24.0
    scene.render.fps = int(round(fps))
    scene.render.fps_base = 1.0
    scene.render.resolution_x = w
    scene.render.resolution_y = h
    scene.render.resolution_percentage = 100
    scene.frame_start = 1
    scene.frame_end = max(1, int(movie.frame_final_duration))

    # Avoid ACES/AgX tone-mapping washing out pre-graded MP4 colours.
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"

    scene.render.image_settings.media_type = "VIDEO"
    scene.render.ffmpeg.format = "OGG"
    scene.render.ffmpeg.codec = "THEORA"
    scene.render.ffmpeg.constant_rate_factor = "HIGH"
    scene.render.ffmpeg.audio_codec = "VORBIS" if has_audio else "NONE"
    scene.render.ffmpeg.audio_bitrate = 160
    scene.render.filepath = dst
    scene.render.use_file_extension = False

    print(f"Converting {src} -> {dst} ({w}x{h} @ {scene.render.fps}fps, {scene.frame_end} frames, audio={has_audio})")
    bpy.ops.render.render(animation=True)
    print(f"Done: {dst} ({os.path.getsize(dst)} bytes)")


if __name__ == "__main__":
    main()
