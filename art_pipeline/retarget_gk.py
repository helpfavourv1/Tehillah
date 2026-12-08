"""Retarget the Mixamo clips in raw/ onto the P-Vi.Art goalkeeper rig and export a GLB.
Env: SRC (source glb), OUT (output glb), TEX (optional png replacing the base colour atlas)."""
import bpy, os, re, math, mathutils
from mathutils import Matrix, Vector, Quaternion
D=os.path.dirname(os.path.abspath(__file__)); RAW=D+'/raw'
SRC=os.environ.get('SRC',D+'/gk/source_1k.glb'); OUT=os.environ.get('OUT',D+'/out/gk_keeper.glb'); TEX=os.environ.get('TEX')
ANIMS={'penalty_kick':'penalty_kick','soccer_idle':'idle_arms','idle_a':'idle_a','idle_b':'idle_b','idle_c':'idle_c','goalkeeper_idle':'gk_idle','gk_dive':'gk_dive','gk_block':'gk_block','victory':'victory','victory2':'fist_pump','defeat':'defeat','disappointed':'disappointed','gk_side':'gk_side','gk_catch':'gk_catch','gk_cheer':'gk_cheer','gk_miss':'gk_miss','sling_pitch':'sling_pitch','idle_transition':'idle_transition','defeat_b':'defeat_b','victory_b':'victory_b'}
KEEP=os.environ.get('KEEP')
if KEEP: ANIMS={k:v for k,v in ANIMS.items() if v in KEEP.split(',')}
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps=30  # Mixamo clips are 30 fps; the default 24 would retime re-imported clips
bpy.ops.import_scene.gltf(filepath=SRC)
t=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
for o in [o for o in bpy.data.objects if o.type=='MESH' and o.parent is None]: bpy.data.objects.remove(o,do_unlink=True)
if not os.environ.get('KEEP_ACTIONS'):
    for a in list(bpy.data.actions): bpy.data.actions.remove(a)
if TEX:
    for m in bpy.data.materials:
        b=m.node_tree.nodes['Principled BSDF']; l=b.inputs['Base Color'].links
        if l:
            node=l[0].from_node; old=node.image
            img=bpy.data.images.load(TEX); img.pack(); img.name='kit_'+os.path.basename(TEX)
            img.colorspace_settings.name=old.colorspace_settings.name
            node.image=img; print('TEX replaced',old.name,'->',img.name,img.size[:])
        for sock in ('Roughness','Metallic'):
            for lk in list(b.inputs[sock].links): m.node_tree.links.remove(lk)
        b.inputs['Roughness'].default_value=0.85; b.inputs['Metallic'].default_value=0.0
        for k in ('Specular IOR Level','Specular'):
            if k in b.inputs: b.inputs[k].default_value=0.15
tn=lambda n: re.sub(r'_0*\d+$','',n)
tmap={tn(b.name):b.name for b in t.data.bones}
tw=t.matrix_world.to_3x3().normalized()
def rest3(a,b): return (a.matrix_world.to_3x3().normalized()@a.data.bones[b].matrix_local.to_3x3())
bpy.context.view_layer.update()
th=(t.matrix_world@t.data.bones[tmap['Hips']].head_local).z
def yaw_of(a,foot,toe):
    fa=a.matrix_world@a.data.bones[foot].head_local; ta=a.matrix_world@a.data.bones[toe].head_local
    return math.atan2((ta-fa).y,(ta-fa).x)
order=[b.name for b in t.data.bones]  # parents precede children
def depth(b):
    d=0
    while b.parent: b=b.parent; d+=1
    return d
order=sorted(t.data.bones,key=depth)
CHILD={'Hips':'Spine','Spine':'Spine1','Spine1':'Spine2','Spine2':'Neck','Neck':'Head','Head':'HeadTop_End',
 'LeftShoulder':'LeftArm','LeftArm':'LeftForeArm','LeftForeArm':'LeftHand','LeftHand':'LeftHandMiddle1',
 'RightShoulder':'RightArm','RightArm':'RightForeArm','RightForeArm':'RightHand','RightHand':'RightHandMiddle1',
 'LeftUpLeg':'LeftLeg','LeftLeg':'LeftFoot','LeftFoot':'LeftToeBase','LeftToeBase':'LeftToe_End',
 'RightUpLeg':'RightLeg','RightLeg':'RightFoot','RightFoot':'RightToeBase','RightToeBase':'RightToe_End'}
for side in ('Left','Right'):
    for f in ('Thumb','Index','Middle','Ring','Pinky'):
        for i in (1,2,3): CHILD[f'{side}Hand{f}{i}']=f'{side}Hand{f}{i+1}'
def rest_dir_world(bn):
    b=t.data.bones[bn]; c=t.data.bones.get(tmap.get(CHILD.get(tn(bn)),''))
    if c is None: return None
    return (tw@(c.head_local-b.head_local)).normalized()
for b in order:
    pb=t.pose.bones[b.name]; pb.rotation_mode='QUATERNION'
acts={}
for src,name in ANIMS.items():
    before=set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=f'{RAW}/{src}.fbx')
    new=[o for o in bpy.data.objects if o not in before]
    s=[o for o in new if o.type=='ARMATURE'][0]
    for _b in s.data.bones: _b.name=re.sub(r'^mixamorig\d*:','',_b.name)
    act=s.animation_data.action; f0,f1=int(act.frame_range[0]),int(act.frame_range[1])
    _trim=dict(t.split(':',1) for t in os.environ.get('TRIM','').split(';') if t)
    if name in _trim: f0,f1=[int(v) for v in _trim[name].split(':')]
    sw=s.matrix_world.to_3x3().normalized()
    smap={b.name:b for b in s.data.bones}
    pairs=[(smap[tn(b.name)],b) for b in order if tn(b.name) in smap]
    # yaw difference between source and target facing (foot->toe at rest)
    ysrc=yaw_of(s,'LeftFoot','LeftToeBase') if 'LeftToeBase' in smap else 0
    ytgt=yaw_of(t,tmap['LeftFoot'],tmap['LeftToeBase'])
    # rest foot dirs are unreliable in a T-pose; use hips->head front instead: use the character's left-right axis
    ls=(s.matrix_world@s.data.bones['LeftUpLeg'].head_local)-(s.matrix_world@s.data.bones['RightUpLeg'].head_local)
    lt=(t.matrix_world@t.data.bones[tmap['LeftUpLeg']].head_local)-(t.matrix_world@t.data.bones[tmap['RightUpLeg']].head_local)
    yaw=math.atan2(lt.y,lt.x)-math.atan2(ls.y,ls.x)
    Rz=Matrix.Rotation(yaw,3,'Z')
    s.animation_data.action=act
    shp=(s.matrix_world@s.data.bones['Hips'].head_local).z
    ratio=th/shp
    tact=bpy.data.actions.new(name); t.animation_data_create(); t.animation_data.action=tact
    try: t.animation_data.action_slot=tact.slots[0]
    except Exception: pass
    bpy.context.scene.frame_set(f0); bpy.context.view_layer.update()
    h0=sw@Vector(s.pose.bones['Hips'].head)*1.0; h0=s.matrix_world@s.pose.bones['Hips'].head
    for f in range(f0,f1+1):
        bpy.context.scene.frame_set(f); bpy.context.view_layer.update()
        want={}
        for sb,tb in pairs:
            spb=s.pose.bones[sb.name]
            Rsp=sw@spb.matrix.to_3x3().normalized(); Rsr=sw@sb.matrix_local.to_3x3().normalized()
            Rtr=tw@tb.matrix_local.to_3x3().normalized()
            R0=Rz@(Rsp@Rsr.inverted())@Rz.inverted()@Rtr   # delta-transfer result (keeps twist)
            ck=CHILD.get(tn(tb.name)); sc_=s.pose.bones.get(ck) if ck else None
            rd=rest_dir_world(tb.name)
            if sc_ is not None and rd is not None and tn(tb.name)!='Head':  # older clips have no HeadTop_End; keep every clip's head the same way
                dsrc=(Rz@(sw@(sc_.head-spb.head))).normalized()
                cur=(R0@Rtr.inverted()@rd).normalized()
                R0=cur.rotation_difference(dsrc).to_matrix()@R0
            want[tb.name]=R0
        hw=s.matrix_world@s.pose.bones['Hips'].head
        Hw=Vector((0,0,0)); 
        base=t.matrix_world@t.data.bones[tmap['Hips']].head_local
        Hw=base+ (Rz@(hw-h0))*ratio
        Mpose={}
        for b in order:
            pb=t.pose.bones[b.name]
            Wr=want.get(b.name)
            if b.parent is None or Wr is None:
                # unmapped: keep rest relative to parent
                if b.parent is None: Mpose[b.name]=tw.inverted()@ (tw@b.matrix_local.to_3x3())  # rest rot in armature space
                else:
                    Mpose[b.name]=Mpose[b.parent.name]@b.parent.matrix_local.to_3x3().inverted()@b.matrix_local.to_3x3()
                pb.rotation_quaternion=Quaternion((1,0,0,0)); pb.location=(0,0,0)
            else:
                Ma=tw.inverted()@Wr; Mpose[b.name]=Ma
                par=Mpose[b.parent.name]@b.parent.matrix_local.to_3x3().inverted()@b.matrix_local.to_3x3()
                L=par.inverted()@Ma
                pb.rotation_quaternion=L.to_quaternion(); pb.location=(0,0,0)
            pb.keyframe_insert('rotation_quaternion',frame=f)
        hb=t.pose.bones[tmap['Hips']]
        # hips translation: pose-space offset in armature space, converted to bone-local axes
        Ma_off=t.matrix_world.inverted()@Hw - t.data.bones[tmap['Hips']].head_local
        parrot=(Mpose[hb.parent.name]@hb.parent.bone.matrix_local.to_3x3().inverted()@hb.bone.matrix_local.to_3x3()) if hb.parent else hb.bone.matrix_local.to_3x3()
        hb.location=parrot.inverted()@Ma_off
        hb.keyframe_insert('location',frame=f)
    t.animation_data.action=None
    tr=t.animation_data.nla_tracks.new(); tr.name=name; tr.strips.new(name,1,tact)
    acts[name]=tact; print('CLIP',name,f0,f1,'yaw',round(math.degrees(yaw)),'ratio',round(ratio,3))
    for o in new: bpy.data.objects.remove(o,do_unlink=True)
    bpy.data.actions.remove(act)
os.makedirs(os.path.dirname(OUT),exist_ok=True)
bpy.ops.export_scene.gltf(filepath=OUT,export_format='GLB',export_animations=True,export_nla_strips=True,export_apply=False,export_yup=True)
print('exported',OUT,list(acts))
