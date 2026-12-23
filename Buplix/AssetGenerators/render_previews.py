"""Re-render asset previews from saved .blend files with framed cameras and albedo textures."""

from __future__ import annotations

import math
import os
import sys

import bpy
from mathutils import Vector


def root_from_argv():
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1 :]
    else:
        argv = []
    if len(argv) < 1:
        raise SystemExit("usage: render_previews.py -- <Buplix root>")
    return os.path.abspath(argv[0])


ROOT = root_from_argv()
FOLDERS = (
    "Bread",
    "Meats",
    "Cheeses",
    "Vegetables",
    "Equipment",
    "Packaging",
    "Characters",
    "Environment",
    "Ingredients",
)


def find_blend(asset_id: str) -> str | None:
    for folder in FOLDERS:
        candidate = os.path.join(ROOT, "Blender", folder, asset_id + ".blend")
        if os.path.exists(candidate):
            return candidate
    return None


def apply_albedo(asset_id: str):
    texture = os.path.join(ROOT, "Textures", asset_id + "_albedo.png")
    if not os.path.exists(texture):
        return
    image = bpy.data.images.load(texture)
    for obj in bpy.context.scene.objects:
        if obj.type != "MESH":
            continue
        if not obj.data.materials:
            mat = bpy.data.materials.new(asset_id + "_preview")
            mat.use_nodes = True
            obj.data.materials.append(mat)
        for mat in obj.data.materials:
            if mat is None:
                continue
            mat.use_nodes = True
            nodes = mat.node_tree.nodes
            links = mat.node_tree.links
            bsdf = nodes.get("Principled BSDF")
            if bsdf is None:
                continue
            tex = nodes.new("ShaderNodeTexImage")
            tex.image = image
            links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])


def frame_camera():
    meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    if not meshes:
        return
    min_c = Vector((1e9, 1e9, 1e9))
    max_c = Vector((-1e9, -1e9, -1e9))
    for obj in meshes:
        for corner in obj.bound_box:
            world = obj.matrix_world @ Vector(corner)
            min_c = Vector((min(min_c.x, world.x), min(min_c.y, world.y), min(min_c.z, world.z)))
            max_c = Vector((max(max_c.x, world.x), max(max_c.y, world.y), max(max_c.z, world.z)))
    center = (min_c + max_c) * 0.5
    size = max((max_c - min_c).length, 0.2)
    cam_data = bpy.data.cameras.new("PreviewCam")
    cam = bpy.data.objects.new("PreviewCam", cam_data)
    bpy.context.scene.collection.objects.link(cam)
    bpy.context.scene.camera = cam
    cam.location = center + Vector((size * 0.9, -size * 1.15, size * 0.55))
    direction = center - cam.location
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    light_data = bpy.data.lights.new("Key", "AREA")
    light_data.energy = 400
    light_data.size = size
    light = bpy.data.objects.new("Key", light_data)
    bpy.context.scene.collection.objects.link(light)
    light.location = center + Vector((size, -size, size * 1.4))
    fill_data = bpy.data.lights.new("Fill", "AREA")
    fill_data.energy = 120
    fill_data.size = size
    fill = bpy.data.objects.new("Fill", fill_data)
    bpy.context.scene.collection.objects.link(fill)
    fill.location = center + Vector((-size, -size * 0.4, size))


def render_one(asset_id: str):
    blend = find_blend(asset_id)
    if not blend:
        print("missing blend", asset_id)
        return
    bpy.ops.wm.open_mainfile(filepath=blend)
    apply_albedo(asset_id)
    frame_camera()
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 12
    scene.render.resolution_x = 640
    scene.render.resolution_y = 480
    scene.render.film_transparent = False
    scene.render.filepath = os.path.join(ROOT, "Renders", asset_id + ".png")
    world = bpy.data.worlds.new("PreviewWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.62, 0.64, 0.63, 1)
        bg.inputs[1].default_value = 0.6
    bpy.ops.render.render(write_still=True)
    print("rendered", asset_id)


def main():
    render_dir = os.path.join(ROOT, "Renders")
    os.makedirs(render_dir, exist_ok=True)
    ids = []
    for folder in FOLDERS:
        path = os.path.join(ROOT, "Blender", folder)
        if not os.path.isdir(path):
            continue
        for name in os.listdir(path):
            if name.endswith(".blend"):
                ids.append(name[:-6])
    for asset_id in sorted(ids):
        render_one(asset_id)


if __name__ == "__main__":
    main()
