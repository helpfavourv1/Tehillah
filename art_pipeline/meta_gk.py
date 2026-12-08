import bpy, os, json, math
GLB=os.environ['GLB']
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.context.scene.render.fps=30; bpy.ops.import_scene.gltf(filepath=GLB)
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]; sc=bpy.context.scene
def pos(b):
    pb=[p for p in arm.pose.bones if p.name.startswith(b)][0]; v=arm.matrix_world@pb.head; return (round(v.x,4),round(v.z,4),round(-v.y,4))  # glTF y-up: (x,y=z,z=-y)
out={}
for act in ['penalty_kick','gk_dive','gk_idle','idle_a','victory','defeat','gk_block','gk_catch','gk_miss','sling_throw','throw_in','idle_transition','defeat_b','victory_b']:
    a=bpy.data.actions[act]; arm.animation_data_create(); arm.animation_data.action=a
    try: arm.animation_data.action_slot=a.slots[0]
    except Exception: pass
    f0,f1=a.frame_range; fps=sc.render.fps; n=int(f1-f0)
    seq=[]
    for f in [f0+i*(f1-f0)/max(n,1) for i in range(n+1)]:
        sc.frame_set(int(f),subframe=f-int(f)); bpy.context.view_layer.update()
        seq.append((round((f-f0)/fps,3),pos('RightFoot'),pos('Hips'),pos('LeftHand_'),pos('RightHand_')))
    out[act]={'dur':round((f1-f0)/fps,3),'frames':seq}
json.dump(out,open(os.environ['OUTJ'],'w'))
# summarise kick contact: max foot speed
k=out['penalty_kick']['frames']; best=max(range(1,len(k)),key=lambda i:sum((k[i][1][j]-k[i-1][1][j])**2 for j in range(3))/(k[i][0]-k[i-1][0])**2)
print('KICK contact t',k[best][0],'foot',k[best][1],'hips_start',k[0][2],'hips_contact',k[best][2],'dur',out['penalty_kick']['dur'])
d=out['gk_dive']['frames']; print('DIVE dur',out['gk_dive']['dur'],'hips start',d[0][2],'end',d[-1][2]);
for fr in d[::max(1,len(d)//10)]: print(' dive',fr[0],'hips',fr[2],'LH',fr[3],'RH',fr[4])
