"""
Buplix original asset generator.

Run with Blender:
  blender --background --python AssetGenerators/generate_assets.py -- --root <Buplix directory>

Every mesh is created here from parameters, noise, and primitive construction.
No downloaded models, textures, or marketplace assets are used.
"""

from __future__ import annotations

import argparse
import json
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Vector, noise


def parse_args():
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1 :]
    else:
        argv = []
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", required=True)
    parser.add_argument("--preview", action="store_true")
    return parser.parse_args(argv)


ARGS = None
ROOT = ""


def ensure_dirs():
    for rel in (
        "Blender/Bread",
        "Blender/Meats",
        "Blender/Cheeses",
        "Blender/Vegetables",
        "Blender/Equipment",
        "Blender/Ingredients",
        "Blender/Environment",
        "Blender/Packaging",
        "Blender/Characters",
        "Blender/Furniture",
        "Exports/Meshes",
        "Exports/Fbx",
        "Textures",
        "Renders",
        "Roblox/src/Shared/Assets/Meshes",
    ):
        os.makedirs(os.path.join(ROOT, rel), exist_ok=True)


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 16
    scene.render.resolution_x = 640
    scene.render.resolution_y = 480
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"


def new_object(name, mesh):
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def mesh_from_bm(name, bm):
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    return new_object(name, mesh)


def shade_smooth(obj):
    for poly in obj.data.polygons:
        poly.use_smooth = True


def unwrap(obj):
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")
    obj.select_set(False)


def set_origin_bottom(obj):
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.origin_set(type="ORIGIN_GEOMETRY", center="BOUNDS")
    min_z = min((obj.matrix_world @ Vector(corner)).z for corner in obj.bound_box)
    obj.location.z -= min_z
    bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)
    obj.select_set(False)


def principled(name, color, roughness=0.45, metallic=0.0, specular=0.4):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = specular
    elif "Specular" in bsdf.inputs:
        bsdf.inputs["Specular"].default_value = specular
    return mat


def assign(obj, mat):
    obj.data.materials.clear()
    obj.data.materials.append(mat)


def write_texture(name, size, pixel_fn):
    image = bpy.data.images.new(name, width=size, height=size, alpha=True)
    pixels = [0.0] * (size * size * 4)
    for y in range(size):
        for x in range(size):
            r, g, b, a = pixel_fn(x / (size - 1), y / (size - 1), x, y)
            i = (y * size + x) * 4
            pixels[i] = r
            pixels[i + 1] = g
            pixels[i + 2] = b
            pixels[i + 3] = a
    image.pixels = pixels
    path = os.path.join(ROOT, "Textures", name + ".png")
    image.filepath_raw = path
    image.file_format = "PNG"
    image.save()
    rgba_path = os.path.join(ROOT, "Exports", "Meshes", name + ".rgba")
    raw = bytearray()
    for y in range(size - 1, -1, -1):
        for x in range(size):
            i = (y * size + x) * 4
            raw.append(int(max(0, min(255, round(pixels[i] * 255)))))
            raw.append(int(max(0, min(255, round(pixels[i + 1] * 255)))))
            raw.append(int(max(0, min(255, round(pixels[i + 2] * 255)))))
            raw.append(int(max(0, min(255, round(pixels[i + 3] * 255)))))
    with open(rgba_path, "wb") as handle:
        handle.write(raw)
    return path, size


def fbm(x, y, seed, octaves=4):
    total = 0.0
    amp = 0.5
    freq = 1.0
    for i in range(octaves):
        total += amp * noise.noise(Vector((x * freq + seed, y * freq - seed, seed * 0.17 + i)))
        freq *= 2.03
        amp *= 0.5
    return total


def export_mesh_json(obj, asset_id, texture_name, texture_size):
    depsgraph = bpy.context.evaluated_depsgraph_get()
    eval_obj = obj.evaluated_get(depsgraph)
    mesh = eval_obj.to_mesh()
    mesh.calc_loop_triangles()
    uv_layer = mesh.uv_layers.active
    positions = []
    uvs = []
    tris = []
    # Split per loop so UV seams survive.
    vert_map = {}
    for tri in mesh.loop_triangles:
        face = []
        for loop_index in tri.loops:
            loop = mesh.loops[loop_index]
            uv = uv_layer.data[loop_index].uv if uv_layer else Vector((0.0, 0.0))
            key = (loop.vertex_index, round(uv.x, 5), round(uv.y, 5))
            if key not in vert_map:
                co = mesh.vertices[loop.vertex_index].co
                # Blender Z-up to Roblox Y-up: (x, z, -y)
                positions.extend((round(co.x, 5), round(co.z, 5), round(-co.y, 5)))
                uvs.extend((round(uv.x, 5), round(1.0 - uv.y, 5)))
                vert_map[key] = len(vert_map)
            face.append(vert_map[key])
        # Roblox expects counter-clockwise; Blender export after axis swap keeps winding if we reverse.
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
    json_path = os.path.join(ROOT, "Exports", "Meshes", asset_id + ".json")
    with open(json_path, "w", encoding="utf-8") as handle:
        json.dump(payload, handle)
    return payload


def write_luau_module(payload):
    asset_id = payload["id"]
    rgba_path = os.path.join(ROOT, "Exports", "Meshes", payload["texture"] + ".rgba")
    with open(rgba_path, "rb") as handle:
        rgba = handle.read()
    import base64

    encoded = base64.b64encode(rgba).decode("ascii")
    # Keep modules readable enough to diff, but compact.
    def fmt(values):
        return ",".join(str(v) for v in values)

    body = (
        "-- Generated by AssetGenerators/generate_assets.py. Do not edit by hand.\n"
        "return {\n"
        f'\tid = "{asset_id}",\n'
        f'\ttexture = "{payload["texture"]}",\n'
        f'\ttextureSize = {payload["textureSize"]},\n'
        f'\tvertexCount = {payload["vertexCount"]},\n'
        f'\ttriangleCount = {payload["triangleCount"]},\n'
        f"\tpositions = {{ {fmt(payload['positions'])} }},\n"
        f"\tuvs = {{ {fmt(payload['uvs'])} }},\n"
        f"\ttriangles = {{ {fmt(payload['triangles'])} }},\n"
        f'\trgba = "{encoded}",\n'
        "}\n"
    )
    path = os.path.join(ROOT, "Roblox", "src", "Shared", "Assets", "Meshes", asset_id + ".luau")
    with open(path, "w", encoding="utf-8") as handle:
        handle.write(body)


def export_fbx(obj, asset_id):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    path = os.path.join(ROOT, "Exports", "Fbx", asset_id + ".fbx")
    bpy.ops.export_scene.fbx(
        filepath=path,
        use_selection=True,
        apply_scale_options="FBX_SCALE_ALL",
        axis_forward="-Z",
        axis_up="Y",
        mesh_smooth_type="FACE",
        path_mode="COPY",
        embed_textures=True,
    )
    obj.select_set(False)


def finish_asset(obj, asset_id, texture_name, texture_size, blend_rel):
    shade_smooth(obj)
    unwrap(obj)
    set_origin_bottom(obj)
    payload = export_mesh_json(obj, asset_id, texture_name, texture_size)
    write_luau_module(payload)
    try:
        export_fbx(obj, asset_id)
    except Exception as exc:
        print("FBX export failed for", asset_id, exc)
    blend_path = os.path.join(ROOT, blend_rel)
    os.makedirs(os.path.dirname(blend_path), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)
    print(f"ASSET {asset_id}: {payload['vertexCount']} verts, {payload['triangleCount']} tris")
    return payload


def displace_verts(bm, seed, amount, scale=3.0):
    for vert in bm.verts:
        n = noise.noise(vert.co * scale + Vector((seed, seed * 0.3, seed * 0.7)))
        vert.co += vert.normal * (n * amount)


def make_bread(asset_id, length, radius, crust, crumb, seed, seed_flecks=False, soft=False):
    reset_scene()
    rng = random.Random(seed)
    bm = bmesh.new()
    segments = 28
    rings = 18
    for i in range(rings + 1):
        t = i / rings
        z = (t - 0.5) * length
        end = abs(t - 0.5) * 2.0
        taper = 1.0 - (end ** 2.4) * (0.55 if soft else 0.42)
        rx = radius * taper * (0.92 if soft else 1.0)
        ry = radius * 0.72 * taper
        for s in range(segments):
            ang = (s / segments) * math.tau
            wobble = 1.0 + 0.035 * math.sin(ang * 3.0 + seed) + 0.02 * math.sin(t * 18.0 + s)
            bm.verts.new((math.cos(ang) * rx * wobble, math.sin(ang) * ry * wobble, z))
    bm.verts.ensure_lookup_table()
    for i in range(rings):
        for s in range(segments):
            v1 = bm.verts[i * segments + s]
            v2 = bm.verts[i * segments + (s + 1) % segments]
            v3 = bm.verts[(i + 1) * segments + (s + 1) % segments]
            v4 = bm.verts[(i + 1) * segments + s]
            bm.faces.new((v1, v2, v3, v4))
    # Caps
    bm.faces.new([bm.verts[s] for s in range(segments - 1, -1, -1)])
    start = rings * segments
    bm.faces.new([bm.verts[start + s] for s in range(segments)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for vert in bm.verts:
        n = fbm(vert.co.x * 8, vert.co.z * 6, seed)
        vert.co += vert.normal * (0.004 + 0.01 * n)
    obj = mesh_from_bm(asset_id, bm)
    assign(obj, principled(asset_id + "_mat", crust, 0.62 if not soft else 0.74))

    def pixels(u, v, x, y):
        n = fbm(u * 6.0, v * 6.0, seed)
        crack = abs(math.sin((u * 14.0 + n) * math.pi))
        bake = 0.55 + 0.35 * n + 0.08 * crack
        r = crust[0] * bake + crumb[0] * (1.0 - bake) * 0.15
        g = crust[1] * bake
        b = crust[2] * bake
        if seed_flecks and rng.random() < 0.0:
            pass
        if seed_flecks and ((x * 13 + y * 7 + seed) % 29 == 0):
            r, g, b = 0.35, 0.24, 0.12
        flour = 0.04 * max(0.0, fbm(u * 18, v * 18, seed + 3))
        return (min(1, r + flour), min(1, g + flour), min(1, b + flour), 1.0)

    tex = asset_id + "_albedo"
    _, size = write_texture(tex, 128, pixels)
    finish_asset(obj, asset_id, tex, size, f"Blender/Bread/{asset_id}.blend")


def make_loaf(asset_id, length, radius, color, seed, fat=False):
    reset_scene()
    bm = bmesh.new()
    segments = 24
    rings = 12
    for i in range(rings + 1):
        t = i / rings
        z = (t - 0.5) * length
        end = 1.0 - (abs(t - 0.5) * 2.0) ** 3 * 0.18
        for s in range(segments):
            ang = (s / segments) * math.tau
            wobble = 1.0 + 0.03 * math.sin(ang * 2.0 + t * 9.0 + seed)
            bm.verts.new((math.cos(ang) * radius * end * wobble, math.sin(ang) * radius * 0.86 * end, z))
    bm.verts.ensure_lookup_table()
    for i in range(rings):
        for s in range(segments):
            bm.faces.new((
                bm.verts[i * segments + s],
                bm.verts[i * segments + (s + 1) % segments],
                bm.verts[(i + 1) * segments + (s + 1) % segments],
                bm.verts[(i + 1) * segments + s],
            ))
    bm.faces.new([bm.verts[s] for s in range(segments - 1, -1, -1)])
    start = rings * segments
    bm.faces.new([bm.verts[start + s] for s in range(segments)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    obj = mesh_from_bm(asset_id, bm)
    assign(obj, principled(asset_id, color, 0.38))

    def pixels(u, v, x, y):
        n = fbm(u * 7, v * 7, seed)
        grain = 0.08 * math.sin((u * 40 + n) * math.pi)
        r = min(1, color[0] * (0.82 + 0.25 * n) + grain)
        g = min(1, color[1] * (0.82 + 0.22 * n))
        b = min(1, color[2] * (0.82 + 0.18 * n))
        if fat and ((x + y * 3) % 17 == 0):
            r, g, b = min(1, r + 0.18), min(1, g + 0.14), min(1, b + 0.1)
        return (r, g, b, 1.0)

    tex = asset_id + "_albedo"
    _, size = write_texture(tex, 128, pixels)
    folder = "Blender/Meats" if "cheese" not in asset_id else "Blender/Cheeses"
    finish_asset(obj, asset_id, tex, size, f"{folder}/{asset_id}.blend")


def make_slice(asset_id, radius, thickness, color, seed, holes=False, square=False):
    reset_scene()
    bm = bmesh.new()
    if square:
        bmesh.ops.create_cube(bm, size=1.0)
        for vert in bm.verts:
            vert.co.x *= radius * 1.6
            vert.co.y *= radius * 1.15
            vert.co.z *= thickness
            vert.co.z += thickness * 0.5
            vert.co.x += 0.01 * math.sin(vert.co.y * 40 + seed)
    else:
        segments = 28
        top = []
        bot = []
        for s in range(segments):
            ang = (s / segments) * math.tau
            wobble = 1.0 + 0.06 * math.sin(ang * 3 + seed) + 0.03 * math.cos(ang * 5)
            x = math.cos(ang) * radius * wobble
            y = math.sin(ang) * radius * wobble * 0.92
            bot.append(bm.verts.new((x, y, 0.0)))
            top.append(bm.verts.new((x * 0.98, y * 0.98, thickness)))
        bm.faces.new(list(reversed(bot)))
        bm.faces.new(top)
        for s in range(segments):
            bm.faces.new((bot[s], bot[(s + 1) % segments], top[(s + 1) % segments], top[s]))
        if holes:
            # Swiss holes as shallow inset rings suggested by deleting a few inner faces later via texture.
            pass
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    obj = mesh_from_bm(asset_id, bm)
    assign(obj, principled(asset_id, color, 0.34))

    def pixels(u, v, x, y):
        n = fbm(u * 8, v * 8, seed)
        r = color[0] * (0.85 + 0.2 * n)
        g = color[1] * (0.85 + 0.18 * n)
        b = color[2] * (0.85 + 0.16 * n)
        if holes:
            cx, cy = u - 0.5, v - 0.5
            for hx, hy, hr in ((-0.16, 0.1, 0.08), (0.14, -0.08, 0.06), (0.02, 0.18, 0.05)):
                if (cx - hx) ** 2 + (cy - hy) ** 2 < hr ** 2:
                    r, g, b = r * 0.55, g * 0.5, b * 0.4
        return (min(1, r), min(1, g), min(1, b), 1.0)

    tex = asset_id + "_albedo"
    _, size = write_texture(tex, 128, pixels)
    folder = "Blender/Cheeses" if "cheese" in asset_id or "american" in asset_id or "swiss" in asset_id else "Blender/Meats"
    finish_asset(obj, asset_id, tex, size, f"{folder}/{asset_id}.blend")


def make_lettuce(asset_id, seed):
    reset_scene()
    bm = bmesh.new()
    cols, rows = 10, 8
    grid = []
    for j in range(rows):
        row = []
        v = j / (rows - 1)
        for i in range(cols):
            u = i / (cols - 1)
            x = (u - 0.5) * 0.16
            y = (v - 0.5) * 0.12
            edge = abs(u - 0.5) * 2
            curl = math.sin(u * math.pi) * 0.012 + 0.01 * fbm(u * 4, v * 4, seed)
            z = curl + edge * 0.008 * math.sin(v * 9 + seed)
            # irregular curled edge
            x += 0.012 * math.sin(v * 14 + seed) * edge
            row.append(bm.verts.new((x, y, z)))
        grid.append(row)
    for j in range(rows - 1):
        for i in range(cols - 1):
            bm.faces.new((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    solid = bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.002)
    obj = mesh_from_bm(asset_id, bm)
    assign(obj, principled(asset_id, (0.35, 0.62, 0.22), 0.48))

    def pixels(u, v, x, y):
        n = fbm(u * 10, v * 10, seed)
        vein = abs(math.sin((u - 0.5) * 18)) * 0.08
        return (0.28 + 0.18 * n, 0.52 + 0.22 * n - vein, 0.16 + 0.08 * n, 1.0)

    tex = asset_id + "_albedo"
    _, size = write_texture(tex, 128, pixels)
    finish_asset(obj, asset_id, tex, size, f"Blender/Vegetables/{asset_id}.blend")


def make_tomato(asset_id, seed):
    reset_scene()
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=10, radius=0.045)
    for vert in bm.verts:
        vert.co.z *= 0.28
        vert.co.z += 0.012
        # cut face is the lower hemisphere flattened into a slice
        if vert.co.z < 0.004:
            vert.co.z = 0.0
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    obj = mesh_from_bm(asset_id, bm)
    assign(obj, principled(asset_id, (0.72, 0.12, 0.1), 0.32))

    def pixels(u, v, x, y):
        cx, cy = u - 0.5, v - 0.5
        r2 = cx * cx + cy * cy
        if r2 > 0.23:
            return (0.0, 0.0, 0.0, 0.0)
        ring = 0.55 + 0.2 * math.sin(r2 * 40)
        seed_dot = 1.0 if ((x * 5 + y * 3) % 23 == 0 and r2 < 0.12) else 0.0
        return (0.78 * ring + 0.15 * seed_dot, 0.16 + 0.25 * seed_dot, 0.1, 1.0)

    tex = asset_id + "_albedo"
    _, size = write_texture(tex, 128, pixels)
    finish_asset(obj, asset_id, tex, size, f"Blender/Vegetables/{asset_id}.blend")


def make_onion(asset_id, seed):
    reset_scene()
    bm = bmesh.new()
    segments = 26
    rings = []
    for ring_i, rad in enumerate((0.034, 0.026, 0.018, 0.01)):
        ring = []
        for s in range(segments):
            ang = (s / segments) * math.tau
            wobble = 1.0 + 0.04 * math.sin(ang * 4 + seed + ring_i)
            ring.append(bm.verts.new((math.cos(ang) * rad * wobble, math.sin(ang) * rad * wobble, 0.004 + ring_i * 0.0015)))
        rings.append(ring)
    for r in range(len(rings) - 1):
        for s in range(segments):
            bm.faces.new((rings[r][s], rings[r][(s + 1) % segments], rings[r + 1][(s + 1) % segments], rings[r + 1][s]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    obj = mesh_from_bm(asset_id, bm)
    assign(obj, principled(asset_id, (0.9, 0.86, 0.78), 0.4))

    def pixels(u, v, x, y):
        ring = abs(math.sin(math.hypot(u - 0.5, v - 0.5) * 48))
        return (0.9, 0.86 - 0.08 * ring, 0.8, 1.0)

    tex = asset_id + "_albedo"
    _, size = write_texture(tex, 64, pixels)
    finish_asset(obj, asset_id, tex, size, f"Blender/Vegetables/{asset_id}.blend")


def make_mushroom(asset_id, seed):
    reset_scene()
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=8, radius=0.028)
    for vert in bm.verts:
        if vert.co.z < 0:
            vert.co.z *= 0.25
        vert.co.z += 0.02
    # stem
    stem = bmesh.ops.create_cone(bm, cap_ends=True, segments=10, radius1=0.008, radius2=0.01, depth=0.028)
    for vert in stem["verts"]:
        vert.co.z += 0.01
    obj = mesh_from_bm(asset_id, bm)
    assign(obj, principled(asset_id, (0.78, 0.7, 0.58), 0.55))

    def pixels(u, v, x, y):
        n = fbm(u * 8, v * 8, seed)
        return (0.72 + 0.1 * n, 0.64 + 0.08 * n, 0.52, 1.0)

    tex = asset_id + "_albedo"
    _, size = write_texture(tex, 64, pixels)
    finish_asset(obj, asset_id, tex, size, f"Blender/Vegetables/{asset_id}.blend")


def make_bacon(asset_id, seed):
    reset_scene()
    bm = bmesh.new()
    cols, rows = 12, 4
    grid = []
    for j in range(rows):
        row = []
        for i in range(cols):
            u = i / (cols - 1)
            v = j / (rows - 1)
            x = (u - 0.5) * 0.14
            y = (v - 0.5) * 0.035
            z = 0.003 * math.sin(u * 18 + seed) + 0.002 * math.sin(v * 8)
            x += 0.006 * math.sin(v * 6 + u * 10)
            row.append(bm.verts.new((x, y, z)))
        grid.append(row)
    for j in range(rows - 1):
        for i in range(cols - 1):
            bm.faces.new((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]))
    bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.003)
    obj = mesh_from_bm(asset_id, bm)
    assign(obj, principled(asset_id, (0.62, 0.22, 0.16), 0.4))

    def pixels(u, v, x, y):
        stripe = 0.5 + 0.5 * math.sin(v * 28 + fbm(u * 4, v * 4, seed) * 3)
        if stripe > 0.55:
            return (0.72, 0.28, 0.2, 1.0)
        return (0.9, 0.78, 0.62, 1.0)

    tex = asset_id + "_albedo"
    _, size = write_texture(tex, 64, pixels)
    finish_asset(obj, asset_id, tex, size, f"Blender/Vegetables/{asset_id}.blend")


def box_bm(bm, sx, sy, sz, loc):
    geom = bmesh.ops.create_cube(bm, size=1.0)
    for vert in geom["verts"]:
        vert.co.x = vert.co.x * sx + loc[0]
        vert.co.y = vert.co.y * sy + loc[1]
        vert.co.z = vert.co.z * sz + loc[2]


def make_counter(asset_id):
    reset_scene()
    bm = bmesh.new()
    box_bm(bm, 3.6, 0.9, 0.9, (0, 0, 0.45))
    box_bm(bm, 3.7, 1.0, 0.06, (0, 0, 0.93))
    obj = mesh_from_bm(asset_id, bm)
    assign(obj, principled(asset_id, (0.72, 0.74, 0.75), 0.28, metallic=0.85))

    def pixels(u, v, x, y):
        brush = 0.04 * math.sin(v * 80)
        scratch = 0.03 if (x * 3 + y) % 47 == 0 else 0.0
        c = 0.7 + brush - scratch
        return (c, c + 0.01, c + 0.015, 1.0)

    tex = asset_id + "_albedo"
    _, size = write_texture(tex, 128, pixels)
    finish_asset(obj, asset_id, tex, size, f"Blender/Equipment/{asset_id}.blend")


def make_slicer(asset_id, accent):
    reset_scene()
    bm = bmesh.new()
    # Body proportions follow a commercial gravity slicer footprint, modeled originally.
    box_bm(bm, 0.72, 0.52, 0.16, (0, 0, 0.08))
    box_bm(bm, 0.18, 0.42, 0.46, (-0.22, 0.02, 0.36))
    # Blade disk
    blade = bmesh.ops.create_cone(bm, cap_ends=True, segments=32, radius1=0.165, radius2=0.165, depth=0.012)
    for vert in blade["verts"]:
        vert.co = Vector((vert.co.z - 0.08, vert.co.y, vert.co.x + 0.38))
    # Carriage
    box_bm(bm, 0.28, 0.22, 0.03, (0.16, -0.12, 0.28))
    box_bm(bm, 0.04, 0.04, 0.16, (0.28, -0.2, 0.36))
    # Gauge plate
    box_bm(bm, 0.02, 0.28, 0.22, (0.02, 0.0, 0.34))
    # Knob
    knob = bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=0.03, radius2=0.03, depth=0.04)
    for vert in knob["verts"]:
        vert.co.x += 0.3
        vert.co.z += 0.18
    obj = mesh_from_bm(asset_id, bm)
    assign(obj, principled(asset_id, accent, 0.32, metallic=0.7))

    def pixels(u, v, x, y):
        c = 0.62 + 0.05 * math.sin(u * 40)
        return (c, c + 0.01, c + 0.02, 1.0)

    tex = asset_id + "_albedo"
    _, size = write_texture(tex, 128, pixels)
    finish_asset(obj, asset_id, tex, size, f"Blender/Equipment/{asset_id}.blend")


def make_scale(asset_id):
    reset_scene()
    bm = bmesh.new()
    # Compact counter scale: platter, body, operator screen, customer display.
    box_bm(bm, 0.40, 0.32, 0.10, (0, 0, 0.05))
    box_bm(bm, 0.34, 0.28, 0.012, (0, 0.01, 0.11))
    box_bm(bm, 0.26, 0.02, 0.16, (0, -0.12, 0.22))
    box_bm(bm, 0.16, 0.02, 0.10, (0, 0.16, 0.24))
    box_bm(bm, 0.08, 0.06, 0.02, (0.14, -0.08, 0.08))
    obj = mesh_from_bm(asset_id, bm)
    assign(obj, principled(asset_id, (0.18, 0.19, 0.2), 0.4, metallic=0.35))

    def pixels(u, v, x, y):
        if v > 0.55 and 0.2 < u < 0.8:
            return (0.08, 0.12, 0.1, 1.0)
        return (0.22, 0.23, 0.24, 1.0)

    tex = asset_id + "_albedo"
    _, size = write_texture(tex, 128, pixels)
    finish_asset(obj, asset_id, tex, size, f"Blender/Equipment/{asset_id}.blend")


def make_wrapper(asset_id):
    reset_scene()
    bm = bmesh.new()
    box_bm(bm, 0.28, 0.22, 0.002, (0, 0, 0.001))
    obj = mesh_from_bm(asset_id, bm)
    assign(obj, principled(asset_id, (0.95, 0.94, 0.9), 0.7))

    def pixels(u, v, x, y):
        border = u < 0.04 or v < 0.04 or u > 0.96 or v > 0.96
        if border:
            return (0.0, 0.42, 0.26, 1.0)
        stripe = 0.02 if abs(v - 0.5) < 0.02 else 0.0
        return (0.96 - stripe, 0.95, 0.9, 1.0)

    tex = asset_id + "_albedo"
    _, size = write_texture(tex, 128, pixels)
    finish_asset(obj, asset_id, tex, size, f"Blender/Packaging/{asset_id}.blend")


def make_paper(asset_id):
    reset_scene()
    bm = bmesh.new()
    box_bm(bm, 0.18, 0.14, 0.001, (0, 0, 0.0005))
    obj = mesh_from_bm(asset_id, bm)
    assign(obj, principled(asset_id, (0.93, 0.93, 0.9), 0.75))

    def pixels(u, v, x, y):
        n = 0.02 * fbm(u * 12, v * 12, 4)
        return (0.93 + n, 0.93 + n, 0.9, 1.0)

    tex = asset_id + "_albedo"
    _, size = write_texture(tex, 64, pixels)
    finish_asset(obj, asset_id, tex, size, f"Blender/Packaging/{asset_id}.blend")


def make_hand(asset_id):
    reset_scene()
    bm = bmesh.new()
    box_bm(bm, 0.08, 0.03, 0.11, (0, 0, 0.055))
    for i, x in enumerate((-0.028, -0.01, 0.008, 0.026)):
        box_bm(bm, 0.016, 0.014, 0.055, (x, 0.0, 0.13))
    box_bm(bm, 0.018, 0.016, 0.04, (-0.05, 0.01, 0.07))
    # forearm sleeve
    box_bm(bm, 0.07, 0.06, 0.12, (0, 0, -0.04))
    obj = mesh_from_bm(asset_id, bm)
    assign(obj, principled(asset_id, (0.86, 0.7, 0.58), 0.5))

    def pixels(u, v, x, y):
        if v < 0.35:
            return (0.0, 0.42, 0.26, 1.0)
        return (0.86, 0.7, 0.58, 1.0)

    tex = asset_id + "_albedo"
    _, size = write_texture(tex, 64, pixels)
    finish_asset(obj, asset_id, tex, size, f"Blender/Characters/{asset_id}.blend")


def make_customer(asset_id, shirt, seed):
    reset_scene()
    bm = bmesh.new()
    box_bm(bm, 0.34, 0.18, 0.5, (0, 0, 1.05))
    box_bm(bm, 0.16, 0.16, 0.2, (0, 0, 1.42))
    box_bm(bm, 0.12, 0.12, 0.7, (-0.12, 0, 0.35))
    box_bm(bm, 0.12, 0.12, 0.7, (0.12, 0, 0.35))
    box_bm(bm, 0.1, 0.1, 0.45, (-0.24, 0, 1.05))
    box_bm(bm, 0.1, 0.1, 0.45, (0.24, 0, 1.05))
    obj = mesh_from_bm(asset_id, bm)
    assign(obj, principled(asset_id, shirt, 0.6))

    def pixels(u, v, x, y):
        if v > 0.72:
            return (0.82, 0.66, 0.54, 1.0)
        return (*shirt, 1.0)

    tex = asset_id + "_albedo"
    _, size = write_texture(tex, 64, pixels)
    finish_asset(obj, asset_id, tex, size, f"Blender/Characters/{asset_id}.blend")


def make_floor(asset_id):
    reset_scene()
    bm = bmesh.new()
    box_bm(bm, 18, 14, 0.08, (0, 0, -0.04))
    obj = mesh_from_bm(asset_id, bm)
    assign(obj, principled(asset_id, (0.55, 0.54, 0.5), 0.7))

    def pixels(u, v, x, y):
        grout = (x % 16 == 0) or (y % 16 == 0)
        n = 0.03 * fbm(u * 8, v * 8, 2)
        if grout:
            return (0.42, 0.42, 0.4, 1.0)
        return (0.58 + n, 0.57 + n, 0.53, 1.0)

    tex = asset_id + "_albedo"
    _, size = write_texture(tex, 128, pixels)
    finish_asset(obj, asset_id, tex, size, f"Blender/Environment/{asset_id}.blend")


def make_wall(asset_id):
    reset_scene()
    bm = bmesh.new()
    box_bm(bm, 18, 0.12, 4.2, (0, 0, 2.1))
    obj = mesh_from_bm(asset_id, bm)
    assign(obj, principled(asset_id, (0.93, 0.93, 0.9), 0.65))

    def pixels(u, v, x, y):
        return (0.94, 0.93, 0.9, 1.0)

    tex = asset_id + "_albedo"
    _, size = write_texture(tex, 32, pixels)
    finish_asset(obj, asset_id, tex, size, f"Blender/Environment/{asset_id}.blend")


def make_pan(asset_id):
    reset_scene()
    bm = bmesh.new()
    box_bm(bm, 0.28, 0.2, 0.06, (0, 0, 0.03))
    obj = mesh_from_bm(asset_id, bm)
    assign(obj, principled(asset_id, (0.75, 0.77, 0.78), 0.25, metallic=0.9))

    def pixels(u, v, x, y):
        return (0.74, 0.76, 0.77, 1.0)

    tex = asset_id + "_albedo"
    _, size = write_texture(tex, 32, pixels)
    finish_asset(obj, asset_id, tex, size, f"Blender/Ingredients/{asset_id}.blend")


def make_label(asset_id):
    reset_scene()
    bm = bmesh.new()
    box_bm(bm, 0.06, 0.04, 0.001, (0, 0, 0.0005))
    obj = mesh_from_bm(asset_id, bm)
    assign(obj, principled(asset_id, (0.95, 0.95, 0.93), 0.55))

    def pixels(u, v, x, y):
        if v > 0.8:
            return (0.0, 0.42, 0.26, 1.0)
        if 0.15 < v < 0.22 and 0.1 < u < 0.9:
            return (0.1, 0.1, 0.1, 1.0)
        return (0.96, 0.96, 0.94, 1.0)

    tex = asset_id + "_albedo"
    _, size = write_texture(tex, 64, pixels)
    finish_asset(obj, asset_id, tex, size, f"Blender/Packaging/{asset_id}.blend")


def render_preview(asset_id):
    # Preview renders are produced from the saved blend so the mesh stays editable.
    blend = None
    for folder in ("Bread", "Meats", "Cheeses", "Vegetables", "Equipment", "Packaging", "Characters", "Environment", "Ingredients"):
        candidate = os.path.join(ROOT, "Blender", folder, asset_id + ".blend")
        if os.path.exists(candidate):
            blend = candidate
            break
    if not blend:
        return
    bpy.ops.wm.open_mainfile(filepath=blend)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 12
    scene.render.resolution_x = 640
    scene.render.resolution_y = 480
    cam_data = bpy.data.cameras.new("PreviewCam")
    cam = bpy.data.objects.new("PreviewCam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.location = (0.6, -0.8, 0.45)
    cam.rotation_euler = (math.radians(65), 0, math.radians(35))
    light_data = bpy.data.lights.new("Key", "AREA")
    light_data.energy = 250
    light_data.size = 1.5
    light = bpy.data.objects.new("Key", light_data)
    scene.collection.objects.link(light)
    light.location = (0.8, -0.6, 1.2)
    scene.render.filepath = os.path.join(ROOT, "Renders", asset_id + ".png")
    try:
        bpy.ops.render.render(write_still=True)
    except Exception as exc:
        print("Preview failed", asset_id, exc)


def main():
    global ARGS, ROOT
    ARGS = parse_args()
    ROOT = os.path.abspath(ARGS.root)
    ensure_dirs()

    make_floor("env_floor")
    make_wall("env_wall")
    make_counter("equip_counter")
    make_slicer("equip_meat_slicer", (0.55, 0.57, 0.58))
    make_slicer("equip_cheese_slicer", (0.62, 0.6, 0.52))
    make_scale("equip_scale")
    make_pan("prop_pan")
    make_wrapper("pack_wrapper")
    make_paper("pack_deli_paper")
    make_label("pack_label")
    make_hand("char_hand_right")
    make_customer("char_customer_a", (0.25, 0.32, 0.45), 3)
    make_customer("char_customer_b", (0.45, 0.28, 0.24), 8)

    make_bread("bread_white", 0.46, 0.055, (0.72, 0.48, 0.22), (0.93, 0.86, 0.7), 11, soft=False)
    make_bread("bread_soft_sub_roll", 0.44, 0.058, (0.82, 0.66, 0.4), (0.95, 0.9, 0.78), 12, soft=True)
    make_bread("bread_wheat", 0.46, 0.054, (0.5, 0.34, 0.2), (0.72, 0.58, 0.38), 13)
    make_bread("bread_five_grain", 0.46, 0.056, (0.38, 0.26, 0.16), (0.62, 0.48, 0.32), 14, seed_flecks=True)

    make_loaf("meat_buplix_turkey_loaf", 0.28, 0.055, (0.78, 0.62, 0.5), 21)
    make_loaf("meat_crown_turkey_loaf", 0.28, 0.058, (0.7, 0.48, 0.32), 22, fat=True)
    make_loaf("cheese_white_american_loaf", 0.22, 0.05, (0.95, 0.9, 0.7), 31)
    make_loaf("cheese_provolone_loaf", 0.22, 0.048, (0.93, 0.86, 0.62), 32)

    make_slice("meat_buplix_turkey_slice", 0.05, 0.004, (0.82, 0.66, 0.54), 41)
    make_slice("meat_crown_turkey_slice", 0.052, 0.004, (0.74, 0.5, 0.34), 42)
    make_slice("cheese_white_american_slice", 0.045, 0.003, (0.96, 0.92, 0.72), 43, square=True)
    make_slice("cheese_provolone_slice", 0.046, 0.003, (0.94, 0.88, 0.64), 44)
    make_slice("cheese_swiss_slice", 0.046, 0.003, (0.93, 0.86, 0.55), 45, holes=True)

    for variant in range(3):
        make_lettuce(f"veg_lettuce_{variant}", 50 + variant)
        make_tomato(f"veg_tomato_{variant}", 60 + variant)
        make_onion(f"veg_onion_{variant}", 70 + variant)
        make_mushroom(f"veg_mushroom_{variant}", 80 + variant)
        make_bacon(f"veg_bacon_{variant}", 90 + variant)

    manifest = []
    mesh_dir = os.path.join(ROOT, "Exports", "Meshes")
    for name in sorted(os.listdir(mesh_dir)):
        if name.endswith(".json"):
            with open(os.path.join(mesh_dir, name), encoding="utf-8") as handle:
                payload = json.load(handle)
            manifest.append({
                "id": payload["id"],
                "vertices": payload["vertexCount"],
                "triangles": payload["triangleCount"],
                "texture": payload["texture"],
                "original": True,
            })
    with open(os.path.join(ROOT, "ASSET_MANIFEST.json"), "w", encoding="utf-8") as handle:
        json.dump({"generatedBy": "AssetGenerators/generate_assets.py", "assets": manifest}, handle, indent=2)

    if ARGS.preview:
        for entry in manifest:
            render_preview(entry["id"])

    print("Generated", len(manifest), "original assets")


if __name__ == "__main__":
    main()
