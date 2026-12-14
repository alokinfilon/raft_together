"""Repairs the swing model with Blender and writes the game's copy:
    blender -b --python tools/fix_swing_model.py -- <swing.glb as supplied>
As supplied, the arms and roller were cut into a near half left in the frame's mesh and a far
half in a mesh of its own, shifted apart. This puts the halves back together, drops the loose
scraps, and runs the arms from the pulley down to the roller.
All positions below are as glTF has them: x depth, y up, z across.
"""
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector

CENTRE_Z = -0.08
# how far the far half's roller axis lies from the near half's
SHIFT_X, SHIFT_Y = 0.067, -0.1877
# the roller's axis as the far half has it, and where it should hang
AXIS_X, AXIS_Y, HANG_Y = 0.062, -0.4325, -0.31
ROLLER_RADIUS = 0.085
# the arms as supplied run between these; stretched, they reach the pulley
ARM_BOTTOM, ARM_TOP, PULLEY_Y = -0.40, 0.0, 0.215

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "art", "obsticle", "swing.glb")


def gl(v):
    return Vector((v.x, v.z, -v.y))


def blend(v):
    return Vector((v.x, -v.z, v.y))


def is_frame(c):
    out = abs(c.z - CENTRE_Z)
    # the loose scrap below the feet is nothing
    if c.y < -0.375:
        return False
    # the legs, the corner braces, the top beam and the pulley, in that order
    return out > 0.36 or (c.y > 0.02 and out > 0.2) or c.y > 0.212 or (c.y > 0.1 and out < 0.048)


def is_near_half(c):
    return not is_frame(c) and abs(c.z - CENTRE_Z) <= 0.315 and -0.345 < c.y


def delete_faces(mesh, unwanted):
    bm = bmesh.new()
    bm.from_mesh(mesh)
    gone = [f for f in bm.faces if unwanted(gl(f.calc_center_median()))]
    bmesh.ops.delete(bm, geom=gone, context="FACES")
    bm.to_mesh(mesh)
    bm.free()


def hung(p):
    """Where a point of the repaired arms and roller goes."""
    if math.hypot(p.x - AXIS_X, p.y - AXIS_Y) < ROLLER_RADIUS or p.y < ARM_BOTTOM:
        return Vector((p.x, p.y + HANG_Y - AXIS_Y, p.z))
    bottom = ARM_BOTTOM + HANG_Y - AXIS_Y
    share = (p.y - ARM_BOTTOM) / (ARM_TOP - ARM_BOTTOM)
    return Vector((p.x, bottom + share * (PULLEY_Y - bottom), p.z))


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=sys.argv[sys.argv.index("--") + 1])
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
frame, far = sorted(meshes, key=lambda o: -len(o.data.polygons))
for o in meshes:
    world = o.matrix_world.copy()
    o.animation_data_clear()
    o.parent = None
    o.data.transform(world)
    o.matrix_world.identity()
for o in list(bpy.context.scene.objects):
    if o.type != "MESH":
        bpy.data.objects.remove(o)

near = frame.copy()
near.data = frame.data.copy()
bpy.context.scene.collection.objects.link(near)
delete_faces(frame.data, lambda c: not is_frame(c))
delete_faces(near.data, lambda c: not is_near_half(c))
for v in near.data.vertices:
    v.co = blend(gl(v.co) + Vector((SHIFT_X, SHIFT_Y, 0.0)))

for o in bpy.context.scene.objects:
    o.select_set(o in (near, far))
bpy.context.view_layer.objects.active = far
bpy.ops.object.join()
for v in far.data.vertices:
    v.co = blend(hung(gl(v.co)))

frame.name = "Frame"
far.name = "Swing"
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_animations=False)
print("saved", OUT, len(frame.data.polygons), len(far.data.polygons))
