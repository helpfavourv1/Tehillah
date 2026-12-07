"""Eden Arena (Karpulya, CC BY 4.0) -> app/assets/models/stadium.glb

Aligns the goal line centre to the origin with the pitch running toward +Y
(Blender), which exports to -Z in glTF (the game's camera side), removes the
baked pitch so the game draws its own, and rebuilds the material as opaque PBR.
env: SRC, TEX (png), OUT
"""
import math, os, bpy, bmesh
from mathutils import Matrix, Vector

SRC, TEX, OUT = os.environ['SRC'], os.environ['TEX'], os.environ['OUT']
PITCH_FACES = set(range(277, 285))
CORNERS = [(-54.2, 49.5), (34.1, 43.0), (42.0, 161.6), (-46.9, 169.0)]
GOAL_LINE_FROM_CENTRE = 52.8

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
ob = [o for o in bpy.data.objects if o.type == 'MESH'][0]
bpy.context.view_layer.objects.active = ob
for o in bpy.data.objects:
    o.select_set(o == ob)
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

bm = bmesh.new(); bm.from_mesh(ob.data); bm.faces.ensure_lookup_table()
bmesh.ops.delete(bm, geom=[bm.faces[i] for i in PITCH_FACES], context='FACES')
bm.to_mesh(ob.data); bm.free()

cx = sum(c[0] for c in CORNERS) / 4; cy = sum(c[1] for c in CORNERS) / 4
end1 = Vector(((CORNERS[0][0] + CORNERS[1][0]) / 2, (CORNERS[0][1] + CORNERS[1][1]) / 2))
end2 = Vector(((CORNERS[2][0] + CORNERS[3][0]) / 2, (CORNERS[2][1] + CORNERS[3][1]) / 2))
axis = (end2 - end1).normalized()
goal = Vector((cx, cy)) - axis * GOAL_LINE_FROM_CENTRE
phi = math.atan2(axis.x, axis.y)
# flutter_scene flips Z on import, so the pitch must run toward -Y here to end up toward -Z in the scene
M = Matrix.Rotation(phi + math.pi, 4, 'Z') @ Matrix.Translation((-goal.x, -goal.y, 0))
ob.data.transform(M)
ob.data.update()

mat = bpy.data.materials.new('stadium'); mat.use_nodes = True
nt = mat.node_tree; nt.nodes.clear()
out = nt.nodes.new('ShaderNodeOutputMaterial'); bsdf = nt.nodes.new('ShaderNodeBsdfPrincipled')
tex = nt.nodes.new('ShaderNodeTexImage')
img = bpy.data.images.load(TEX); img.pack(); tex.image = img
bsdf.inputs['Roughness'].default_value = 0.95
bsdf.inputs['Metallic'].default_value = 0.0
bsdf.inputs['Specular IOR Level'].default_value = 0.05
nt.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
nt.links.new(bsdf.outputs['BSDF'], out.inputs['Surface'])
mat.use_backface_culling = False
ob.data.materials.clear(); ob.data.materials.append(mat)
ob.name = 'stadium'
bb = [ob.matrix_world @ Vector(c) for c in ob.bound_box]
print('BOUNDS', [round(min(v[i] for v in bb), 1) for i in range(3)], [round(max(v[i] for v in bb), 1) for i in range(3)], 'yaw_deg', round(math.degrees(phi), 2))
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_image_format='JPEG', export_jpeg_quality=80, export_yup=True, use_selection=False, export_apply=True)
