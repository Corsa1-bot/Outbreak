# the far pines: the four RoadPines photographed square on into ONE 2048x1024 cut-out picture, on 2-triangle cards
import sys, os
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),"road_pines.py")).read().split('if "--glb"')[0]
exec(src)
import numpy as np
FW,FH=18.0,31.0
for o in list(bpy.data.objects):
    if not o.name.startswith("RoadPine"): bpy.data.objects.remove(o)
def light(name,e,rot,col):
    l=bpy.data.lights.new(name,"SUN"); l.energy=e; l.color=col; l.angle=.3; ob=bpy.data.objects.new(name,l); ob.rotation_euler=rot; sc.collection.objects.link(ob)
light("moon",3.2,(math.radians(38),math.radians(24),0),(.8,.9,1)); light("fill",.5,(math.radians(80),0,0),(.7,.85,1))
w=sc.world; w.use_nodes=True
for n in w.node_tree.nodes:
    if n.type=="BACKGROUND": n.inputs[0].default_value=(.35,.42,.5,1); n.inputs[1].default_value=.35
cd=bpy.data.cameras.new("c"); cd.type="ORTHO"; cd.ortho_scale=FH; cam=bpy.data.objects.new("c",cd); sc.collection.objects.link(cam); sc.camera=cam
cd.sensor_fit="VERTICAL"
r=sc.render; r.film_transparent=True; r.resolution_x=512; r.resolution_y=1024; r.resolution_percentage=100; r.pixel_aspect_x=FW/FH*2; r.pixel_aspect_y=1
r.image_settings.file_format="PNG"; r.image_settings.color_mode="RGBA"; sc.view_settings.view_transform="Standard"; sc.view_settings.look="None"; sc.view_settings.exposure=0
cells=[]
for i in range(4):
    for o in bpy.data.objects:
        if o.name.startswith("RoadPine"): o.hide_render=not o.name.startswith("RoadPine%d_"%i)
    cam.location=((i-1.5)*40,-100,FH/2-.4); cam.rotation_euler=(math.pi/2,0,0); cd.clip_end=300
    r.filepath=os.path.join(OUT,"card%d.png"%i); bpy.ops.render.render(write_still=True)
    im=bpy.data.images.load(r.filepath); a=np.array(im.pixels[:],dtype=np.float32).reshape(1024,512,4); cells.append(a)   # rows bottom up
A=np.concatenate(cells,axis=1); rgb,al=A[...,:3],A[...,3]
g=rgb.mean(axis=2,keepdims=True); rgb=g+(rgb-g)*.62; rgb=rgb*np.array([.82,.95,1.06],np.float32)            # cooler, greyer: night green
y=np.linspace(0,1,1024,dtype=np.float32)[:,None,None]
fade=.16+.84*np.clip((y-.02)/.75,0,1)**1.15                                                                    # foot lost in the dark
rgb=np.clip(rgb*fade*float(T.arg("--gain","0.62")),0,1)
# bleed the needle colour out under the see-through pixels, so the edges don't go black or white when it is small
m=(al>.5).astype(np.float32); c=rgb*m[...,None]; acc,wt=c.copy(),m.copy()
for k in range(7):
    s=2**k
    for ax in (0,1):
        acc=acc+np.roll(acc,s,ax)+np.roll(acc,-s,ax); wt=wt+np.roll(wt,s,ax)+np.roll(wt,-s,ax)
    f=acc/np.maximum(wt,1e-6)[...,None]; hole=(m<.5)&(wt>0); c[hole]=f[hole]; m=np.maximum(m,(wt>0)*1.0); acc,wt=c*m[...,None],m.copy()
al=np.clip((al-.25)/.4,0,1)
out=np.dstack([c,al]).astype(np.float32)
img=bpy.data.images.new("pinecards",2048,1024,alpha=True); img.alpha_mode="CHANNEL_PACKED"; img.pixels=out.ravel(); p=os.path.join(OUT,"pinecards.png"); img.filepath_raw=p; img.file_format="PNG"; img.save()
img=bpy.data.images.load(p); nrm=bpy.data.images.new("flat",4,4); nrm.colorspace_settings.name="Non-Color"; nrm.pixels=[.5,.5,1,1]*16; nrm.filepath_raw=os.path.join(OUT,"flat.png"); nrm.file_format="PNG"; nrm.save()
mat=T.material("PineCard",img,nrm,True,1.0); coll=bpy.data.collections.new("cards"); sc.collection.children.link(coll); obs=[]
for i in range(4):
    u0,u1=i/4+.001,(i+1)/4-.001; v=[(-FW/2,0,0),(FW/2,0,0),(FW/2,0,FH),(-FW/2,0,FH)]
    o=T.make_object("PineCard%d"%i,(v,[(u0,.001),(u1,.001),(u1,.999),(u0,.999)],[(0,1,2,3)],None),mat,coll); o.location.x=(i-1.5)*25; obs.append(o)
T.export_glb(obs,os.path.join(OUT,"pinecards.glb"))
bg=np.full((1024,2048,4),1,np.float32); bg[...,:3]=np.array([.09,.12,.2]); k=out[...,3:4]; bg[...,:3]=bg[...,:3]*(1-k)+out[...,:3]*k
pv=bpy.data.images.new("pv",2048,1024); pv.pixels=bg.ravel(); pv.scale(1024,512); pv.filepath_raw=os.path.join(OUT,"cards_pv.png"); pv.file_format="PNG"; pv.save()
