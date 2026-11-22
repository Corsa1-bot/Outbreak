local IS = game:GetService("InsertService")
local SS = game:GetService("ServerStorage")
local kit = SS:FindFirstChild("LastStopKit") or Instance.new("Folder")
kit.Name = "LastStopKit"; kit.Parent = SS
local ids = {["ATM"]=93658892903566, ["AisleSign"]=89480793999667, ["Backbar_s4"]=82780769434623, ["Bags_s1"]=125232581637674, ["Bags_s2"]=105255422755953, ["Bags_s3"]=130381582452313, ["BoardedGlass_s1"]=97307225417668, ["BoardedGlass_s2"]=117464334877878, ["Bollard"]=102383072130180, ["Booth_s1"]=121094213061984, ["Canopy"]=130827281922892, ["Car_pickup_cream_1_w2_lod"]=120712179746774, ["Car_pickup_red_12_w1_lod"]=100692857340373, ["Car_pickup_red_13_w2"]=98491454490403, ["Car_pickup_yellow_4_w1_lod"]=115977950145355, ["Car_pickup_yellow_9_w2_lod"]=88963571111416, ["Car_sedan_blue_0_w1_lod"]=99500864275626, ["Car_sedan_blue_11_w1"]=88902578624647, ["Car_sedan_cream_6_w1_lod"]=133943888206930, ["Car_sedan_red_16_w2"]=83358709168447, ["Car_sedan_teal_14_w1"]=108871005038434, ["Car_sedan_teal_3_w2_lod"]=138621183778121, ["Car_sedan_yellow_19_w2_lod"]=74122178259475, ["Car_wagon_blue_10_w1_lod"]=71983360984315, ["Car_wagon_blue_15_w2_lod"]=138258243356322, ["Car_wagon_cream_12_w1"]=95191787032970, ["Car_wagon_red_7_w2_lod"]=115804565350366, ["Car_wagon_teal_13_w2_lod"]=96293421627818, ["Car_wagon_teal_18_w1_lod"]=113169562785597, ["CaseStack_s1"]=72017957811864, ["CaseStack_s2"]=77454166254186, ["CeilGrid"]=120887945797409, ["CeilGrid_v001"]=120828894578646, ["CeilGrid_v002"]=87298182850068, ["Chainlink10"]=108862871395112, ["Chainlink10_v001"]=90200761287883, ["Chainlink14"]=98295722137274, ["Chainlink6"]=97701064480995, ["ChangeMachine"]=105079213110272, ["Checkout_s5"]=120056597082689, ["CigWall_s6"]=79986722778239, ["Coffee_s7"]=121486348990890, ["Compressor"]=137991678880744, ["Concession_s1"]=70467122451988, ["ConvexMirror"]=112860650187576, ["Conveyor40"]=119282094904992, ["CoolerBank4_s3"]=71438328900456, ["CoolerBank4_s4"]=83376863247939, ["Debris_s1"]=107024688783271, ["Debris_s2"]=136510534358456}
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