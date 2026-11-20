-- Client entry point. Require client modules from here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

print(("[Outbreak] client started (v%s)"):format(Config.Version))
