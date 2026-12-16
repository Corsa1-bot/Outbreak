import sys, os, copy, json, math, types
G=r"C:/Users/yaq/.claude/skills/roblox-map-builder/examples/oaktrees"; sys.path.insert(0,G)
import bpy, gen_trees as T
from mathutils import Vector
OUT=T.OUT; os.makedirs(T.TEX,exist_ok=True); os.makedirs(T.RENDERS,exist_ok=True)
T.TINTS["fir_l"]=("fir",(1.55,1.7,1.25),1.12,(1.2,1.1,1.0)); T.STYLES["fir_l"]=T.STYLES["fir"]; T.SEEDS["fir_l"]=T.SEEDS["fir"]
V=[dict(seed=19,h=27.5,r=.68,L=5.9,z0=3.4,dz=1.5,lean=.0),dict(seed=44,h=24.6,r=.62,L=5.3,z0=2.6,dz=1.4),dict(seed=71,h=23.8,r=.6,L=5.6,z0=4.6,dz=1.55),dict(seed=90,h=21.8,r=.56,L=4.8,z0=2.4,dz=1.3)]
sc,cam=T.setup_scene(); M=T.get_materials("fir_l"); rep={}; allobs=[]
only=[int(x) for x in (T.arg("--v","0,1,2,3")).split(",")]
for i in only:
    v=V[i]; P=copy.deepcopy(T.TREES["PineB"]); P["seed"]=v["seed"]; P["trunk"].update(h=v["h"],r=v["r"]); P["env"]=dict(c=(0,0,v["h"]*.45),r=(7,7,v["h"]*.6))
    P["whorl"].update(z0=v["z0"],dz=v["dz"],Lmax=v["L"],n=(5,7)); P["needle"].update(size=(2.4,4.0),gap_t=-.5,spacing=.85)
    tree=T.Tree(P).build(); c=bpy.data.collections.new("P%d"%i); sc.collection.children.link(c)
    obs=[T.make_object("RoadPine%d_Trunk"%i,T.tube_mesh(tree,P["bark_tile"]),M["trunk"],c), T.make_object("RoadPine%d_Twigs"%i,T.conifer_cards(tree,False),M["twig"],c)]
    br=tree.branches; h=v["h"]; cuts=[0,v["z0"]+(h-v["z0"])*.27,v["z0"]+(h-v["z0"])*.56,99]; spike=P["needle"]["spike"]
    for k in range(3):
        tree.branches=[b for b in br if b.level==0 or cuts[k]<=b.pts[0].z<cuts[k+1]]; P["needle"]["spike"]=spike if k==2 else 0
        if k<2:   # no leader on the lower bands (the code divides by it)
            P["needle"]["spike"]=0
            orig=dict(P["needle"]); 
        obs.append(T.make_object("RoadPine%d_Leaf%d"%(i,k),T.conifer_cards(tree,True),M["leaf"],c))
    tree.branches=br
    rep[i]=dict(h=h,bands=cuts[:3],tris={o.name:T.tri_count(o) for o in obs},size=[round(max(a.co[j] for o in obs for a in o.data.vertices)-min(a.co[j] for o in obs for a in o.data.vertices),1) for j in range(3)])
    print("TREE",i,rep[i]); 
    if "--render" in sys.argv:
        for o in bpy.data.objects:
            if o.name.startswith("RoadPine"): o.hide_render=o not in obs
        T.contact_sheet("RoadPine%d"%i,T.render_turntable(sc,cam,"RoadPine%d"%i,obs))
    for o in obs: o.location.x=(i-1.5)*40
    allobs+=obs
if "--glb" in sys.argv: T.export_glb(allobs,os.path.join(OUT,"roadpines.glb"))
json.dump(rep,open(os.path.join(OUT,"rep.json"),"w"))
