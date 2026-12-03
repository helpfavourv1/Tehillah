import bpy, json, mathutils
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath='/home/claude/tehillah/art_pipeline/out/player.glb')
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
sc=bpy.context.scene; print('fps',sc.render.fps)
def conv(v): return [round(v.x,4),round(v.z,4),round(-v.y,4)]
res={}
for name in ['penalty_kick','gk_dive','gk_block']:
    a=bpy.data.actions[name]; arm.animation_data_create(); arm.animation_data.action=a
    try: arm.animation_data.action_slot=a.slots[0]
    except Exception: pass
    f0,f1=int(a.frame_range[0]),int(a.frame_range[1])
    rows=[]
    for f in range(f0,f1+1):
        sc.frame_set(f); bpy.context.view_layer.update()
        pb=arm.pose.bones
        g=lambda n:(arm.matrix_world@pb[n].head).copy()
        rows.append({'f':f,'hips':g('mixamorig:Hips'),'rt':g('mixamorig:RightToeBase'),'lt':g('mixamorig:LeftToeBase'),'rh':g('mixamorig:RightHand'),'lh':g('mixamorig:LeftHand'),'head':g('mixamorig:Head')})
    start=rows[0]['hips']
    best=None
    for i in range(2,len(rows)):
        for k in ('rt','lt'):
            sp=(rows[i][k]-rows[i-1][k]).length
            if best is None or sp>best[0]: best=(sp,i,k)
    sp,i,k=best
    res[name]={'fps':sc.render.fps,'start_frame':f0,'end_frame':f1,'duration':(f1-f0+1)/sc.render.fps,
      'contact_index':i,'contact_time':(i)/sc.render.fps,'contact_foot':k,
      'hips_start':conv(start),'hips_at_contact':conv(rows[i]['hips']),'foot_at_contact':conv(rows[i][k]),
      'hips_end':conv(rows[-1]['hips']),'head_end':conv(rows[-1]['head']),
      'hands_at_end':[conv(rows[-1]['rh']),conv(rows[-1]['lh'])]}
    print(name,json.dumps(res[name]))
json.dump(res,open('/home/claude/tehillah/godot/assets/models/clip_meta.json','w'),indent=1)
