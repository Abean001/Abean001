"""
Build a review scene of the Buplix deli from the original generated assets,
improve a few equipment meshes, and render multiple perspectives.

Run:
  blender --background --python AssetGenerators/build_deli_scene.py -- --root <Buplix>
"""

from __future__ import annotations

import argparse
import base64
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector


def parse_args():
    argv = sys.argv
    argv = argv[argv.index("--") + 1 :] if "--" in argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", required=True)
    return parser.parse_args(argv)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 20
    scene.render.resolution_x = 960
    scene.render.resolution_y = 540
    scene.render.film_transparent = False
    scene.render.image_settings.file_format = "PNG"
    world = bpy.data.worlds.new("DeliWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.55, 0.58, 0.56, 1)
        bg.inputs[1].default_value = 0.7


def link(obj):
    bpy.context.scene.collection.objects.link(obj)
    return obj


def material(name, color, roughness=0.45, metallic=0.0, alpha=1.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if alpha < 1 and "Alpha" in bsdf.inputs:
        bsdf.inputs["Alpha"].default_value = alpha
        mat.blend_method = "BLEND"
    return mat


def assign(obj, mat):
    obj.data.materials.clear()
    obj.data.materials.append(mat)


def mesh_object(name, bm, mat):
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = link(bpy.data.objects.new(name, mesh))
    assign(obj, mat)
    for poly in obj.data.polygons:
        poly.use_smooth = True
    return obj


def add_box(bm, sx, sy, sz, loc):
    geom = bmesh.ops.create_cube(bm, size=1.0)
    for vert in geom["verts"]:
        vert.co.x = vert.co.x * sx + loc[0]
        vert.co.y = vert.co.y * sy + loc[1]
        vert.co.z = vert.co.z * sz + loc[2]


def bevel_object(obj, width=0.008):
    mod = obj.modifiers.new("Bevel", "BEVEL")
    mod.width = width
    mod.segments = 2
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    obj.select_set(False)


def unwrap(obj):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")
    obj.select_set(False)


def write_solid_texture(root, texture_name, color, size=64):
    rgba = bytearray()
    pixel = bytes(
        (
            max(0, min(255, int(color[0] * 255))),
            max(0, min(255, int(color[1] * 255))),
            max(0, min(255, int(color[2] * 255))),
            255,
        )
    )
    rgba.extend(pixel * (size * size))
    mesh_dir = os.path.join(root, "Exports", "Meshes")
    tex_dir = os.path.join(root, "Textures")
    os.makedirs(mesh_dir, exist_ok=True)
    os.makedirs(tex_dir, exist_ok=True)
    rgba_path = os.path.join(mesh_dir, texture_name + ".rgba")
    with open(rgba_path, "wb") as handle:
        handle.write(rgba)
    image = bpy.data.images.new(texture_name, width=size, height=size, alpha=True)
    pixels = []
    for _ in range(size * size):
        pixels.extend((color[0], color[1], color[2], 1.0))
    image.pixels = pixels
    image.filepath_raw = os.path.join(tex_dir, texture_name + ".png")
    image.file_format = "PNG"
    image.save()
    return size


def export_mesh_modules(obj, root, asset_id, color):
    if not obj.data.uv_layers:
        unwrap(obj)
    texture_name = asset_id + "_albedo"
    texture_size = write_solid_texture(root, texture_name, color)
    depsgraph = bpy.context.evaluated_depsgraph_get()
    eval_obj = obj.evaluated_get(depsgraph)
    mesh = eval_obj.to_mesh()
    mesh.calc_loop_triangles()
    uv_layer = mesh.uv_layers.active
    positions = []
    uvs = []
    tris = []
    vert_map = {}
    for tri in mesh.loop_triangles:
        face = []
        for loop_index in tri.loops:
            loop = mesh.loops[loop_index]
            uv = uv_layer.data[loop_index].uv if uv_layer else Vector((0.0, 0.0))
            key = (loop.vertex_index, round(uv.x, 5), round(uv.y, 5))
            if key not in vert_map:
                co = mesh.vertices[loop.vertex_index].co
                positions.extend((round(co.x, 5), round(co.z, 5), round(-co.y, 5)))
                uvs.extend((round(uv.x, 5), round(1.0 - uv.y, 5)))
                vert_map[key] = len(vert_map)
            face.append(vert_map[key])
        tris.extend((face[0], face[2], face[1]))
    eval_obj.to_mesh_clear()
    payload = {
        "id": asset_id,
        "texture": texture_name,
        "textureSize": texture_size,
        "positions": positions,
        "uvs": uvs,
        "triangles": tris,
        "vertexCount": len(vert_map),
        "triangleCount": len(tris) // 3,
    }
    json_path = os.path.join(root, "Exports", "Meshes", asset_id + ".json")
    with open(json_path, "w", encoding="utf-8") as handle:
        json.dump(payload, handle)
    with open(os.path.join(root, "Exports", "Meshes", texture_name + ".rgba"), "rb") as handle:
        encoded = base64.b64encode(handle.read()).decode("ascii")

    def fmt(values):
        return ",".join(str(v) for v in values)

    body = (
        "-- Generated by AssetGenerators/build_deli_scene.py. Do not edit by hand.\n"
        "return {\n"
        f'\tid = "{asset_id}",\n'
        f'\ttexture = "{texture_name}",\n'
        f'\ttextureSize = {texture_size},\n'
        f'\tvertexCount = {payload["vertexCount"]},\n'
        f'\ttriangleCount = {payload["triangleCount"]},\n'
        f"\tpositions = {{ {fmt(payload['positions'])} }},\n"
        f"\tuvs = {{ {fmt(payload['uvs'])} }},\n"
        f"\ttriangles = {{ {fmt(payload['triangles'])} }},\n"
        f'\trgba = "{encoded}",\n'
        "}\n"
    )
    luau_dir = os.path.join(root, "Roblox", "src", "Shared", "Assets", "Meshes")
    os.makedirs(luau_dir, exist_ok=True)
    with open(os.path.join(luau_dir, asset_id + ".luau"), "w", encoding="utf-8") as handle:
        handle.write(body)
    return payload


def save_single_blend(obj, filepath):
    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    bpy.data.libraries.write(filepath, {obj}, fake_user=True)


def save_asset(obj, root, folder, asset_id, color):
    blend_dir = os.path.join(root, "Blender", folder)
    fbx_dir = os.path.join(root, "Exports", "Fbx")
    os.makedirs(blend_dir, exist_ok=True)
    os.makedirs(fbx_dir, exist_ok=True)
    unwrap(obj)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.fbx(
        filepath=os.path.join(fbx_dir, asset_id + ".fbx"),
        use_selection=True,
        apply_scale_options="FBX_SCALE_ALL",
        axis_forward="-Z",
        axis_up="Y",
        mesh_smooth_type="FACE",
        path_mode="COPY",
        embed_textures=True,
    )
    obj.select_set(False)
    payload = export_mesh_modules(obj, root, asset_id, color)
    save_single_blend(obj, os.path.join(blend_dir, asset_id + ".blend"))
    return payload


def build_counter():
    bm = bmesh.new()
    add_box(bm, 3.6, 0.92, 0.88, (0, 0, 0.44))
    add_box(bm, 3.72, 1.02, 0.05, (0, 0, 0.91))
    # recessed toe kick
    add_box(bm, 3.4, 0.08, 0.08, (0, -0.42, 0.04))
    obj = mesh_object("equip_counter", bm, material("steel", (0.62, 0.65, 0.67), 0.28, 0.85))
    bevel_object(obj, 0.012)
    return obj


def build_slicer(name, accent):
    bm = bmesh.new()
    add_box(bm, 0.74, 0.54, 0.12, (0, 0, 0.06))
    add_box(bm, 0.16, 0.40, 0.42, (-0.24, 0.02, 0.32))
    add_box(bm, 0.30, 0.24, 0.025, (0.16, -0.10, 0.26))
    add_box(bm, 0.035, 0.035, 0.18, (0.30, -0.20, 0.36))
    add_box(bm, 0.02, 0.30, 0.24, (0.01, 0.0, 0.34))
    blade = bmesh.ops.create_cone(bm, cap_ends=True, segments=48, radius1=0.165, radius2=0.165, depth=0.01)
    for vert in blade["verts"]:
        vert.co = Vector((vert.co.z - 0.06, vert.co.y, vert.co.x + 0.40))
    knob = bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=0.028, radius2=0.028, depth=0.035)
    for vert in knob["verts"]:
        vert.co.x += 0.32
        vert.co.z += 0.16
    obj = mesh_object(name, bm, material(name + "_mat", accent, 0.3, 0.72))
    bevel_object(obj, 0.004)
    return obj


def build_scale():
    bm = bmesh.new()
    add_box(bm, 0.42, 0.34, 0.08, (0, 0, 0.04))
    add_box(bm, 0.36, 0.30, 0.012, (0, 0.01, 0.09))
    add_box(bm, 0.28, 0.018, 0.17, (0, -0.13, 0.20))
    add_box(bm, 0.18, 0.016, 0.11, (0, 0.17, 0.22))
    add_box(bm, 0.07, 0.05, 0.02, (0.15, -0.08, 0.07))
    add_box(bm, 0.09, 0.04, 0.012, (-0.14, -0.12, 0.085))
    obj = mesh_object("equip_scale", bm, material("scale", (0.16, 0.17, 0.18), 0.38, 0.4))
    bevel_object(obj, 0.003)
    return obj


def build_case():
    bm = bmesh.new()
    add_box(bm, 1.6, 0.7, 1.1, (0, 0, 0.55))
    add_box(bm, 1.5, 0.04, 0.7, (0, -0.34, 0.85))
    obj = mesh_object("equip_display_case", bm, material("case", (0.75, 0.78, 0.8), 0.2, 0.6))
    bevel_object(obj, 0.01)
    return obj


def build_sneeze_guard():
    bm = bmesh.new()
    add_box(bm, 3.4, 0.02, 0.42, (0, 0, 0.21))
    obj = mesh_object("equip_sneeze_guard", bm, material("glass", (0.75, 0.85, 0.88), 0.05, 0.0, 0.35))
    return obj


def build_bread_rack():
    bm = bmesh.new()
    add_box(bm, 0.9, 0.4, 0.04, (0, 0, 0.7))
    add_box(bm, 0.9, 0.4, 0.04, (0, 0, 1.05))
    add_box(bm, 0.04, 0.4, 1.1, (-0.43, 0, 0.55))
    add_box(bm, 0.04, 0.4, 1.1, (0.43, 0, 0.55))
    obj = mesh_object("equip_bread_rack", bm, material("rack", (0.55, 0.57, 0.58), 0.35, 0.7))
    return obj


def build_toaster():
    bm = bmesh.new()
    add_box(bm, 0.55, 0.42, 0.32, (0, 0, 0.16))
    add_box(bm, 0.42, 0.02, 0.18, (0, -0.22, 0.18))
    obj = mesh_object("equip_toaster", bm, material("toaster", (0.35, 0.36, 0.37), 0.32, 0.65))
    bevel_object(obj, 0.006)
    return obj


def append_blend(path, asset_id, location, rotation_z=0.0, rotation_x=0.0):
    if not os.path.exists(path):
        return None
    with bpy.data.libraries.load(path, link=False) as (data_from, data_to):
        names = [name for name in data_from.objects if name == asset_id or name.startswith(asset_id)]
        if not names and data_from.objects:
            names = [data_from.objects[0]]
        data_to.objects = names
    placed = None
    for obj in data_to.objects:
        if obj is None:
            continue
        bpy.context.scene.collection.objects.link(obj)
        obj.location = location
        obj.rotation_euler[0] = rotation_x
        obj.rotation_euler[2] = rotation_z
        placed = obj
    return placed


def add_lights():
    for i, loc in enumerate(((-4, -2, 3.2), (0, -1, 3.2), (4, -1, 3.2), (0, 3, 3.0))):
        data = bpy.data.lights.new(f"Fluoro{i}", "AREA")
        data.energy = 250
        data.size = 1.4
        data.color = (0.95, 0.97, 1.0)
        lamp = link(bpy.data.objects.new(f"Fluoro{i}", data))
        lamp.location = loc


def look_at(cam, target):
    direction = Vector(target) - cam.location
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def render_views(root):
    views = {
        "deli_customer": ((0.0, 5.6, 1.7), (0.0, 0.3, 1.15)),
        "deli_employee": ((0.1, -3.8, 1.85), (0.0, -0.15, 1.15)),
        "deli_overhead": ((0.0, -0.1, 8.4), (0.0, 0.0, 0.6)),
        "deli_slicers": ((-3.6, -2.4, 2.15), (-2.3, -0.35, 1.25)),
        "deli_scale": ((2.8, -2.1, 1.95), (1.7, -0.3, 1.2)),
        "deli_counter_detail": ((1.4, -2.0, 1.85), (0.1, 0.05, 1.15)),
    }
    out_dir = os.path.join(root, "Renders", "Deli")
    os.makedirs(out_dir, exist_ok=True)
    cam_data = bpy.data.cameras.new("ReviewCam")
    cam_data.lens = 28
    cam = link(bpy.data.objects.new("ReviewCam", cam_data))
    bpy.context.scene.camera = cam
    written = []
    for name, (loc, target) in views.items():
        cam.location = loc
        look_at(cam, target)
        path = os.path.join(out_dir, name + ".png")
        bpy.context.scene.render.filepath = path
        bpy.ops.render.render(write_still=True)
        written.append(path)
        print("RENDER", path)
    return written


def main():
    args = parse_args()
    root = os.path.abspath(args.root)
    reset()

    improved = {
        "equip_counter": (build_counter(), "Equipment", (0.62, 0.65, 0.67)),
        "equip_meat_slicer": (build_slicer("equip_meat_slicer", (0.55, 0.57, 0.58)), "Equipment", (0.55, 0.57, 0.58)),
        "equip_cheese_slicer": (build_slicer("equip_cheese_slicer", (0.60, 0.56, 0.48)), "Equipment", (0.60, 0.56, 0.48)),
        "equip_scale": (build_scale(), "Equipment", (0.16, 0.17, 0.18)),
        "equip_display_case": (build_case(), "Equipment", (0.75, 0.78, 0.8)),
        "equip_sneeze_guard": (build_sneeze_guard(), "Equipment", (0.75, 0.85, 0.88)),
        "equip_bread_rack": (build_bread_rack(), "Equipment", (0.55, 0.57, 0.58)),
        "equip_toaster": (build_toaster(), "Equipment", (0.35, 0.36, 0.37)),
    }
    exported = []
    # Save each improved asset on its own before the review scene is assembled.
    for asset_id, (obj, folder, color) in improved.items():
        payload = save_asset(obj, root, folder, asset_id, color)
        exported.append(payload)

    # Rebuild a clean review scene and place assets.
    reset()
    placements = []

    def place_blend(asset_id, folder, loc, rot=0.0, rot_x=0.0):
        path = os.path.join(root, "Blender", folder, asset_id + ".blend")
        obj = append_blend(path, asset_id, loc, rot, rot_x)
        placements.append({"asset": asset_id, "location": list(loc), "rotationZ": rot, "rotationX": rot_x})
        return obj

    place_blend("env_floor", "Environment", (0, 0, 0))
    place_blend("env_wall", "Environment", (0, -7.5, 0))
    place_blend("env_wall", "Environment", (0, 7.5, 0), math.pi)
    place_blend("equip_counter", "Equipment", (0, 0, 0))
    place_blend("equip_sneeze_guard", "Equipment", (0, 0.42, 0.95))
    place_blend("equip_meat_slicer", "Equipment", (-2.8, -0.4, 0.95))
    place_blend("equip_cheese_slicer", "Equipment", (-1.9, -0.4, 0.95))
    place_blend("equip_scale", "Equipment", (1.15, -0.35, 0.95))
    place_blend("equip_toaster", "Equipment", (1.55, -0.15, 0.95))
    place_blend("equip_display_case", "Equipment", (-3.4, 1.6, 0))
    place_blend("equip_bread_rack", "Equipment", (-1.2, -1.6, 0))
    place_blend("bread_white", "Bread", (-1.4, -1.6, 1.12), rot_x=math.radians(90))
    place_blend("bread_wheat", "Bread", (-1.0, -1.6, 1.12), rot_x=math.radians(90))
    place_blend("meat_buplix_turkey_loaf", "Meats", (-3.4, 1.5, 1.15))
    place_blend("cheese_white_american_loaf", "Cheeses", (-3.1, 1.5, 1.15))
    place_blend("veg_lettuce_0", "Vegetables", (-0.5, 0.1, 0.96))
    place_blend("veg_tomato_0", "Vegetables", (0.0, 0.1, 0.96))
    place_blend("veg_onion_0", "Vegetables", (0.45, 0.1, 0.96))
    place_blend("char_customer_a", "Characters", (0.4, 2.4, 0), math.pi)

    add_lights()
    scene_path = os.path.join(root, "Blender", "Environment", "deli_review_scene.blend")
    bpy.ops.wm.save_as_mainfile(filepath=scene_path)
    renders = render_views(root)

    manifest = {
        "scene": "Blender/Environment/deli_review_scene.blend",
        "units": "meters",
        "placements": placements,
        "renders": [os.path.relpath(path, root).replace("\\", "/") for path in renders],
    }
    with open(os.path.join(root, "Exports", "deli_scene_manifest.json"), "w", encoding="utf-8") as handle:
        json.dump(manifest, handle, indent=2)
    manifest_path = os.path.join(root, "ASSET_MANIFEST.json")
    if os.path.exists(manifest_path):
        with open(manifest_path, encoding="utf-8") as handle:
            asset_manifest = json.load(handle)
        existing = {entry["id"]: entry for entry in asset_manifest.get("assets", [])}
        for payload in exported:
            existing[payload["id"]] = {
                "id": payload["id"],
                "vertices": payload["vertexCount"],
                "triangles": payload["triangleCount"],
                "texture": payload["texture"],
                "original": True,
            }
        asset_manifest["assets"] = [existing[key] for key in sorted(existing)]
        with open(manifest_path, "w", encoding="utf-8") as handle:
            json.dump(asset_manifest, handle, indent=2)
            handle.write("\n")
    print("DELI SCENE", len(placements), "placements", len(renders), "renders")


if __name__ == "__main__":
    main()
