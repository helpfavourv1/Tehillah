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
def colour(mat,rgb,rough=0.6):
    mat.use_nodes=True
    bsdf=mat.node_tree.nodes.get('Principled BSDF')
    for n in list(mat.node_tree.nodes):
        if n.type=='TEX_IMAGE': mat.node_tree.nodes.remove(n)
    bsdf.inputs['Base Color'].default_value=(*rgb,1)
    bsdf.inputs['Roughness'].default_value=rough
    bsdf.inputs['Metallic'].default_value=0.0
KIT={'Topmat':(0.02,0.30,0.14),'Bottommat':(0.80,0.80,0.80),'Shoesmat':(0.02,0.02,0.02),'Hairmat':(0.01,0.01,0.01),'Bodymat':(0.17,0.09,0.05),'Eyelashmat':(0.01,0.01,0.01)}
for m in bpy.data.materials:
    if m.name in KIT: colour(m,KIT[m.name], 0.5 if m.name!='Bodymat' else 0.55)

import mathutils, bmesh
from PIL import Image, ImageDraw, ImageFont
def mesh(n): return bpy.data.objects[n]
body,tops,bots,shoes=mesh('Body'),mesh('Tops'),mesh('Bottoms'),mesh('Shoes')
from mathutils.bvhtree import BVHTree
def fit(obj,target,off,fac):
    tm_=target.matrix_world; om=obj.matrix_world; omi=om.inverted()
    bv=BVHTree.FromPolygons([tm_@v.co for v in target.data.vertices],[tuple(p.vertices) for p in target.data.polygons])
    n=len(obj.data.vertices); disp=[mathutils.Vector((0,0,0))]*n
    for v in obj.data.vertices:
        w=om@v.co
        loc,nor,idx,dist=bv.find_nearest(w)
        if loc is None: continue
        inside=(w-loc).dot(nor)<0
        gap=(w-loc).length*(-1 if inside else 1)
        if gap>off: disp[v.index]=(loc+nor*off-w)*fac
    adj=[set() for _ in range(n)]
    for e in obj.data.edges:
        a_,b_=e.vertices; adj[a_].add(b_); adj[b_].add(a_)
    for _ in range(6):
        disp=[(disp[i]+sum((disp[j] for j in adj[i]),mathutils.Vector()))/(1+len(adj[i])) if adj[i] else disp[i] for i in range(n)]
    for v in obj.data.vertices: v.co=omi@(om@v.co+disp[v.index])
print('MATS',body.matrix_world.to_scale(),tops.matrix_world.to_scale(),max((body.matrix_world@v.co).z for v in body.data.vertices),min((body.matrix_world@v.co).z for v in body.data.vertices))
import os
if 'nofit' not in os.environ.get('SKIP',''):
    fit(tops,body,0.006,1.0)
    tw_=[om_@v.co for om_ in [tops.matrix_world] for v in tops.data.vertices]
    tz0=min(p.z for p in tw_); tz1=max(p.z for p in tw_); cx=sum(p.x for p in tw_)/len(tw_); cy=sum(p.y for p in tw_)/len(tw_)
    tmi=tops.matrix_world.inverted()
    for v,w in zip(tops.data.vertices,tw_):
        t=(w.z-tz0)/(tz1-tz0)
        if t<0.12:
            k=(0.12-t)/0.12; dx,dy=w.x-cx,w.y-cy; l=max((dx*dx+dy*dy)**0.5,1e-6)
            w2=mathutils.Vector((w.x+dx/l*0.02*k*(tz1-tz0)*0.05,w.y+dy/l*0.02*k*(tz1-tz0)*0.05,w.z-0.012*k*(tz1-tz0)*0.3))
            v.co=tmi@w2
def garment(name,z0f,z1f,off,mat):
    bm=bmesh.new(); bm.from_mesh(body.data); bm.faces.ensure_lookup_table()
    zs=[(body.matrix_world@v.co).z for v in bm.verts]; zmin,zmax=min(zs),max(zs); H_=zmax-zmin
    rm=[f for f in bm.faces if not all(zmin+z0f*H_<(body.matrix_world@v.co).z<zmin+z1f*H_ for v in f.verts)]
    bmesh.ops.delete(bm,geom=rm,context='FACES'); bm.normal_update()
    for v in bm.verts: v.co+=v.normal*off
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ob=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(ob)
    ob.parent=arm; ob.matrix_world=body.matrix_world.copy()
    for vg in body.vertex_groups: ob.vertex_groups.new(name=vg.name)
    kd=mathutils.kdtree.KDTree(len(body.data.vertices))
    for i,v in enumerate(body.data.vertices): kd.insert(v.co,i)
    kd.balance()
    for v in me.vertices:
        co,i,d=kd.find(v.co)
        for g in body.data.vertices[i].groups: ob.vertex_groups[g.group].add([v.index],g.weight,'REPLACE')
    mo=ob.modifiers.new('Armature','ARMATURE'); mo.object=arm
    me.materials.append(mat)
    for p in me.polygons: p.use_smooth=True
    return ob
def flat_mat(name,rgb,rough):
    m=bpy.data.materials.new(name); m.use_nodes=True
    b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*rgb,1); b.inputs['Roughness'].default_value=rough
    return m
so=garment('Socks',0.045,0.335,0.004,flat_mat('Sockmat',(0.02,0.33,0.15),0.85))
# Shorts: reshape the Bottoms legs into clean football shorts and add bare thighs below the hem
def shape_legs(obj,hem_frac,r_top,r_hem,skin=False,skin_gap=0.0):
    legs={}
    for side in ('Left','Right'):
        a=arm.matrix_world@arm.data.bones[f'mixamorig:{side}UpLeg'].head_local
        k=arm.matrix_world@arm.data.bones[f'mixamorig:{side}Leg'].head_local
        legs[side]=(a,k)
    mw=obj.matrix_world; mwi=mw.inverted()
    for v in obj.data.vertices:
        w=mw@v.co
        side='Left' if abs(w.x-legs['Left'][0].x)<abs(w.x-legs['Right'][0].x) else 'Right'
        a,k=legs[side]; L=(k-a).length; d=(k-a)/L
        t=(w-a).dot(d)/L; rad=(w-a)-d*(t*L); r=rad.length
        blend=min(max((t-0.04)/0.14,0.0),1.0); blend=blend*blend*(3-2*blend)
        tt=min(t,1.0) if skin else min(t,hem_frac)
        rt=r_top+(r_hem-r_top)*min(max(tt,0.0),1.0)-(skin_gap if skin else 0.0)
        r2=r+(rt-r)*blend
        if r>1e-6: rad=rad/r*r2
        w2=a+d*(tt*L)+rad if blend>0 else w
        v.co=mwi@(w if blend==0 else w2)
bots_skin=bots.copy(); bots_skin.data=bots.data.copy(); bots_skin.name='Thighs'; bpy.context.scene.collection.objects.link(bots_skin)
bots_skin.parent=arm; bots_skin.matrix_world=bots.matrix_world.copy()
for m_ in bots_skin.modifiers: pass
shape_legs(bots,0.62,0.112,0.104)
shape_legs(bots_skin,0.62,0.098,0.064,skin=True,skin_gap=0.0)
_zc=(arm.matrix_world@arm.data.bones['mixamorig:LeftUpLeg'].head_local).z-0.5*((arm.matrix_world@arm.data.bones['mixamorig:LeftUpLeg'].head_local)-(arm.matrix_world@arm.data.bones['mixamorig:LeftLeg'].head_local)).length*0.55
_bm=bmesh.new(); _bm.from_mesh(bots_skin.data); _bm.faces.ensure_lookup_table()
_rm=[f for f in _bm.faces if any((bots_skin.matrix_world@v.co).z>_zc for v in f.verts)]
bmesh.ops.delete(_bm,geom=_rm,context='FACES'); _bm.to_mesh(bots_skin.data); _bm.free()
bots_skin.data.materials.clear(); bots_skin.data.materials.append(bpy.data.materials['Bodymat'])
for o_ in (bots,bots_skin):
    for p in o_.data.polygons: p.use_smooth=True
# planar UVs: back half (y>0 side faces away?) decide by face centre
def planar_uv(obj,front_sign):
    me=obj.data; uvl=me.uv_layers.new(name='kit'); me.uv_layers.active=uvl
    pts=[obj.matrix_world@v.co for v in me.vertices]
    x0,x1=min(p.x for p in pts),max(p.x for p in pts); z0,z1=min(p.z for p in pts),max(p.z for p in pts)
    for poly in me.polygons:
        c=sum((pts[i] for i in poly.vertices),mathutils.Vector())/len(poly.vertices)
        back = (c.y*front_sign)>0
        for li in poly.loop_indices:
            p=pts[me.loops[li].vertex_index]
            u=(p.x-x0)/(x1-x0); v=(p.z-z0)/(z1-z0)
            if back: u=1-u
            uvl.data[li].uv=(u*0.5+(0.5 if not back else 0.0),v)
# which way does the player face? Mixamo faces -Y or +Y in Blender; detect via nose: Eyes mesh centre vs Head
ey=mesh('Eyes'); epts=[ey.matrix_world@v.co for v in ey.data.vertices]; eyc=sum(epts,mathutils.Vector())/len(epts)
hd=arm.matrix_world@arm.pose.bones['mixamorig:Head'].head
face_dir= 1 if eyc.y>hd.y else -1
print('FACE_DIR',face_dir)
# front is where face points: front_sign passes sign so that back=(c.y*sign<0) is the side opposite face
planar_uv(tops,face_dir)
W=H=1024
img=Image.new('RGB',(W,H),(6,84,40)); d=ImageDraw.Draw(img)
# back half = left half [0,512): number
F=ImageFont.truetype('/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf',250)
for hx,label in ((0,'10'),):
    tw=d.textlength(label,font=F); d.text((hx+256-tw/2,230),label,font=F,fill=(255,255,255))
# sleeve trim stripes and collar band on both halves
for hx in (0,512):
    d.rectangle([hx,0,hx+512,40],fill=(255,255,255))      # collar/neck band zone (top of garment)
    d.rectangle([hx,H-70,hx+512,H],fill=(255,255,255))    # hem
# front chest badge: simple shield on right half
d.polygon([(700,200),(820,200),(820,290),(760,350),(700,290)],fill=(255,255,255)); d.polygon([(712,212),(808,212),(808,286),(760,334),(712,286)],fill=(6,84,40))
d.ellipse([744,236,776,268],fill=(255,255,255))
img.save('/home/claude/work/out/jersey.png')
tm=bpy.data.materials['Topmat']; tm.use_nodes=True; nt=tm.node_tree
for n in list(nt.nodes):
    if n.type=='TEX_IMAGE': nt.nodes.remove(n)
tex=nt.nodes.new('ShaderNodeTexImage'); tex.image=bpy.data.images.load('/home/claude/work/out/jersey.png'); tex.image.pack()
uvn=nt.nodes.new('ShaderNodeUVMap'); uvn.uv_map='kit'
nt.links.new(uvn.outputs[0],tex.inputs[0]); b=nt.nodes['Principled BSDF']; nt.links.new(tex.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=0.8
# sock material: green with white band
for o in (body,tops,shoes,mesh('Hair')):
    for p in o.data.polygons: p.use_smooth=True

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
bpy.ops.export_scene.gltf(filepath=f'{OUT}/player.glb',export_format='GLB',export_animations=True,export_nla_strips=True,export_apply=False,export_yup=True)
print('exported',anim_names)
