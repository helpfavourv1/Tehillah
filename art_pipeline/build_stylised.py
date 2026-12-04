import bpy, sys, os, math
RAW=__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)),'raw')
OUT=__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)),'out')
__import__('os').makedirs(OUT,exist_ok=True)
ANIMS={'penalty_kick':'penalty_kick','soccer_idle':'idle_arms','idle_a':'idle_a','idle_b':'idle_b','idle_c':'idle_c','goalkeeper_idle':'gk_idle','gk_dive':'gk_dive','gk_block':'gk_block','victory':'victory','victory2':'fist_pump','defeat':'defeat','disappointed':'disappointed','gk_side':'gk_side','gk_catch':'gk_catch','gk_cheer':'gk_cheer','gk_miss':'gk_miss'}
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=f'{RAW}/ciao-group_Remy.fbx')
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
for a in list(bpy.data.actions): bpy.data.actions.remove(a)
hips_h=arm.data.bones['mixamorig:Hips'].head_local.z
arm.animation_data_create()
bpy.context.view_layer.update()
remy_hips_world=arm.matrix_world@arm.pose.bones['mixamorig:Hips'].head.copy(); remy_h=remy_hips_world.z
print('REMY hips world',remy_hips_world)
print('remy hips rest z',hips_h)
# ---- stylised kit: rigid-weighted low-poly body built from the rig itself ----
import bmesh, mathutils
from mathutils import Vector
KIT_NAME=os.environ.get('KIT','outfield')
KITS={
 'outfield':dict(top=(0.80,0.07,0.10),shorts=(0.96,0.96,0.96),socks=(0.80,0.07,0.10),trim=(0.97,0.97,0.97),boots=(0.04,0.04,0.05),hair=(0.05,0.035,0.03),skin=(0.62,0.40,0.28),glove=None),
 'keeper':dict(top=(0.97,0.76,0.04),shorts=(0.05,0.05,0.07),socks=(0.97,0.76,0.04),trim=(0.05,0.05,0.07),boots=(0.04,0.04,0.05),hair=(0.05,0.035,0.03),skin=(0.62,0.40,0.28),glove=(0.95,0.35,0.05)),
}
K=KITS[KIT_NAME]
M=2.28
for o in [o for o in bpy.data.objects if o.type=='MESH']: bpy.data.objects.remove(o,do_unlink=True)
for m in list(bpy.data.materials): bpy.data.materials.remove(m)
B=lambda n: arm.data.bones['mixamorig:'+n].head_local.copy()
def mk_mat(name,rgb,rough=0.62):
    m=bpy.data.materials.new(name); m.use_nodes=True
    b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*rgb,1); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=0.0
    return m
LAYERS={}
def layer(mat):
    if mat not in LAYERS:
        bm=bmesh.new(); LAYERS[mat]=(bm,bm.verts.layers.deform.verify())
    return LAYERS[mat]
GI={b.name:i for i,b in enumerate(arm.data.bones)}
def addgeo(mat,verts,faces,weights):
    bm,dl=layer(mat)
    vs=[]
    for p,w in zip(verts,weights):
        v=bm.verts.new(p)
        for bn,wt in w.items(): v[dl][GI['mixamorig:'+bn]]=wt
        vs.append(v)
    for f in faces: bm.faces.new([vs[i] for i in f])
def ring_pts(c,rx,ry,seg,axis_x=Vector((1,0,0)),axis_y=Vector((0,1,0))):
    return [c+axis_x*rx*math.cos(2*math.pi*i/seg)+axis_y*ry*math.sin(2*math.pi*i/seg) for i in range(seg)]
def loft(mat,rings,seg=14,cap_top=True,cap_bot=True):
    # rings: [(centre,rx,ry,{bone:w})]
    verts=[];faces=[];w=[]
    for c,rx,ry,wt in rings:
        for p in ring_pts(c,rx,ry,seg): verts.append(p); w.append(wt)
    for r in range(len(rings)-1):
        for i in range(seg):
            a=r*seg+i;b=r*seg+(i+1)%seg;c2=(r+1)*seg+(i+1)%seg;d=(r+1)*seg+i
            faces.append([a,d,c2,b])
    if cap_top:
        verts.append(rings[0][0]);w.append(rings[0][3]);ci=len(verts)-1
        faces+= [[ci,(i+1)%seg,i] for i in range(seg)]
    if cap_bot:
        verts.append(rings[-1][0]);w.append(rings[-1][3]);ci=len(verts)-1;o=(len(rings)-1)*seg
        faces+= [[ci,o+i,o+(i+1)%seg] for i in range(seg)]
    addgeo(mat,verts,faces,w)
def perp(axis):
    t=Vector((0,0,1)) if abs(axis.normalized().z)<0.9 else Vector((1,0,0))
    u=axis.cross(t).normalized(); return u,axis.cross(u).normalized()
def tube(mat,a,b,ra,rb,bone,seg=10,cap=True,wa=None,wb=None):
    ax=(b-a); u,v=perp(ax)
    verts=[];faces=[];w=[]
    for c,r,wt in ((a,ra,wa or {bone:1.0}),(b,rb,wb or {bone:1.0})):
        for i in range(seg):
            ang=2*math.pi*i/seg; verts.append(c+(u*math.cos(ang)+v*math.sin(ang))*r); w.append(wt)
    for i in range(seg): faces.append([i,seg+i,seg+(i+1)%seg,(i+1)%seg])
    addgeo(mat,verts,faces,w)
    if cap:
        ball(mat,a,ra,ra,ra,wa or {bone:1.0},seg=seg,rings=5); ball(mat,b,rb,rb,rb,wb or {bone:1.0},seg=seg,rings=5)
def ball(mat,c,rx,ry,rz,wt,seg=12,rings=7):
    verts=[];faces=[];w=[]
    for j in range(1,rings):
        phi=math.pi*j/rings
        for i in range(seg):
            th=2*math.pi*i/seg
            verts.append(c+Vector((rx*math.sin(phi)*math.cos(th),ry*math.sin(phi)*math.sin(th),rz*math.cos(phi)))); w.append(wt)
    for j in range(rings-2):
        for i in range(seg):
            a=j*seg+i;b=j*seg+(i+1)%seg
            faces.append([a,b,b+seg,a+seg])
    verts.append(c+Vector((0,0,rz)));w.append(wt);top=len(verts)-1
    verts.append(c+Vector((0,0,-rz)));w.append(wt);bot=len(verts)-1
    faces+=[[top,(i+1)%seg,i] for i in range(seg)]
    o=(rings-2)*seg
    faces+=[[bot,o+i,o+(i+1)%seg] for i in range(seg)]
    addgeo(mat,verts,faces,w)
mTop=mk_mat('Topmat',K['top'],0.7); mSkin=mk_mat('Bodymat',K['skin'],0.7); mSh=mk_mat('Shortsmat',K['shorts'],0.7)
mSock=mk_mat('Sockmat',K['socks'],0.75); mTrim=mk_mat('Trimmat',K['trim'],0.6); mBoot=mk_mat('Bootmat',K['boots'],0.4); mHair=mk_mat('Hairmat',K['hair'],0.9)
mEye=mk_mat('Eyemat',(0.02,0.02,0.03),0.3)
mGlove=mk_mat('Glovemat',K['glove'],0.7) if K['glove'] else mSkin
Z=Vector((0,0,1)); Yb=Vector((0,-1,0))  # -Y is forward
hips=B('Hips'); sp=B('Spine'); sp1=B('Spine1'); sp2=B('Spine2'); neck=B('Neck'); head=B('Head'); htop=B('HeadTop_End')
# torso (jersey), ring weights follow the spine chain so it bends smoothly
loft(mTop,[
 (hips+Z*0.02*M,0.165*M,0.108*M,{'Hips':1.0}),
 (sp+Z*0.0,0.162*M,0.112*M,{'Spine':1.0}),
 (sp1+Z*0.0,0.176*M,0.116*M,{'Spine1':1.0}),
 (sp2+Z*0.10*M,0.205*M,0.128*M,{'Spine2':1.0}),
 (neck-Z*0.060*M,0.215*M,0.124*M,{'Spine2':1.0}),
 (neck-Z*0.030*M,0.165*M,0.108*M,{'Spine2':1.0}),
 (neck+Z*0.005*M,0.095*M,0.085*M,{'Neck':0.6,'Spine2':0.4}),
],seg=14)
tube(mTrim,neck-Z*0.005*M,neck+Z*0.03*M,0.082*M,0.074*M,'Neck',seg=12,cap=False)
tube(mSkin,neck,head+Z*0.02*M,0.062*M,0.062*M,'Neck',seg=10,cap=False)
# head (stylised, slightly large), hair cap, eyes
hc=head+(htop-head)*0.42
ball(mSkin,hc,0.135*M,0.142*M,0.158*M,{'Head':1.0},seg=14,rings=9)
ball(mHair,hc+Vector((0,0.018*M,0.034*M)),0.145*M,0.147*M,0.152*M,{'Head':1.0},seg=14,rings=8)
for s in (-1,1): ball(mEye,hc+Vector((s*0.058*M,-0.128*M,0.012*M)),0.018*M,0.014*M,0.021*M,{'Head':1.0},seg=6,rings=4)
# shorts
loft(mSh,[
 (hips+Z*0.07*M,0.188*M,0.126*M,{'Hips':1.0}),
 (hips-Z*0.01*M,0.196*M,0.132*M,{'Hips':1.0}),
 (hips-Z*0.09*M,0.192*M,0.130*M,{'Hips':1.0}),
],seg=14)
for side,sg in (('Left',1),('Right',-1)):
    sh=B(side+'Arm'); el=B(side+'ForeArm'); wr=B(side+'Hand'); hm=B(side+'HandMiddle1')
    ul=B(side+'UpLeg'); kn=B(side+'Leg'); an=B(side+'Foot'); tb=B(side+'ToeBase'); te=B(side+'Toe_End')
    # arm: sleeve, bare arm, forearm, hand
    ball(mTop,sh,0.095*M,0.095*M,0.095*M,{side+'Arm':1.0},seg=10,rings=6)
    tube(mTop,sh,sh+(el-sh)*0.55,0.086*M,0.074*M,side+'Arm',seg=10)
    tube(mSkin,sh+(el-sh)*0.52,el,0.066*M,0.058*M,side+'Arm',seg=10)
    ball(mSkin,el,0.060*M,0.060*M,0.060*M,{side+'ForeArm':1.0},seg=10,rings=6)
    tube(mSkin,el,wr,0.058*M,0.046*M,side+'ForeArm',seg=10)
    hand_c=wr+(hm-wr)*0.9
    gm=mGlove
    ball(gm,hand_c,0.075*M,0.058*M,0.058*M,{side+'Hand':1.0},seg=10,rings=6)
    # leg: short leg, bare thigh, knee, sock, boot
    tube(mSh,ul+Vector((0,0,0.02*M)),ul+(kn-ul)*0.58,0.118*M,0.106*M,side+'UpLeg',seg=12)
    tube(mSkin,ul+(kn-ul)*0.55,kn,0.088*M,0.072*M,side+'UpLeg',seg=10)
    ball(mSkin,kn,0.072*M,0.072*M,0.072*M,{side+'Leg':1.0},seg=10,rings=6)
    top=kn+(an-kn)*0.12
    tube(mTrim,top,kn+(an-kn)*0.22,0.074*M,0.070*M,side+'Leg',seg=10)
    tube(mSock,kn+(an-kn)*0.2,an,0.070*M,0.054*M,side+'Leg',seg=10)
    tube(mBoot,an+Vector((0,0.012*M,-0.01*M)),tb+Vector((0,0,-0.005*M)),0.068*M,0.062*M,side+'Foot',seg=10)
    tube(mBoot,tb+Vector((0,0,-0.005*M)),te,0.062*M,0.044*M,side+'ToeBase',seg=10)
# build objects
for mat,(bm,dl) in LAYERS.items():
    me=bpy.data.meshes.new(mat.name+'_mesh'); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth=True
    ob=bpy.data.objects.new(mat.name.replace('mat','').capitalize(),me)
    bpy.context.scene.collection.objects.link(ob)
    me.materials.append(mat)
    for b in arm.data.bones: ob.vertex_groups.new(name=b.name)
    ob.parent=arm; ob.parent_type='OBJECT'
    mod=ob.modifiers.new('Armature','ARMATURE'); mod.object=arm
bpy.context.view_layer.update()

anim_names=[]
acts={}
for src,name in ANIMS.items():
    before=set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=f'{RAW}/{src}.fbx')
    new=[o for o in bpy.data.objects if o not in before]
    a2=[o for o in new if o.type=='ARMATURE'][0]
    act=a2.animation_data.action
    f0,f1=int(act.frame_range[0]),int(act.frame_range[1])
    P={}
    for f in range(f0,f1+1):
        bpy.context.scene.frame_set(f); bpy.context.view_layer.update()
        P[f]=a2.matrix_world@a2.pose.bones['Hips'].head.copy()
    anim_rest_h=P[f0].z
    hips2=a2.data.bones['Hips'].head_local.z
    scale=hips_h/hips2 if hips2 else 1
    print(name,'frames',act.frame_range[:],'hips ratio',round(scale,3))
    act2=act.copy(); act2.name=name
    fcs=[fc for l in act2.layers for st_ in l.strips for cb in st_.channelbags for fc in cb.fcurves]
    print(' fcurves',len(fcs))
    for fc in fcs:
        if fc.data_path.startswith('pose.bones["'):
            b=fc.data_path.split('"')[1]
            fc.data_path=fc.data_path.replace(f'pose.bones["{b}"]',f'pose.bones["mixamorig:{b}"]')
    # drop hips translation channels, rebuild from world-space deltas
    for l in act2.layers:
        for st_ in l.strips:
            for cb in st_.channelbags:
                for fc in [c for c in cb.fcurves if c.data_path=='pose.bones["mixamorig:Hips"].location']: cb.fcurves.remove(fc)
    if not arm.animation_data: arm.animation_data_create()
    arm.animation_data.action=act2
    try: arm.animation_data.action_slot=act2.slots[0]
    except Exception as e: print('slot',e)
    pbh=arm.pose.bones['mixamorig:Hips']
    ratio=remy_h/anim_rest_h
    for f in range(f0,f1+1):
        bpy.context.scene.frame_set(f); bpy.context.view_layer.update()
        tgt=remy_hips_world+(P[f]-P[f0])*ratio
        M=pbh.matrix.copy(); M.translation=arm.matrix_world.inverted()@tgt
        pbh.matrix=M; pbh.keyframe_insert('location',frame=f)
    arm.animation_data.action=None
    tr=arm.animation_data.nla_tracks.new(); tr.name=name
    st=tr.strips.new(name,1,act2)
    acts[name]=act2
    anim_names.append(name)
    for o in new: bpy.data.objects.remove(o,do_unlink=True)
    bpy.data.actions.remove(act)
# a quiet standing idle: the first pose of the fist pump held, with a slow breath
import mathutils as _m
fp=acts['fist_pump']
arm.animation_data.action=fp
try: arm.animation_data.action_slot=fp.slots[0]
except Exception as e: print('slot',e)
bpy.context.scene.frame_set(int(fp.frame_range[0])); bpy.context.view_layer.update()
_hp=arm.pose.bones['mixamorig:Hips']
_h=arm.matrix_world@_hp.head
_R=_m.Matrix.Translation(_h)@_m.Matrix.Rotation(3.14159265,4,'Z')@_m.Matrix.Translation(-_h)
_M=_hp.matrix.copy(); _hp.matrix=arm.matrix_world.inverted()@(_R@(arm.matrix_world@_M))
bpy.context.view_layer.update()
held={pb.name:(pb.rotation_mode,pb.rotation_quaternion.copy(),pb.rotation_euler.copy(),pb.location.copy()) for pb in arm.pose.bones}
arm.animation_data.action=None
st=bpy.data.actions.new('stand')
arm.animation_data.action=st
FR=(1,45,90)
for k,f in enumerate(FR):
    bpy.context.scene.frame_set(f)
    amp=(0.0,0.012,0.0)[k]
    for pb in arm.pose.bones:
        mode,q,e,loc=held[pb.name]
        pb.rotation_mode=mode
        pb.rotation_quaternion=q; pb.rotation_euler=e; pb.location=loc
        if pb.name.endswith(('Spine','Spine1','Spine2')) and mode=='QUATERNION':
            pb.rotation_quaternion=q@_m.Euler((amp,0,0)).to_quaternion()
        if mode=='QUATERNION': pb.keyframe_insert('rotation_quaternion',frame=f)
        else: pb.keyframe_insert('rotation_euler',frame=f)
        if pb.name.endswith('Hips'): pb.keyframe_insert('location',frame=f)
arm.animation_data.action=None
tr=arm.animation_data.nla_tracks.new(); tr.name='stand'; tr.strips.new('stand',1,st)
arm.animation_data.action=None
bpy.ops.export_scene.gltf(filepath=f'{OUT}/{KIT_NAME}.glb',export_format='GLB',export_animations=True,export_nla_strips=True,export_apply=False,export_yup=True)
print('exported',anim_names)
