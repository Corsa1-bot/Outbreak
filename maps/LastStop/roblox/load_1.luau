local IS = game:GetService("InsertService")
local SS = game:GetService("ServerStorage")
local kit = SS:FindFirstChild("LastStopKit") or Instance.new("Folder")
kit.Name = "LastStopKit"; kit.Parent = SS
local ids = {["Debris_s3"]=127981448806221, ["DinerCounter_s3"]=80854973450177, ["DivingBoard"]=122764397271108, ["DoorSlab_metal"]=130136786622299, ["Drum_blue_1"]=80273003157817, ["Drum_red_2"]=99532957170082, ["Drum_teal_3"]=82676338337261, ["DryerStack_s1"]=91002323205325, ["Dumpster_blue"]=99470409158916, ["Dumpster_teal"]=77204848694993, ["FallenGondola_s11"]=75082924061169, ["FoldTable6"]=132025936432349, ["FoldTable8"]=116370259175018, ["Gondola2D_s1"]=117228485632896, ["Gondola2D_s2"]=85359538158006, ["Gondola2W_s5"]=101677670482170, ["Gondola2W_s6"]=78156243117229, ["Gondola2W_s9"]=101277157031803, ["IceChest"]=120400511111445, ["Jersey10"]=73973536682643, ["Jersey6"]=139441125117069, ["Jukebox"]=90567714836556, ["LaundryCart"]=116098143295334, ["Lift_car"]=94225880194027, ["Lounger_s1"]=83271934572760, ["Lounger_s2"]=91680570460967, ["MopBucket"]=102586633565596, ["MotelUnit_0_open_s1"]=126355665943348, ["MotelUnit_0_s0"]=117901218919383, ["MotelUnit_0_s5"]=83665468255430, ["MotelUnit_0_s6"]=97453165554236, ["MotelUnit_1_s3"]=137277767302001, ["MotelUnit_1_s4"]=125655047024315, ["MotelUnit_1_s6"]=130426341503559, ["MotelUnit_1_s7"]=77613420165182, ["MotelUnit_1_s9"]=76553487649508, ["NeonOwl"]=82254214817330, ["NewsRack"]=122914559581240, ["PayKiosk"]=137087141651533, ["Pendant"]=72048242917371, ["Pine_s0"]=108844245226068, ["Pine_s1"]=137578499133560, ["Pine_s2"]=93129596036966, ["Pine_s3"]=133227532411811, ["PoolLadder"]=99730183984180, ["Poster_s1"]=134071900616687, ["Poster_s2"]=75723063730097, ["Poster_s3"]=75616949394730, ["Poster_s4"]=111159016153897, ["Poster_s5"]=114805601208031}
local ok, bad = 0, {}
for name, id in ids do
	if not kit:FindFirstChild(name) then
		local s, m = pcall(function() return IS:LoadAsset(id) end)
		local model = s and m and m:FindFirstChildWhichIsA("Model")
		if model then
			model.Name = name; model.WorldPivot = CFrame.new(); model.Parent = kit; m:Destroy(); ok += 1
		else
			table.insert(bad, name .. ":" .. tostring(m))
		end
	end
end
return ok .. " loaded, kit=" .. #kit:GetChildren() .. " bad=" .. table.concat(bad, ",")