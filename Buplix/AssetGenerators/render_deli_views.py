"""Re-render the saved deli review scene with cameras aimed at the counter."""

from __future__ import annotations

import os
import sys

import bpy
from mathutils import Vector


def root_from_argv():
    argv = sys.argv
    argv = argv[argv.index("--") + 1 :] if "--" in argv else []
    return os.path.abspath(argv[0])


ROOT = root_from_argv()
SCENE = os.path.join(ROOT, "Blender", "Environment", "deli_review_scene.blend")
OUT = os.path.join(ROOT, "Renders", "Deli")


def look_at(cam, target):
    direction = Vector(target) - cam.location
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def main():
    bpy.ops.wm.open_mainfile(filepath=SCENE)
    os.makedirs(OUT, exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    cam = scene.camera
    if cam is None:
        cam_data = bpy.data.cameras.new("ReviewCam")
        cam = bpy.data.objects.new("ReviewCam", cam_data)
        scene.collection.objects.link(cam)
        scene.camera = cam
    cam.data.lens = 28
    views = {
        "deli_customer": ((0.0, 5.6, 1.7), (0.0, 0.3, 1.15)),
        "deli_employee": ((0.1, -3.8, 1.85), (0.0, -0.15, 1.15)),
        "deli_overhead": ((0.0, -0.1, 8.4), (0.0, 0.0, 0.6)),
        "deli_slicers": ((-3.6, -2.4, 2.15), (-2.3, -0.35, 1.25)),
        "deli_scale": ((2.8, -2.1, 1.95), (1.7, -0.3, 1.2)),
        "deli_counter_detail": ((1.4, -2.0, 1.85), (0.1, 0.05, 1.15)),
    }
    for name, (loc, target) in views.items():
        cam.location = loc
        look_at(cam, target)
        scene.render.filepath = os.path.join(OUT, name + ".png")
        bpy.ops.render.render(write_still=True)
        print("RENDER", name)


if __name__ == "__main__":
    main()
