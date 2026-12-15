-- The upgraded Walker's style on the other regular zombies (preview, not in the game): run in Studio Edit (EditableMesh).
-- Reads each model's own parts: cloth gets folds and ragged ends, holes get torn edges, plain skulls get depth. Eyes,
-- brow, teeth, jaw and hands are cloned as they are (user 2026-12-15: no claws, no nose). upgrade(model, at, parent).
return function(src, AT, parent, plain)
local AS=game:GetService("AssetService") local V=Vector3.new local rng=Random.new(#src.Name*7+3)
local new=Instance.new("Model") new.Name=src.Name.."New"
local G={} -- key -> mesh
local T=CFrame.identity
local function mesh(limb,name,col,mat) local k=limb..name local m=G[k] if not m then m={e=AS:CreateEditableMesh(),col=col,mat=mat,name=name,limb=limb,n=0} G[k]=m end return m end
local function shade(v) v=math.clamp(v,0,1) return Color3.new(v,v,v) end
-- polygon facing away from point c
local function poly(m,pts,c,sh)
	local n=V() for i=2,#pts-1 do n+=(pts[i]-pts[1]):Cross(pts[i+1]-pts[1]) end if n.Magnitude<1e-7 then return end
	local mid=V() for _,p in pts do mid+=p end mid/=#pts
	if n:Dot(mid-c)<0 then local r={} for i=#pts,1,-1 do table.insert(r,pts[i]) end pts=r n=-n end
	local ids,cs={}, {} local nid=m.e:AddNormal(T:VectorToWorldSpace(n.Unit))
	for i,p in pts do ids[i]=m.e:AddVertex(T*p) cs[i]=m.e:AddColor(shade(type(sh)=="function" and sh(p) or sh or 1),1) end
	for i=2,#pts-1 do local f=m.e:AddTriangle(ids[1],ids[i],ids[i+1]) m.e:SetFaceColors(f,{cs[1],cs[i],cs[i+1]}) m.e:SetFaceNormals(f,{nid,nid,nid}) m.n+=1 end
end
-- bevelled box; warp(p local, half) -> p
local function box(m,size,cf,b,sh,warp)
	if typeof(cf)=="Vector3" then cf=CFrame.new(cf) end
	local h=size/2 b=math.min(b or 0.03,h.X*0.6,h.Y*0.6,h.Z*0.6) local c=cf.Position
	local function P(x,y,z) local p=V(x,y,z) if warp then p=warp(p,h) end return cf*p end
	local X,Y,Z=h.X,h.Y,h.Z local x,y,z=X-b,Y-b,Z-b
	for _,s in {-1,1} do
		poly(m,{P(s*X,-y,-z),P(s*X,y,-z),P(s*X,y,z),P(s*X,-y,z)},c,sh) poly(m,{P(-x,s*Y,-z),P(x,s*Y,-z),P(x,s*Y,z),P(-x,s*Y,z)},c,sh) poly(m,{P(-x,-y,s*Z),P(x,-y,s*Z),P(x,y,s*Z),P(-x,y,s*Z)},c,sh)
		for _,t in {-1,1} do
			poly(m,{P(s*X,t*y,-z),P(s*X,t*y,z),P(s*x,t*Y,z),P(s*x,t*Y,-z)},c,sh) poly(m,{P(s*X,-y,t*z),P(s*X,y,t*z),P(s*x,y,t*Z),P(s*x,-y,t*Z)},c,sh) poly(m,{P(-x,s*Y,t*z),P(x,s*Y,t*z),P(x,s*y,t*Z),P(-x,s*y,t*Z)},c,sh)
			for _,u in {-1,1} do poly(m,{P(s*X,t*y,u*z),P(s*x,t*Y,u*z),P(s*x,t*y,u*Z)},c,sh) end
		end
	end
end
-- upright bevelled tube with rows: folds = cloth wrinkles, hem = ragged bottom, o.w = width scale at t (0 top..1 bottom)
local function tube(m,cx,cz,w,d,top,bot,o)
	o=o or {} local b,N,R=o.bevel or 0.06,o.n or 4,o.rows or 5 local ring={}
	local hx,hz=w/2,d/2 local corners={{-hx+b,-hz},{hx-b,-hz},{hx,-hz+b},{hx,hz-b},{hx-b,hz},{-hx+b,hz},{-hx,hz-b},{-hx,-hz+b}}
	for i=1,8 do local a,c=corners[i],corners[i%8+1] local n=i%2==1 and N or 1 for k=0,n-1 do table.insert(ring,{a[1]+(c[1]-a[1])*k/n,a[2]+(c[2]-a[2])*k/n}) end end
	local K=#ring local rows,tone={}, {} local ph=rng:NextNumber()*10
	for r=0,R do local t=r/R rows[r],tone[r]={}, {} local y=top+(bot-top)*t local s=o.w and o.w(t) or 1 local edge=math.sin(math.pi*t)
		for i,p in ring do local wv=(o.folds or 0)*(math.sin(r*2.4+ph+(p[1]+p[2])*3.1)*0.6+rng:NextNumber(-0.5,0.5))*edge
			local l=math.sqrt(p[1]^2+p[2]^2) local yy=y if r==R and o.hem then yy+=(plain and rng:NextNumber(-0.4,1) or rng:NextNumber(-0.9,0.1))*o.hem end
			if r>0 and r<R and o.folds then yy+=rng:NextNumber(-0.25,0.25)*(top-bot)/R end
			rows[r][i]=V(cx+p[1]*s+p[1]/l*wv,yy,cz+p[2]*s+p[2]/l*wv)
			tone[r][i]=(o.tone and o.tone(t) or 1)*(1-rng:NextNumber()*(o.dirt or 0))*(1+math.min(wv,0)*3) end end
	local C=V(cx,(top+bot)/2,cz)
	for r=1,R do for i=1,K do local j=i%K+1 local q={rows[r-1][i],rows[r-1][j],rows[r][j],rows[r][i]} local tn={[q[1]]=tone[r-1][i],[q[2]]=tone[r-1][j],[q[3]]=tone[r][j],[q[4]]=tone[r][i]}
		local c=V(cx,(q[1].Y+q[3].Y)/2,cz) local f=function(p) return tn[p] or 1 end poly(m,{q[1],q[2],q[3]},c,f) poly(m,{q[1],q[3],q[4]},c,f) end end
	for _,e in {{0,top,1},{R,bot+(o.hem or 0)*1.1,o.hem and 0.35 or 0.8}} do local pts={} for i=1,K do local p=rows[e[1]][i] pts[i]=V(p.X,e[2],p.Z) end poly(m,pts,C,e[3]) end
end
local FAB,SP=Enum.Material.Fabric,Enum.Material.SmoothPlastic
local root=src:FindFirstChild("HumanoidRootPart",true)
local list,count={},0
for _,p in src:GetDescendants() do if p:IsA("BasePart") and p.Transparency<1 then table.insert(list,{p=p,n=p.Name,limb=p.Parent.Name,s=p.Size,cf=root.CFrame:ToObjectSpace(p.CFrame),c=p.Color,m=p.Material}) end end
local function find(limb,name) for _,d in list do if d.limb==limb and d.n==name then return d end end end
-- BODY FIXES (user 2026-12-15): no ball joints, no gaps between arm and body, Brute's arms and jaw, Skeleton's bones joined
local extras={} local function add(limb,size,cf,c,mat,b,cl) table.insert(extras,{limb=limb,s=size,cf=typeof(cf)=="Vector3" and CFrame.new(cf) or cf,c=c,m=mat or SP,b=b or 0.04,cl=cl}) end
local function drop(f) for i=#list,1,-1 do if f(list[i]) then table.remove(list,i) end end end
local function armside(d) return (d.limb:find("Arm") or d.limb:find("Hand")) and (d.limb:find("^Left") and -1 or 1) or nil end
local function arms(dx) for _,d in list do local k=armside(d) if k then d.cf-=V(k*dx,0,0) end end end
local N=src.Name
-- joints that only open when the limb swings (seen in Play 2026-12-15): the piece moves with the limb and stays inside the body
local function joint(limb,size,at,c) add(limb,size,at,c) extras[#extras].tag="Joint" end
if N=="Brute" then for _,k in {-1,1} do joint((k<0 and "Left" or "Right").."UpperArm",V(0.95,1.14,1.12),V(k*1.27,0.60,0),find("LeftUpperArm","Arm").c) joint("UpperTorso",V(0.95,1.14,1.12),V(k*1.36,0.60,0),find("LeftUpperArm","Arm").c) end
elseif N=="VentCrawlerZombie" then for _,k in {-1,1} do joint((k<0 and "Left" or "Right").."LowerLeg",V(0.30,0.40,0.30),V(k*0.4,-3.10,0),find("LeftLowerLeg","Shin").c) end
elseif N=="StraitjacketZombie" then for _,k in {-1,1} do joint((k<0 and "Left" or "Right").."LowerLeg",V(0.50,0.42,0.50),V(k*0.5,-2.62,0.062),find("LeftLowerLeg","Shin").c) end end
if N=="Brute" then -- numbers in the pose his joints give him in game (the stored model is squashed: user 2026-12-15 "arms too wide, too much neck")
	local X,NECK=1.87,V(0,-0.24,-0.10) -- arm centre = hit box after ARM_IN; NECK = the same in zombie_meshes.luau
	for _,d in list do local k=armside(d) local y,z=d.cf.Y,d.cf.Z
		if k then if d.n=="Arm" then d.s,d.cf,d.low=V(1.25,1.5,1.25),CFrame.new(k*X,0.46,0),1 elseif d.n=="Forearm" then d.s,d.cf,d.low=V(1.25,1.15,1.25),CFrame.new(k*X,-0.36,0),2
			elseif d.n=="Bandage" then d.s,d.cf=V(1.32,0.32,1.32),CFrame.new(k*X,0.2,0) elseif d.n=="Wound" then d.s,d.cf=V(0.04,0.8,0.68),CFrame.new(k*(X+0.62),-0.36,0) elseif d.n=="ExposedBone" then d.s,d.cf=V(0.86,0.25,0.25),CFrame.new(k*(X+0.625),-0.36,0)*d.cf.Rotation
			elseif d.n=="BloodSmear" then d.s,d.cf=V(0.6,0.45,0.03),CFrame.new(k*X,-0.3,-0.64) elseif d.limb:find("Hand") then d.s=V(d.n=="Knuckles" and 1.33 or 1.25,d.s.Y,d.s.Z) d.cf=CFrame.new(k*X,y,z+0.04) else d.cf-=V(k*0.305,0,0) end
		elseif d.n=="Chest" then d.s,d.cf=V(2.7,1.34,1.22),CFrame.new(-0.015,0.60,0.01) elseif d.n:find("Strap") then d.s=V(0.29,0.49,1.28) end end
	drop(function(d) return d.n=="SideGash" end)
	for _,d in list do if d.limb=="Head" then local skin=find("Head","Skull").c
		if d.n=="Jaw" then d.s,d.cf,d.c,d.re=V(1.08,0.30,0.98),CFrame.new(0,1.454,-0.10),d.c:Lerp(skin,0.45),true elseif d.n=="Mouth" then d.s,d.cf=V(0.88,0.15,0.04),CFrame.new(0,1.664,-0.53) elseif d.n=="TeethRow" then d.s,d.cf=V(0.5,0.08,0.05),CFrame.new(0,1.634,-0.56)
		elseif d.n:find("Tusk") then d.s,d.cf,d.re=V(0.12,0.24,0.12),CFrame.new(math.sign(d.cf.X)*0.36,1.674,-0.565),true end d.cf+=NECK end end
	add("Head",V(0.9,0.12,0.06),V(0,1.524,-0.60)+NECK,find("Head","Jaw").c)
elseif N=="Runner" then arms(0.2)
	for _,d in list do local k=armside(d) if k and d.n=="Arm" then d.s,d.cf,d.low=V(0.8,1.05,0.84),CFrame.new(k*1.3,0.44,0),1 elseif k and d.n=="Forearm" then d.s,d.cf,d.low=V(0.8,0.86,0.82),CFrame.new(k*1.3,-0.32,0),2 elseif k and d.limb:find("Arm") then if d.n=="Wound" or d.n=="ExposedBone" then d.cf=CFrame.new(k*1.71,-0.3,0)*d.cf.Rotation d.s=d.n=="Wound" and V(0.03,0.6,0.47) or V(0.66,0.17,0.2) elseif d.n=="Gash" then d.cf=CFrame.new(k*1.71,0.47,0) end end end
	local c=find("UpperTorso","Chest").c for _,k in {-1,1} do add("UpperTorso",V(0.36,0.42,0.7),V(k*0.86,0.72,0),c,SP,0.05) end
elseif N=="Armoured" then arms(0.24) local c=find("LeftUpperArm","Sleeve") for _,k in {-1,1} do add("UpperTorso",V(0.6,0.62,0.78),CFrame.new(k*1.16,1.44,0)*CFrame.Angles(0,0,k*0.2),c.c,c.m,0.08) end
elseif N=="SleeperZombie" or N=="Feral" then arms(0.16) elseif N=="Bloater" then arms(0.14)
elseif N=="Skeleton" then
	local bone,dark,rag=find("LeftUpperArm","Humerus").c,find("LeftLowerArm","ElbowKnob").c,find("LeftUpperArm","SleeveRag")
	drop(function(d) local ball=d.p:IsA("Part") and d.p.Shape==Enum.PartType.Ball return d.n=="SleeveRag" or d.n=="Sinew" or ball and d.limb~="Head" end)
	for _,d in list do if d.n:find("ShirtShoulder") then d.cf-=V(0,0.04,0) end end
	add("UpperTorso",V(0.15,1.75,0.17),V(0,0.90,0.37),dark) -- one spine behind the vertebrae, down into the pelvis
	for _,k in {-1,1} do local L=k<0 and "Left" or "Right" local R=CFrame.Angles(0,0,k*math.rad(16.1)) local function at(x,y,z) return CFrame.new(k*x,y,z)*R end
		add("UpperTorso",V(0.44,0.15,0.26),CFrame.new(k*1.06,1.68,-0.02),bone) add("UpperTorso",V(0.30,0.34,0.26),CFrame.new(k*0.98,1.50,0.16),dark) -- shoulder socket
		add(L.."UpperArm",V(0.42,0.36,0.40),at(1.36,1.53,0),bone,SP,0.07) add(L.."UpperArm",V(0.5,0.22,0.30),at(1.69,0.72,0.02),bone,SP,0.05)
		add(L.."UpperArm",V(0.56,0.56,0.54),at(1.42,1.42,0.01),rag.c,rag.m,0.05,0.15)
		add(L.."LowerArm",V(0.48,0.24,0.27),at(1.76,0.53,0.02),dark,SP,0.05)
		add(L.."UpperLeg",V(0.34,0.30,0.32),CFrame.new(k*0.55,-0.26,0),dark,SP,0.05) add(L.."UpperLeg",V(0.56,0.30,0.34),CFrame.new(k*0.5,-1.29,0.01),bone,SP,0.05) end
end
if N~="Bloater" then for _,d in list do if d.limb~="Head" and d.p:IsA("Part") and d.p.Shape==Enum.PartType.Ball and d.m~=Enum.Material.Neon then local e=d.s.X d.box=true d.s=d.n:find("Shoulder") and V(0.5,0.40,0.44) or V(e*1.04,e*0.8,e*0.9) end end end
local CLOTH={"Shirt","Gown","Sleeve","Trouser","Pants","Jacket","Cape","Stocking","Jeans","Slacks","Cargo","Overall","Hoodie","Tank","Cuff","Apron","Dress","Skirt","Bib"}
local function cloth(d) if d.n:find("Blood") or d.n:find("Stain") or d.n:find("Grime") or d.n:find("Buckle") or d.n:find("Hole") or d.n:find("Shoe") or d.n:find("Sneaker") or d.n:find("Hair") or d.n=="Combover" or d.n=="BuzzCut" or d.limb:find("Foot") then return false end
	if d.m==FAB then return true end if d.m~=SP then return false end for _,w in CLOTH do if d.n:find(w) then return not d.n:find("Rip") and not d.n:find("Tear") and not d.n:find("Pin") and not d.n:find("Seam") end end return false end
local function near(a,b) return (a-b).Magnitude<0.02 end
local function sameCol(a,b) return math.abs(a.R-b.R)+math.abs(a.G-b.G)+math.abs(a.B-b.B)<0.06 end
-- nothing of the same cloth goes on below: this end hangs free
local function free(d) local bot=d.cf*V(0,-d.s.Y/2,0) for _,o in list do if o~=d and cloth(o) and sameCol(o.c,d.c) then local q=o.cf:PointToObjectSpace(bot+d.cf:VectorToWorldSpace(V(0,-0.12,0))) if math.abs(q.X)<o.s.X/2+0.06 and math.abs(q.Y)<o.s.Y/2+0.05 and math.abs(q.Z)<o.s.Z/2+0.1 then return false end end end return true end
local function M(d,tag) return mesh(d.limb,(tag or "")..d.c:ToHex()..d.m.Name,d.c,d.m) end
local function keep(d,back) local e=d.p:Clone() for _,c in e:GetChildren() do if not c:IsA("DataModelMesh") then c:Destroy() end end e.Anchored=true e.CanCollide=false e.Size=d.s e.Color=d.c e.CFrame=AT*d.cf*CFrame.new(0,0,back or 0) e.Parent=new count+=1 end
-- hanging cloth: a thin sheet with ripples and a ragged lower edge. thin = its thin axis
local function sheet(m,s,thin,rag,amp)
	local w=thin=="X" and s.Z or s.X local th=math.max(thin=="X" and s.X or s.Z,0.03) local nx=math.max(3,math.ceil(w/0.16)) local ny=math.max(2,math.ceil(s.Y/0.28)) local g={} local ph=rng:NextNumber()*9
	local function at(u,y,o) return thin=="X" and V(o,y,u) or V(u,y,o) end
	for a=0,ny do g[a]={} for b=0,nx do local t=a/ny local y=s.Y/2-s.Y*t if a==ny and rag then y+=(plain and rng:NextNumber(-0.3,1) or rng:NextNumber(-0.9,0.1))*rag end g[a][b]={(b/nx-0.5)*w,y,amp*t*math.sin(b*1.9+ph)*(0.6+0.4*math.sin(a*1.3+ph)),1-0.2*t*t-rng:NextNumber()*0.07} end end
	for _,side in {-1,1} do for a=1,ny do for b=1,nx do local q={g[a-1][b-1],g[a-1][b],g[a][b],g[a][b-1]} local pts={} for k,v in q do pts[k]=at(v[1],v[2],v[3]+side*th/2) end local mid=(pts[1]+pts[3])/2 local c=mid-at(0,0,side) local tn={} for k,v in pts do tn[v]=q[k][4] end local f=function(p) return tn[p] or 1 end
		poly(m,{pts[1],pts[2],pts[3]},c,f) poly(m,{pts[1],pts[3],pts[4]},c,f) end end end
	local function edge(p,q,c) poly(m,{at(p[1],p[2],p[3]-th/2),at(q[1],q[2],q[3]-th/2),at(q[1],q[2],q[3]+th/2),at(p[1],p[2],p[3]+th/2)},c,0.7) end
	for b=1,nx do edge(g[0][b-1],g[0][b],V(0,-9,0)) edge(g[ny][b-1],g[ny][b],V(0,9,0)) end for a=1,ny do edge(g[a-1][0],g[a][0],at(9,0,0)) edge(g[a-1][nx],g[a][nx],at(-9,0,0)) end
end
-- torn cloth points round a hole (the plate d) in the cloth k, reaching into it
local function tear(d,k) local thinX=d.s.X<d.s.Z local w,h=thinX and d.s.Z or d.s.X,d.s.Y local out=thinX and math.sign(k.cf:PointToObjectSpace(d.cf.Position).X) or math.sign(k.cf:PointToObjectSpace(d.cf.Position).Z) if out==0 then return end
	local base=d.cf*(thinX and CFrame.new(out*(d.s.X/2+0.012),0,0)*CFrame.Angles(0,-out*math.pi/2,0) or CFrame.new(0,0,out*(d.s.Z/2+0.012))*CFrame.Angles(0,out>0 and math.pi or 0,0)) local m=mesh(d.limb,k.c:ToHex()..k.m.Name,k.c,k.m) T=base
	for side=0,3 do local long,o=side%2==0 and w or h,side%2==0 and h/2 or w/2 local at=-0.5 local mx=math.min(0.15,o*0.5) while at<0.5 do local f=math.min(rng:NextNumber(0.14,0.42),0.52-at) local u=at+f/2 at+=f local len=rng:NextNumber()<0.3 and 0.03 or rng:NextNumber(mx*0.4,mx) local lean,tip=rng:NextNumber(-0.5,0.5),rng:NextNumber(0.25,0.75)
		box(m,V(long*f+0.02,len+0.04,0.02),CFrame.Angles(0,0,side*math.pi/2)*CFrame.new(u*long,o+0.02-len/2,0),0.005,rng:NextNumber(0.88,0.98),function(p,b) local t=(p.Y/b.Y+1)/2 return V(p.X*(tip+(1-tip)*t)+lean*b.X*(1-t)*(1-tip),p.Y,p.Z) end) end end
end
local function skull(d) local m=M(d) T=CFrame.identity local c,s=d.cf.Position,d.s local l,r=find("Head","LeftEyeSocket"),find("Head","RightEyeSocket") local mo=find("Head","Mouth") local top,bot=c.Y+s.Y/2,c.Y-s.Y/2 local zf=c.Z-s.Z/2 local low=function(p) return 0.78+0.22*math.clamp((p.Y-bot)/0.5,0,1) end
	box(m,V(s.X,s.Y,s.Z-0.12),V(c.X,c.Y,c.Z+0.06),0.07,low) local w=s.X-0.04 local z=zf+0.06
	local function plate(x0,x1,y0,y1,b) if x1-x0>0.02 and y1-y0>0.02 then box(m,V(x1-x0,y1-y0,0.14),V((x0+x1)/2,(y0+y1)/2,z),b or 0.01) end end
	local L,R=c.X-w/2,c.X+w/2 local a,b=l.cf.Position,r.cf.Position local et,eb=a.Y+l.s.Y/2,a.Y-l.s.Y/2 local p,q=mo.cf.Position,mo.s local mt,mb=p.Y+q.Y/2,p.Y-q.Y/2
	mt=math.max(mt,eb-0.4)
	plate(L,R,et,top-0.03,0) plate(L,a.X-l.s.X/2,eb,et,0) plate(a.X+l.s.X/2,b.X-r.s.X/2,eb,et,0) plate(b.X+r.s.X/2,R,eb,et,0) plate(L,R,mt,eb,0) plate(L,p.X-q.X/2,bot,mt,0) plate(p.X+q.X/2,R,bot,mt,0) if mb>bot+0.03 then plate(p.X-q.X/2,p.X+q.X/2,bot,mb,0) end
	for _,k in {-1,1} do local busy=false for _,o in list do if o.limb=="Head" and o~=d and o.s.X<0.1 and math.sign(o.cf.X-c.X)==k and math.abs(o.cf.Y-(c.Y-0.08))<o.s.Y/2+0.1 and math.abs(o.cf.Z-0.1)<o.s.Z/2+0.1 then busy=true end end if not busy then box(m,V(0.07,0.21,0.23),V(c.X+k*(s.X/2+0.02),c.Y-0.08,0.14),0.03,0.85) end end
end
-- flat pieces lying on cloth sit a little further out, so the folds do not swallow them
for _,d in list do if plain and d.limb~="Head" and math.min(d.s.X,d.s.Y,d.s.Z)<0.07 then for _,k in list do if k~=d and k.limb==d.limb and cloth(k) and math.min(k.s.X,k.s.Z)>0.4 and k.s.Y>0.3 then local q=k.cf:PointToObjectSpace(d.cf.Position)
	if math.abs(q.Y)<k.s.Y/2 then local ox,oz=math.abs(q.X)-k.s.X/2,math.abs(q.Z)-k.s.Z/2 if oz>-0.03 and oz<0.08 and oz>=ox then d.cf+=k.cf:VectorToWorldSpace(V(0,0,math.sign(q.Z)*0.03)) break elseif ox>-0.03 and ox<0.08 then d.cf+=k.cf:VectorToWorldSpace(V(math.sign(q.X)*0.03,0,0)) break end end end end end end
local HOLE={"Wound","Tear","Torn","Rip","Hole","Gash","Scrape","Bite"}
for _,d in list do T=d.cf local s=d.s local head=d.limb=="Head" local least=math.min(s.X,s.Y,s.Z) local block=d.p:IsA("Part") and d.p.Shape==Enum.PartType.Block and not d.p:FindFirstChildWhichIsA("DataModelMesh")
	local hair=d.n:find("Hair") or d.n=="Combover" or d.n=="BuzzCut"
	if d.box or d.re then box(M(d),s,CFrame.identity,math.min(0.06,least*0.22))
	elseif not block or d.limb:find("Hand") or d.m==Enum.Material.Neon or d.m==Enum.Material.Glass or head and not hair and not (plain and d.n=="Skull") then keep(d,plain and head and (d.n:find("EyeSocket") and 0.07 or d.n:find("Eye") and 0.045) or 0)
	elseif head and d.n=="Skull" then skull(d)
	elseif hair then local m=M(d) if s.Y<0.13 and plain then local n=math.max(3,math.ceil(s.X*s.Z/0.055)) for i=1,n do box(m,V(math.min(rng:NextNumber(0.14,0.24),s.X),rng:NextNumber(0.07,0.12),math.min(rng:NextNumber(0.28,0.46),s.Z)),CFrame.new(rng:NextNumber(-0.5,0.5)*math.max(s.X-0.2,0),0,rng:NextNumber(-0.5,0.5)*math.max(s.Z-0.36,0))*CFrame.Angles(0,rng:NextNumber(-0.3,0.3),rng:NextNumber(-0.08,0.08)),0.025,rng:NextNumber(0.75,1)) end else box(m,s,CFrame.identity,0.025) end
	elseif cloth(d) and math.min(s.X,s.Z)>=0.36 and s.Y>=0.3 then local lower=d.limb:find("Lower") and d.limb~="LowerTorso" local f=free(d) local k=lower and 0.985 or 1 local big=math.max(s.X,s.Z)>1.3
		local hem=f and math.min(0.12,s.Y*0.2) or nil if d.limb=="LowerTorso" then box(M(d),s,CFrame.identity,0.05) else
		tube(M(d),0,0,s.X*k,s.Z*k,s.Y/2,-s.Y/2-(d.limb=="UpperTorso" and f and 0.03 or 0),{folds=d.n=='Bandage' and 0.012 or math.min(0.035,s.X*0.04),hem=d.limb=="UpperTorso" and hem and 0.07 or hem,rows=math.clamp(math.ceil(s.Y/0.2),3,8),n=big and 7 or 4,dirt=0.11,tone=function(v) return f and 1-0.22*v*v or 1 end}) end
	elseif cloth(d) and s.Y>=0.18 and least<0.12 and math.max(s.X,s.Z)>=0.25 and not d.n:find("Patch") and not d.n:find("Pocket") and not d.n:find("Strap") and not d.n:find("Tie") and d.n~="Bib" and d.n~="BibBack" then local thin=s.X<s.Z and "X" or "Z" sheet(M(d),s,thin,free(d) and math.min(0.12,s.Y*0.22) or nil,free(d) and 0.022 or 0.008)
	elseif (d.n=="Shoe" or d.n=="Boot" or d.n=="Sneaker") and s.Y>0.2 then local m=M(d) box(m,V(s.X,s.Y+0.02,s.Z*0.64),V(0,0.01,s.Z*0.18),0.05) box(m,V(s.X*0.98,s.Y,s.Z*0.66),V(0,0,-s.Z*0.17),0.06,0.95,function(p,h) return V(p.X,p.Y>0 and p.Y-0.08*math.clamp(0.5-p.Z/h.Z/2,0,1) or p.Y,p.Z) end) for k=0,2 do box(m,V(s.X*0.38,0.03,0.05),CFrame.new(0,s.Y/2+0.018-k*0.012,s.Z*0.02-k*0.1)*CFrame.Angles(0,(k%2-0.5)*0.4,0),0.01,0.5) end
	elseif d.n=="Sole" then box(M(d),s+V(0,0.015,0.05),V(0,0,-0.02),0.025)
	elseif not cloth(d) and d.m==SP and math.min(s.X,s.Z)>=0.5 and s.Y>=0.45 and not d.limb:find("Foot") then tube(M(d),0,0,s.X,s.Z,s.Y/2,-s.Y/2,{rows=4,dirt=d.low and 0.05 or 0.1,bevel=d.low and 0.09 or 0.05,w=function(v) if d.low==1 then return 1-0.03*v elseif d.low==2 then return 0.93+0.05*math.sin(math.min(v*1.4,1)*math.pi)-0.04*v end return (d.limb:find("LowerArm") and 1-0.05*v or 1)*(d.n=="Chest" and 0.95 or 0.995) end,tone=function(v) return d.low==2 and 0.95 or 0.86+0.14*math.min(v*3,1) end})
	else box(M(d),s,CFrame.identity,math.min(0.03,least*0.28)) end
	-- a hole in cloth: torn edges in the colour of the cloth under it
	if least<0.06 and d.limb~="Head" and (s.X<0.06 or s.Z<0.06) then for _,w in HOLE do if d.n:find(w) then for _,k in list do if k~=d and k.limb==d.limb and cloth(k) and math.min(k.s.X,k.s.Z)>0.4 then local q=k.cf:PointToObjectSpace(d.cf.Position) if math.abs(q.Y)<k.s.Y/2 and math.abs(q.X)<k.s.X/2+0.06 and math.abs(q.Z)<k.s.Z/2+0.06 then tear(d,k) break end end end break end end end
end
for _,d in extras do T=d.cf local m=mesh(d.limb,d.tag or d.c:ToHex()..d.m.Name,d.c,d.m) if d.cl then tube(m,0,0,d.s.X,d.s.Z,d.s.Y/2,-d.s.Y/2,{folds=0.02,hem=d.cl,rows=4,dirt=0.12}) else box(m,d.s,CFrame.identity,d.b) end end
-- clothing additions, per outfit
T=CFrame.identity
for _,d in list do local s,c=d.s,d.cf.Position
	if plain and d.limb=="LowerTorso" and (d.n=="Belt" or d.n=="Webbing" or d.n=="ToolBelt") then local tr for _,o in list do if o.limb=="LowerTorso" and cloth(o) and o.s.X>1 then tr=o end end local z=c.Z-s.Z/2-0.015 if tr then for _,x in {-0.36,-0.17,0.17,0.36} do box(M(tr),V(0.08,s.Y+0.08,0.03),V(c.X+x*s.X,c.Y,z),0.01,0.9) end end
		local m=mesh(d.limb,"Buckle",Color3.fromHex"6a6d70",Enum.Material.Metal) local h=math.max(s.Y+0.05,0.15) for _,q in {-1,1} do box(m,V(0.045,h,0.04),V(c.X+q*0.11,c.Y,z-0.01),0.012) box(m,V(0.26,0.04,0.04),V(c.X,c.Y+q*(h/2-0.02),z-0.01),0.012) end box(M(d),V(0.08,0.24,0.03),CFrame.new(c.X+0.25,c.Y-0.1,z)*CFrame.Angles(0,0,0.15),0.01,0.9) end
	if plain and d.limb=="UpperTorso" then local z=c.Z-s.Z/2 local top=c.Y+s.Y/2
		if d.n=="Shirt" then for _,q in {-1,1} do box(M(d),V(0.44,0.17,0.06),CFrame.new(q*0.27,0.90,z-0.03)*CFrame.Angles(0.25,0,q*0.5),0.02) end box(M(d),V(0.40,0.36,0.03),V(-0.6,0.42,z-0.02),0.012,0.9) box(M(d),V(0.42,0.07,0.04),V(-0.6,0.57,z-0.03),0.012,0.95) box(M(d),V(0.03,0.7,0.03),V(0.42,0.1,z-0.015),0.008,0.8)
		elseif d.n=="Hoodie" then local m=M(d) box(m,V(1.15,0.46,0.05),V(0,-0.2,z-0.03),0.02,0.9,function(p,h) return V(p.X*(p.Y>0 and 0.72 or 1),p.Y,p.Z) end) for _,q in {-1,1} do box(m,V(0.34,0.17,0.12),CFrame.new(q*0.27,0.93,z+0.0)*CFrame.Angles(0.2,0,q*0.35),0.04) local st=mesh(d.limb,"String",Color3.fromHex"8a8674",SP) box(st,V(0.03,0.36+q*0.05,0.03),CFrame.new(q*0.15,0.68,z-0.03)*CFrame.Angles(0,0,q*0.06),0.008) end for i=-9,9 do if math.abs(i)>0 then box(m,V(0.07,0.11,0.03),V(i*0.1,-0.42,z-0.012),0.008,0.82) end end
		elseif d.n=="TankTop" then local m=M(d) box(m,V(0.6,0.05,0.04),V(0,top-0.01,z-0.01),0.012,0.85) for _,q in {-1,1} do box(m,V(0.05,0.5,0.04),V(q*0.27,0.76,z-0.01),0.012,0.85) end
		elseif d.n=="Bib" then local m=M(d) box(m,V(0.8,0.44,0.04),V(c.X,c.Y-0.08,z-0.015),0.015,0.88) box(m,V(0.84,0.09,0.05),V(c.X,c.Y+0.13,z-0.02),0.015,0.97) box(m,V(0.03,0.42,0.02),V(c.X+0.12,c.Y-0.08,z-0.04),0.005,0.7) for _,q in {-1,1} do box(m,V(0.04,s.Y*0.96,0.03),V(c.X+q*(s.X/2-0.03),c.Y,z-0.01),0.008,0.8) end end end
	if plain and (d.n=="Slacks" or d.n=="Trousers" or d.n=="Overalls") and d.limb:find("UpperLeg") then local q=math.sign(c.X) box(M(d),V(0.04,0.36,s.Z*0.46),V(c.X+q*s.X/2,c.Y+0.1,0.02),0.015,0.88) end
	if plain and d.n=="SidePocket" then local q=math.sign(c.X) box(M(d),V(0.04,0.14,s.Z*1.04),V(c.X+q*0.05,c.Y+0.15,c.Z),0.012,0.95) end
end
local tris=0
for _,m in G do if m.n>0 then local lo,hi=V(1,1,1)*1e9,V(1,1,1)*-1e9 for _,id in m.e:GetVertices() do local q=m.e:GetPosition(id) lo=lo:Min(q) hi=hi:Max(q) end
	for _,id in m.e:GetVertices() do m.e:SetPosition(id,m.e:GetPosition(id)-(lo+hi)/2) end
	local p=AS:CreateMeshPartAsync(Content.fromObject(m.e),{CollisionFidelity=Enum.CollisionFidelity.Box}) p.Name=m.limb..m.name p.Anchored=true p.CanCollide=false p.Color=m.col p.Material=m.mat p.Size=hi-lo p.CFrame=AT*CFrame.new((lo+hi)/2) p.Parent=new tris+=m.n count+=1 end end
new.Parent=parent
return ("%s: %d -> %d parts, %d tris"):format(src.Name,#list,count,tris)
end
