import bpy, math, mathutils, os
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)),'out',os.environ.get('GLB','player')+'.glb'))
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
print('actions',[(a.name,a.frame_range[:]) for a in bpy.data.actions])
sc=bpy.context.scene
sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=24
sc.render.film_transparent=False
w=bpy.data.worlds.new('w'); w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(0.55,0.65,0.8,1); sc.world=w
sun=bpy.data.objects.new('sun',bpy.data.lights.new('sun','SUN')); sun.data.energy=4; sun.rotation_euler=(math.radians(50),0,math.radians(30)); sc.collection.objects.link(sun)
bpy.ops.mesh.primitive_plane_add(size=3000,location=(0,0,0)); g=bpy.context.object
g.name='GroundPlane'; gm=bpy.data.materials.new('g'); gm.use_nodes=True; gm.node_tree.nodes['Principled BSDF'].inputs[0].default_value=(0.05,0.35,0.08,1); g.data.materials.append(gm)
sc.render.resolution_x=480; sc.render.resolution_y=640
cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam
import mathutils
def world_bbox():
    dg=bpy.context.evaluated_depsgraph_get(); pts=[]
    for o in bpy.data.objects:
        if o.type=='MESH' and o.parent is not None and o.parent.type=='ARMATURE':
            e=o.evaluated_get(dg); me=e.to_mesh()
            pts+=[e.matrix_world@v.co for v in me.vertices]; e.to_mesh_clear()
    lo=mathutils.Vector((min(p.x for p in pts),min(p.y for p in pts),min(p.z for p in pts)))
    hi=mathutils.Vector((max(p.x for p in pts),max(p.y for p in pts),max(p.z for p in pts)))
    return lo,hi
cam.data.clip_end=10000; cam.data.lens=50
def shot(act,frame,fn,side=(0.9,-1.7)):
    a=bpy.data.actions[act]
    arm.animation_data_create(); arm.animation_data.action=a
    try:
        arm.animation_data.action_slot=a.slots[0]
    except Exception as e: pass
    sc.frame_set(frame); bpy.context.view_layer.update()
    lo,hi=world_bbox(); ctr=(lo+hi)/2; h=max(hi.z-lo.z,hi.x-lo.x,hi.y-lo.y)
    print('BBOX',fn,[round(v,2) for v in lo],[round(v,2) for v in hi])
    g.location.z=lo.z
    cam.location=ctr+mathutils.Vector((h*side[0],h*side[1],h*0.05))
    cam.rotation_euler=(ctr-cam.location).to_track_quat('-Z','Y').to_euler()
    sc.render.filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)),'out',fn+'.png'); bpy.ops.render.render(write_still=True)
import os
D=os.path.dirname(os.path.abspath(__file__))
sc.render.filepath=D
for nm,act,fr,side in [('b_stand','stand',20,(-0.5,1.8)),('f_stand','stand',20,(0.5,-1.8)),('b_kick','penalty_kick',24,(-0.6,1.9)),('f_kick','penalty_kick',28,(0.9,-1.7)),('gk','gk_idle',20,(0.5,-1.8)),('victory','victory',60,(0.5,-1.8)),('defeat','defeat',50,(0.5,-1.8)),('gk_miss','gk_miss',30,(0.5,-1.8))]:
    shot(act,fr,nm,side)
