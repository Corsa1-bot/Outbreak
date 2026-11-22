local IS = game:GetService("InsertService")
local SS = game:GetService("ServerStorage")
local kit = SS:FindFirstChild("LastStopKit") or Instance.new("Folder")
kit.Name = "LastStopKit"; kit.Parent = SS
local ids = {["PowerBox"]=104231390326006, ["PowerPole_s1"]=92573147353452, ["PricePylon"]=112263097913862, ["PumpStation_s1"]=88120268572663, ["Rail11"]=132863075061337, ["Rollup12_0"]=134298488899319, ["ScreenGlow"]=105489130920252, ["ScreenTower"]=76057035651259, ["SemiWreck_s2"]=115514622655642, ["ShopLight_amber"]=79219105385193, ["ShopLight_tube"]=88416650685296, ["Slush"]=118957042326555, ["SpeakerPost"]=121588548582332, ["Stain_s1"]=77548751019382, ["Stain_s2"]=127014866337415, ["Stair10"]=127304332893629, ["Stair10_v001"]=131372327786997, ["Static_Glow_wash_0"]=90339497426914, ["Static_Ground_0"]=85655191309005, ["Static_Ground_Lines_0"]=94092730903280, ["Static_Pool_0"]=123603091573092, ["Static_Ramps_0"]=88068098218116, ["Static_Roofs_0"]=119309068580776, ["Static_Walls_0"]=122427234910695, ["StreetLight"]=100058511840958, ["Tires3_s5"]=126224173561658, ["Tires4_s3"]=123841365049806, ["ToolChest_s1"]=140200427545294, ["ToolChest_s2"]=95194036428288, ["Troffer"]=107408053558983, ["Troffer_dead"]=135253358565402, ["Troffer_hang"]=75285734317251, ["VacancySign"]=118884807433963, ["VendPair"]=126835116429924, ["WashArch_brush"]=94893155686341, ["WashArch_dryer"]=117479358277429, ["WashArch_mitter"]=136572525233865, ["Washer_s0"]=127621131660665}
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