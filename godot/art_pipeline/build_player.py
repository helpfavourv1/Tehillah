import bpy, sys, os, math
RAW=__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)),'raw')
OUT='/home/claude/work/out'
ANIMS={'penalty_kick':'penalty_kick','soccer_idle':'idle','goalkeeper_idle':'gk_idle','gk_dive':'gk_dive','gk_block':'gk_block'}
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
    fit(bots,body,0.016,0.35)
    tw_=[om_@v.co for om_ in [tops.matrix_world] for v in tops.data.vertices]
    tz0=min(p.z for p in tw_); tz1=max(p.z for p in tw_); cx=sum(p.x for p in tw_)/len(tw_); cy=sum(p.y for p in tw_)/len(tw_)
    tmi=tops.matrix_world.inverted()
    for v,w in zip(tops.data.vertices,tw_):
        t=(w.z-tz0)/(tz1-tz0)
        if t<0.12:
            k=(0.12-t)/0.12; dx,dy=w.x-cx,w.y-cy; l=max((dx*dx+dy*dy)**0.5,1e-6)
            w2=mathutils.Vector((w.x+dx/l*0.02*k*(tz1-tz0)*0.05,w.y+dy/l*0.02*k*(tz1-tz0)*0.05,w.z-0.012*k*(tz1-tz0)*0.3))
            v.co=tmi@w2
# socks: duplicate lower-leg skin, push out a hair
bm=bmesh.new(); bm.from_mesh(body.data); bm.faces.ensure_lookup_table()
zs=[(body.matrix_world@v.co).z for v in bm.verts]; zmin,zmax=min(zs),max(zs); H_=zmax-zmin
keep=[f for f in bm.faces if all(zmin+0.045*H_<(body.matrix_world@v.co).z<zmin+0.27*H_ for v in f.verts)]
rm=[f for f in bm.faces if f not in keep]
bmesh.ops.delete(bm,geom=rm,context='FACES')
bm.normal_update()
for v in bm.verts: v.co+=v.normal*0.004
sock=bpy.data.meshes.new('Socks'); bm.to_mesh(sock); bm.free()
so=bpy.data.objects.new('Socks',sock); bpy.context.scene.collection.objects.link(so)
so.parent=arm; so.matrix_world=body.matrix_world.copy()
for vg in body.vertex_groups: so.vertex_groups.new(name=vg.name)
src=body.data; 
# transfer weights by nearest vertex
kd=mathutils.kdtree.KDTree(len(src.vertices))
for i,v in enumerate(src.vertices): kd.insert(v.co,i)
kd.balance()
for v in sock.vertices:
    co,i,d=kd.find(v.co)
    for g in src.vertices[i].groups: so.vertex_groups[g.group].add([v.index],g.weight,'REPLACE')
mo=so.modifiers.new('Armature','ARMATURE'); mo.object=arm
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
sm=bpy.data.materials.new('Sockmat'); sm.use_nodes=True; sm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(0.02,0.33,0.15,1); sm.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=0.85
so.data.materials.append(sm)
for o in (body,tops,bots,shoes,mesh('Hair')):
    for p in o.data.polygons: p.use_smooth=True

anim_names=[]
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
    anim_names.append(name)
    for o in new: bpy.data.objects.remove(o,do_unlink=True)
    bpy.data.actions.remove(act)
arm.animation_data.action=None
bpy.ops.export_scene.gltf(filepath=f'{OUT}/player.glb',export_format='GLB',export_animations=True,export_nla_strips=True,export_apply=False,export_yup=True)
print('exported',anim_names)
