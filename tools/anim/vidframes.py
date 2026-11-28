"""Anim Lab: frames out of a Studio video_capture (review E11: judge reload timing at full speed, not from frozen frames).
blender -b --factory-startup --python tools/anim/vidframes.py -- <video.mp4> <outdir> [n=16] [first last]  (a frame range: every frame)
Blender's own ffmpeg reads the mp4 through the sequencer; writes n evenly spaced frames as f_XXX.png (3 digits: they sort) plus fps.txt."""
import sys, os
import bpy

a = sys.argv[sys.argv.index("--") + 1:]
video, out = a[0], a[1]
n = int(a[2]) if len(a) > 2 else 16
os.makedirs(out, exist_ok=True)
sc = bpy.context.scene
if not sc.sequence_editor:
    sc.sequence_editor_create()
ed = sc.sequence_editor
strips = ed.strips if hasattr(ed, "strips") else ed.sequences  # Blender 4.4+ renamed sequences -> strips
strip = strips.new_movie("v", video, channel=1, frame_start=1)
clip = bpy.data.movieclips.load(video)
w, h = clip.size
fps = clip.fps or 30
total = strip.frame_final_duration
sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = w // 2, h // 2, 100
sc.render.image_settings.file_format = "PNG"
sc.frame_start, sc.frame_end = 1, total
frames = list(range(int(a[3]), int(a[4]) + 1)) if len(a) > 4 else [1 + round(i * (total - 1) / max(1, n - 1)) for i in range(n)]
for i, f in enumerate(frames):
    sc.frame_set(f)
    sc.render.filepath = os.path.join(out, "f_%03d.png" % i)
    bpy.ops.render.render(write_still=True)
open(os.path.join(out, "fps.txt"), "w").write("%s %s" % (fps, total))
print("VIDFRAMES", total, "frames at", fps, "fps ->", out)
