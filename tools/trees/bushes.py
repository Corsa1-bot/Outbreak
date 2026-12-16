import sys, os, copy
exec(open("road_pines.py").read().split("V=[")[0])
sc,cam=T.setup_scene(); M=T.get_materials("fir_l"); allobs=[]
for i,(seed,h,L) in enumerate([(5,3.6,2.3),(12,2.6,2.6),(33,5.4,2.5)]):
    P=copy.deepcopy(T.TREES["PineB"]); P["seed"]=seed; P["trunk"].update(h=h,r=.1,flare=.3); P["env"]=dict(c=(0,0,h*.4),r=(3,3,h*.8)); P["sides"]=[5,3,3]
    P["whorl"].update(z0=.25,dz=h/5,Lmax=L,Lmin=.4,n=(5,6),elev=(4,55)); P["lat"].update(spacing=.9,min_len=1.1)
    P["needle"].update(size=(1.1,1.9),gap_t=-.8,spacing=1.15)
    tree=T.Tree(P).build(); full=tree.branches
    def stem(t):
        t.branches=[b for b in full if b.level==0]; return t
    c=bpy.data.collections.new("B%d"%i); sc.collection.children.link(c)
    obs=[T.make_object("FirBush%d_Trunk"%i,T.tube_mesh(stem(tree),2.5),M["trunk"],c)]; tree.branches=full; obs.append(T.make_object("FirBush%d_Leaf"%i,T.conifer_cards(tree,True),M["leaf"],c))
    tree.branches=full
    print("BUSH",i,[T.tri_count(o) for o in obs])
    for o in obs: o.location.x=(i-1)*7
    allobs+=obs
T.contact_sheet("bushes",T.render_turntable(sc,cam,"bushes",allobs))
T.export_glb(allobs,os.path.join(OUT,"firbushes.glb"))
