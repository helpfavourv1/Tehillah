import bpy, math, mathutils, os, sys
GLB=os.environ['GLB']; SHOTS=[s.split(':') for s in os.environ['SHOTS'].split(',')]; PFX=os.environ.get('PFX','/home/claude/gk/p')
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=GLB)
sc=bpy.context.scene; arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
print('actions',[(a.name,a.frame_range[:]) for a in bpy.data.actions])
sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=16
w=bpy.data.worlds.new('w'); w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(0.55,0.65,0.8,1); sc.world=w
sun=bpy.data.objects.new('sun',bpy.data.lights.new('sun','SUN')); sun.data.energy=4; sun.rotation_euler=(math.radians(50),0,math.radians(30)); sc.collection.objects.link(sun)
bpy.ops.mesh.primitive_plane_add(size=300); g=bpy.context.object; gm=bpy.data.materials.new('g'); gm.use_nodes=True; gm.node_tree.nodes['Principled BSDF'].inputs[0].default_value=(0.05,0.35,0.08,1); g.data.materials.append(gm)
sc.render.resolution_x=480; sc.render.resolution_y=480
cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.clip_end=10000
for act,frame,view in SHOTS:
    a=bpy.data.actions[act]; arm.animation_data_create(); arm.animation_data.action=a
    try: arm.animation_data.action_slot=a.slots[0]
    except Exception: pass
    sc.frame_set(int(frame)); bpy.context.view_layer.update()
    dg=bpy.context.evaluated_depsgraph_get(); pts=[]
    for o in bpy.data.objects:
        if o.type=='MESH' and o.parent is not None:
            e=o.evaluated_get(dg); me=e.to_mesh(); pts+=[e.matrix_world@v.co for v in me.vertices]; e.to_mesh_clear()
    lo=mathutils.Vector((min(p.x for p in pts),min(p.y for p in pts),min(p.z for p in pts))); hi=mathutils.Vector((max(p.x for p in pts),max(p.y for p in pts),max(p.z for p in pts)))
    ctr=(lo+hi)/2; h=max(hi.z-lo.z,hi.x-lo.x,hi.y-lo.y); g.location.z=lo.z
    d={'front':(0,-1),'side':(1,0),'back':(0,1),'q':(0.8,-0.8)}[view]
    cam.location=ctr+mathutils.Vector((d[0]*h*1.8,d[1]*h*1.8,h*0.05)); cam.rotation_euler=(ctr-cam.location).to_track_quat('-Z','Y').to_euler()
    sc.render.filepath=f'{PFX}_{act}_{frame}_{view}.png'; bpy.ops.render.render(write_still=True); print('RENDERED',sc.render.filepath)
