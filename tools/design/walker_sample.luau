-- Upgraded Walker1 sample (not in the game): run in Studio Edit; EditableMesh, stands old + new at workspace attr ZSampleAt.
return function()
local AS=game:GetService("AssetService") local V=Vector3.new local rng=Random.new(7)
for _,n in {"ZSample"} do local o=workspace:FindFirstChild(n) if o then o:Destroy() end end
local F=Instance.new("Folder") F.Name="ZSample" F.Parent=workspace
local src=game.ReplicatedStorage.Models.Zombies.Walker.Walker1
local BASE=workspace:GetAttribute("ZSampleAt") or V(0,503,0)
local old=src:Clone() old.Name="Old" for _,d in old:GetDescendants() do if d:IsA("BasePart") then d.Anchored=true d.CanCollide=false elseif d:IsA("LuaSourceContainer") then d:Destroy() end end
old:PivotTo(CFrame.new(BASE+V(2.25,0,0))) old.Parent=F
local new=Instance.new("Model") new.Name="New" new.Parent=F local AT=CFrame.new(BASE+V(-2.25,0,0))
local hex=Color3.fromHex local SKIN,DARK,SHIRT,TROU,BONE,WOUND,DRY=hex"56645c",hex"3a4640",hex"52504a",hex"39424e",hex"b0a68c",hex"7a3934",hex"3a1110"
local G={} -- key -> mesh
local function mesh(limb,name,col,mat) local k=limb..name local m=G[k] if not m then m={e=AS:CreateEditableMesh(),col=col,mat=mat,name=name,limb=limb,n=0} G[k]=m end return m end
local function shade(v) v=math.clamp(v,0,1) return Color3.new(v,v,v) end
-- polygon facing away from point c
local function poly(m,pts,c,sh)
	local n=(pts[2]-pts[1]):Cross(pts[3]-pts[1]) if n.Magnitude<1e-7 and pts[4] then n=(pts[3]-pts[1]):Cross(pts[4]-pts[1]) end if n.Magnitude<1e-7 then return end
	local mid=V() for _,p in pts do mid+=p end mid/=#pts
	if n:Dot(mid-c)<0 then local r={} for i=#pts,1,-1 do table.insert(r,pts[i]) end pts=r n=-n end
	local ids,cs={}, {} local nid=m.e:AddNormal(n.Unit)
	for i,p in pts do ids[i]=m.e:AddVertex(p) cs[i]=m.e:AddColor(shade(type(sh)=="function" and sh(p) or sh or 1),1) end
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
			local l=math.sqrt(p[1]^2+p[2]^2) local yy=y if r==R and o.hem then yy+=rng:NextNumber(-0.4,1)*o.hem end
			if r>0 and r<R and o.folds then yy+=rng:NextNumber(-0.25,0.25)*(top-bot)/R end
			rows[r][i]=V(cx+p[1]*s+p[1]/l*wv,yy,cz+p[2]*s+p[2]/l*wv)
			tone[r][i]=(o.tone and o.tone(t) or 1)*(1-rng:NextNumber()*(o.dirt or 0))*(1+math.min(wv,0)*3) end end
	local C=V(cx,(top+bot)/2,cz)
	for r=1,R do for i=1,K do local j=i%K+1 local q={rows[r-1][i],rows[r-1][j],rows[r][j],rows[r][i]} local tn={[q[1]]=tone[r-1][i],[q[2]]=tone[r-1][j],[q[3]]=tone[r][j],[q[4]]=tone[r][i]}
		local c=V(cx,(q[1].Y+q[3].Y)/2,cz) local f=function(p) return tn[p] or 1 end poly(m,{q[1],q[2],q[3]},c,f) poly(m,{q[1],q[3],q[4]},c,f) end end
	for _,e in {{0,top,1},{R,bot+(o.hem or 0)*1.1,o.hem and 0.35 or 0.8}} do local pts={} for i=1,K do local p=rows[e[1]][i] pts[i]=V(p.X,e[2],p.Z) end poly(m,pts,C,e[3]) end
end
local FAB,LEA,SKM=Enum.Material.Fabric,Enum.Material.Leather,Enum.Material[workspace:GetAttribute("ZSkin") or "SmoothPlastic"] local SP=Enum.Material.SmoothPlastic
-- HEAD: the same block, with the face cut in
local s=mesh("Head","Skull",SKIN,SKM) local hx=-0.02 local fr=-0.52
local low=function(p) return 0.78+0.22*math.clamp((p.Y-1.15)/0.5,0,1) end
box(s,V(1.17,0.98,1.0),V(hx,1.62,0.10),0.07,low)
-- front plates, flush with each other so only the sockets, nose and mouth read as cut in
box(s,V(1.13,0.31,0.16),V(hx,1.945,fr+0.07),0.05)
box(s,V(0.21,0.24,0.14),V(hx,1.70,fr+0.06),0.012)
for _,q in {-1,1} do box(s,V(0.165,0.5,0.14),V(hx+q*0.4825,1.66,fr+0.06),0.012) end
box(s,V(1.13,0.27,0.14),V(hx,1.465,fr+0.06),0.02)
for _,q in {-1,1} do box(s,V(0.30,0.07,0.05),CFrame.new(hx+q*0.34,1.555,fr-0.005)*CFrame.Angles(0,0,q*0.06),0.02,0.97) box(s,V(0.19,0.36,0.6),V(hx+q*0.47,1.27,fr+0.31),0.03,0.9) end
box(s,V(0.11,0.17,0.06),V(hx,1.60,fr-0.015),0.02,0.97)
box(s,V(0.07,0.22,0.24),V(hx-0.61,1.58,0.10),0.03,0.85) box(s,V(0.07,0.13,0.22),V(hx+0.61,1.49,0.10),0.03,0.8) -- ears, one torn
local d=mesh("Head","Dark",DRY,SP)
for _,q in {-1,1} do box(d,V(0.30,0.21,0.03),V(hx+q*0.255,1.69,-0.405),0.01,0.6) box(d,V(0.045,0.08,0.03),V(hx+q*0.035,1.50,fr-0.012),0.005,0.6) end
box(d,V(0.74,0.26,0.5),V(hx,1.21,-0.2),0.02,0.7)
local br=mesh("Head","Brow",DARK,SKM) box(br,V(0.96,0.10,0.13),V(hx,1.835,fr-0.005),0.025)
local jaw=CFrame.new(hx,1.11,-0.06)*CFrame.Angles(math.rad(-5),0,math.rad(2)) local j=mesh("Head","Jaw",DARK,SKM)
box(j,V(0.91,0.22,0.88),jaw*CFrame.new(0,-0.04,0),0.05) box(j,V(0.5,0.10,0.08),jaw*CFrame.new(0,-0.07,-0.45),0.03)
for _,q in {-1,1} do box(j,V(0.12,0.30,0.4),jaw*CFrame.new(q*0.40,0.08,0.1),0.03,0.9) end
local t=mesh("Head","Teeth",hex"a29977",SP)
for i,h in {0.10,0.13,0.10,0,0.12,0.09} do if h>0 then box(t,V(0.085,h,0.06),CFrame.new(hx-0.25+(i-1)*0.1,1.325-h/2,fr+0.035)*CFrame.Angles(0,0,rng:NextNumber(-0.08,0.08)),0.015,rng:NextNumber(0.75,1)) end end
for i,h in {0.09,0.12,0,0.10,0.11} do if h>0 then box(t,V(0.085,h,0.06),jaw*CFrame.new(-0.2+(i-1)*0.1,0.06+h/2,-0.40)*CFrame.Angles(0,0,rng:NextNumber(-0.1,0.1)),0.015,rng:NextNumber(0.7,0.95)) end end
local ha=mesh("Head","Hair",hex"1c1a16",FAB)
for i=1,9 do box(ha,V(rng:NextNumber(0.14,0.24),rng:NextNumber(0.07,0.13),rng:NextNumber(0.3,0.5)),CFrame.new(-0.22+rng:NextNumber(-0.25,0.25),2.12,0.12+rng:NextNumber(-0.2,0.22))*CFrame.Angles(rng:NextNumber(-0.08,0.08),rng:NextNumber(-0.3,0.3),rng:NextNumber(-0.1,0.1)),0.03,rng:NextNumber(0.75,1)) end
for i=1,3 do box(ha,V(0.12,0.09,0.32),CFrame.new(0.22+i*0.07,2.11,0.31)*CFrame.Angles(0,rng:NextNumber(-0.3,0.3),0),0.03,0.9) end
box(mesh("Head","Wound",WOUND,SP),V(0.04,0.29,0.39),V(0.575,1.79,0.07),0.02)
-- ARMS
for _,q in {-1,1} do local L=q<0 and "Left" or "Right" local x=q*1.5
	local sk=mesh(L.."Arm","Skin",SKIN,SKM) local sl=mesh(L.."Arm","Sleeve",SHIRT,FAB)
	tube(sl,x,0,1,1,0.955,0.37,{folds=0.035,hem=0.12,rows=4,dirt=0.12,tone=function(v) return 1-0.22*v end})
	tube(sk,x,0,0.88,0.88,0.55,-0.22,{rows=4,dirt=0.08,tone=function(v) return 0.75+0.25*math.min(v*2,1) end})
	tube(sk,x,0,0.96,0.97,0.28-0.02,-0.74,{rows=5,dirt=0.1,w=function(v) return 1-0.06*v end})
	box(sk,V(0.5,0.22,0.10),V(x,0.24,0.46),0.04,0.9) -- elbow
	local h=mesh(L.."Hand","Palm",SKIN,SKM) box(h,V(0.94,0.28,0.80),V(x,-0.86,0.08),0.06,0.92)
	local f=mesh(L.."Hand","Fingers",DARK,SKM) local nl=mesh(L.."Hand","Nails",hex"23291f",SP)
	for i=1,4 do local ln=({0.28,0.36,0.34,0.26})[i] if q<0 and i==4 then ln=0.12 end local fx=x+q*(-0.35+(i-1)*0.235) local c=CFrame.new(fx,-0.85,-0.29)*CFrame.Angles(math.rad(-14-i*3),0,0)
		box(f,V(0.19,0.19,ln),c*CFrame.new(0,0,-ln/2),0.04) if ln>0.2 then box(f,V(0.17,0.17,0.2),c*CFrame.new(0,0,-ln+0.02)*CFrame.Angles(math.rad(-38),0,0)*CFrame.new(0,0,-0.07),0.04,0.9) box(nl,V(0.11,0.03,0.12),c*CFrame.new(0,0,-ln+0.02)*CFrame.Angles(math.rad(-38),0,0)*CFrame.new(0,0.085,-0.13),0.01) end end
	box(f,V(0.18,0.18,0.34),CFrame.new(x-q*0.47,-0.90,-0.12)*CFrame.Angles(math.rad(-12),q*0.25,0),0.04)
end
box(mesh("RightArm","Flap",SHIRT,FAB),V(0.42,0.40,0.04),CFrame.new(1.60,0.27,-0.505)*CFrame.Angles(0.1,0,0.3),0.015,0.85,function(p,h) return V(p.X*(1-0.45*(0.5-p.Y/h.Y/2)),p.Y,p.Z) end)
box(mesh("LeftArm","Dry",DRY,SP),V(0.03,0.53,0.16),V(-1.985,-0.40,-0.06),0.01) box(mesh("LeftArm","Dry",DRY,SP),V(0.03,0.30,0.12),V(-1.985,-0.30,0.09),0.01)
box(mesh("LeftArm","Wound",WOUND,SP),V(0.04,0.27,0.33),V(-1.95,0.10,-0.10),0.015)
box(mesh("RightArm","Wound",WOUND,SP),V(0.04,0.66,0.50),V(1.975,-0.22,0),0.015) box(mesh("RightArm","Bone",BONE,SP),V(0.08,0.74,0.13),V(1.985,-0.22,-0.05),0.03) box(mesh("RightArm","Bone",BONE,SP),V(0.07,0.5,0.09),V(1.985,-0.2,0.1),0.03,0.85)
-- TORSO
local sh=mesh("Torso","Shirt",SHIRT,FAB)
tube(sh,0,0.02,2,0.92,0.975,-0.60,{folds=0.035,hem=0.07,rows=7,n=7,dirt=0.1,tone=function(v) return 1-0.18*v^2 end})
for _,q in {-1,1} do box(sh,V(0.42,0.17,0.06),CFrame.new(q*0.27,0.93,-0.45)*CFrame.Angles(0.25,0,q*0.5),0.02,1) box(sh,V(0.09,0.09,0.7),CFrame.new(q*0.46,0.995,0.02),0.03,0.95) end -- collar
box(sh,V(0.9,0.09,0.1),V(0,0.995,0.37),0.03,0.95)
box(sh,V(0.13,0.75,0.03),V(0,-0.12,-0.465),0.01,0.92) local bt=mesh("Torso","Buttons",hex"8a8674",SP) for _,y in {0.12,-0.12,-0.36} do box(bt,V(0.055,0.055,0.03),V(0,y,-0.485),0.012) end
box(sh,V(0.40,0.34,0.03),V(0.5,-0.33,-0.47),0.012,0.9) -- pocket
box(mesh("Torso","Skin",SKIN,SKM),V(0.80,0.07,0.46),V(0,0.985,-0.03),0.02,0.85) box(mesh("Torso","Skin",SKIN,SKM),V(0.66,0.48,0.03),V(-0.47,0.45,-0.47),0.01,0.95)
box(mesh("Torso","Wound",WOUND,SP),V(0.55,0.47,0.03),V(0.42,0.17+0.04,-0.47),0.012)
for i,y in {0.33,0.21,0.09} do box(mesh("Torso","Bone",BONE,SP),V(0.46-i*0.03,0.06,0.05),CFrame.new(0.42,y,-0.49)*CFrame.Angles(0,0,-0.06),0.02,1-i*0.05) end
for _,h in {{-0.47,0.45,0.66,0.48},{0.42,0.21,0.55,0.47}} do for k=1,9 do local side=k%4 local u=rng:NextNumber(-0.42,0.42) local p=side==0 and V(h[1]+u*h[3],h[2]+h[4]/2,-0.49) or side==1 and V(h[1]+u*h[3],h[2]-h[4]/2,-0.49) or side==2 and V(h[1]+h[3]/2,h[2]+u*h[4],-0.49) or V(h[1]-h[3]/2,h[2]+u*h[4],-0.49)
	box(sh,V(rng:NextNumber(0.1,0.2),rng:NextNumber(0.08,0.14),0.03),CFrame.new(p)*CFrame.Angles(0.1,0,rng:NextNumber(-0.7,0.7)),0.01,rng:NextNumber(0.75,0.95)) end end -- torn edges
box(sh,V(0.50,0.52,0.04),CFrame.new(-0.55,-0.36,-0.49)*CFrame.Angles(0.15,0,0.2),0.015,0.9,function(p,h) return V(p.X*(1-0.3*(0.5-p.Y/h.Y/2)),p.Y,p.Z) end)
box(mesh("Torso","Stain",DRY,SP),V(0.9,0.6,0.02),V(0.25,0.31,0.50),0.008)
-- HIPS + LEGS
local tr=mesh("Hips","Trousers",TROU,FAB) box(tr,V(1.98,0.40,0.96),V(0,-0.80,0.01),0.05) box(tr,V(0.09,0.34,0.03),V(0,-0.84,-0.475),0.01,0.85)
local be=mesh("Hips","Belt",hex"3d3026",LEA) box(be,V(2.03,0.13,1.01),V(0,-0.68,0.01),0.03) for _,x in {-0.72,-0.34,0.34,0.72} do box(tr,V(0.08,0.2,0.03),V(x,-0.68,-0.505),0.01,0.9) end box(be,V(0.08,0.26,0.03),CFrame.new(0.24,-0.79,-0.51)*CFrame.Angles(0,0,0.15),0.01,0.9)
local bu=mesh("Hips","Buckle",hex"6a6d70",Enum.Material.Metal) for _,q in {-1,1} do box(bu,V(0.045,0.17,0.04),V(q*0.11,-0.68,-0.515),0.012) box(bu,V(0.26,0.04,0.04),V(0,-0.68+q*0.075,-0.515),0.012) end
for _,q in {-1,1} do local L=q<0 and "Left" or "Right" local x=q*0.5 local l=mesh(L.."Leg","Trousers",TROU,FAB)
	tube(l,x,0.005,0.99,0.99,-0.81,-2.03,{folds=0.03,rows=6,dirt=0.1})
	tube(l,x,0,0.97,0.98,-1.6,q<0 and -2.78 or -2.36,{folds=0.045,hem=q<0 and 0.05 or 0.16,rows=6,dirt=0.14,tone=function(v) return 1-0.3*v^2 end})
	box(l,V(0.04,0.36,0.46),V(q*1.0,-1.35,0.02),0.015,0.9) -- side pocket
	local so=mesh(L.."Foot","Shoe",hex"3d3026",LEA) box(so,V(0.95,0.26,0.60),V(x,-2.80,0.18),0.06)
	box(so,V(0.93,0.24,0.62),V(x,-2.82,-0.20),0.07,0.95,function(p,h) return V(p.X,p.Y>0 and p.Y-0.09*math.clamp(0.5-p.Z/h.Z/2,0,1) or p.Y,p.Z) end) for k=0,2 do box(so,V(0.36,0.03,0.05),CFrame.new(x,-2.665-k*0.012,0.02-k*0.1)*CFrame.Angles(0,(k%2-0.5)*0.4,0),0.01,0.55) end
	box(mesh(L.."Foot","Sole",hex"2a2b29",SP),V(1,0.09,1.06),V(x,-2.955,-0.02),0.03)
end
local sn=mesh("RightLeg","Skin",SKIN,SKM) tube(sn,0.5,0,0.84,0.84,-2.2,-2.8,{rows=3,dirt=0.12,tone=function(v) return 0.8+0.2*v end}) box(mesh("RightLeg","Dry",DRY,SP),V(0.3,0.26,0.03),V(0.6,-2.52,-0.425),0.01)
box(mesh("LeftLeg","Wound",WOUND,SP),V(0.46,0.24,0.03),V(-0.5,-1.78,-0.505),0.01) for k=1,5 do box(mesh("LeftLeg","Trousers",TROU,FAB),V(0.14,0.1,0.03),CFrame.new(-0.75+k*0.085,-1.78+(k%2==0 and 0.13 or -0.13),-0.515)*CFrame.Angles(0.1,0,rng:NextNumber(-0.6,0.6)),0.01,0.85) end
local tris,parts=0,0
for _,m in G do local lo,hi=V(1,1,1)*1e9,V(1,1,1)*-1e9 for _,id in m.e:GetVertices() do local q=m.e:GetPosition(id) lo=lo:Min(q) hi=hi:Max(q) end
	for _,id in m.e:GetVertices() do m.e:SetPosition(id,m.e:GetPosition(id)-(lo+hi)/2) end
	local p=AS:CreateMeshPartAsync(Content.fromObject(m.e),{CollisionFidelity=Enum.CollisionFidelity.Box}) p.Name=m.limb..m.name p.Anchored=true p.CanCollide=false p.Color=m.col p.Material=m.mat
	p.Size=hi-lo p.CFrame=AT*CFrame.new((lo+hi)/2) p.Parent=new tris+=m.n parts+=1 end
for _,q in {-0.275,0.235} do local e=Instance.new("Part") e.Name="Eye" e.Shape=Enum.PartType.Ball e.Size=V(0.12,0.12,0.12) e.Material=Enum.Material.Neon e.Color=hex"d6cd78" e.Anchored=true e.CanCollide=false e.CFrame=AT*CFrame.new(q,1.69,-0.45) e.Parent=new parts+=1 end
return "parts "..parts.." tris "..tris
end
